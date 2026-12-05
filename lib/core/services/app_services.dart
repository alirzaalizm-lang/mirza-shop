import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3_flutter_libs/sqlite3_flutter_libs.dart';

import '../config/app_info.dart';
import '../config/app_paths.dart';
import '../database/app_database.dart';
import '../l10n/lang.dart';
import '../models/app_settings.dart';
import '../repositories/category_repository.dart';
import '../repositories/commerce_repository.dart';
import '../repositories/product_repository.dart';
import '../repositories/settings_repository.dart';
import '../utils/formatters.dart';
import 'backup_service.dart';
import 'image_service.dart';
import 'link_service.dart';
import 'logging_service.dart';
import 'maintenance_service.dart';
import 'security_service.dart';
import 'sync_service.dart';

/// Everything the app needs, created once at start-up (dependency container
/// of the data layer – spec §5.2).
class AppServices {
  AppServices._(this.paths, this._db, this.link);

  final AppPaths paths;
  AppDatabase _db;
  final LinkService link;

  AppDatabase get db => _db;

  late ProductRepository products = ProductRepository(_db);
  late CategoryRepository categories = CategoryRepository(_db);
  late SettingsRepository settingsRepo = SettingsRepository(_db);
  late CommerceRepository commerce = CommerceRepository(_db);
  late ReportRepository reports = ReportRepository(_db);
  late final BackupService backups = BackupService(paths, () => _db);
  late final ImageService images = ImageService(paths);
  final SecurityService security = SecurityService();
  late final SyncService sync =
      SyncService(products: () => products, categories: () => categories, paths: paths);

  /// Set when the database file was damaged at start-up and a fresh one was
  /// created (Emergency Recovery – spec §27.8).
  String? corruptedFile;

  /// Health report of the last check.
  HealthReport? lastHealth;

  bool updatedFromOlderVersion = false;

  static Future<String> _rootDir() async {
    if (Platform.isWindows) {
      final docs = await getApplicationDocumentsDirectory();
      return p.join(docs.path, 'MirzaShop');
    }
    if (Platform.isAndroid) {
      final dir = await getApplicationDocumentsDirectory();
      return p.join(dir.path, 'MirzaShop');
    }
    final dir = await getApplicationSupportDirectory();
    return p.join(dir.path, 'MirzaShop');
  }

  /// Initialises folders, database, logging and settings.
  static Future<AppServices> init({String? rootOverride}) async {
    if (!kIsWeb && Platform.isAndroid) {
      try {
        await applyWorkaroundToOpenSqlite3OnOldAndroidVersions();
      } catch (_) {}
    }
    final paths = AppPaths(rootOverride ?? await _rootDir());
    await paths.ensure();

    String? corrupted;
    AppDatabase db;
    try {
      db = AppDatabase.open(paths.databaseFile);
      final h = db.healthCheck();
      if (h != 'ok') throw StateError('database check failed: $h');
    } catch (e) {
      // Keep the damaged file for later inspection, start with a fresh DB.
      final stamp = DateTime.now().millisecondsSinceEpoch;
      corrupted = '${paths.databaseFile}.corrupt-$stamp';
      try {
        File(paths.databaseFile).renameSync(corrupted);
        for (final s in ['-wal', '-shm']) {
          final f = File('${paths.databaseFile}$s');
          if (f.existsSync()) f.deleteSync();
        }
      } catch (_) {}
      db = AppDatabase.open(paths.databaseFile);
    }
    LoggingService.instance.attach(db, paths.logs);
    if (corrupted != null) {
      LoggingService.instance.warn('startup', 'database damaged, moved to $corrupted');
    }

    final settingsRepo = SettingsRepository(db);
    var settings = settingsRepo.load();
    final rnd = Random.secure();
    String randomId() => List.generate(12, (_) => rnd.nextInt(36).toRadixString(36)).join();
    final changes = <String, Object?>{};
    if (settings.deviceId == null) changes['deviceId'] = randomId();
    if (settings.linkHostCode == null) changes['linkHostCode'] = LinkService.newCode();
    if (settings.lastVersion == null && Platform.isWindows) changes['linkHostOnStart'] = true;
    if (changes.isNotEmpty) {
      settings = settings.merge(changes);
      settingsRepo.save(settings);
    }

    final name = Platform.isWindows
        ? (Platform.environment['COMPUTERNAME'] ?? 'Mirza Shop PC')
        : (Platform.isAndroid ? 'Mirza Shop Android' : Platform.localHostname);
    final link = LinkService(deviceId: settings.deviceId!, deviceName: name);
    final services = AppServices._(paths, db, link);
    link.sync = services.sync;
    services.corruptedFile = corrupted;
    services.applyLanguage(settings);
    services.lastHealth = MaintenanceService.check(db);
    services.backups.syncWithFolder();

    services.updatedFromOlderVersion = settings.lastVersion != null && settings.lastVersion != AppInfo.version;
    return services;
  }

  void applyLanguage(AppSettings s) {
    AppLang.code = s.language;
    AppLang.persianDigits = s.persianDigits;
    Fmt.currencyLabel = s.currency;
  }

  /// Closes and re-opens the database (after restoring a backup).
  void reopen() {
    _db = AppDatabase.open(paths.databaseFile);
    _rebind();
  }

  void closeDb() {
    try {
      _db.checkpoint();
      _db.close();
    } catch (_) {}
  }

  void _rebind() {
    products = ProductRepository(_db);
    categories = CategoryRepository(_db);
    settingsRepo = SettingsRepository(_db);
    commerce = CommerceRepository(_db);
    reports = ReportRepository(_db);
    LoggingService.instance.attach(_db, paths.logs);
  }

  /// Wipes all store data (spec §27.5) after a safety backup. Settings stay.
  Future<void> wipeAllData() async {
    await backups.createBackup(kind: BackupKind.preWipe);
    final images = products.allImagePaths();
    _db.transaction(() {
      _db.execute('DELETE FROM sale_items');
      _db.execute('DELETE FROM sales');
      _db.execute('DELETE FROM purchase_items');
      _db.execute('DELETE FROM purchases');
      _db.execute('DELETE FROM price_history');
      _db.execute('DELETE FROM change_log');
      _db.execute('DELETE FROM products');
      _db.execute('DELETE FROM categories WHERE is_default = 0');
    });
    products.invalidateCaches();
    for (final i in images) {
      await this.images.delete(i);
    }
    LoggingService.instance.warn('data', 'all store data wiped by manager');
  }
}
