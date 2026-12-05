/// Product entity (spec §3.2, §18.2, Pro §2 quick product registration).
class Product {
  final int? id;
  final String name;

  /// Sale price (the "price" of the basic spec), stored as an integer amount.
  final int price;
  final int purchasePrice;
  final String? barcode;

  /// Product code / SKU (optional, unique when set).
  final String? productCode;
  final int? categoryId;
  final String description;

  /// Relative path inside the app Images folder, e.g. `images/p_123.jpg`.
  /// The image itself is never stored inside the database (spec §3.2 note).
  final String? imagePath;
  final String unit;
  final double stock;
  final double minStock;
  final String supplier;
  final int viewCount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  // Joined, read-only helper values.
  final String? categoryName;
  final int? categoryColor;
  final int? categoryIcon;

  const Product({
    this.id,
    required this.name,
    required this.price,
    this.purchasePrice = 0,
    this.barcode,
    this.productCode,
    this.categoryId,
    this.description = '',
    this.imagePath,
    this.unit = 'piece',
    this.stock = 0,
    this.minStock = 0,
    this.supplier = '',
    this.viewCount = 0,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.categoryName,
    this.categoryColor,
    this.categoryIcon,
  });

  bool get isLowStock => minStock > 0 && stock <= minStock;
  bool get hasImage => imagePath != null && imagePath!.isNotEmpty;
  bool get isDeleted => deletedAt != null;

  static const Object _keep = Object();

  Product copyWith({
    int? id,
    String? name,
    int? price,
    int? purchasePrice,
    Object? barcode = _keep,
    Object? productCode = _keep,
    Object? categoryId = _keep,
    String? description,
    Object? imagePath = _keep,
    String? unit,
    double? stock,
    double? minStock,
    String? supplier,
    int? viewCount,
    DateTime? createdAt,
    DateTime? updatedAt,
    Object? deletedAt = _keep,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      purchasePrice: purchasePrice ?? this.purchasePrice,
      barcode: identical(barcode, _keep) ? this.barcode : barcode as String?,
      productCode: identical(productCode, _keep) ? this.productCode : productCode as String?,
      categoryId: identical(categoryId, _keep) ? this.categoryId : categoryId as int?,
      description: description ?? this.description,
      imagePath: identical(imagePath, _keep) ? this.imagePath : imagePath as String?,
      unit: unit ?? this.unit,
      stock: stock ?? this.stock,
      minStock: minStock ?? this.minStock,
      supplier: supplier ?? this.supplier,
      viewCount: viewCount ?? this.viewCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: identical(deletedAt, _keep) ? this.deletedAt : deletedAt as DateTime?,
      categoryName: categoryName,
      categoryColor: categoryColor,
      categoryIcon: categoryIcon,
    );
  }

  factory Product.fromRow(Map<String, Object?> r) {
    DateTime? ts(Object? v) => v == null ? null : DateTime.fromMillisecondsSinceEpoch(v as int);
    return Product(
      id: r['id'] as int?,
      name: r['name'] as String,
      price: (r['price'] as num).toInt(),
      purchasePrice: ((r['purchase_price'] as num?) ?? 0).toInt(),
      barcode: r['barcode'] as String?,
      productCode: r['product_code'] as String?,
      categoryId: r['category_id'] as int?,
      description: (r['description'] as String?) ?? '',
      imagePath: r['image_path'] as String?,
      unit: (r['unit'] as String?) ?? 'piece',
      stock: ((r['stock'] as num?) ?? 0).toDouble(),
      minStock: ((r['min_stock'] as num?) ?? 0).toDouble(),
      supplier: (r['supplier'] as String?) ?? '',
      viewCount: ((r['view_count'] as num?) ?? 0).toInt(),
      createdAt: ts(r['created_at'])!,
      updatedAt: ts(r['updated_at'])!,
      deletedAt: ts(r['deleted_at']),
      categoryName: r['category_name'] as String?,
      categoryColor: r['category_color'] as int?,
      categoryIcon: r['category_icon'] as int?,
    );
  }

  /// Serialisation used by backups and the phone link.
  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'price': price,
        'purchase_price': purchasePrice,
        'barcode': barcode,
        'product_code': productCode,
        'category_id': categoryId,
        'description': description,
        'image_path': imagePath,
        'unit': unit,
        'stock': stock,
        'min_stock': minStock,
        'supplier': supplier,
        'view_count': viewCount,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
        'deleted_at': deletedAt?.millisecondsSinceEpoch,
      };

  factory Product.fromJson(Map<String, Object?> j) => Product.fromRow(j);
}

/// Units offered in the product form (Pro spec: piece, kilogram, liter, pack, carton, …).
class ProductUnits {
  ProductUnits._();
  static const List<String> all = ['piece', 'kg', 'gram', 'liter', 'pack', 'carton', 'box', 'meter'];

  static String label(String unit, bool fa) {
    const faMap = {
      'piece': 'عدد',
      'kg': 'کیلوگرم',
      'gram': 'گرم',
      'liter': 'لیتر',
      'pack': 'بسته',
      'carton': 'کارتن',
      'box': 'جعبه',
      'meter': 'متر',
    };
    const enMap = {
      'piece': 'Piece',
      'kg': 'Kilogram',
      'gram': 'Gram',
      'liter': 'Liter',
      'pack': 'Pack',
      'carton': 'Carton',
      'box': 'Box',
      'meter': 'Meter',
    };
    return (fa ? faMap[unit] : enMap[unit]) ?? unit;
  }
}
