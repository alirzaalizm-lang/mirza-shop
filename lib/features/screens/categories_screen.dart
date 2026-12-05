import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/lang.dart';
import '../../core/models/category.dart';
import '../../core/providers/providers.dart';
import '../../core/repositories/category_repository.dart';
import '../../core/repositories/product_repository.dart';
import '../../core/utils/formatters.dart';
import '../themes/app_theme.dart';
import '../widgets/category_icons.dart';
import '../widgets/common.dart';
import 'product_actions.dart';
import 'product_form_screen.dart';

/// Category management (spec §3.3, §18.3): 23 default categories plus
/// custom ones with name, icon and colour.
class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  Future<void> _delete(BuildContext context, WidgetRef ref, Category c) async {
    if (!await requireManager(context, ref)) return;
    if (!context.mounted) return;
    final ok = await confirmDialog(
      context,
      title: context.tr('حذف دسته‌بندی', 'Delete category'),
      message: context.tr('کالاهای این دسته به «سایر» منتقل می‌شوند. ادامه می‌دهید؟',
          'Products of this category will move to «Other». Continue?'),
      danger: true,
      icon: Icons.delete_rounded,
    );
    if (!ok || !context.mounted) return;
    try {
      ref.read(servicesProvider).categories.delete(c.id!);
      ref.read(dataVersionProvider.notifier).bump();
      showToast(context, context.tr('دسته‌بندی حذف شد', 'Category deleted'));
    } on CategoryException {
      showToast(context, context.tr('این دسته‌بندی قابل حذف نیست.', 'This category cannot be deleted.'), kind: ToastKind.error);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(categoriesProvider);
    final fa = context.isFa;
    final wide = MediaQuery.sizeOf(context).width > 700;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('دسته‌بندی‌ها', 'Categories'))),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_cat',
        onPressed: () async {
          final c = await showCategoryEditor(context, ref);
          if (c != null && context.mounted) showToast(context, context.tr('دسته‌بندی ذخیره شد ✓', 'Category saved ✓'));
        },
        icon: const Icon(Icons.add_rounded),
        label: Text(context.tr('دسته‌بندی جدید', 'New category')),
      ),
      body: AppBackground(
        child: GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: wide ? 360 : 600,
            mainAxisExtent: 76,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
          ),
          itemCount: cats.length,
          itemBuilder: (context, i) {
            final c = cats[i];
            final color = Color(c.color);
            return GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              onTap: () {
                ref.read(productQueryProvider.notifier).state = ProductQuery(categoryId: c.id);
                Navigator.of(context).popUntil((r) => r.isFirst);
              },
              child: Row(children: [
                CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.18),
                  child: Icon(CategoryIcons.of(c.icon), color: color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(DefaultCategories.displayName(c.name, fa),
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                      Text('${Fmt.number(c.productCount)} ${context.tr('کالا', 'items')}${c.isDefault ? ' • ${context.tr('پیش‌فرض', 'default')}' : ''}',
                          style: context.tt.bodySmall),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: context.tr('ویرایش', 'Edit'),
                  icon: Icon(Icons.edit_rounded, color: context.mz.neon),
                  onPressed: () => showCategoryEditor(context, ref, category: c),
                ),
                if (c.name != DefaultCategories.otherFa)
                  IconButton(
                    tooltip: context.tr('حذف', 'Delete'),
                    icon: Icon(Icons.delete_outline_rounded, color: context.mz.error),
                    onPressed: () => _delete(context, ref, c),
                  ),
              ]),
            );
          },
        ),
      ),
    );
  }
}
