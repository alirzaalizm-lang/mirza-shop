import '../database/app_database.dart';
import '../models/records.dart';

/// Backup table (spec §3.5).
class BackupRepository {
  final AppDatabase db;
  BackupRepository(this.db);

  List<BackupRecord> all() =>
      db.select('SELECT * FROM backups ORDER BY created_at DESC, id DESC').map(BackupRecord.fromRow).toList();

  BackupRecord? latest() {
    final r = db.select('SELECT * FROM backups ORDER BY created_at DESC, id DESC LIMIT 1');
    return r.isEmpty ? null : BackupRecord.fromRow(r.first);
  }

  int add({
    required DateTime createdAt,
    required String filePath,
    required String appVersion,
    required int productCount,
    required String kind,
    required int sizeBytes,
    required bool encrypted,
  }) =>
      db.insert(
          'INSERT INTO backups(created_at, file_path, app_version, product_count, kind, size_bytes, encrypted) VALUES (?,?,?,?,?,?,?)',
          [createdAt.millisecondsSinceEpoch, filePath, appVersion, productCount, kind, sizeBytes, encrypted ? 1 : 0]);

  void remove(int id) => db.execute('DELETE FROM backups WHERE id = ?', [id]);
}
