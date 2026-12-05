import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../config/app_paths.dart';
import '../models/product.dart';
import '../repositories/category_repository.dart';
import '../repositories/product_repository.dart';
import '../utils/text_normalizer.dart';
import 'logging_service.dart';

/// Result of merging products received from the other device.
class SyncResult {
  final int added;
  final int updated;
  final int unchanged;
  final int skipped;

  /// Image file names the other device has and this device still needs.
  final List<String> neededImages;
  const SyncResult({
    this.added = 0,
    this.updated = 0,
    this.unchanged = 0,
    this.skipped = 0,
    this.neededImages = const [],
  });

  int get changed => added + updated;

  Map<String, Object?> toJson() =>
      {'added': added, 'updated': updated, 'unchanged': unchanged, 'skipped': skipped, 'need': neededImages};

  factory SyncResult.fromJson(Map<String, Object?> j) => SyncResult(
        added: (j['added'] as num?)?.toInt() ?? 0,
        updated: (j['updated'] as num?)?.toInt() ?? 0,
        unchanged: (j['unchanged'] as num?)?.toInt() ?? 0,
        skipped: (j['skipped'] as num?)?.toInt() ?? 0,
        neededImages: ((j['need'] as List?) ?? const []).whereType<String>().toList(),
      );
}

/// Summary of a complete phone ↔ PC synchronisation (both directions).
class SyncSummary {
  /// What the computer received from the phone.
  final SyncResult toComputer;

  /// What the phone received from the computer.
  final SyncResult toPhone;
  const SyncSummary(this.toComputer, this.toPhone);
}

/// Phone ↔ PC product synchronisation (two-way merge).
///
/// * Products are matched by barcode, then product code, then normalised name.
/// * When both devices have the product, the most recently edited copy wins.
/// * Categories are matched by name and created when missing.
/// * Images travel as files; only images the other side lacks are sent.
/// * Nothing is ever deleted by a sync.
class SyncService {
  SyncService({required this.products, required this.categories, required this.paths});

  /// Getters so a database re-open (restore) is always picked up.
  final ProductRepository Function() products;
  final CategoryRepository Function() categories;
  final AppPaths paths;

  static const int formatVersion = 1;
  static final RegExp _safeName = RegExp(r'^[A-Za-z0-9_\-]+\.(jpg|jpeg|png|webp)$');

  static bool isSafeImageName(String name) => _safeName.hasMatch(name) && !name.contains('..');

  // ------------------------------------------------------------- export --
  /// Live products of this device (without image bytes).
  Map<String, Object?> exportBundle() {
    final cats = {for (final c in categories().all()) c.id: c};
    return {
      'v': formatVersion,
      'products': [
        for (final pr in products().allLive())
          {
            ...pr.toJson(),
            'category_name': cats[pr.categoryId]?.name,
            'category_icon': cats[pr.categoryId]?.icon,
            'category_color': cats[pr.categoryId]?.color,
            'image_name': pr.hasImage ? p.basename(pr.imagePath!) : null,
          }
      ],
    };
  }

  // -------------------------------------------------------------- merge --
  /// Merges products received from the other device into this database.
  SyncResult merge(Map<String, Object?> bundle) {
    final repo = products();
    final catRepo = categories();
    final list = ((bundle['products'] as List?) ?? const []).whereType<Map>().map((m) => m.cast<String, Object?>());

    // Index the local products once.
    final local = repo.allLive();
    final byBarcode = <String, Product>{};
    final byCode = <String, Product>{};
    final byName = <String, Product>{};
    void index(Product x) {
      final bc = ProductRepository.cleanCode(x.barcode);
      final pc = ProductRepository.cleanCode(x.productCode);
      if (bc != null) byBarcode[bc] = x;
      if (pc != null) byCode[pc] = x;
      byName.putIfAbsent(TextNormalizer.compact(x.name), () => x);
    }

    local.forEach(index);

    final catIds = <String, int?>{};
    int? categoryFor(Map<String, Object?> m) {
      final name = (m['category_name'] as String?)?.trim();
      if (name == null || name.isEmpty) return catRepo.otherId();
      return catIds.putIfAbsent(name, () {
        final existing = catRepo.byName(name);
        if (existing != null) return existing.id;
        try {
          return catRepo
              .create(name,
                  icon: (m['category_icon'] as num?)?.toInt() ?? 0,
                  color: (m['category_color'] as num?)?.toInt() ?? 0xFF00E5FF)
              .id;
        } catch (_) {
          return catRepo.otherId();
        }
      });
    }

    var added = 0, updated = 0, unchanged = 0, skipped = 0;
    final need = <String>{};

    for (final m in list) {
      try {
        final name = (m['name'] as String?)?.trim() ?? '';
        if (name.isEmpty) {
          skipped++;
          continue;
        }
        final bc = ProductRepository.cleanCode(m['barcode'] as String?);
        final pc = ProductRepository.cleanCode(m['product_code'] as String?);
        final remoteUpdated = (m['updated_at'] as num?)?.toInt() ?? 0;
        final remoteCreated = (m['created_at'] as num?)?.toInt() ?? remoteUpdated;

        Product? match;
        if (bc != null) match = byBarcode[bc];
        if (match == null && pc != null) match = byCode[pc];
        if (match == null && bc == null && pc == null) {
          final candidate = byName[TextNormalizer.compact(name)];
          // A name-only match must not swallow a product that has its own barcode.
          if (candidate != null && ProductRepository.cleanCode(candidate.barcode) == null) match = candidate;
        }

        // Image: keep the file name so both devices refer to the same file.
        String? imagePath;
        final imgName = m['image_name'] as String?;
        if (imgName != null && isSafeImageName(imgName)) {
          imagePath = paths.relativeImage(imgName);
          if (!File(p.join(paths.images, imgName)).existsSync()) need.add(imgName);
        }

        Product fromRemote({int? id, String? keepImage}) => Product(
              id: id,
              name: name,
              price: (m['price'] as num?)?.toInt() ?? 0,
              purchasePrice: (m['purchase_price'] as num?)?.toInt() ?? 0,
              barcode: bc,
              productCode: pc,
              categoryId: categoryFor(m),
              description: (m['description'] as String?) ?? '',
              imagePath: imagePath ?? keepImage,
              unit: (m['unit'] as String?) ?? 'piece',
              stock: (m['stock'] as num?)?.toDouble() ?? 0,
              minStock: (m['min_stock'] as num?)?.toDouble() ?? 0,
              supplier: (m['supplier'] as String?) ?? '',
              createdAt: DateTime.fromMillisecondsSinceEpoch(remoteCreated),
              updatedAt: DateTime.fromMillisecondsSinceEpoch(remoteUpdated),
            );

        if (match == null) {
          final saved = repo.insert(fromRemote());
          repo.setTimestamps(saved.id!, createdAt: remoteCreated, updatedAt: remoteUpdated);
          index(saved);
          added++;
        } else if (remoteUpdated > match.updatedAt.millisecondsSinceEpoch) {
          final next = fromRemote(id: match.id, keepImage: match.imagePath);
          if (_same(match, next)) {
            repo.setTimestamps(match.id!, createdAt: remoteCreated, updatedAt: remoteUpdated);
            unchanged++;
          } else {
            final saved = repo.update(next);
            repo.setTimestamps(saved.id!, createdAt: remoteCreated, updatedAt: remoteUpdated);
            index(saved);
            updated++;
          }
        } else {
          // Ours is newer or equal – keep it (the other side receives ours).
          need.remove(imgName);
          unchanged++;
        }
      } catch (e) {
        skipped++;
        LoggingService.instance.warn('sync', 'item skipped: $e');
      }
    }
    repo.invalidateCaches();
    LoggingService.instance.info('sync', 'merge: +$added ~$updated =$unchanged !$skipped, images needed ${need.length}');
    return SyncResult(added: added, updated: updated, unchanged: unchanged, skipped: skipped, neededImages: need.toList());
  }

  static bool _same(Product a, Product b) =>
      a.name.trim() == b.name.trim() &&
      a.price == b.price &&
      a.purchasePrice == b.purchasePrice &&
      ProductRepository.cleanCode(a.barcode) == ProductRepository.cleanCode(b.barcode) &&
      ProductRepository.cleanCode(a.productCode) == ProductRepository.cleanCode(b.productCode) &&
      a.categoryId == b.categoryId &&
      a.description.trim() == b.description.trim() &&
      (a.imagePath ?? '') == (b.imagePath ?? '') &&
      a.unit == b.unit &&
      a.stock == b.stock &&
      a.minStock == b.minStock &&
      a.supplier.trim() == b.supplier.trim();

  // ------------------------------------------------------------- images --
  Uint8List? readImage(String name) {
    if (!isSafeImageName(name)) return null;
    final f = File(p.join(paths.images, name));
    return f.existsSync() ? f.readAsBytesSync() : null;
  }

  Future<void> writeImage(String name, List<int> bytes) async {
    if (!isSafeImageName(name) || bytes.isEmpty) return;
    await Directory(paths.images).create(recursive: true);
    final tmp = File(p.join(paths.images, '$name.part'));
    await tmp.writeAsBytes(bytes, flush: true);
    await tmp.rename(p.join(paths.images, name));
  }
}
