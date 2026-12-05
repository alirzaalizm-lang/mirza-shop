import '../database/app_database.dart';
import '../models/records.dart';

class CommerceException implements Exception {
  final String code; // 'empty-cart' | 'invalid-qty'
  CommerceException(this.code);
  @override
  String toString() => 'CommerceException($code)';
}

/// Point of sale + purchase registration (stock in) – Mirza Shop Pro §4, §5.
class CommerceRepository {
  final AppDatabase db;
  CommerceRepository(this.db);

  /// Registers a sale and decreases stock atomically. Returns the sale id.
  int finalizeSale(List<CartLine> lines) {
    if (lines.isEmpty) throw CommerceException('empty-cart');
    if (lines.any((l) => l.quantity <= 0)) throw CommerceException('invalid-qty');
    final now = DateTime.now().millisecondsSinceEpoch;
    return db.transaction(() {
      final total = lines.fold<int>(0, (s, l) => s + l.lineTotal);
      final count = lines.fold<double>(0, (s, l) => s + l.quantity);
      final profit = lines.fold<int>(0, (s, l) => s + ((l.unitPrice - l.purchasePrice) * l.quantity).round());
      final saleId = db.insert('INSERT INTO sales(created_at, total, item_count, profit) VALUES (?,?,?,?)',
          [now, total, count, profit]);
      final stmt = db.raw.prepare('''INSERT INTO sale_items(sale_id, product_id, product_name, quantity, unit_price,
          purchase_price, line_total) VALUES (?,?,?,?,?,?,?)''');
      final stock = db.raw.prepare('UPDATE products SET stock = stock - ?, updated_at = ? WHERE id = ?');
      for (final l in lines) {
        stmt.execute([saleId, l.productId, l.name, l.quantity, l.unitPrice, l.purchasePrice, l.lineTotal]);
        stock.execute([l.quantity, now, l.productId]);
      }
      stmt.dispose();
      stock.dispose();
      return saleId;
    });
  }

  /// Registers a purchase. Stock changes ONLY here, after the final
  /// confirmation (Pro §5 important rule). Updates purchase price & history.
  int finalizePurchase(List<CartLine> lines, {String supplier = '', bool recordPriceHistory = true}) {
    if (lines.isEmpty) throw CommerceException('empty-cart');
    if (lines.any((l) => l.quantity <= 0)) throw CommerceException('invalid-qty');
    final now = DateTime.now().millisecondsSinceEpoch;
    return db.transaction(() {
      final total = lines.fold<int>(0, (s, l) => s + l.lineTotal);
      final count = lines.fold<double>(0, (s, l) => s + l.quantity);
      final id = db.insert('INSERT INTO purchases(created_at, total, item_count, supplier) VALUES (?,?,?,?)',
          [now, total, count, supplier]);
      for (final l in lines) {
        db.execute('''INSERT INTO purchase_items(purchase_id, product_id, product_name, quantity, unit_cost, line_total)
            VALUES (?,?,?,?,?,?)''', [id, l.productId, l.name, l.quantity, l.unitPrice, l.lineTotal]);
        final old = db.select('SELECT purchase_price FROM products WHERE id = ?', [l.productId]);
        final oldCost = old.isEmpty ? null : (old.first['purchase_price'] as num).toInt();
        db.execute('UPDATE products SET stock = stock + ?, purchase_price = ?, updated_at = ? WHERE id = ?',
            [l.quantity, l.unitPrice, now, l.productId]);
        if (recordPriceHistory && oldCost != null && oldCost != l.unitPrice) {
          db.execute('INSERT INTO price_history(product_id, old_price, new_price, kind, changed_at) VALUES (?,?,?,?,?)',
              [l.productId, oldCost, l.unitPrice, 'purchase', now]);
        }
      }
      return id;
    });
  }

  List<SaleRecord> recentSales({int limit = 50}) => db
      .select('SELECT * FROM sales ORDER BY created_at DESC LIMIT ?', [limit])
      .map(SaleRecord.fromRow)
      .toList();

  List<PurchaseRecord> recentPurchases({int limit = 50}) => db
      .select('SELECT * FROM purchases ORDER BY created_at DESC LIMIT ?', [limit])
      .map(PurchaseRecord.fromRow)
      .toList();

  List<Map<String, Object?>> saleItems(int saleId) =>
      db.select('SELECT * FROM sale_items WHERE sale_id = ? ORDER BY id', [saleId]);

  List<Map<String, Object?>> purchaseItems(int purchaseId) =>
      db.select('SELECT * FROM purchase_items WHERE purchase_id = ? ORDER BY id', [purchaseId]);
}

/// Aggregated figures for the reports section (Pro §12) and the dashboard (Pro §1).
class PeriodTotal {
  final DateTime start;
  final int total;
  final int count;
  final int profit;
  const PeriodTotal(this.start, this.total, this.count, this.profit);
}

class BestSeller {
  final int? productId;
  final String name;
  final double quantity;
  final int amount;
  const BestSeller(this.productId, this.name, this.quantity, this.amount);
}

class ReportRepository {
  final AppDatabase db;
  ReportRepository(this.db);

  static DateTime dayStart(DateTime d) => DateTime(d.year, d.month, d.day);

  PeriodTotal salesBetween(DateTime from, DateTime to) {
    final r = db.select(
        'SELECT COALESCE(SUM(total),0) t, COUNT(*) c, COALESCE(SUM(profit),0) p FROM sales WHERE created_at >= ? AND created_at < ?',
        [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch]).first;
    return PeriodTotal(from, (r['t'] as num).toInt(), (r['c'] as num).toInt(), (r['p'] as num).toInt());
  }

  PeriodTotal purchasesBetween(DateTime from, DateTime to) {
    final r = db.select(
        'SELECT COALESCE(SUM(total),0) t, COUNT(*) c FROM purchases WHERE created_at >= ? AND created_at < ?',
        [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch]).first;
    return PeriodTotal(from, (r['t'] as num).toInt(), (r['c'] as num).toInt(), 0);
  }

  PeriodTotal today() {
    final s = dayStart(DateTime.now());
    return salesBetween(s, s.add(const Duration(days: 1)));
  }

  /// Daily sales for the last [days] days (oldest first).
  List<PeriodTotal> daily({int days = 14, DateTime? now}) {
    final today = dayStart(now ?? DateTime.now());
    return [
      for (var i = days - 1; i >= 0; i--)
        salesBetween(today.subtract(Duration(days: i)), today.subtract(Duration(days: i - 1)))
    ];
  }

  /// Monthly sales for the last [months] calendar months (oldest first).
  List<PeriodTotal> monthly({int months = 12, DateTime? now}) {
    final n = now ?? DateTime.now();
    final out = <PeriodTotal>[];
    for (var i = months - 1; i >= 0; i--) {
      final start = DateTime(n.year, n.month - i, 1);
      final end = DateTime(n.year, n.month - i + 1, 1);
      out.add(salesBetween(start, end));
    }
    return out;
  }

  PeriodTotal allTimeSales() {
    final r = db.select('SELECT COALESCE(SUM(total),0) t, COUNT(*) c, COALESCE(SUM(profit),0) p FROM sales').first;
    return PeriodTotal(DateTime(2000), (r['t'] as num).toInt(), (r['c'] as num).toInt(), (r['p'] as num).toInt());
  }

  List<BestSeller> bestSellers({int limit = 10, DateTime? since}) {
    final rows = db.select('''
      SELECT si.product_id, si.product_name, SUM(si.quantity) q, SUM(si.line_total) a
      FROM sale_items si JOIN sales s ON s.id = si.sale_id
      WHERE s.created_at >= ?
      GROUP BY COALESCE(si.product_id, si.product_name)
      ORDER BY q DESC, a DESC LIMIT ?
    ''', [(since ?? DateTime(2000)).millisecondsSinceEpoch, limit]);
    return [
      for (final r in rows)
        BestSeller(r['product_id'] as int?, r['product_name'] as String, (r['q'] as num).toDouble(), (r['a'] as num).toInt())
    ];
  }

  /// Stock value summary (count of items, total units, value at cost & price).
  Map<String, num> stockSummary() {
    final r = db.select('''
      SELECT COUNT(*) n, COALESCE(SUM(stock),0) units,
        COALESCE(SUM(CASE WHEN stock > 0 THEN stock * purchase_price ELSE 0 END),0) cost,
        COALESCE(SUM(CASE WHEN stock > 0 THEN stock * price ELSE 0 END),0) value,
        COALESCE(SUM(CASE WHEN min_stock > 0 AND stock <= min_stock THEN 1 ELSE 0 END),0) low
      FROM products WHERE deleted_at IS NULL
    ''').first;
    return {
      'count': r['n'] as num,
      'units': r['units'] as num,
      'cost': r['cost'] as num,
      'value': r['value'] as num,
      'low': r['low'] as num,
    };
  }
}
