import 'dart:io';

import 'package:path/path.dart' as p;

/// Folder structure (spec §3.6):
/// /MirzaShop
///   /Database  /Images  /Backup  /Cache  /Logs
class AppPaths {
  final String root;
  AppPaths(this.root);

  String get database => p.join(root, 'Database');
  String get images => p.join(root, 'Images');
  String get backup => p.join(root, 'Backup');
  String get cache => p.join(root, 'Cache');
  String get logs => p.join(root, 'Logs');

  String get databaseFile => p.join(database, 'mirza_shop.db');

  /// Creates every folder if missing.
  Future<void> ensure() async {
    for (final d in [root, database, images, backup, cache, logs]) {
      await Directory(d).create(recursive: true);
    }
  }

  void ensureSync() {
    for (final d in [root, database, images, backup, cache, logs]) {
      Directory(d).createSync(recursive: true);
    }
  }

  /// Resolves a stored relative image path (`images/x.jpg`) to an absolute path.
  String? resolveImage(String? relative) {
    if (relative == null || relative.isEmpty) return null;
    if (p.isAbsolute(relative)) return relative;
    final name = p.basename(relative);
    return p.join(images, name);
  }

  String relativeImage(String fileName) => 'images/${p.basename(fileName)}';
}
