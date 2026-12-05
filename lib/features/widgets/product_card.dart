import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/lang.dart';
import '../../core/models/category.dart';
import '../../core/models/product.dart';
import '../../core/providers/providers.dart';
import '../../core/utils/formatters.dart';
import '../animations/animations.dart';
import '../themes/app_theme.dart';
import 'common.dart';

/// Actions offered from the long-press menu and swipe gestures
/// (spec §8.5, §25.4, §25.5).
enum ProductAction { view, edit, delete, copy, share, addToCart, addToPurchase }

typedef ProductActionHandler = void Function(Product p, ProductAction action);

/// Product in list mode (spec §2.7, §4.6): image, large name, prominent
/// price, category, barcode. Swipe left → quick operations, swipe right →
/// more options, long-press → professional menu.
class ProductListTile extends ConsumerWidget {
  final Product product;
  final int index;
  final bool selected;
  final VoidCallback onTap;
  final ProductActionHandler onAction;

  const ProductListTile({
    super.key,
    required this.product,
    required this.onTap,
    required this.onAction,
    this.index = 0,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final mz = context.mz;
    final big = s.storeMode;
    final p = product;
    final fa = context.isFa;
    final tile = GlassCard(
      neonBorder: selected,
      glow: selected,
      padding: EdgeInsets.all(big ? 14 : 10),
      onTap: onTap,
      onLongPress: s.longPressMenuEnabled ? () => showProductMenu(context, p, onAction) : null,
      child: Row(
        children: [
          if (s.showImages) ...[
            Hero(
              tag: 'pimg_${p.id}',
              child: ProductImage(
                path: p.imagePath,
                size: big ? 78 : 62,
                categoryIcon: p.categoryIcon,
                categoryColor: p.categoryColor,
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: (big ? context.tt.titleLarge : context.tt.titleMedium)?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (p.categoryName != null) _CategoryPill(name: DefaultCategories.displayName(p.categoryName!, fa), color: p.categoryColor),
                    if (s.showBarcode && p.barcode != null)
                      Text.rich(
                        TextSpan(children: [
                          WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: Icon(Icons.qr_code_2_rounded, size: 14, color: context.cs.onSurface.withValues(alpha: 0.55)),
                          ),
                          TextSpan(text: ' ${p.barcode!}'),
                        ]),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.tt.bodySmall,
                      ),
                    if (p.isLowStock)
                      Text(context.tr('موجودی کم', 'Low stock'),
                          style: context.tt.bodySmall?.copyWith(color: mz.warning, fontWeight: FontWeight.w700)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: big ? 170 : 130),
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                Fmt.price(p.price, withCurrency: false),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: (big ? context.tt.headlineSmall : context.tt.titleLarge)
                    ?.copyWith(fontWeight: FontWeight.w900, color: mz.neon),
              ),
              Text(Fmt.currencyLabel, style: context.tt.bodySmall),
              if (s.salesModuleEnabled)
                Text('${context.tr('موجودی', 'Stock')}: ${Fmt.qty(p.stock)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.tt.bodySmall?.copyWith(color: p.isLowStock ? mz.warning : null)),
            ],
          ),
          ),
        ],
      ),
    );

    final content = FadeSlideIn(index: index, child: tile);
    if (!s.swipeActionsEnabled) return content;
    return Dismissible(
      key: ValueKey('swipe_${p.id}'),
      direction: DismissDirection.horizontal,
      confirmDismiss: (dir) async {
        // Swipe never removes the card by itself – it opens the actions.
        if (dir == DismissDirection.endToStart) {
          showQuickActions(context, p, onAction);
        } else {
          showProductMenu(context, p, onAction);
        }
        return false;
      },
      background: _SwipeBg(icon: Icons.more_horiz_rounded, text: context.tr('گزینه‌های بیشتر', 'More options'), alignStart: true),
      secondaryBackground: _SwipeBg(icon: Icons.bolt_rounded, text: context.tr('عملیات سریع', 'Quick actions'), alignStart: false),
      child: content,
    );
  }
}

class _SwipeBg extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool alignStart;
  const _SwipeBg({required this.icon, required this.text, required this.alignStart});
  @override
  Widget build(BuildContext context) {
    final mz = context.mz;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(color: mz.neon.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(20)),
      alignment: alignStart ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: mz.neon),
        const SizedBox(width: 8),
        Text(text, style: TextStyle(color: mz.neon, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  final String name;
  final int? color;
  const _CategoryPill({required this.name, this.color});
  @override
  Widget build(BuildContext context) {
    final c = color != null ? Color(color!) : context.mz.neon;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(8)),
      child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.bodySmall?.copyWith(color: c.computeLuminance() > 0.8 ? null : c, fontWeight: FontWeight.w600)),
    );
  }
}

/// Grid card (spec §8.2 large card / small card): larger image, name, price.
class ProductGridCard extends ConsumerWidget {
  final Product product;
  final int index;
  final bool selected;
  final VoidCallback onTap;
  final ProductActionHandler onAction;
  const ProductGridCard({
    super.key,
    required this.product,
    required this.onTap,
    required this.onAction,
    this.index = 0,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final p = product;
    final mz = context.mz;
    return FadeSlideIn(
      index: index,
      child: GlassCard(
        neonBorder: selected,
        glow: selected,
        padding: const EdgeInsets.all(8),
        onTap: onTap,
        onLongPress: s.longPressMenuEnabled ? () => showProductMenu(context, p, onAction) : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (s.showImages)
              Expanded(
                child: Hero(
                  tag: 'pimg_${p.id}',
                  child: ProductImage(
                    path: p.imagePath,
                    expand: true,
                    radius: 14,
                    categoryIcon: p.categoryIcon,
                    categoryColor: p.categoryColor,
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Text(p.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Row(
              children: [
                Expanded(
                  child: Text(
                    Fmt.price(p.price),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.tt.titleSmall?.copyWith(color: mz.neon, fontWeight: FontWeight.w900),
                  ),
                ),
                if (p.isLowStock) Icon(Icons.warning_amber_rounded, size: 16, color: mz.warning),
              ],
            ),
            if (s.showBarcode && p.barcode != null)
              Text(p.barcode!, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// Long-press professional menu (spec §25.4): view, edit, delete, copy.
Future<void> showProductMenu(BuildContext context, Product p, ProductActionHandler onAction) async {
  Haptics.light(context);
  final a = await showModalBottomSheet<ProductAction>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: ctx.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          ),
          _menuTile(ctx, Icons.visibility_rounded, ctx.tr('مشاهده', 'View'), ProductAction.view),
          _menuTile(ctx, Icons.edit_rounded, ctx.tr('ویرایش', 'Edit'), ProductAction.edit),
          _menuTile(ctx, Icons.copy_rounded, ctx.tr('کپی اطلاعات', 'Copy information'), ProductAction.copy),
          _menuTile(ctx, Icons.share_rounded, ctx.tr('اشتراک‌گذاری', 'Share'), ProductAction.share),
          _menuTile(ctx, Icons.point_of_sale_rounded, ctx.tr('افزودن به صندوق فروش', 'Add to POS cart'), ProductAction.addToCart),
          _menuTile(ctx, Icons.add_shopping_cart_rounded, ctx.tr('افزودن به ثبت خرید', 'Add to purchase'), ProductAction.addToPurchase),
          _menuTile(ctx, Icons.delete_rounded, ctx.tr('حذف', 'Delete'), ProductAction.delete, danger: true),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (a != null) onAction(p, a);
}

/// Swipe-left quick operations (spec §25.5).
Future<void> showQuickActions(BuildContext context, Product p, ProductActionHandler onAction) async {
  Haptics.light(context);
  final a = await showModalBottomSheet<ProductAction>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: ctx.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Row(
              children: [
                _quick(ctx, Icons.point_of_sale_rounded, ctx.tr('فروش', 'Sell'), ProductAction.addToCart),
                _quick(ctx, Icons.edit_rounded, ctx.tr('ویرایش', 'Edit'), ProductAction.edit),
                _quick(ctx, Icons.copy_rounded, ctx.tr('کپی', 'Copy'), ProductAction.copy),
                _quick(ctx, Icons.delete_rounded, ctx.tr('حذف', 'Delete'), ProductAction.delete),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  if (a != null) onAction(p, a);
}

Widget _menuTile(BuildContext ctx, IconData icon, String text, ProductAction a, {bool danger = false}) => ListTile(
      leading: Icon(icon, color: danger ? ctx.mz.error : null),
      title: Text(text, style: danger ? TextStyle(color: ctx.mz.error) : null),
      onTap: () => Navigator.pop(ctx, a),
    );

Widget _quick(BuildContext ctx, IconData icon, String text, ProductAction a) => Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: GlassCard(
          padding: const EdgeInsets.symmetric(vertical: 14),
          onTap: () => Navigator.pop(ctx, a),
          child: Column(children: [
            Icon(icon, color: a == ProductAction.delete ? ctx.mz.error : ctx.mz.neon),
            const SizedBox(height: 6),
            Text(text, style: ctx.tt.bodySmall),
          ]),
        ),
      ),
    );
