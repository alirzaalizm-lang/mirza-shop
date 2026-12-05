import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/lang.dart';
import '../../core/models/product.dart';
import '../../core/models/records.dart';
import '../../core/providers/providers.dart';
import '../../core/repositories/product_repository.dart';
import '../../core/utils/formatters.dart';
import '../screens/product_form_screen.dart';
import '../screens/scanner_screen.dart';
import '../themes/app_theme.dart';
import 'common.dart';

/// Shared editor for the POS cart and the purchase list (Pro §4, §5):
/// add by touch, search or barcode; change quantity / price; swipe to
/// delete; instant totals.
class CartEditor extends ConsumerStatefulWidget {
  final bool purchase;
  final Widget footer;
  const CartEditor({super.key, required this.purchase, required this.footer});

  @override
  ConsumerState<CartEditor> createState() => _CartEditorState();
}

class _CartEditorState extends ConsumerState<CartEditor> {
  final _search = TextEditingController();
  final _focus = FocusNode();
  List<Product> _results = const [];

  NotifierProvider<CartNotifier, List<CartLine>> get _provider => widget.purchase ? purchaseCartProvider : cartProvider;

  @override
  void dispose() {
    _search.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onSearch(String v) {
    final t = v.trim();
    if (t.isEmpty) {
      setState(() => _results = const []);
      return;
    }
    final r = ref.read(servicesProvider).products.search(ProductQuery(text: t), limit: 8).items;
    setState(() => _results = r);
  }

  /// Enter in the field: exact barcode → add immediately (USB readers).
  Future<void> _onSubmit(String v) async {
    final t = v.trim();
    if (t.isEmpty) return;
    final services = ref.read(servicesProvider);
    final byCode = services.products.findByBarcode(t);
    if (byCode != null) {
      _add(byCode);
      scanFeedback(ref);
      return;
    }
    if (_results.length == 1) {
      _add(_results.first);
      return;
    }
    if (_results.isEmpty) {
      scanFeedback(ref, success: false);
      final register = await confirmDialog(
        context,
        title: context.tr('این محصول هنوز ثبت نشده است', 'This product has not been registered yet'),
        message: t,
        confirmText: context.tr('ثبت محصول جدید', 'Register new product'),
        icon: Icons.search_off_rounded,
      );
      if (register && mounted) {
        final isCode = RegExp(r'^[0-9۰-۹A-Za-z\-]{4,}$').hasMatch(t) && !t.contains(' ');
        final saved = await showQuickAddSheet(context, barcode: isCode ? t : null);
        if (saved != null) _add(saved);
      }
    }
  }

  void _add(Product p) {
    ref.read(_provider.notifier).addProduct(p, purchase: widget.purchase);
    _search.clear();
    setState(() => _results = const []);
    _focus.requestFocus();
  }

  Future<void> _scan() async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ScannerScreen(mode: widget.purchase ? ScanMode.purchase : ScanMode.pos),
    ));
  }

  Future<void> _editQty(CartLine l) async {
    final c = TextEditingController(text: Fmt.qty(l.quantity));
    final v = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.name),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: ctx.tr('تعداد', 'Quantity')),
          onSubmitted: (t) => Navigator.pop(ctx, Fmt.parseQty(t)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('انصراف', 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, Fmt.parseQty(c.text)), child: Text(ctx.tr('تأیید', 'OK'))),
        ],
      ),
    );
    if (v != null) ref.read(_provider.notifier).setQuantity(l.productId, v);
  }

  Future<void> _editPrice(CartLine l) async {
    final c = TextEditingController(text: Fmt.groupInt(l.unitPrice));
    final v = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.name),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [ThousandsInputFormatter()],
          decoration: InputDecoration(
            labelText: widget.purchase ? ctx.tr('قیمت خرید', 'Purchase price') : ctx.tr('قیمت فروش', 'Sale price'),
            suffixText: Fmt.currencyLabel,
          ),
          onSubmitted: (t) => Navigator.pop(ctx, Fmt.parsePrice(t)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('انصراف', 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, Fmt.parsePrice(c.text)), child: Text(ctx.tr('تأیید', 'OK'))),
        ],
      ),
    );
    if (v != null) ref.read(_provider.notifier).setPrice(l.productId, v);
  }

  @override
  Widget build(BuildContext context) {
    final lines = ref.watch(_provider);
    final notifier = ref.read(_provider.notifier);
    final mz = context.mz;
    final fa = context.isFa;

    final searchField = Row(
      children: [
        Expanded(
          child: TextField(
            controller: _search,
            focusNode: _focus,
            onChanged: _onSearch,
            onSubmitted: _onSubmit,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              prefixIcon: Icon(Icons.search_rounded, color: mz.neon),
              hintText: context.tr('نام، بارکد یا کد کالا (Enter برای افزودن)', 'Name, barcode or SKU (Enter to add)'),
            ),
          ),
        ),
        const SizedBox(width: 8),
        NeonIconButton(icon: Icons.qr_code_scanner_rounded, tooltip: context.tr('اسکن بارکد', 'Scan barcode'), onPressed: _scan),
        if (widget.purchase) ...[
          const SizedBox(width: 8),
          NeonIconButton(
            icon: Icons.add_rounded,
            tooltip: context.tr('افزودن کالای جدید', 'Add new item'),
            onPressed: () async {
              final saved = await showQuickAddSheet(context);
              if (saved != null) _add(saved);
            },
          ),
        ],
      ],
    );

    final results = AnimatedSize(
      duration: mz.fast,
      alignment: Alignment.topCenter,
      child: _results.isEmpty
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(top: 8),
              child: GlassCard(
                padding: const EdgeInsets.symmetric(vertical: 4),
                neonBorder: true,
                child: Column(children: [
                  for (final p in _results)
                    ListTile(
                      dense: true,
                      leading: ProductImage(path: p.imagePath, size: 40, categoryIcon: p.categoryIcon, categoryColor: p.categoryColor),
                      title: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text('${context.tr('موجودی', 'Stock')}: ${Fmt.qty(p.stock)}'),
                      trailing: Text(Fmt.price(widget.purchase ? p.purchasePrice : p.price),
                          style: TextStyle(color: mz.neon, fontWeight: FontWeight.w800)),
                      onTap: () => _add(p),
                    ),
                ]),
              ),
            ),
    );

    final list = lines.isEmpty
        ? EmptyState(
            icon: widget.purchase ? Icons.add_shopping_cart_rounded : Icons.shopping_cart_outlined,
            title: widget.purchase ? context.tr('لیست خرید خالی است', 'The purchase list is empty') : context.tr('سبد خرید خالی است', 'The cart is empty'),
            subtitle: context.tr('کالا را جستجو یا اسکن کنید.', 'Search or scan an item.'),
          )
        : ListView.separated(
            padding: const EdgeInsets.only(top: 8, bottom: 8),
            itemCount: lines.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final l = lines[i];
              final over = !widget.purchase && l.quantity > l.stock;
              return Dismissible(
                key: ValueKey('line_${l.productId}'),
                direction: DismissDirection.horizontal,
                background: Container(
                  decoration: BoxDecoration(color: mz.error.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(20)),
                  alignment: AlignmentDirectional.centerStart,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Icon(Icons.delete_rounded, color: mz.error),
                ),
                secondaryBackground: Container(
                  decoration: BoxDecoration(color: mz.error.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(20)),
                  alignment: AlignmentDirectional.centerEnd,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Icon(Icons.delete_rounded, color: mz.error),
                ),
                onDismissed: (_) {
                  notifier.remove(l.productId);
                  showToast(context, context.tr('حذف شد: ${l.name}', 'Removed: ${l.name}'),
                      kind: ToastKind.info,
                      action: SnackBarAction(label: context.tr('بازگردانی', 'Undo'), onPressed: () => notifier.restoreLine(l, i)));
                },
                child: GlassCard(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      ProductImage(path: l.imagePath, size: 48),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                            InkWell(
                              onTap: () => _editPrice(l),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 2),
                                child: Row(mainAxisSize: MainAxisSize.min, children: [
                                  Text('${Fmt.price(l.unitPrice)} × ${ProductUnits.label(l.unit, fa)}', style: context.tt.bodySmall),
                                  const SizedBox(width: 4),
                                  Icon(Icons.edit_rounded, size: 13, color: mz.neon),
                                ]),
                              ),
                            ),
                            if (over)
                              Text(context.tr('بیشتر از موجودی (${Fmt.qty(l.stock)})', 'More than stock (${Fmt.qty(l.stock)})'),
                                  style: context.tt.bodySmall?.copyWith(color: mz.warning)),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: context.tr('کاهش تعداد', 'Decrease'),
                        icon: const Icon(Icons.remove_circle_outline_rounded),
                        onPressed: () => notifier.increment(l.productId, -1),
                      ),
                      InkWell(
                        onTap: () => _editQty(l),
                        child: Container(
                          constraints: const BoxConstraints(minWidth: 40),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                          alignment: Alignment.center,
                          child: Text(Fmt.qty(l.quantity), style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                        ),
                      ),
                      IconButton(
                        tooltip: context.tr('افزایش تعداد', 'Increase'),
                        icon: Icon(Icons.add_circle_outline_rounded, color: mz.neon),
                        onPressed: () => notifier.increment(l.productId, 1),
                      ),
                      SizedBox(
                        width: 110,
                        child: Text(
                          Fmt.price(l.lineTotal, withCurrency: false),
                          textAlign: TextAlign.end,
                          style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w900, color: mz.neon),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        children: [
          searchField,
          results,
          Expanded(child: list),
          widget.footer,
        ],
      ),
    );
  }
}

/// Totals bar with the final action button.
class CartTotalsBar extends StatelessWidget {
  final int itemsCount;
  final double units;
  final int total;
  final String buttonText;
  final VoidCallback? onConfirm;
  final VoidCallback? onClear;
  final Widget? extra;
  const CartTotalsBar({
    super.key,
    required this.itemsCount,
    required this.units,
    required this.total,
    required this.buttonText,
    required this.onConfirm,
    this.onClear,
    this.extra,
  });

  @override
  Widget build(BuildContext context) {
    final mz = context.mz;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10, top: 6),
        child: GlassCard(
          neonBorder: true,
          glow: true,
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (extra != null) ...[extra!, const SizedBox(height: 10)],
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${context.tr('تعداد اقلام', 'Items')}: ${Fmt.number(itemsCount)}  •  ${context.tr('تعداد کل', 'Units')}: ${Fmt.qty(units)}',
                            style: context.tt.bodySmall),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(Fmt.price(total), style: context.tt.headlineSmall?.copyWith(fontWeight: FontWeight.w900, color: mz.neon)),
                        ),
                      ],
                    ),
                  ),
                  if (onClear != null)
                    IconButton(
                      tooltip: context.tr('خالی کردن', 'Clear'),
                      onPressed: onClear,
                      icon: Icon(Icons.delete_sweep_rounded, color: mz.error),
                    ),
                  const SizedBox(width: 6),
                  FilledButton.icon(
                    onPressed: onConfirm,
                    icon: const Icon(Icons.check_circle_rounded),
                    label: Text(buttonText),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
