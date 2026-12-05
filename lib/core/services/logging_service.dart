import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../database/app_database.dart';
import '../models/records.dart';

/// Error reporting system (spec §13.3): time, section, error type.
/// Writes to the `logs` table and to `/MirzaShop/Logs/mirza_shop.log`.
class LoggingService {
  AppDatabase? _db;
  String? _logDir;

  static final LoggingService instance = LoggingService._();
  LoggingService._();

  void attach(AppDatabase db, String logDir) {
    _db = db;
    _logDir = logDir;
  }

  void info(String section, String message) => _write('info', section, 'info', message, null);

  void warn(String section, String message) => _write('warn', section, 'warning', message, null);

  void error(String section, Object error, [StackTrace? stack]) =>
      _write('error', section, error.runtimeType.toString(), error.toString(), stack);

  void _write(String level, String section, String type, String message, StackTrace? stack) {
    final now = DateTime.now();
    if (kDebugMode) {
      debugPrint('[$level][$section] $message');
    }
    try {
      _db?.execute('INSERT INTO logs(created_at, level, section, type, message, stack) VALUES (?,?,?,?,?,?)', [
        now.millisecondsSinceEpoch,
        level,
        section,
        type,
        message.length > 4000 ? message.substring(0, 4000) : message,
        stack?.toString(),
      ]);
      // Keep the table bounded.
      _db?.execute('DELETE FROM logs WHERE id NOT IN (SELECT id FROM logs ORDER BY id DESC LIMIT 2000)');
    } catch (_) {}
    try {
      final dir = _logDir;
      if (dir != null) {
        final f = File(p.join(dir, 'mirza_shop.log'));
        if (f.existsSync() && f.lengthSync() > 2 * 1024 * 1024) {
          final old = File(p.join(dir, 'mirza_shop.1.log'));
          if (old.existsSync()) old.deleteSync();
          f.renameSync(old.path);
        }
        File(p.join(dir, 'mirza_shop.log'))
            .writeAsStringSync('${now.toIso8601String()} [$level][$section][$type] $message\n', mode: FileMode.append);
      }
    } catch (_) {}
  }

  List<LogEntry> recent({int limit = 300}) {
    final db = _db;
    if (db == null) return const [];
    return db.select('SELECT * FROM logs ORDER BY id DESC LIMIT ?', [limit]).map(LogEntry.fromRow).toList();
  }

  void clear() {
    _db?.execute('DELETE FROM logs');
    final dir = _logDir;
    if (dir == null) return;
    for (final n in ['mirza_shop.log', 'mirza_shop.1.log']) {
      final f = File(p.join(dir, n));
      if (f.existsSync()) f.deleteSync();
    }
  }
}
