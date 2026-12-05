import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/lang.dart';
import '../../core/models/product.dart';
import '../../core/providers/providers.dart';
import '../../core/repositories/product_repository.dart';
import '../../core/utils/formatters.dart';
import '../themes/app_theme.dart';
import '../widgets/common.dart';
import 'product_actions.dart';

/// Recycle Bin (spec §27.4): deleted products are kept here and can be
/// restored or permanently removed.
class RecycleBinScreen extends ConsumerWidget {
  const RecycleBinScreen({super.key});

  void _restore(BuildContext context, WidgetRef ref, Product p) {
    try {
      ref.read(servicesProvider).products.restore(p.id!);
      ref.read(dataVersionProvider.notifier).bump();
      showToast(context, context.tr('محصول بازگردانی شد ✓', 'Product restored ✓'));
    } on ProductValidationException {
      showToast(
          context,
          context.tr('بارکد یا کد این محصول اکنون برای کالای دیگری ثبت شده است؛ پس از بازگردانی آن را بررسی کنید.',
              'Its barcode/SKU is now used by another product; review it after restoring.'),
          kind: ToastKind.warning);
    }
  }

  Future<void> _deleteForever(BuildContext context, WidgetRef ref, Product p) async {
    if (!await requireManager(context, ref)) return;
    if (!context.mounted) return;
    final ok = await confirmDialog(
      context,
      title: context.tr('حذف دائمی', 'Delete permanently'),
      message: context.tr('«${p.name}» برای همیشه حذف شود؟ این کار قابل بازگشت نیست.', 'Delete «${p.name}» forever? This cannot be undone.'),
      danger: true,
      icon: Icons.delete_forever_rounded,
    );
    if (!ok) return;
    final services = ref.read(servicesProvider);
    final img = services.products.deletePermanently(p.id!);
    await services.images.delete(img);
    ref.read(dataVersionProvider.notifier).bump();
    if (context.mounted) showToast(context, context.tr('حذف شد', 'Deleted'), kind: ToastKind.info);
  }

  Future<void> _empty(BuildContext context, WidgetRef ref) async {
    if (!await requireManager(context, ref)) return;
    if (!context.mounted) return;
    final ok = await confirmDialog(
      context,
      title: context.tr('خالی کردن سطل بازیافت', 'Empty Recycle Bin'),
      message: context.tr('همه محصولات حذف‌شده برای همیشه پاک شوند؟', 'Permanently erase all deleted products?'),
      danger: true,
      icon: Icons.delete_sweep_rounded,
    );
    if (!ok) return;
    final services = ref.read(servicesProvider);
    final imgs = services.products.emptyRecycleBin();
    for (final i in imgs) {
      await services.images.delete(i);
    }
    ref.read(dataVersionProvider.notifier).bump();
    if (context.mounted) showToast(context, context.tr('سطل بازیافت خالی شد', 'Recycle Bin emptied'), kind: ToastKind.info);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(deletedProductsProvider);
    final mz = context.mz;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('سطل بازیافت', 'Recycle Bin')),
        actions: [
          if (items.isNotEmpty)
            IconButton(
              tooltip: context.tr('خالی کردن', 'Empty'),
              icon: Icon(Icons.delete_sweep_rounded, color: mz.error),
              onPressed: () => _empty(context, ref),
            ),
        ],
      ),
      body: AppBackground(
        child: items.isEmpty
            ? EmptyState(
                icon: Icons.delete_outline_rounded,
                title: context.tr('سطل بازیافت خالی است', 'The Recycle Bin is empty'),
                subtitle: context.tr('محصولات حذف‌شده اینجا نگهداری می‌شوند و قابل بازگردانی هستند.',
                    'Deleted products are kept here and can be restored.'),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final p = items[i];
                  return GlassCard(
                    padding: const EdgeInsets.all(10),
                    child: Row(children: [
                      ProductImage(path: p.imagePath, size: 52, categoryIcon: p.categoryIcon, categoryColor: p.categoryColor),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(p.name, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                          Text(Fmt.price(p.price), style: context.tt.bodySmall?.copyWith(color: mz.neon)),
                          if (p.deletedAt != null)
                            Text('${context.tr('حذف در', 'Deleted')}: ${Fmt.date(p.deletedAt!, withTime: true)}', style: context.tt.bodySmall),
                        ]),
                      ),
                      IconButton(
                        tooltip: context.tr('بازگردانی', 'Restore'),
                        icon: Icon(Icons.restore_from_trash_rounded, color: mz.success),
                        onPressed: () => _restore(context, ref, p),
                      ),
                      IconButton(
                        tooltip: context.tr('حذف دائمی', 'Delete permanently'),
                        icon: Icon(Icons.delete_forever_rounded, color: mz.error),
                        onPressed: () => _deleteForever(context, ref, p),
                      ),
                    ]),
                  );
                },
              ),
      ),
    );
  }
}
