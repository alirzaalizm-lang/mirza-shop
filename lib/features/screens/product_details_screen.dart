import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/lang.dart';
import '../../core/models/category.dart';
import '../../core/models/product.dart';
import '../../core/providers/providers.dart';
import '../../core/utils/formatters.dart';
import '../animations/animations.dart';
import '../themes/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/product_card.dart';
import 'product_actions.dart';

/// Product details page (spec §4.7): large image, name, price, barcode,
/// product code, category, description; edit, delete, share.
class ProductDetailsScreen extends ConsumerStatefulWidget {
  final int productId;
  const ProductDetailsScreen({super.key, required this.productId});

  @override
  ConsumerState<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends ConsumerState<ProductDetailsScreen> {
  @override
  void initState() {
    super.initState();
    // "Frequently used products" ranking (spec §10.7).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(servicesProvider).products.incrementViews(widget.productId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(productByIdProvider(widget.productId));
    if (p == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyState(icon: Icons.search_off_rounded, title: context.tr('محصول پیدا نشد.', 'Product not found.')),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('جزئیات محصول', 'Product details')),
        actions: [
          IconButton(
            tooltip: context.tr('اشتراک‌گذاری', 'Share'),
            icon: const Icon(Icons.share_rounded),
            onPressed: () => shareProduct(context, ref, p),
          ),
        ],
      ),
      body: AppBackground(child: ProductDetailsView(product: p, onDeleted: () => Navigator.of(context).maybePop())),
    );
  }
}

/// Details content – also used as the right pane of the Windows layout.
class ProductDetailsView extends ConsumerWidget {
  final Product product;
  final VoidCallback? onDeleted;
  final bool compactActions;
  const ProductDetailsView({super.key, required this.product, this.onDeleted, this.compactActions = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = product;
    final mz = context.mz;
    final fa = context.isFa;
    final s = ref.watch(settingsProvider);
    final history = ref.read(servicesProvider).products.priceHistory(p.id!);
    final margin = p.purchasePrice > 0 ? p.price - p.purchasePrice : null;

    Widget row(IconData icon, String label, String? value, {Color? color}) => value == null || value.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 20, color: mz.neon),
                const SizedBox(width: 10),
                SizedBox(width: 120, child: Text(label, style: context.tt.bodyMedium?.copyWith(color: context.cs.onSurface.withValues(alpha: 0.65)))),
                Expanded(child: SelectableText(value, style: context.tt.bodyLarge?.copyWith(fontWeight: FontWeight.w600, color: color))),
              ],
            ),
          );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        FadeSlideIn(
          child: AspectRatio(
            aspectRatio: 16 / 10,
            child: Hero(
              tag: 'pimg_${p.id}',
              child: Container(
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), boxShadow: mz.glowShadow(0.8)),
                child: ProductImage(
                  path: p.imagePath,
                  expand: true,
                  radius: 24,
                  fit: BoxFit.cover,
                  categoryIcon: p.categoryIcon,
                  categoryColor: p.categoryColor,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        FadeSlideIn(
          index: 1,
          child: Text(p.name, style: context.tt.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
        ),
        const SizedBox(height: 8),
        FadeSlideIn(
          index: 2,
          child: Row(
            children: [
              NeonPulse(
                radius: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: mz.neon.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: mz.neon.withValues(alpha: 0.6)),
                  ),
                  child: Text(Fmt.price(p.price),
                      style: context.tt.headlineSmall?.copyWith(color: mz.neon, fontWeight: FontWeight.w900)),
                ),
              ),
              const Spacer(),
              if (p.isLowStock)
                Chip(
                  avatar: Icon(Icons.warning_amber_rounded, color: mz.warning, size: 18),
                  label: Text(context.tr('موجودی کم', 'Low stock')),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FadeSlideIn(
          index: 3,
          child: GlassCard(
            child: Column(
              children: [
                row(Icons.qr_code_2_rounded, context.tr('بارکد', 'Barcode'), p.barcode),
                row(Icons.tag_rounded, context.tr('کد کالا / SKU', 'Code / SKU'), p.productCode),
                row(Icons.category_rounded, context.tr('دسته‌بندی', 'Category'),
                    p.categoryName == null ? null : DefaultCategories.displayName(p.categoryName!, fa)),
                if (s.salesModuleEnabled) ...[
                  row(Icons.shopping_cart_rounded, context.tr('قیمت خرید', 'Purchase price'),
                      p.purchasePrice > 0 ? Fmt.price(p.purchasePrice) : null),
                  row(Icons.trending_up_rounded, context.tr('سود هر واحد', 'Margin per unit'),
                      margin == null ? null : Fmt.price(margin), color: margin != null && margin < 0 ? mz.error : mz.success),
                  row(Icons.inventory_rounded, context.tr('موجودی', 'Stock'),
                      '${Fmt.qty(p.stock)} ${ProductUnits.label(p.unit, fa)}', color: p.isLowStock ? mz.warning : null),
                  row(Icons.low_priority_rounded, context.tr('حداقل موجودی', 'Minimum stock'), p.minStock > 0 ? Fmt.qty(p.minStock) : null),
                ],
                row(Icons.local_shipping_rounded, context.tr('تأمین‌کننده', 'Supplier'), p.supplier),
                row(Icons.event_rounded, context.tr('تاریخ ثبت', 'Registered'), Fmt.date(p.createdAt, withTime: true)),
                row(Icons.update_rounded, context.tr('آخرین ویرایش', 'Last edit'), Fmt.date(p.updatedAt, withTime: true)),
              ],
            ),
          ),
        ),
        if (p.description.isNotEmpty) ...[
          const SizedBox(height: 12),
          FadeSlideIn(
            index: 4,
            child: GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.tr('توضیحات', 'Description'), style: context.tt.titleSmall?.copyWith(color: mz.neon, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  SelectableText(p.description, style: context.tt.bodyLarge),
                ],
              ),
            ),
          ),
        ],
        if (history.isNotEmpty) ...[
          SectionTitle(context.tr('تاریخچه قیمت', 'Price history')),
          GlassCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                for (final h in history.take(10))
                  ListTile(
                    dense: true,
                    leading: Icon(h.newPrice >= h.oldPrice ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                        color: h.newPrice >= h.oldPrice ? mz.warning : mz.success),
                    title: Text('${Fmt.price(h.oldPrice, withCurrency: false)} → ${Fmt.price(h.newPrice)}'),
                    subtitle: Text(
                        '${h.kind == 'purchase' ? context.tr('قیمت خرید', 'Purchase price') : context.tr('قیمت فروش', 'Sale price')} • ${Fmt.date(h.changedAt, withTime: true)}'),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => handleProductAction(context, ref, p, ProductAction.edit),
                icon: const Icon(Icons.edit_rounded),
                label: Text(context.tr('ویرایش', 'Edit')),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => shareProduct(context, ref, p),
                icon: const Icon(Icons.share_rounded),
                label: Text(context.tr('اشتراک', 'Share')),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: mz.error, side: BorderSide(color: mz.error.withValues(alpha: 0.6))),
                onPressed: () async {
                  final ok = await deleteProductFlow(context, ref, p);
                  if (ok) onDeleted?.call();
                },
                icon: const Icon(Icons.delete_rounded),
                label: Text(context.tr('حذف', 'Delete')),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => handleProductAction(context, ref, p, ProductAction.addToCart),
                icon: const Icon(Icons.point_of_sale_rounded),
                label: Text(context.tr('افزودن به صندوق', 'Add to POS')),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => handleProductAction(context, ref, p, ProductAction.addToPurchase),
                icon: const Icon(Icons.add_shopping_cart_rounded),
                label: Text(context.tr('ثبت خرید', 'Purchase')),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
