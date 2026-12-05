import '../database/app_database.dart';
import 'logging_service.dart';

/// Result of a database health check (spec §13.8, §27.6).
class HealthReport {
  final bool fileOk;
  final bool indexOk;
  final int orphanCategoryRefs;
  final int negativePrices;
  final List<String> repaired;
  final String integrity;
  const HealthReport({
    required this.fileOk,
    required this.indexOk,
    required this.orphanCategoryRefs,
    required this.negativePrices,
    required this.repaired,
    required this.integrity,
  });
  bool get healthy => fileOk && indexOk && orphanCategoryRefs == 0 && negativePrices == 0;
}

/// Periodic database health check & automatic repair.
class MaintenanceService {
  MaintenanceService._();

  static HealthReport check(AppDatabase db, {bool repair = true}) {
    final repaired = <String>[];
    final integrity = db.healthCheck();
    final fileOk = integrity == 'ok';

    var indexOk = true;
    if (db.hasFts) {
      try {
        // Raises SQLITE_CORRUPT_VTAB when the index does not match the table.
        db.execute("INSERT INTO products_fts(products_fts, rank) VALUES('integrity-check', 1)");
      } catch (e) {
        indexOk = false;
        if (repair) {
          try {
            db.rebuildSearchIndex();
            repaired.add('search-index');
            indexOk = true;
          } catch (_) {}
        }
      }
    }

    // Products pointing at a category that no longer exists → "Other".
    final orphan = (db.scalar(
            'SELECT COUNT(*) FROM products WHERE category_id IS NOT NULL AND category_id NOT IN (SELECT id FROM categories)')
        as int?) ??
        0;
    var orphanLeft = orphan;
    if (orphan > 0 && repair) {
      final other = db.scalar("SELECT id FROM categories WHERE name = 'سایر'") as int?;
      db.execute(
          'UPDATE products SET category_id = ? WHERE category_id IS NOT NULL AND category_id NOT IN (SELECT id FROM categories)',
          [other]);
      repaired.add('categories');
      orphanLeft = 0;
    }

    final negative = (db.scalar('SELECT COUNT(*) FROM products WHERE price < 0 OR purchase_price < 0') as int?) ?? 0;
    var negativeLeft = negative;
    if (negative > 0 && repair) {
      db.execute('UPDATE products SET price = MAX(price, 0), purchase_price = MAX(purchase_price, 0)');
      repaired.add('prices');
      negativeLeft = 0;
    }

    final report = HealthReport(
      fileOk: fileOk,
      indexOk: indexOk,
      orphanCategoryRefs: orphanLeft,
      negativePrices: negativeLeft,
      repaired: repaired,
      integrity: integrity,
    );
    if (!report.healthy || repaired.isNotEmpty) {
      LoggingService.instance.warn('health', 'integrity=$integrity index=$indexOk repaired=$repaired');
    }
    return report;
  }

  /// Light optimisation (spec §13.4): ANALYZE + WAL checkpoint.
  static void optimize(AppDatabase db) {
    try {
      db.execute('PRAGMA optimize;');
      db.checkpoint();
    } catch (_) {}
  }
}
