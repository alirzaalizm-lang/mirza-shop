import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/lang.dart';
import '../../core/models/app_settings.dart';
import '../../core/models/category.dart';
import '../../core/models/product.dart';
import '../../core/providers/providers.dart';
import '../../core/repositories/product_repository.dart';
import '../../core/utils/formatters.dart';
import '../screens/product_actions.dart';
import '../themes/app_theme.dart';
import 'category_icons.dart';
import 'common.dart';
import 'product_card.dart';

/// Shared focus node so Ctrl+F (Windows) can focus the search bar.
final searchFocusProvider = Provider<FocusNode>((ref) {
  final f = FocusNode(debugLabel: 'search');
  ref.onDispose(f.dispose);
  return f;
});

/// Selected product on the Windows 3-pane layout (F2 / Delete act on it).
final selectedProductProvider = StateProvider<int?>((ref) => null);

/// Search bar always at the top with the scan button next to it
/// (spec §4.5, §25.3): real-time search, suggestions while typing (§10.4)
/// and recent searches (§10.8).
class ProductSearchBar extends ConsumerStatefulWidget {
  final VoidCallback onScan;
  final VoidCallback? onFilter;
  const ProductSearchBar({super.key, required this.onScan, this.onFilter});

  @override
  ConsumerState<ProductSearchBar> createState() => _ProductSearchBarState();
}

class _ProductSearchBarState extends ConsumerState<ProductSearchBar> {
  late final TextEditingController _c = TextEditingController(text: ref.read(productQueryProvider).text);
  Timer? _debounce;
  bool _focused = false;
  late final FocusNode _focus = ref.read(searchFocusProvider);

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  void _onFocus() {
    if (mounted) setState(() => _focused = _focus.hasFocus);
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    _debounce?.cancel();
    _c.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 120), () {
      ref.read(productPageSizeProvider.notifier).state = 60;
      ref.read(productQueryProvider.notifier).update((q) => q.copyWith(text: v));
    });
  }

  void _set(String v, {bool submit = true}) {
    _c.text = v;
    _c.selection = TextSelection.collapsed(offset: v.length);
    _debounce?.cancel();
    ref.read(productQueryProvider.notifier).update((q) => q.copyWith(text: v));
    if (submit) ref.read(settingsProvider.notifier).addRecentSearch(v);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final mz = context.mz;
    final s = ref.watch(settingsProvider);
    final query = ref.watch(productQueryProvider);
    final hasFilters = query.categoryId != null ||
        query.minPrice != null ||
        query.maxPrice != null ||
        query.onlyWithImage ||
        query.onlyNewest ||
        query.onlyLowStock ||
        query.sort != ProductSort.relevance;
    final suggestions = _c.text.trim().isEmpty ? const <String>[] : ref.read(servicesProvider).products.suggestions(_c.text);
    final showRecent = _focused && _c.text.isEmpty && s.recentSearches.isNotEmpty;
    final showSuggest = _focused && suggestions.isNotEmpty && !(suggestions.length == 1 && suggestions.first == _c.text.trim());
    final big = s.storeMode;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: AnimatedContainer(
                duration: mz.fast,
                decoration: BoxDecoration(
                  color: mz.searchBar,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _focused ? mz.neon : mz.neon.withValues(alpha: 0.25), width: _focused ? 1.6 : 1),
                  boxShadow: _focused ? mz.glowShadow(0.8) : const [],
                ),
                child: TextField(
                  controller: _c,
                  focusNode: _focus,
                  onChanged: _onChanged,
                  onSubmitted: (v) => _set(v),
                  textInputAction: TextInputAction.search,
                  style: big ? context.tt.titleMedium : null,
                  decoration: InputDecoration(
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: big ? 18 : 14),
                    hintText: context.tr('جستجو با نام، بارکد، کد کالا…', 'Search by name, barcode, SKU…'),
                    prefixIcon: Icon(Icons.search_rounded, color: mz.neon),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_c.text.isNotEmpty)
                          IconButton(
                            tooltip: context.tr('پاک کردن', 'Clear'),
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => _set('', submit: false),
                          ),
                        if (widget.onFilter != null)
                          IconButton(
                            tooltip: context.tr('فیلتر و مرتب‌سازی', 'Filter & sort'),
                            icon: Badge(
                              isLabelVisible: hasFilters,
                              backgroundColor: mz.neon,
                              smallSize: 8,
                              child: Icon(Icons.tune_rounded, color: hasFilters ? mz.neon : null),
                            ),
                            onPressed: widget.onFilter,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            NeonIconButton(
              icon: Icons.qr_code_scanner_rounded,
              tooltip: context.tr('اسکن بارکد', 'Scan barcode'),
              size: big ? 60 : 52,
              onPressed: widget.onScan,
            ),
          ],
        ),
        AnimatedSize(
          duration: mz.fast,
          alignment: Alignment.topCenter,
          child: (showRecent || showSuggest)
              ? Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        if (showRecent) ...[
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 6),
                            child: Icon(Icons.history_rounded, size: 20, color: mz.neon),
                          ),
                          for (final r in s.recentSearches)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: 6),
                              child: ActionChip(label: Text(r), onPressed: () => _set(r)),
                            ),
                          TextButton(
                            onPressed: () => ref.read(settingsProvider.notifier).clearRecentSearches(),
                            child: Text(context.tr('پاک کردن', 'Clear')),
                          ),
                        ] else
                          for (final sg in suggestions)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: 6),
                              child: ActionChip(
                                avatar: Icon(Icons.north_west_rounded, size: 16, color: mz.neon),
                                label: Text(sg),
                                onPressed: () => _set(sg),
                              ),
                            ),
                      ],
                    ),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

/// Horizontal category filter chips (spec §10.5).
class CategoryChipsRow extends ConsumerWidget {
  const CategoryChipsRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(categoriesProvider);
    final q = ref.watch(productQueryProvider);
    final fa = context.isFa;
    return SizedBox(
      height: 42,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 6),
            child: ChoiceChip(
              label: Text(context.tr('همه', 'All')),
              selected: q.categoryId == null,
              onSelected: (_) => ref.read(productQueryProvider.notifier).update((x) => x.copyWith(categoryId: null)),
            ),
          ),
          for (final c in cats)
            if (c.productCount > 0 || q.categoryId == c.id)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 6),
                child: ChoiceChip(
                  avatar: Icon(CategoryIcons.of(c.icon), size: 16, color: Color(c.color)),
                  label: Text('${DefaultCategories.displayName(c.name, fa)} (${Fmt.number(c.productCount)})'),
                  selected: q.categoryId == c.id,
                  onSelected: (sel) =>
                      ref.read(productQueryProvider.notifier).update((x) => x.copyWith(categoryId: sel ? c.id : null)),
                ),
              ),
        ],
      ),
    );
  }
}

/// Filters & sorting sheet (spec §10.5, §10.6).
Future<void> showFilterSheet(BuildContext context, WidgetRef ref) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => const Padding(padding: EdgeInsets.fromLTRB(16, 0, 16, 16), child: FilterPanel()),
  );
}

class FilterPanel extends ConsumerStatefulWidget {
  final bool embedded;
  const FilterPanel({super.key, this.embedded = false});
  @override
  ConsumerState<FilterPanel> createState() => _FilterPanelState();
}

class _FilterPanelState extends ConsumerState<FilterPanel> {
  late final TextEditingController _min =
      TextEditingController(text: ref.read(productQueryProvider).minPrice == null ? '' : Fmt.groupInt(ref.read(productQueryProvider).minPrice!));
  late final TextEditingController _max =
      TextEditingController(text: ref.read(productQueryProvider).maxPrice == null ? '' : Fmt.groupInt(ref.read(productQueryProvider).maxPrice!));

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  void _update(ProductQuery Function(ProductQuery q) f) {
    ref.read(productPageSizeProvider.notifier).state = 60;
    ref.read(productQueryProvider.notifier).update(f);
  }

  @override
  Widget build(BuildContext context) {
    final q = ref.watch(productQueryProvider);
    final cats = ref.watch(categoriesProvider);
    final fa = context.isFa;
    final sorts = <(ProductSort, String)>[
      (ProductSort.relevance, context.tr('مرتبط‌ترین', 'Relevance')),
      (ProductSort.nameAsc, context.tr('الف تا ی', 'A to Z')),
      (ProductSort.nameDesc, context.tr('ی تا الف', 'Z to A')),
      (ProductSort.priceAsc, context.tr('ارزان‌ترین', 'Cheapest')),
      (ProductSort.priceDesc, context.tr('گران‌ترین', 'Most expensive')),
      (ProductSort.newest, context.tr('جدیدترین ثبت‌شده', 'Newest registered')),
    ];
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [
          Expanded(
            child: Text(context.tr('فیلتر و مرتب‌سازی', 'Filter & sort'),
                style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          ),
          TextButton(
            onPressed: () {
              _min.clear();
              _max.clear();
              _update((x) => x.clearFilters());
            },
            child: Text(context.tr('حذف فیلترها', 'Clear filters')),
          ),
        ]),
        const SizedBox(height: 8),
        Text(context.tr('مرتب‌سازی', 'Sort'), style: context.tt.labelLarge),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final (sort, label) in sorts)
            ChoiceChip(label: Text(label), selected: q.sort == sort, onSelected: (_) => _update((x) => x.copyWith(sort: sort))),
        ]),
        const SizedBox(height: 14),
        Text(context.tr('دسته‌بندی', 'Category'), style: context.tt.labelLarge),
        const SizedBox(height: 6),
        DropdownButtonFormField<int?>(
          value: cats.any((c) => c.id == q.categoryId) ? q.categoryId : null,
          isExpanded: true,
          items: [
            DropdownMenuItem<int?>(value: null, child: Text(context.tr('همه دسته‌بندی‌ها', 'All categories'))),
            for (final c in cats)
              DropdownMenuItem<int?>(value: c.id, child: Text(DefaultCategories.displayName(c.name, fa))),
          ],
          onChanged: (v) => _update((x) => x.copyWith(categoryId: v)),
        ),
        const SizedBox(height: 14),
        Text(context.tr('بازه قیمت', 'Price range'), style: context.tt.labelLarge),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(
            child: TextField(
              controller: _min,
              keyboardType: TextInputType.number,
              inputFormatters: [ThousandsInputFormatter()],
              decoration: InputDecoration(labelText: context.tr('از', 'From')),
              onChanged: (v) => _update((x) => x.copyWith(minPrice: Fmt.parsePrice(v))),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _max,
              keyboardType: TextInputType.number,
              inputFormatters: [ThousandsInputFormatter()],
              decoration: InputDecoration(labelText: context.tr('تا', 'To')),
              onChanged: (v) => _update((x) => x.copyWith(maxPrice: Fmt.parsePrice(v))),
            ),
          ),
        ]),
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(context.tr('محصولات جدید (۷ روز اخیر)', 'Newest products (last 7 days)')),
          value: q.onlyNewest,
          onChanged: (v) => _update((x) => x.copyWith(onlyNewest: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(context.tr('فقط محصولات دارای تصویر', 'Only products with an image')),
          value: q.onlyWithImage,
          onChanged: (v) => _update((x) => x.copyWith(onlyWithImage: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(context.tr('فقط موجودی کم', 'Only low stock')),
          value: q.onlyLowStock,
          onChanged: (v) => _update((x) => x.copyWith(onlyLowStock: v)),
        ),
      ],
    );
    return widget.embedded ? content : SingleChildScrollView(child: content);
  }
}

/// Product results as list / large cards / small cards with staged loading
/// (spec §8.2, §10.9, §10.10).
class ProductResults extends ConsumerStatefulWidget {
  final void Function(Product p) onOpen;
  final Widget? header;
  final EdgeInsets padding;
  final int? selectedId;
  const ProductResults({super.key, required this.onOpen, this.header, this.padding = const EdgeInsets.fromLTRB(16, 0, 16, 120), this.selectedId});

  @override
  ConsumerState<ProductResults> createState() => _ProductResultsState();
}

class _ProductResultsState extends ConsumerState<ProductResults> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 600) {
        final page = ref.read(searchResultsProvider);
        final size = ref.read(productPageSizeProvider);
        if (page.items.length >= size) {
          ref.read(productPageSizeProvider.notifier).state = size + 60;
        }
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _action(Product p, ProductAction a) => handleProductAction(context, ref, p, a);

  void _open(Product p) {
    final q = ref.read(productQueryProvider).text;
    if (q.trim().length >= 2) ref.read(settingsProvider.notifier).addRecentSearch(q);
    widget.onOpen(p);
  }

  @override
  Widget build(BuildContext context) {
    final page = ref.watch(searchResultsProvider);
    final s = ref.watch(settingsProvider);
    final q = ref.watch(productQueryProvider);
    final total = ref.watch(productCountProvider);
    final items = page.items;

    Widget body;
    if (items.isEmpty) {
      body = SliverFillRemaining(
        hasScrollBody: false,
        child: total == 0
            ? EmptyState(
                icon: Icons.inventory_2_outlined,
                title: context.tr('هنوز محصولی ثبت نشده است', 'No products yet'),
                subtitle: context.tr('با دکمه + اولین محصول را اضافه کنید.', 'Add your first product with the + button.'),
              )
            : EmptyState(
                icon: Icons.search_off_rounded,
                title: context.tr('نتیجه‌ای پیدا نشد', 'No results found'),
                subtitle: q.text.isEmpty ? null : '«${q.text}»',
              ),
      );
    } else if (s.viewMode == ProductViewMode.list) {
      body = SliverList.separated(
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) => ProductListTile(
          key: ValueKey(items[i].id),
          product: items[i],
          index: i,
          selected: widget.selectedId == items[i].id,
          onTap: () => _open(items[i]),
          onAction: _action,
        ),
      );
    } else {
      final small = s.viewMode == ProductViewMode.smallCard;
      body = SliverGrid.builder(
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: small ? 170 : 250,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: small ? 0.72 : 0.78,
        ),
        itemCount: items.length,
        itemBuilder: (context, i) => ProductGridCard(
          key: ValueKey(items[i].id),
          product: items[i],
          index: i,
          selected: widget.selectedId == items[i].id,
          onTap: () => _open(items[i]),
          onAction: _action,
        ),
      );
    }

    return CustomScrollView(
      controller: _scroll,
      slivers: [
        if (widget.header != null) SliverToBoxAdapter(child: widget.header),
        if (page.fuzzy && items.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(widget.padding.left, 0, widget.padding.right, 8),
              child: Row(children: [
                Icon(Icons.auto_fix_high_rounded, size: 18, color: context.mz.neon),
                const SizedBox(width: 6),
                Expanded(child: Text(context.tr('آیا منظور شما این بود؟', 'Did you mean?'), style: context.tt.bodyMedium)),
              ]),
            ),
          ),
        SliverPadding(padding: widget.padding, sliver: body),
      ],
    );
  }
}
