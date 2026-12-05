import '../database/app_database.dart';
import '../models/app_settings.dart';

/// Settings table access (spec §3.4, §18.4) – one key/value row per setting.
class SettingsRepository {
  final AppDatabase db;
  SettingsRepository(this.db);

  AppSettings load() {
    final rows = db.select('SELECT key, value FROM settings');
    return AppSettings.fromMap({for (final r in rows) r['key'] as String: r['value'] as String});
  }

  void save(AppSettings s) {
    final map = s.toMap();
    db.transaction(() {
      final stmt = db.raw.prepare('INSERT INTO settings(key, value) VALUES (?, ?) '
          'ON CONFLICT(key) DO UPDATE SET value = excluded.value');
      map.forEach((k, v) => stmt.execute([k, v]));
      stmt.dispose();
    });
  }

  Map<String, String> rawAppearance() {
    final rows = db.select('SELECT key, value FROM settings');
    return {
      for (final r in rows)
        if (AppSettings.appearanceKeys.contains(r['key'])) r['key'] as String: r['value'] as String
    };
  }
}
