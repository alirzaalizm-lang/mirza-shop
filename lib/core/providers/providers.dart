import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_settings.dart';
import '../models/category.dart';
import '../models/product.dart';
import '../models/records.dart';
import '../repositories/commerce_repository.dart';
import '../repositories/product_repository.dart';
import '../services/app_services.dart';
import '../services/link_service.dart';

/// Overridden in `main()` with the initialised container.
final servicesProvider = Provider<AppServices>((ref) => throw UnimplementedError('servicesProvider not overridden'));

// ----------------------------------------------------------------- settings --

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.read(servicesProvider).settingsRepo.load();

  /// Applies and permanently saves changes (spec §12.13 settings persistence).
  void update(Map<String, Object?> changes) {
    final next = state.merge(changes);
    _commit(next);
  }

  void replace(AppSettings s) => _commit(s);

  void _commit(AppSettings s) {
    final services = ref.read(servicesProvider);
    services.settingsRepo.save(s);
    services.applyLanguage(s);
    state = s;
  }

  void reload() {
    final s = ref.read(servicesProvider).settingsRepo.load();
    ref.read(servicesProvider).applyLanguage(s);
    state = s;
  }

  void addRecentSearch(String q) {
    final t = q.trim();
    if (t.length < 2) return;
    final list = [t, ...state.recentSearches.where((e) => e != t)].take(10).toList();
    update({'recentSearches': list});
  }

  void clearRecentSearches() => update({'recentSearches': <String>[]});
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

// --------------------------------------------------------------------- data --

/// Incremented after every write so lists refresh instantly without manual
/// refresh (Pro §2 "findable in search without Refresh").
class DataVersion extends Notifier<int> {
  @override
  int build() => 0;
  void bump() => state++;
}

final dataVersionProvider = NotifierProvider<DataVersion, int>(DataVersion.new);

final categoriesProvider = Provider<List<Category>>((ref) {
  ref.watch(dataVersionProvider);
  return ref.read(servicesProvider).categories.all();
});

final productQueryProvider = StateProvider<ProductQuery>((ref) => const ProductQuery());

/// Staged loading (spec §10.10): grows while the user scrolls.
final productPageSizeProvider = StateProvider<int>((ref) => 60);

final searchResultsProvider = Provider<SearchPage>((ref) {
  ref.watch(dataVersionProvider);
  final q = ref.watch(productQueryProvider);
  final limit = ref.watch(productPageSizeProvider);
  return ref.read(servicesProvider).products.search(q, limit: limit);
});

final productCountProvider = Provider<int>((ref) {
  ref.watch(dataVersionProvider);
  return ref.read(servicesProvider).products.count();
});

final productByIdProvider = Provider.family<Product?, int>((ref, id) {
  ref.watch(dataVersionProvider);
  return ref.read(servicesProvider).products.getById(id, includeDeleted: true);
});

final frequentProductsProvider = Provider<List<Product>>((ref) {
  ref.watch(dataVersionProvider);
  return ref.read(servicesProvider).products.frequent(limit: 12);
});

final recentProductsProvider = Provider<List<Product>>((ref) {
  ref.watch(dataVersionProvider);
  return ref.read(servicesProvider).products.recent(limit: 12);
});

final lowStockProvider = Provider<List<Product>>((ref) {
  ref.watch(dataVersionProvider);
  return ref.read(servicesProvider).products.lowStock();
});

final deletedProductsProvider = Provider<List<Product>>((ref) {
  ref.watch(dataVersionProvider);
  return ref.read(servicesProvider).products.deleted();
});

class DashboardData {
  final int productCount;
  final PeriodTotal today;
  final int lowStock;
  final int categories;
  final Map<String, num> stock;
  const DashboardData(this.productCount, this.today, this.lowStock, this.categories, this.stock);
}

final dashboardProvider = Provider<DashboardData>((ref) {
  ref.watch(dataVersionProvider);
  final s = ref.read(servicesProvider);
  final stock = s.reports.stockSummary();
  return DashboardData(
    s.products.count(),
    s.reports.today(),
    (stock['low'] ?? 0).toInt(),
    s.categories.all().length,
    stock,
  );
});

final backupsProvider = Provider<List<BackupRecord>>((ref) {
  ref.watch(dataVersionProvider);
  return ref.read(servicesProvider).backups.backupsList();
});

// --------------------------------------------------------------------- link --

/// The link service lives as long as the app (owned by [AppServices]); the
/// provider only forwards its change notifications and never disposes it.
final linkProvider = Provider<LinkService>((ref) {
  final link = ref.read(servicesProvider).link;
  void changed() => ref.notifyListeners();
  link.addListener(changed);
  ref.onDispose(() => link.removeListener(changed));
  return link;
});

// --------------------------------------------------------------------- carts --

/// Shopping cart of the point of sale and the purchase registration list
/// (Pro §4, §5). Nothing touches the stock until finalised.
class CartNotifier extends Notifier<List<CartLine>> {
  @override
  List<CartLine> build() => const [];

  void addProduct(Product p, {required bool purchase, double qty = 1}) {
    final i = state.indexWhere((l) => l.productId == p.id);
    if (i >= 0) {
      final l = state[i];
      final next = [...state];
      next[i] = l.copyWith(quantity: l.quantity + qty);
      state = next;
      return;
    }
    state = [
      ...state,
      CartLine(
        productId: p.id!,
        name: p.name,
        imagePath: p.imagePath,
        barcode: p.barcode,
        quantity: qty,
        unitPrice: purchase ? p.purchasePrice : p.price,
        purchasePrice: p.purchasePrice,
        unit: p.unit,
        stock: p.stock,
      ),
    ];
  }

  void setQuantity(int productId, double qty) {
    if (qty <= 0) {
      remove(productId);
      return;
    }
    state = [for (final l in state) l.productId == productId ? l.copyWith(quantity: qty) : l];
  }

  void increment(int productId, [double by = 1]) {
    final l = state.where((e) => e.productId == productId).firstOrNull;
    if (l == null) return;
    setQuantity(productId, l.quantity + by);
  }

  void setPrice(int productId, int price) {
    state = [for (final l in state) l.productId == productId ? l.copyWith(unitPrice: price) : l];
  }

  void remove(int productId) => state = state.where((l) => l.productId != productId).toList();

  void restoreLine(CartLine line, int index) {
    final next = [...state];
    next.insert(index.clamp(0, next.length), line);
    state = next;
  }

  void clear() => state = const [];

  int get total => state.fold(0, (s, l) => s + l.lineTotal);
  double get itemCount => state.fold(0.0, (s, l) => s + l.quantity);
}

final cartProvider = NotifierProvider<CartNotifier, List<CartLine>>(CartNotifier.new);
final purchaseCartProvider = NotifierProvider<CartNotifier, List<CartLine>>(CartNotifier.new);
