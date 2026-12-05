import 'package:flutter_test/flutter_test.dart';
import 'package:mirza_shop/core/database/app_database.dart';
import 'package:mirza_shop/core/models/app_settings.dart';
import 'package:mirza_shop/core/models/category.dart';
import 'package:mirza_shop/core/models/product.dart';
import 'package:mirza_shop/core/models/records.dart';
import 'package:mirza_shop/core/repositories/category_repository.dart';
import 'package:mirza_shop/core/repositories/commerce_repository.dart';
import 'package:mirza_shop/core/repositories/product_repository.dart';
import 'package:mirza_shop/core/repositories/settings_repository.dart';

Product _p(String name, int price, {String? barcode, String? code, int? cat, double stock = 0, double min = 0, int cost = 0}) {
  final now = DateTime.now();
  return Product(
    name: name,
    price: price,
    purchasePrice: cost,
    barcode: barcode,
    productCode: code,
    categoryId: cat,
    stock: stock,
    minStock: min,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  late AppDatabase db;
  late ProductRepository products;
  late CategoryRepository categories;

  setUp(() {
    db = AppDatabase.memory();
    products = ProductRepository(db);
    categories = CategoryRepository(db);
  });
  tearDown(() => db.close());

  test('schema & default categories seeded', () {
    expect(db.userVersion, greaterThanOrEqualTo(1));
    final all = categories.all();
    expect(all.length, DefaultCategories.all.length);
    expect(all.any((c) => c.name == 'لبنیات'), isTrue);
    expect(categories.otherId(), isNotNull);
    expect(db.healthCheck(), 'ok');
  });

  test('validation: name required, unique barcode & sku', () {
    expect(() => products.insert(_p('  ', 1000)),
        throwsA(isA<ProductValidationException>().having((e) => e.error, 'error', ProductError.emptyName)));
    expect(() => products.insert(_p('x', -5)),
        throwsA(isA<ProductValidationException>().having((e) => e.error, 'error', ProductError.invalidPrice)));
    products.insert(_p('شیر', 25000, barcode: '6260100100100', code: 'SKU-1'));
    expect(() => products.insert(_p('شیر ۲', 30000, barcode: '۶۲۶۰۱۰۰۱۰۰۱۰۰')),
        throwsA(isA<ProductValidationException>().having((e) => e.error, 'error', ProductError.duplicateBarcode)));
    expect(() => products.insert(_p('شیر ۳', 30000, code: 'SKU-1')),
        throwsA(isA<ProductValidationException>().having((e) => e.error, 'error', ProductError.duplicateCode)));
  });

  test('barcode lookup normalises Persian digits', () {
    final p = products.insert(_p('دوغ', 15000, barcode: '123456'));
    expect(products.findByBarcode('۱۲۳۴۵۶')?.id, p.id);
    expect(products.findByBarcode('999'), isNull);
  });

  test('search by name, partial, arabic letters, code, category, fuzzy', () {
    final dairy = categories.byName('لبنیات')!.id;
    products.insert(_p('کوکاکولا قوطی', 30000, barcode: '5449000000996', cat: categories.byName('نوشابه')!.id));
    products.insert(_p('شیر کم چرب', 25000, code: 'MLK-01', cat: dairy));
    products.insert(_p('پنیر سفید', 80000, cat: dairy));
    products.insert(_p('بیسکویت ساقه طلایی', 20000));

    expect(products.search(const ProductQuery(text: 'کوکا')).items.single.name, 'کوکاکولا قوطی');
    expect(products.search(const ProductQuery(text: 'كوكا')).items.length, 1, reason: 'Arabic kaf');
    expect(products.search(const ProductQuery(text: 'شیر')).items.first.name, 'شیر کم چرب');
    expect(products.search(const ProductQuery(text: 'MLK')).items.single.name, 'شیر کم چرب');
    expect(products.search(const ProductQuery(text: '5449000000996')).items.single.name, 'کوکاکولا قوطی');
    expect(products.search(const ProductQuery(text: 'لبنیات')).items.length, 2, reason: 'category name');
    expect(products.search(ProductQuery(categoryId: dairy)).items.length, 2);
    expect(products.search(const ProductQuery(minPrice: 26000, maxPrice: 90000)).items.length, 2);

    final fuzzy = products.search(const ProductQuery(text: 'بیسکوت'));
    expect(fuzzy.items.single.name, 'بیسکویت ساقه طلایی');
    expect(fuzzy.fuzzy, isTrue);

    final spaced = products.search(const ProductQuery(text: 'کوکا کولا'));
    expect(spaced.items.single.name, 'کوکاکولا قوطی');

    final sorted = products.search(const ProductQuery(sort: ProductSort.priceDesc)).items;
    expect(sorted.first.price, 80000);
    expect(products.suggestions('پن'), contains('پنیر سفید'));
  });

  test('update records price history; recycle bin restore / purge', () {
    var p = products.insert(_p('چای', 100000, barcode: '111'));
    p = products.update(p.copyWith(price: 120000));
    final h = products.priceHistory(p.id!);
    expect(h.length, 1);
    expect(h.first.oldPrice, 100000);
    expect(h.first.newPrice, 120000);

    products.softDelete(p.id!);
    expect(products.getById(p.id!), isNull);
    expect(products.deleted().length, 1);
    expect(products.search(const ProductQuery(text: 'چای')).items, isEmpty);

    // A live product may re-use the barcode of a deleted one.
    final other = products.insert(_p('چای سبز', 90000, barcode: '111'));
    products.restore(p.id!);
    final restored = products.getById(p.id!)!;
    expect(restored.barcode, isNull, reason: 'barcode was taken meanwhile');
    expect(products.findByBarcode('111')!.id, other.id);

    products.softDelete(other.id!);
    expect(products.emptyRecycleBin().length, 0);
    expect(products.count(deleted: true), 0);
    expect(products.changeLog().isNotEmpty, isTrue);
  });

  test('categories: create, duplicate, delete moves products to Other', () {
    final c = categories.create('ابزار', icon: 3, color: 0xFF00FF00);
    expect(() => categories.create('ابزار', icon: 1, color: 1), throwsA(isA<CategoryException>()));
    final p = products.insert(_p('آچار', 50000, cat: c.id));
    categories.delete(c.id!);
    expect(products.getById(p.id!)!.categoryId, categories.otherId());
    expect(() => categories.delete(categories.otherId()!), throwsA(isA<CategoryException>()));
    expect(categories.suggestFor('شیر کم‌چرب')?.name, 'لبنیات');
  });

  test('POS sale decreases stock; purchase increases stock only on finalize', () {
    final p = products.insert(_p('ماست', 40000, stock: 10, min: 3, cost: 30000));
    final commerce = CommerceRepository(db);
    final reports = ReportRepository(db);
    final saleId = commerce.finalizeSale([
      CartLine(productId: p.id!, name: p.name, quantity: 8, unitPrice: 40000, purchasePrice: 30000),
    ]);
    expect(saleId, greaterThan(0));
    expect(products.getById(p.id!)!.stock, 2);
    expect(products.lowStock().map((e) => e.id), contains(p.id));
    expect(reports.today().total, 320000);
    expect(reports.today().profit, 80000);
    expect(reports.bestSellers().first.name, 'ماست');
    expect(() => commerce.finalizeSale(const []), throwsA(isA<CommerceException>()));

    commerce.finalizePurchase([
      CartLine(productId: p.id!, name: p.name, quantity: 20, unitPrice: 32000),
    ], supplier: 'کاله');
    final after = products.getById(p.id!)!;
    expect(after.stock, 22);
    expect(after.purchasePrice, 32000);
    expect(reports.purchasesBetween(DateTime(2000), DateTime(2100)).total, 640000);
    expect(reports.stockSummary()['count'], 1);
    expect(reports.daily(days: 7).length, 7);
    expect(reports.monthly(months: 12).length, 12);
  });

  test('settings round trip', () {
    final repo = SettingsRepository(db);
    final s0 = repo.load();
    expect(s0.themeMode, AppThemeMode.dark);
    final s1 = s0.copyWith(themeMode: AppThemeMode.reading, language: 'en', fontScale: 1.2, recentSearches: ['شیر', 'چای'])
        .merge({'lockEnabled': true, 'linkServerPort': 47900});
    repo.save(s1);
    final s2 = repo.load();
    expect(s2.themeMode, AppThemeMode.reading);
    expect(s2.language, 'en');
    expect(s2.fontScale, 1.2);
    expect(s2.recentSearches, ['شیر', 'چای']);
    expect(s2.lockEnabled, isTrue);
    expect(s2.linkServerPort, 47900);
  });

  test('100k products: search stays fast', () {
    final items = List.generate(
        100000, (i) => _p('محصول شماره $i ${i.isEven ? 'شیر' : 'نان'}', 1000 + i, barcode: 'B$i', code: 'S$i'));
    products.bulkInsert(items);
    expect(products.count(), 100000);
    final sw = Stopwatch()..start();
    final r = products.search(const ProductQuery(text: 'شماره 99999'));
    final b = products.findByBarcode('B54321');
    sw.stop();
    expect(r.items.first.name, contains('99999'));
    expect(b, isNotNull);
    expect(sw.elapsedMilliseconds, lessThan(1000));
  });
}
