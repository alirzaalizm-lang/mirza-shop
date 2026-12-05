import '../database/app_database.dart';
import '../models/category.dart';
import '../utils/text_normalizer.dart';

class CategoryException implements Exception {
  final String code; // 'empty' | 'duplicate' | 'protected'
  CategoryException(this.code);
  @override
  String toString() => 'CategoryException($code)';
}

/// Categories (spec §13, §17.4): list, create, rename, delete.
class CategoryRepository {
  final AppDatabase db;
  CategoryRepository(this.db);

  List<Category> all() => db
      .select('''
        SELECT c.*, (SELECT COUNT(*) FROM products p WHERE p.category_id = c.id AND p.deleted_at IS NULL) AS product_count
        FROM categories c ORDER BY c.sort_order, c.id
      ''')
      .map(Category.fromRow)
      .toList();

  Category? byId(int id) {
    final r = db.select('SELECT * FROM categories WHERE id = ?', [id]);
    return r.isEmpty ? null : Category.fromRow(r.first);
  }

  Category? byName(String name) {
    final r = db.select('SELECT * FROM categories WHERE name = ?', [name.trim()]);
    return r.isEmpty ? null : Category.fromRow(r.first);
  }

  int? otherId() => byName(DefaultCategories.otherFa)?.id;

  Category create(String name, {required int icon, required int color}) {
    final n = name.trim();
    if (n.isEmpty) throw CategoryException('empty');
    if (byName(n) != null) throw CategoryException('duplicate');
    final maxOrder = (db.scalar('SELECT COALESCE(MAX(sort_order), 0) FROM categories') as int?) ?? 0;
    final id = db.insert(
        'INSERT INTO categories(name, icon, color, is_default, sort_order, created_at) VALUES (?,?,?,0,?,?)',
        [n, icon, color, maxOrder + 1, DateTime.now().millisecondsSinceEpoch]);
    return byId(id)!;
  }

  Category update(Category c) {
    final n = c.name.trim();
    if (n.isEmpty) throw CategoryException('empty');
    final existing = byName(n);
    if (existing != null && existing.id != c.id) throw CategoryException('duplicate');
    db.execute('UPDATE categories SET name = ?, icon = ?, color = ? WHERE id = ?', [n, c.icon, c.color, c.id]);
    return byId(c.id!)!;
  }

  /// Deletes a category; its products move to "Other" (never deleted).
  void delete(int id) {
    final other = otherId();
    if (other == id) throw CategoryException('protected');
    db.transaction(() {
      db.execute('UPDATE products SET category_id = ? WHERE category_id = ?', [other, id]);
      db.execute('DELETE FROM categories WHERE id = ?', [id]);
    });
  }

  /// Automatic category detection from the product name (spec §19.3).
  /// e.g. «شیر کم‌چرب» → لبنیات.
  Category? suggestFor(String productName) {
    final n = TextNormalizer.normalize(productName);
    if (n.isEmpty) return null;
    for (final entry in _keywords.entries) {
      for (final k in entry.value) {
        if (n.contains(TextNormalizer.normalize(k))) {
          final c = byName(entry.key);
          if (c != null) return c;
        }
      }
    }
    return null;
  }

  static const Map<String, List<String>> _keywords = {
    'لبنیات': ['شیر', 'ماست', 'پنیر', 'دوغ', 'کره', 'خامه', 'کشک', 'milk', 'yogurt', 'cheese', 'butter', 'cream'],
    'نوشابه': ['نوشابه', 'کولا', 'پپسی', 'فانتا', 'اسپرایت', 'cola', 'pepsi', 'soda', 'sprite', 'fanta'],
    'آبمیوه': ['آبمیوه', 'آب میوه', 'آب پرتقال', 'آب سیب', 'juice'],
    'شکلات': ['شکلات', 'کاکائو', 'chocolate', 'cocoa'],
    'بیسکویت': ['بیسکویت', 'کیک', 'ویفر', 'کراکر', 'biscuit', 'cookie', 'wafer', 'cake'],
    'تنقلات': ['چیپس', 'پفک', 'تنقلات', 'chips', 'snack', 'popcorn', 'پاپ کورن'],
    'چای': ['چای', 'tea'],
    'قهوه': ['قهوه', 'نسکافه', 'coffee', 'nescafe', 'espresso'],
    'برنج': ['برنج', 'rice'],
    'روغن': ['روغن', 'oil'],
    'قند': ['قند'],
    'شکر': ['شکر', 'sugar'],
    'ادویه': ['ادویه', 'زردچوبه', 'فلفل', 'دارچین', 'زعفران', 'نمک', 'spice', 'pepper', 'salt', 'saffron'],
    'خشکبار': ['پسته', 'بادام', 'گردو', 'فندق', 'کشمش', 'خرما', 'تخمه', 'nuts', 'almond', 'pistachio', 'walnut'],
    'دخانیات': ['سیگار', 'تنباکو', 'cigarette', 'tobacco'],
    'کنسرو': ['کنسرو', 'تن ماهی', 'رب گوجه', 'canned', 'tuna'],
    'آدامس': ['آدامس', 'gum'],
    'ماکارونی': ['ماکارونی', 'اسپاگتی', 'پاستا', 'رشته', 'pasta', 'spaghetti', 'macaroni', 'noodle'],
    'لوازم تحریر': ['خودکار', 'مداد', 'دفتر', 'پاک کن', 'خط کش', 'کاغذ', 'pen', 'pencil', 'notebook', 'eraser', 'paper'],
    'شوینده': ['پودر', 'مایع ظرف', 'شوینده', 'سفیدکننده', 'جرم گیر', 'detergent', 'bleach', 'dish'],
    'آرایشی': ['رژ لب', 'کرم پودر', 'کرم مرطوب', 'ریمل', 'لاک ناخن', 'عطر', 'ادکلن', 'lipstick', 'mascara', 'perfume', 'makeup'],
    'بهداشتی': ['شامپو', 'صابون', 'خمیردندان', 'مسواک', 'دستمال', 'پوشک', 'نوار بهداشتی', 'shampoo', 'soap', 'toothpaste', 'tissue', 'diaper'],
    'نوشیدنی': ['آب معدنی', 'دلستر', 'ماءالشعیر', 'انرژی زا', 'water', 'drink', 'energy'],
    'خوراکی': ['نان', 'تخم مرغ', 'عسل', 'مربا', 'سس', 'کالباس', 'سوسیس', 'bread', 'egg', 'honey', 'jam', 'sauce'],
  };
}
