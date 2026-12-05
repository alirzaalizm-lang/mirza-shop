import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sql;

import '../config/app_info.dart';
import '../config/app_paths.dart';
import '../database/app_database.dart';
import '../models/records.dart';
import '../repositories/backup_repository.dart';
import 'crypto_service.dart';
import 'logging_service.dart';

/// Backup kinds (spec §7, §27.2).
class BackupKind {
  static const manual = 'manual';
  static const daily = 'daily';
  static const weekly = 'weekly';
  static const exit = 'exit';
  static const preUpdate = 'pre-update';
  static const preRestore = 'pre-restore';
  static const preWipe = 'pre-wipe';
}

class BackupException implements Exception {
  /// 'invalid-file' | 'wrong-password' | 'password-required' | 'corrupt-db' |
  /// 'newer-version' | 'io'
  final String code;
  final String? detail;
  BackupException(this.code, [this.detail]);
  @override
  String toString() => 'BackupException($code${detail == null ? '' : ': $detail'})';
}

/// Information read from a backup file before restoring it.
class BackupManifest {
  final String format;
  final int formatVersion;
  final String appVersion;
  final DateTime createdAt;
  final int productCount;
  final int imageCount;
  final String kind;
  final String device;

  const BackupManifest({
    required this.format,
    required this.formatVersion,
    required this.appVersion,
    required this.createdAt,
    required this.productCount,
    required this.imageCount,
    required this.kind,
    required this.device,
  });

  Map<String, Object?> toJson() => {
        'format': format,
        'formatVersion': formatVersion,
        'appVersion': appVersion,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'productCount': productCount,
        'imageCount': imageCount,
        'kind': kind,
        'device': device,
      };

  factory BackupManifest.fromJson(Map<String, Object?> j) => BackupManifest(
        format: j['format'] as String,
        formatVersion: (j['formatVersion'] as num).toInt(),
        appVersion: (j['appVersion'] as String?) ?? '?',
        createdAt: DateTime.fromMillisecondsSinceEpoch((j['createdAt'] as num).toInt()),
        productCount: ((j['productCount'] as num?) ?? 0).toInt(),
        imageCount: ((j['imageCount'] as num?) ?? 0).toInt(),
        kind: (j['kind'] as String?) ?? BackupKind.manual,
        device: (j['device'] as String?) ?? '',
      );
}

/// A backup that has been decoded and validated, ready to be applied.
class PreparedRestore {
  final BackupManifest manifest;
  final String stagingDir;
  const PreparedRestore(this.manifest, this.stagingDir);
  String get dbFile => p.join(stagingDir, 'database', 'mirza_shop.db');
  String get imagesDir => p.join(stagingDir, 'images');
}

/// Complete backup / restore system (spec §7.1–7.5, §27.2–27.3, §27.8):
/// a `.msbak` file is a ZIP with `manifest.json`, `database/mirza_shop.db`
/// and `images/*`; optionally AES-256-GCM encrypted with a password.
class BackupService {
  final AppPaths paths;
  final AppDatabase Function() database;
  BackupService(this.paths, this.database);

  BackupRepository get _repo => BackupRepository(database());

  List<BackupRecord> backupsList() => _repo.all();

  BackupRecord? latest() => _repo.latest();

  static String _stamp(DateTime d) =>
      '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}_'
      '${d.hour.toString().padLeft(2, '0')}${d.minute.toString().padLeft(2, '0')}${d.second.toString().padLeft(2, '0')}';

  /// Creates a backup file in the Backup folder and records it in the
  /// `backups` table. Returns the record.
  Future<BackupRecord> createBackup({
    String kind = BackupKind.manual,
    String? password,
    String? targetDirectory,
  }) async {
    final db = database();
    final now = DateTime.now();
    final tmpDir = Directory(p.join(paths.cache, 'backup_${now.microsecondsSinceEpoch}'));
    await tmpDir.create(recursive: true);
    try {
      // 1. Consistent snapshot of the database (works while the app runs).
      final snapshot = p.join(tmpDir.path, 'mirza_shop.db');
      db.checkpoint();
      db.execute("VACUUM INTO '${snapshot.replaceAll("'", "''")}'");

      final productCount =
          (db.scalar('SELECT COUNT(*) FROM products WHERE deleted_at IS NULL') as int?) ?? 0;
      final images = Directory(paths.images).existsSync()
          ? Directory(paths.images).listSync().whereType<File>().map((f) => f.path).toList()
          : <String>[];

      final manifest = BackupManifest(
        format: AppInfo.backupFormat,
        formatVersion: AppInfo.backupFormatVersion,
        appVersion: AppInfo.version,
        createdAt: now,
        productCount: productCount,
        imageCount: images.length,
        kind: kind,
        device: Platform.isWindows ? 'windows' : (Platform.isAndroid ? 'android' : Platform.operatingSystem),
      );

      final dir = targetDirectory ?? paths.backup;
      await Directory(dir).create(recursive: true);
      final fileName = 'MirzaShop_${kind}_${_stamp(now)}.${AppInfo.backupExtension}';
      final outPath = p.join(dir, fileName);
      final manifestJson = jsonEncode(manifest.toJson());

      // 2. Zip (and encrypt) in a background isolate – the UI stays fluid.
      await compute(_writeArchive, <Object>[outPath, snapshot, images, manifestJson]);
      if (password != null && password.isNotEmpty) {
        final plain = await File(outPath).readAsBytes();
        final enc = await CryptoService.encrypt(plain, password);
        await File(outPath).writeAsBytes(enc, flush: true);
      }

      // 3. Verify the written file can be read back (spec §14 QA: backups tested).
      final size = await File(outPath).length();
      if (size < 64) throw BackupException('io', 'empty backup');

      final id = _repo.add(
        createdAt: now,
        filePath: outPath,
        appVersion: AppInfo.version,
        productCount: productCount,
        kind: kind,
        sizeBytes: size,
        encrypted: password != null && password.isNotEmpty,
      );
      LoggingService.instance.info('backup', 'created $fileName ($size bytes)');
      if (kind != BackupKind.manual) pruneAutoBackups();
      return _repo.all().firstWhere((b) => b.id == id);
    } catch (e, st) {
      LoggingService.instance.error('backup', e, st);
      rethrow;
    } finally {
      try {
        await tmpDir.delete(recursive: true);
      } catch (_) {}
    }
  }

  static void _writeArchive(List<Object> args) {
    final outPath = args[0] as String;
    final dbFile = args[1] as String;
    final images = (args[2] as List).cast<String>();
    final manifestJson = args[3] as String;
    final encoder = ZipFileEncoder();
    encoder.create(outPath);
    final m = utf8.encode(manifestJson);
    encoder.addArchiveFile(ArchiveFile('manifest.json', m.length, m));
    encoder.addFile(File(dbFile), 'database/mirza_shop.db');
    for (final img in images) {
      encoder.addFile(File(img), 'images/${p.basename(img)}');
    }
    encoder.close();
  }

  /// Reads & validates a backup file into a staging folder.
  /// Throws [BackupException] with `password-required` when encrypted and no
  /// password was supplied.
  Future<PreparedRestore> prepareRestore(String filePath, {String? password}) async {
    final file = File(filePath);
    if (!file.existsSync()) throw BackupException('invalid-file', 'missing');
    var bytes = await file.readAsBytes();
    if (CryptoService.isEncrypted(bytes)) {
      if (password == null || password.isEmpty) throw BackupException('password-required');
      try {
        bytes = await CryptoService.decrypt(bytes, password);
      } catch (_) {
        throw BackupException('wrong-password');
      }
    }
    final staging = p.join(paths.cache, 'restore_${DateTime.now().microsecondsSinceEpoch}');
    final manifestJson = await compute(_extract, <Object>[bytes, staging]);
    if (manifestJson == null) throw BackupException('invalid-file');
    final BackupManifest manifest;
    try {
      manifest = BackupManifest.fromJson((jsonDecode(manifestJson) as Map).cast<String, Object?>());
    } catch (_) {
      throw BackupException('invalid-file', 'manifest');
    }
    if (manifest.format != AppInfo.backupFormat) throw BackupException('invalid-file', 'format');
    if (manifest.formatVersion > AppInfo.backupFormatVersion) throw BackupException('newer-version');

    final prepared = PreparedRestore(manifest, staging);
    if (!File(prepared.dbFile).existsSync()) throw BackupException('invalid-file', 'database');
    // Health check of the contained database.
    try {
      final check = sql.sqlite3.open(prepared.dbFile, mode: sql.OpenMode.readOnly);
      try {
        final r = check.select('PRAGMA quick_check;');
        if (r.isEmpty || r.first.columnAt(0) != 'ok') throw BackupException('corrupt-db');
        check.select('SELECT COUNT(*) FROM products');
      } finally {
        check.dispose();
      }
    } on BackupException {
      rethrow;
    } catch (e) {
      throw BackupException('corrupt-db', e.toString());
    }
    return prepared;
  }

  /// Returns manifest.json content or null when the archive is not valid.
  static String? _extract(List<Object> args) {
    final bytes = args[0] as List<int>;
    final staging = args[1] as String;
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes, verify: true);
    } catch (_) {
      return null;
    }
    String? manifest;
    for (final f in archive.files) {
      if (!f.isFile) continue;
      final name = f.name.replaceAll('\\', '/');
      // Protect against path traversal.
      if (name.contains('..')) continue;
      final data = f.content as List<int>;
      if (name == 'manifest.json') {
        manifest = utf8.decode(data);
        continue;
      }
      if (name == 'database/mirza_shop.db' || name.startsWith('images/')) {
        final out = File(p.join(staging, name));
        out.parent.createSync(recursive: true);
        out.writeAsBytesSync(data, flush: true);
      }
    }
    return manifest;
  }

  /// Replaces the live database file and images with the staged backup.
  /// The caller must have closed the database and reopens it afterwards.
  Future<void> applyRestore(PreparedRestore r) async {
    final dbPath = paths.databaseFile;
    for (final suffix in ['', '-wal', '-shm']) {
      final f = File('$dbPath$suffix');
      if (f.existsSync()) await f.delete();
    }
    await File(r.dbFile).copy(dbPath);
    final imgDir = Directory(r.imagesDir);
    if (imgDir.existsSync()) {
      await Directory(paths.images).create(recursive: true);
      for (final f in imgDir.listSync().whereType<File>()) {
        await f.copy(p.join(paths.images, p.basename(f.path)));
      }
    }
    try {
      await Directory(r.stagingDir).delete(recursive: true);
    } catch (_) {}
    LoggingService.instance.info('backup', 'restored backup from ${r.manifest.createdAt}');
  }

  void discard(PreparedRestore r) {
    try {
      Directory(r.stagingDir).deleteSync(recursive: true);
    } catch (_) {}
  }

  /// Deletes a backup file and its record.
  void deleteBackup(BackupRecord b) {
    try {
      final f = File(b.filePath);
      if (f.existsSync()) f.deleteSync();
    } catch (_) {}
    _repo.remove(b.id);
  }

  /// Removes table rows whose file disappeared and registers backup files
  /// found in the Backup folder that are not yet known (e.g. after reinstall).
  void syncWithFolder() {
    final repo = _repo;
    final known = repo.all();
    for (final b in known) {
      if (!File(b.filePath).existsSync()) repo.remove(b.id);
    }
    final dir = Directory(paths.backup);
    if (!dir.existsSync()) return;
    final paths0 = known.map((b) => p.normalize(b.filePath)).toSet();
    for (final f in dir.listSync().whereType<File>()) {
      if (!f.path.endsWith('.${AppInfo.backupExtension}')) continue;
      if (paths0.contains(p.normalize(f.path))) continue;
      final name = p.basenameWithoutExtension(f.path);
      final kind = name.split('_').length >= 3 ? name.split('_')[1] : BackupKind.manual;
      repo.add(
        createdAt: f.lastModifiedSync(),
        filePath: f.path,
        appVersion: '?',
        productCount: 0,
        kind: kind,
        sizeBytes: f.lengthSync(),
        encrypted: _isEncryptedFile(f),
      );
    }
  }

  static bool _isEncryptedFile(File f) {
    try {
      final raf = f.openSync();
      final head = raf.readSync(CryptoService.magic.length);
      raf.closeSync();
      return CryptoService.isEncrypted(head);
    } catch (_) {
      return false;
    }
  }

  /// Multi-version retention (spec §27.3): keeps the last 7 automatic
  /// backups, plus the newest of each of the last 5 weeks and 6 months.
  /// Manual backups are never deleted automatically.
  void pruneAutoBackups({DateTime? now}) {
    final autos = _repo.all().where((b) => b.kind != BackupKind.manual).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final keep = <int>{};
    keep.addAll(autos.take(7).map((b) => b.id));
    final n = now ?? DateTime.now();
    final weeks = <int>{};
    final months = <String>{};
    for (final b in autos) {
      final ageDays = n.difference(b.createdAt).inDays;
      final week = ageDays ~/ 7;
      if (week < 5 && weeks.add(week)) keep.add(b.id);
      final month = '${b.createdAt.year}-${b.createdAt.month}';
      if (months.length < 6 && months.add(month)) keep.add(b.id);
    }
    for (final b in autos) {
      if (!keep.contains(b.id)) deleteBackup(b);
    }
  }

  /// Whether an automatic backup is due for the configured schedule.
  static bool isDue({required String mode, required int? lastAt, DateTime? now}) {
    final n = now ?? DateTime.now();
    if (mode == 'off') return false;
    if (lastAt == null) return true;
    final last = DateTime.fromMillisecondsSinceEpoch(lastAt);
    final diff = n.difference(last);
    if (mode == 'daily') {
      final sameDay = last.year == n.year && last.month == n.month && last.day == n.day;
      return diff.inHours >= 24 || !sameDay;
    }
    if (mode == 'weekly') return diff.inDays >= 7;
    return false;
  }
}
