import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;

import '../config/app_paths.dart';
import 'logging_service.dart';

/// Product image handling (spec §3.7, §13.5 image optimisation):
/// images are compressed, stored in the app Images folder and only their
/// relative path is saved in the database.
class ImageService {
  final AppPaths paths;
  ImageService(this.paths);

  static const int maxSide = 1280;
  static const int quality = 82;

  bool get cameraSupported => Platform.isAndroid || Platform.isIOS;

  /// Picks an image from the camera (mobile) or gallery / file system.
  /// Returns the stored relative path (`images/p_xxx.jpg`) or null.
  Future<String?> pick({required bool camera}) async {
    try {
      Uint8List? bytes;
      if (camera && cameraSupported) {
        final x = await ImagePicker().pickImage(source: ImageSource.camera, maxWidth: 2000, maxHeight: 2000);
        if (x == null) return null;
        bytes = await x.readAsBytes();
      } else if (Platform.isAndroid || Platform.isIOS) {
        final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 2000, maxHeight: 2000);
        if (x == null) return null;
        bytes = await x.readAsBytes();
      } else {
        final r = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
        if (r == null || r.files.isEmpty) return null;
        final f = r.files.first;
        bytes = f.bytes ?? (f.path != null ? await File(f.path!).readAsBytes() : null);
      }
      if (bytes == null) return null;
      return await storeBytes(bytes);
    } catch (e, st) {
      LoggingService.instance.error('image', e, st);
      rethrow;
    }
  }

  /// Compresses and saves [bytes]; returns the relative path.
  Future<String> storeBytes(Uint8List bytes, {String prefix = 'p'}) async {
    final jpg = await compute(_compress, bytes);
    await Directory(paths.images).create(recursive: true);
    final name = '${prefix}_${DateTime.now().microsecondsSinceEpoch}.jpg';
    await File(p.join(paths.images, name)).writeAsBytes(jpg ?? bytes, flush: true);
    return paths.relativeImage(name);
  }

  static Uint8List? _compress(Uint8List input) {
    try {
      final decoded = img.decodeImage(input);
      if (decoded == null) return null;
      var im = img.bakeOrientation(decoded);
      if (im.width > maxSide || im.height > maxSide) {
        im = im.width >= im.height ? img.copyResize(im, width: maxSide) : img.copyResize(im, height: maxSide);
      }
      return Uint8List.fromList(img.encodeJpg(im, quality: quality));
    } catch (_) {
      return null;
    }
  }

  String? absolute(String? relative) => paths.resolveImage(relative);

  /// Deletes an image file that is no longer referenced (spec §3.7).
  Future<void> delete(String? relative) async {
    final abs = paths.resolveImage(relative);
    if (abs == null) return;
    try {
      final f = File(abs);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  /// Removes files in Images that no product references.
  Future<int> cleanOrphans(Set<String> referenced, {Set<String> keepAbsolute = const {}}) async {
    final dir = Directory(paths.images);
    if (!await dir.exists()) return 0;
    final names = referenced.map((r) => p.basename(r)).toSet();
    var removed = 0;
    await for (final e in dir.list()) {
      if (e is! File) continue;
      final n = p.basename(e.path);
      if (names.contains(n) || keepAbsolute.contains(e.path)) continue;
      // keep very recent files (e.g. a form that is still open)
      final age = DateTime.now().difference(await e.lastModified());
      if (age.inMinutes < 30) continue;
      try {
        await e.delete();
        removed++;
      } catch (_) {}
    }
    return removed;
  }

  /// Background image for the theme (spec §12.5) – stored like product images.
  Future<String?> pickBackground() async {
    try {
      Uint8List? bytes;
      if (Platform.isAndroid || Platform.isIOS) {
        final x = await ImagePicker().pickImage(source: ImageSource.gallery);
        if (x == null) return null;
        bytes = await x.readAsBytes();
      } else {
        final r = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
        if (r == null || r.files.isEmpty) return null;
        bytes = r.files.first.bytes ??
            (r.files.first.path != null ? await File(r.files.first.path!).readAsBytes() : null);
      }
      if (bytes == null) return null;
      return storeBytes(bytes, prefix: 'bg');
    } catch (e, st) {
      LoggingService.instance.error('image', e, st);
      return null;
    }
  }
}
