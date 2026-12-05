import 'package:flutter/material.dart';

import '../../core/l10n/lang.dart';
import '../../core/models/category.dart';
import '../../core/models/product.dart';
import '../../core/utils/formatters.dart';
import '../animations/animations.dart';
import '../themes/app_theme.dart';
import 'common.dart';

/// Large product presentation after a scan (spec §2.9, §6.4, §6.9, §11.8):
/// photo, name, price, category, description. [huge] is designed to be
/// readable from several metres (computer / cashier screen).
class ProductShowcase extends StatelessWidget {
  final Product product;
  final bool huge;
  final List<Widget> actions;
  const ProductShowcase({super.key, required this.product, this.huge = false, this.actions = const []});

  @override
  Widget build(BuildContext context) {
    final p = product;
    final mz = context.mz;
    final fa = context.isFa;
    final wide = MediaQuery.sizeOf(context).width > 820;
    final imgSize = huge ? (wide ? 340.0 : 220.0) : 120.0;
    final image = Hero(
      tag: 'show_${p.id}',
      child: Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), boxShadow: mz.glowShadow(1.2)),
        child: ProductImage(
          path: p.imagePath,
          size: imgSize,
          radius: 28,
          categoryIcon: p.categoryIcon,
          categoryColor: p.categoryColor,
        ),
      ),
    );
    final info = Column(
      crossAxisAlignment: wide && huge ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          p.name,
          textAlign: wide && huge ? TextAlign.start : TextAlign.center,
          style: (huge ? context.tt.displaySmall : context.tt.headlineSmall)?.copyWith(fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 10),
        NeonPulse(
          radius: 22,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: huge ? 28 : 18, vertical: huge ? 12 : 8),
            decoration: BoxDecoration(
              color: mz.neon.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: mz.neon.withValues(alpha: 0.7), width: 1.5),
            ),
            child: Text(
              Fmt.price(p.price),
              style: (huge ? context.tt.displayMedium : context.tt.headlineMedium)
                  ?.copyWith(fontWeight: FontWeight.w900, color: mz.neon),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 6,
          children: [
            if (p.categoryName != null)
              Chip(
                avatar: Icon(Icons.category_rounded, size: 18, color: mz.neon),
                label: Text(DefaultCategories.displayName(p.categoryName!, fa),
                    style: huge ? context.tt.titleMedium : null),
              ),
            if (p.barcode != null)
              Chip(
                avatar: const Icon(Icons.qr_code_2_rounded, size: 18),
                label: Text(p.barcode!, style: huge ? context.tt.titleMedium : null),
              ),
            Chip(
              avatar: Icon(Icons.inventory_rounded, size: 18, color: p.isLowStock ? mz.warning : null),
              label: Text('${context.tr('موجودی', 'Stock')}: ${Fmt.qty(p.stock)}',
                  style: (huge ? context.tt.titleMedium : null)?.copyWith(color: p.isLowStock ? mz.warning : null)),
            ),
          ],
        ),
        if (p.description.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            p.description,
            textAlign: wide && huge ? TextAlign.start : TextAlign.center,
            maxLines: huge ? 4 : 3,
            overflow: TextOverflow.ellipsis,
            style: (huge ? context.tt.titleLarge : context.tt.bodyLarge)
                ?.copyWith(color: context.cs.onSurface.withValues(alpha: 0.75)),
          ),
        ],
        if (actions.isNotEmpty) ...[
          const SizedBox(height: 14),
          Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 10, children: actions),
        ],
      ],
    );
    if (wide && huge) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [image, const SizedBox(width: 40), Flexible(child: info)],
      );
    }
    return Column(mainAxisSize: MainAxisSize.min, children: [image, const SizedBox(height: 16), info]);
  }
}

/// «This product has not been registered yet» + register button (spec §6.4).
class NotFoundPanel extends StatelessWidget {
  final String code;
  final VoidCallback? onRegister;
  final bool huge;
  const NotFoundPanel({super.key, required this.code, this.onRegister, this.huge = false});

  @override
  Widget build(BuildContext context) {
    final mz = context.mz;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.search_off_rounded, size: huge ? 96 : 56, color: mz.warning),
        const SizedBox(height: 12),
        Text(
          context.tr('این محصول هنوز ثبت نشده است', 'This product has not been registered yet'),
          textAlign: TextAlign.center,
          style: (huge ? context.tt.headlineMedium : context.tt.titleLarge)?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(code, style: (huge ? context.tt.titleLarge : context.tt.titleMedium)?.copyWith(color: mz.neon)),
        if (onRegister != null) ...[
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onRegister,
            icon: const Icon(Icons.add_rounded),
            label: Text(context.tr('ثبت محصول جدید', 'Register new product')),
          ),
        ],
      ],
    );
  }
}
