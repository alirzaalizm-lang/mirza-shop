/// Category entity (spec §3.3, §18.3): id, name, icon, colour.
class Category {
  final int? id;
  final String name;

  /// Index into [CategoryIcons.all].
  final int icon;

  /// ARGB colour value.
  final int color;
  final bool isDefault;
  final int sortOrder;
  final int productCount;

  const Category({
    this.id,
    required this.name,
    required this.icon,
    required this.color,
    this.isDefault = false,
    this.sortOrder = 0,
    this.productCount = 0,
  });

  Category copyWith({String? name, int? icon, int? color, int? sortOrder}) => Category(
        id: id,
        name: name ?? this.name,
        icon: icon ?? this.icon,
        color: color ?? this.color,
        isDefault: isDefault,
        sortOrder: sortOrder ?? this.sortOrder,
        productCount: productCount,
      );

  factory Category.fromRow(Map<String, Object?> r) => Category(
        id: r['id'] as int?,
        name: r['name'] as String,
        icon: (r['icon'] as int?) ?? 0,
        color: (r['color'] as int?) ?? 0xFF00E5FF,
        isDefault: ((r['is_default'] as int?) ?? 0) == 1,
        sortOrder: (r['sort_order'] as int?) ?? 0,
        productCount: (r['product_count'] as int?) ?? 0,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'icon': icon,
        'color': color,
        'is_default': isDefault ? 1 : 0,
        'sort_order': sortOrder,
      };
}

/// Default categories – union of every list in the specification
/// (§13, §2.10, chapter 15 prompt, §17.4). Names are stored in Persian;
/// [en] gives the English label shown when the UI language is English.
class DefaultCategories {
  DefaultCategories._();

  /// (fa, en, iconIndex, color)
  static const List<(String, String, int, int)> all = [
    ('خوراکی', 'Food', 0, 0xFFFF9100),
    ('نوشیدنی', 'Beverages', 1, 0xFF00B0FF),
    ('لبنیات', 'Dairy', 2, 0xFFE0F7FA),
    ('تنقلات', 'Snacks', 3, 0xFFFFD600),
    ('شکلات', 'Chocolates', 4, 0xFF8D6E63),
    ('بیسکویت', 'Biscuits', 5, 0xFFFFB74D),
    ('نوشابه', 'Soft drinks', 6, 0xFFFF1744),
    ('آبمیوه', 'Juice', 7, 0xFFFF6D00),
    ('لوازم تحریر', 'Stationery', 8, 0xFF2979FF),
    ('شوینده', 'Detergents', 9, 0xFF00E5FF),
    ('آرایشی', 'Cosmetics', 10, 0xFFF50057),
    ('بهداشتی', 'Hygiene', 11, 0xFF1DE9B6),
    ('برنج', 'Rice', 12, 0xFFF5F5DC),
    ('روغن', 'Oil', 13, 0xFFFFEA00),
    ('قند', 'Sugar cubes', 14, 0xFFECEFF1),
    ('شکر', 'Sugar', 15, 0xFFFAFAFA),
    ('ادویه', 'Spices', 16, 0xFFD84315),
    ('خشکبار', 'Dried fruits & nuts', 17, 0xFFA1887F),
    ('دخانیات', 'Tobacco', 18, 0xFF9E9E9E),
    ('کنسرو', 'Canned goods', 19, 0xFF78909C),
    ('آدامس', 'Chewing gum', 20, 0xFFFF80AB),
    ('چای', 'Tea', 21, 0xFF4E342E),
    ('قهوه', 'Coffee', 22, 0xFF6D4C41),
    ('ماکارونی', 'Pasta', 23, 0xFFFFCC80),
    ('سایر', 'Other', 24, 0xFFB0BEC5),
  ];

  static const String otherFa = 'سایر';

  static String displayName(String storedName, bool fa) {
    if (fa) return storedName;
    for (final c in all) {
      if (c.$1 == storedName) return c.$2;
    }
    return storedName;
  }
}
