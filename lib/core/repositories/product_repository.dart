import '../database/app_database.dart';
import '../models/product.dart';
import '../models/records.dart';
import '../utils/fuzzy.dart';
import '../utils/text_normalizer.dart';

/// Validation failure codes (spec §3.8 data entry rules).
enum ProductError { emptyName, invalidPrice, duplicateBarcode, duplicateCode, notFound }

class ProductValidationException implements Exception {
  final ProductError error;
  final Product? existing;
  ProductValidationException(this.error, [this.existing]);
  @override
  String toString() => 'ProductValidationException($error)';
}

/// Sorting options (spec §10.6).
enum ProductSort { relevance, nameAsc, nameDesc, priceAsc, priceDesc, newest }

/// Search & filter description (spec §6.5, §10.2, §10.5).
class ProductQuery {
  final String text;
  final int? categoryId;
  final int? minPrice;
  final int? maxPrice;
  final bool onlyWithImage;
  final bool onlyNewest;
  final bool onlyLowStock;
  final ProductSort sort;

  const ProductQuery({
    this.text = '',
    this.categoryId,
    this.minPrice,
    this.maxPrice,
    this.onlyWithImage = false,
    this.onlyNewest = false,
    this.onlyLowStock = false,
    this.sort = ProductSort.relevance,
  });

  bool get hasFilters =>
      categoryId != null || minPrice != null || maxPrice != null || onlyWithImage || onlyNewest || onlyLowStock;

  static const Object _keep = Object();

  ProductQuery copyWith({
    String? text,
    Object? categoryId = _keep,
    Object? minPrice = _keep,
    Object? maxPrice = _keep,
    bool? onlyWithImage,
    bool? onlyNewest,
    bool? onlyLowStock,
    ProductSort? sort,
  }) =>
      ProductQuery(
        text: text ?? this.text,
        categoryId: identical(categoryId, _keep) ? this.categoryId : categoryId as int?,
        minPrice: identical(minPrice, _keep) ? this.minPrice : minPrice as int?,
        maxPrice: identical(maxPrice, _keep) ? this.maxPrice : maxPrice as int?,
        onlyWithImage: onlyWithImage ?? this.onlyWithImage,
        onlyNewest: onlyNewest ?? this.onlyNewest,
        onlyLowStock: onlyLowStock ?? this.onlyLowStock,
        sort: sort ?? this.sort,
      );

  ProductQuery clearFilters() => ProductQuery(text: text, sort: sort);
}

class SearchPage {
  final List<Product> items;

  /// True when the results come from the typo-tolerant fallback.
  final bool fuzzy;
  const SearchPage(this.items, {this.fuzzy = false});
}

/// Data layer for products (spec §5.2 data layer, §23.4).
class ProductRepository {
  final AppDatabase db;
  ProductRepository(this.db);

  static const String _select = '''
    SELECT p.*, c.name AS category_name, c.color AS category_color, c.icon AS category_icon
    FROM products p LEFT JOIN categories c ON c.id = p.category_id
  ''';

  // In-memory index for the typo-tolerant fallback (built lazily).
  List<(int, String)>? _fuzzyIndex;
  void invalidateCaches() => _fuzzyIndex = null;

  static String? cleanCode(String? v) {
    if (v == null) return null;
    final s = TextNormalizer.latinDigits(v).trim();
    return s.isEmpty ? null : s;
  }

  // ---------------------------------------------------------------------------
  // Reading
  // ---------------------------------------------------------------------------

  Product? getById(int id, {bool includeDeleted = false}) {
    final rows = db.select('$_select WHERE p.id = ? ${includeDeleted ? '' : 'AND p.deleted_at IS NULL'}', [id]);
    return rows.isEmpty ? null : Product.fromRow(rows.first);
  }

  /// Barcode lookup (spec §3.10, §6.4) – uses the barcode index; falls back to
  /// product code so SKU labels can also be scanned.
  Product? findByBarcode(String code) {
    final c = cleanCode(code);
    if (c == null) return null;
    var rows = db.select('$_select WHERE p.barcode = ? AND p.deleted_at IS NULL LIMIT 1', [c]);
    if (rows.isEmpty) {
      rows = db.select('$_select WHERE p.product_code = ? AND p.deleted_at IS NULL LIMIT 1', [c]);
    }
    return rows.isEmpty ? null : Product.fromRow(rows.first);
  }

  int count({bool deleted = false}) =>
      (db.scalar('SELECT COUNT(*) FROM products WHERE deleted_at IS ${deleted ? 'NOT ' : ''}NULL') as int?) ?? 0;

  int countWithImages() =>
      (db.scalar("SELECT COUNT(*) FROM products WHERE deleted_at IS NULL AND image_path IS NOT NULL AND image_path <> ''")
              as int?) ??
          0;

  List<Product> recent({int limit = 10}) => db
      .select('$_select WHERE p.deleted_at IS NULL ORDER BY p.created_at DESC LIMIT ?', [limit])
      .map(Product.fromRow)
      .toList();

  /// "Frequently used products" (spec §10.7, §19.2).
  List<Product> frequent({int limit = 10}) => db
      .select('$_select WHERE p.deleted_at IS NULL AND p.view_count > 0 ORDER BY p.view_count DESC, p.updated_at DESC LIMIT ?',
          [limit])
      .map(Product.fromRow)
      .toList();

  List<Product> lowStock({int limit = 100}) => db
      .select('$_select WHERE p.deleted_at IS NULL AND p.min_stock > 0 AND p.stock <= p.min_stock ORDER BY p.stock ASC LIMIT ?',
          [limit])
      .map(Product.fromRow)
      .toList();

  int lowStockCount() =>
      (db.scalar('SELECT COUNT(*) FROM products WHERE deleted_at IS NULL AND min_stock > 0 AND stock <= min_stock') as int?) ??
      0;

  List<Product> deleted() => db
      .select('$_select WHERE p.deleted_at IS NOT NULL ORDER BY p.deleted_at DESC')
      .map(Product.fromRow)
      .toList();

  List<PriceHistoryEntry> priceHistory(int productId) => db
      .select('SELECT * FROM price_history WHERE product_id = ? ORDER BY changed_at DESC, id DESC', [productId])
      .map(PriceHistoryEntry.fromRow)
      .toList();

  /// Suggestions while typing (spec §10.4): product names that start with, or
  /// contain a word starting with, the typed text.
  List<String> suggestions(String input, {int limit = 8}) {
    final q = TextNormalizer.normalize(input);
    if (q.isEmpty) return const [];
    final rows = db.select('''
      SELECT name FROM products
      WHERE deleted_at IS NULL AND (search_text LIKE ? ESCAPE '\\' OR search_text LIKE ? ESCAPE '\\')
      ORDER BY CASE WHEN search_text LIKE ? ESCAPE '\\' THEN 0 ELSE 1 END, view_count DESC, name
      LIMIT ?
    ''', ['${_esc(q)}%', '% ${_esc(q)}%', '${_esc(q)}%', limit]);
    final seen = <String>{};
    return [
      for (final r in rows)
        if (seen.add(r['name'] as String)) r['name'] as String
    ];
  }

  static String _esc(String s) => s.replaceAll('\\', '\\\\').replaceAll('%', '\\%').replaceAll('_', '\\_');

  /// Real-time search with filters, sorting and paging (spec §2.6, §10).
  SearchPage search(ProductQuery query, {int limit = 50, int offset = 0}) {
    final where = <String>['p.deleted_at IS NULL'];
    final params = <Object?>[];
    final text = TextNormalizer.normalize(query.text);
    final tokens = text.isEmpty ? const <String>[] : text.split(' ');

    if (query.categoryId != null) {
      where.add('p.category_id = ?');
      params.add(query.categoryId);
    }
    if (query.minPrice != null) {
      where.add('p.price >= ?');
      params.add(query.minPrice);
    }
    if (query.maxPrice != null) {
      where.add('p.price <= ?');
      params.add(query.maxPrice);
    }
    if (query.onlyWithImage) where.add("p.image_path IS NOT NULL AND p.image_path <> ''");
    if (query.onlyNewest) {
      where.add('p.created_at >= ?');
      params.add(DateTime.now().subtract(const Duration(days: 7)).millisecondsSinceEpoch);
    }
    if (query.onlyLowStock) where.add('p.min_stock > 0 AND p.stock <= p.min_stock');

    final textWhere = <String>[];
    final textParams = <Object?>[];
    if (tokens.isNotEmpty) {
      final ftsTokens = tokens.where((t) => t.runes.length >= 3).toList();
      final likeTokens = tokens.where((t) => t.runes.length < 3).toList();
      if (db.hasFts && ftsTokens.isNotEmpty) {
        final match = ftsTokens.map((t) => '"${t.replaceAll('"', '""')}"').join(' ');
        textWhere.add('p.id IN (SELECT rowid FROM products_fts WHERE products_fts MATCH ?)');
        textParams.add(match);
      } else {
        likeTokens.insertAll(0, ftsTokens);
      }
      for (final t in likeTokens) {
        textWhere.add("p.search_text LIKE ? ESCAPE '\\'");
        textParams.add('%${_esc(t)}%');
      }
      // Category name match (spec §10.2 search by category).
      final catLike = '%${_esc(text)}%';
      where.add(
          "((${textWhere.join(' AND ')}) OR p.category_id IN (SELECT id FROM categories WHERE name LIKE ? ESCAPE '\\'))");
      params.addAll(textParams);
      params.add(catLike);
    }

    String order;
    final orderParams = <Object?>[];
    switch (query.sort) {
      case ProductSort.nameAsc:
        order = 'p.name COLLATE NOCASE ASC';
      case ProductSort.nameDesc:
        order = 'p.name COLLATE NOCASE DESC';
      case ProductSort.priceAsc:
        order = 'p.price ASC, p.name';
      case ProductSort.priceDesc:
        order = 'p.price DESC, p.name';
      case ProductSort.newest:
        order = 'p.created_at DESC';
      case ProductSort.relevance:
        if (text.isEmpty) {
          order = 'p.updated_at DESC';
        } else {
          order = '''CASE
              WHEN p.barcode = ? OR p.product_code = ? THEN 0
              WHEN p.search_text LIKE ? ESCAPE '\\' THEN 1
              ELSE 2 END, p.view_count DESC, length(p.name), p.name''';
          final raw = cleanCode(query.text) ?? '';
          orderParams.addAll([raw, raw, '${_esc(text)}%']);
        }
    }

    final sql = '$_select WHERE ${where.join(' AND ')} ORDER BY $order LIMIT ? OFFSET ?';
    final rows = db.select(sql, [...params, ...orderParams, limit, offset]);
    var items = rows.map(Product.fromRow).toList();

    // Exact barcode typed but stored differently? Try direct lookup.
    if (items.isEmpty && offset == 0 && tokens.isNotEmpty) {
      final byCode = findByBarcode(query.text);
      if (byCode != null) return SearchPage([byCode]);

      // Space-insensitive retry ("کوکا کولا" vs "کوکاکولا").
      if (tokens.length > 1) {
        final compact = TextNormalizer.compact(query.text);
        final retry = db.select(
          "$_select WHERE p.deleted_at IS NULL AND p.search_text LIKE ? ESCAPE '\\' ORDER BY p.view_count DESC LIMIT ?",
          ['%${_esc(compact)}%', limit],
        );
        if (retry.isNotEmpty) return SearchPage(retry.map(Product.fromRow).toList());
      }

      // Typo tolerant fallback (spec §10.3).
      if (text.runes.length >= 3) {
        final fuzzy = fuzzySearch(text, limit: 20, query: query);
        if (fuzzy.isNotEmpty) return SearchPage(fuzzy, fuzzy: true);
      }
    }
    return SearchPage(items);
  }

  /// Ranks all product names by typo tolerant similarity.
  List<Product> fuzzySearch(String normalizedText, {int limit = 20, ProductQuery? query}) {
    _fuzzyIndex ??= db
        .select('SELECT id, name FROM products WHERE deleted_at IS NULL')
        .map((r) => (r['id'] as int, TextNormalizer.normalize(r['name'] as String)))
        .toList();
    final scored = <(int, double)>[];
    for (final (id, name) in _fuzzyIndex!) {
      final s = Fuzzy.scoreNormalized(normalizedText, name);
      if (s >= Fuzzy.threshold) scored.add((id, s));
    }
    scored.sort((a, b) => b.$2.compareTo(a.$2));
    final ids = scored.take(limit).map((e) => e.$1).toList();
    if (ids.isEmpty) return const [];
    final rows = db.select('$_select WHERE p.id IN (${List.filled(ids.length, '?').join(',')})', ids);
    final byId = {for (final r in rows) r['id'] as int: Product.fromRow(r)};
    final out = <Product>[];
    for (final id in ids) {
      final p = byId[id];
      if (p == null) continue;
      if (query != null) {
        if (query.categoryId != null && p.categoryId != query.categoryId) continue;
        if (query.minPrice != null && p.price < query.minPrice!) continue;
        if (query.maxPrice != null && p.price > query.maxPrice!) continue;
        if (query.onlyWithImage && !p.hasImage) continue;
      }
      out.add(p);
    }
    return out;
  }

  // ---------------------------------------------------------------------------
  // Writing
  // ---------------------------------------------------------------------------

  void _validate(Product p, {int? excludeId}) {
    if (p.name.trim().isEmpty) throw ProductValidationException(ProductError.emptyName);
    if (p.price < 0 || p.purchasePrice < 0) throw ProductValidationException(ProductError.invalidPrice);
    final bc = cleanCode(p.barcode);
    if (bc != null) {
      final rows = db.select(
          '$_select WHERE p.barcode = ? AND p.deleted_at IS NULL ${excludeId != null ? 'AND p.id <> ?' : ''} LIMIT 1',
          [bc, if (excludeId != null) excludeId]);
      if (rows.isNotEmpty) throw ProductValidationException(ProductError.duplicateBarcode, Product.fromRow(rows.first));
    }
    final code = cleanCode(p.productCode);
    if (code != null) {
      final rows = db.select(
          '$_select WHERE p.product_code = ? AND p.deleted_at IS NULL ${excludeId != null ? 'AND p.id <> ?' : ''} LIMIT 1',
          [code, if (excludeId != null) excludeId]);
      if (rows.isNotEmpty) throw ProductValidationException(ProductError.duplicateCode, Product.fromRow(rows.first));
    }
  }

  /// Items in the Recycle Bin release their barcode / code when a live
  /// product re-uses it (unique indexes).
  void _releaseCodesFromBin(Product p, {int? excludeId}) {
    final bc = cleanCode(p.barcode);
    if (bc != null) {
      db.execute('UPDATE products SET barcode = NULL WHERE barcode = ? AND deleted_at IS NOT NULL AND id <> ?',
          [bc, excludeId ?? -1]);
    }
    final code = cleanCode(p.productCode);
    if (code != null) {
      db.execute('UPDATE products SET product_code = NULL WHERE product_code = ? AND deleted_at IS NOT NULL AND id <> ?',
          [code, excludeId ?? -1]);
    }
  }

  /// Returns the duplicate product for a barcode (used for live form hints).
  Product? duplicateBarcode(String? barcode, {int? excludeId}) {
    final bc = cleanCode(barcode);
    if (bc == null) return null;
    final rows = db.select(
        '$_select WHERE p.barcode = ? AND p.deleted_at IS NULL ${excludeId != null ? 'AND p.id <> ?' : ''} LIMIT 1',
        [bc, if (excludeId != null) excludeId]);
    return rows.isEmpty ? null : Product.fromRow(rows.first);
  }

  Product? duplicateCode(String? code, {int? excludeId}) {
    final c = cleanCode(code);
    if (c == null) return null;
    final rows = db.select(
        '$_select WHERE p.product_code = ? AND p.deleted_at IS NULL ${excludeId != null ? 'AND p.id <> ?' : ''} LIMIT 1',
        [c, if (excludeId != null) excludeId]);
    return rows.isEmpty ? null : Product.fromRow(rows.first);
  }

  String _searchText(Product p) => TextNormalizer.buildSearchText(
        name: p.name,
        barcode: cleanCode(p.barcode),
        productCode: cleanCode(p.productCode),
        supplier: p.supplier,
      );

  /// Inserts a product; returns it with its new id.
  Product insert(Product p) {
    _validate(p);
    final now = DateTime.now();
    final id = db.transaction(() {
      _releaseCodesFromBin(p);
      final id = db.insert('''
        INSERT INTO products(name, price, purchase_price, barcode, product_code, category_id, description,
          image_path, unit, stock, min_stock, supplier, search_text, view_count, created_at, updated_at)
        VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,0,?,?)
      ''', [
        p.name.trim(),
        p.price,
        p.purchasePrice,
        cleanCode(p.barcode),
        cleanCode(p.productCode),
        p.categoryId,
        p.description.trim(),
        p.imagePath,
        p.unit,
        p.stock,
        p.minStock,
        p.supplier.trim(),
        _searchText(p),
        now.millisecondsSinceEpoch,
        now.millisecondsSinceEpoch,
      ]);
      _log(id, p.name, 'create', '');
      return id;
    });
    invalidateCaches();
    return getById(id)!;
  }

  /// Updates a product. Records price history when enabled (§36 suggestion).
  Product update(Product p, {bool recordPriceHistory = true}) {
    final id = p.id;
    if (id == null) throw ProductValidationException(ProductError.notFound);
    final old = getById(id, includeDeleted: true);
    if (old == null) throw ProductValidationException(ProductError.notFound);
    _validate(p, excludeId: id);
    final now = DateTime.now().millisecondsSinceEpoch;
    db.transaction(() {
      _releaseCodesFromBin(p, excludeId: id);
      db.execute('''
        UPDATE products SET name=?, price=?, purchase_price=?, barcode=?, product_code=?, category_id=?,
          description=?, image_path=?, unit=?, stock=?, min_stock=?, supplier=?, search_text=?, updated_at=?
        WHERE id=?
      ''', [
        p.name.trim(),
        p.price,
        p.purchasePrice,
        cleanCode(p.barcode),
        cleanCode(p.productCode),
        p.categoryId,
        p.description.trim(),
        p.imagePath,
        p.unit,
        p.stock,
        p.minStock,
        p.supplier.trim(),
        _searchText(p),
        now,
        id,
      ]);
      if (recordPriceHistory && old.price != p.price) {
        db.execute('INSERT INTO price_history(product_id, old_price, new_price, kind, changed_at) VALUES (?,?,?,?,?)',
            [id, old.price, p.price, 'sale', now]);
      }
      if (recordPriceHistory && old.purchasePrice != p.purchasePrice) {
        db.execute('INSERT INTO price_history(product_id, old_price, new_price, kind, changed_at) VALUES (?,?,?,?,?)',
            [id, old.purchasePrice, p.purchasePrice, 'purchase', now]);
      }
      final details = <String>[];
      if (old.price != p.price) details.add('price ${old.price} -> ${p.price}');
      if (old.name != p.name) details.add('name');
      _log(id, p.name, 'edit', details.join(', '));
    });
    invalidateCaches();
    return getById(id, includeDeleted: true)!;
  }

  /// Keeps the original edit time of a product received from another device
  /// (phone ↔ PC sync) so the newest edit keeps winning on both sides.
  void setTimestamps(int id, {required int createdAt, required int updatedAt}) {
    db.execute('UPDATE products SET created_at = MIN(created_at, ?), updated_at = ? WHERE id = ?', [createdAt, updatedAt, id]);
  }

  /// Live products for phone ↔ PC sync.
  List<Product> allLive() => db.select('$_select WHERE p.deleted_at IS NULL ORDER BY p.id').map(Product.fromRow).toList();

  void incrementViews(int id) => db.execute('UPDATE products SET view_count = view_count + 1 WHERE id = ?', [id]);

  /// Moves a product into the Recycle Bin (spec §27.4).
  void softDelete(int id) {
    final p = getById(id);
    db.execute('UPDATE products SET deleted_at = ? WHERE id = ?', [DateTime.now().millisecondsSinceEpoch, id]);
    _log(id, p?.name ?? '', 'delete', 'recycle-bin');
    invalidateCaches();
  }

  void restore(int id) {
    final p = getById(id, includeDeleted: true);
    if (p == null) return;
    // Barcode may have been re-used meanwhile → keep data consistent.
    if (p.barcode != null && duplicateBarcode(p.barcode, excludeId: id) != null) {
      db.execute('UPDATE products SET barcode = NULL WHERE id = ?', [id]);
    }
    if (p.productCode != null && duplicateCode(p.productCode, excludeId: id) != null) {
      db.execute('UPDATE products SET product_code = NULL WHERE id = ?', [id]);
    }
    db.execute('UPDATE products SET deleted_at = NULL, updated_at = ? WHERE id = ?', [DateTime.now().millisecondsSinceEpoch, id]);
    _log(id, p.name, 'restore', '');
    invalidateCaches();
  }

  /// Permanently deletes a product; returns its image path so the caller can
  /// remove the file (spec §3.7).
  String? deletePermanently(int id) {
    final p = getById(id, includeDeleted: true);
    db.execute('DELETE FROM products WHERE id = ?', [id]);
    _log(id, p?.name ?? '', 'purge', '');
    invalidateCaches();
    return p?.imagePath;
  }

  /// Empties the Recycle Bin; returns image paths to delete.
  List<String> emptyRecycleBin() {
    final rows = db.select('SELECT image_path FROM products WHERE deleted_at IS NOT NULL');
    db.execute('DELETE FROM products WHERE deleted_at IS NOT NULL');
    _log(null, '', 'empty-recycle-bin', '${rows.length}');
    invalidateCaches();
    return [for (final r in rows) if (r['image_path'] != null) r['image_path'] as String];
  }

  void adjustStock(int id, double delta) {
    db.execute('UPDATE products SET stock = stock + ?, updated_at = ? WHERE id = ?',
        [delta, DateTime.now().millisecondsSinceEpoch, id]);
  }

  Set<String> allImagePaths() => {
        for (final r in db.select("SELECT image_path FROM products WHERE image_path IS NOT NULL AND image_path <> ''"))
          r['image_path'] as String
      };

  void _log(int? id, String name, String op, String details) {
    db.execute('INSERT INTO change_log(product_id, product_name, operation, details, changed_at) VALUES (?,?,?,?,?)',
        [id, name, op, details, DateTime.now().millisecondsSinceEpoch]);
  }

  List<ChangeLogEntry> changeLog({int limit = 200}) => db
      .select('SELECT * FROM change_log ORDER BY changed_at DESC, id DESC LIMIT ?', [limit])
      .map(ChangeLogEntry.fromRow)
      .toList();

  /// Bulk insert used by stress tests / future import (no per-row validation
  /// beyond the unique indexes).
  void bulkInsert(List<Product> items) {
    final now = DateTime.now().millisecondsSinceEpoch;
    db.transaction(() {
      final stmt = db.raw.prepare('''
        INSERT INTO products(name, price, purchase_price, barcode, product_code, category_id, description,
          image_path, unit, stock, min_stock, supplier, search_text, view_count, created_at, updated_at)
        VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,0,?,?)
      ''');
      for (final p in items) {
        stmt.execute([
          p.name,
          p.price,
          p.purchasePrice,
          cleanCode(p.barcode),
          cleanCode(p.productCode),
          p.categoryId,
          p.description,
          p.imagePath,
          p.unit,
          p.stock,
          p.minStock,
          p.supplier,
          _searchText(p),
          now,
          now,
        ]);
      }
      stmt.dispose();
    });
    invalidateCaches();
  }
}
