import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/lang.dart';
import '../../core/providers/providers.dart';
import '../../core/repositories/commerce_repository.dart';
import '../../core/services/logging_service.dart';
import '../../core/utils/formatters.dart';
import '../widgets/cart_editor.dart';
import '../widgets/common.dart';

/// Point of Sale (Pro §4): cart, quantities, swipe to delete, instant total,
/// item count and final registration of the sale.
class PosScreen extends ConsumerWidget {
  const PosScreen({super.key});

  Future<void> _finalize(BuildContext context, WidgetRef ref) async {
    final lines = ref.read(cartProvider);
    if (lines.isEmpty) return;
    final total = ref.read(cartProvider.notifier).total;
    final ok = await confirmDialog(
      context,
      title: context.tr('ثبت نهایی فروش', 'Finalize sale'),
      message: '${context.tr('مبلغ کل', 'Total')}: ${Fmt.price(total)}',
      confirmText: context.tr('ثبت فروش', 'Register sale'),
      icon: Icons.point_of_sale_rounded,
    );
    if (!ok || !context.mounted) return;
    try {
      ref.read(servicesProvider).commerce.finalizeSale(lines);
      ref.read(cartProvider.notifier).clear();
      ref.read(dataVersionProvider.notifier).bump();
      Haptics.success();
      if (context.mounted) showToast(context, context.tr('فروش با موفقیت ثبت شد ✓', 'Sale registered successfully ✓'));
    } on CommerceException {
      if (context.mounted) showToast(context, context.tr('سبد خرید معتبر نیست.', 'The cart is not valid.'), kind: ToastKind.error);
    } catch (e, st) {
      LoggingService.instance.error('pos.finalize', e, st);
      if (context.mounted) {
        showToast(context, context.tr('مشکلی پیش آمد. لطفاً دوباره تلاش کنید.', 'A problem occurred. Please try again.'), kind: ToastKind.error);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lines = ref.watch(cartProvider);
    final n = ref.read(cartProvider.notifier);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(context.tr('صندوق فروش', 'Point of sale'))),
      body: CartEditor(
        purchase: false,
        footer: CartTotalsBar(
          itemsCount: lines.length,
          units: n.itemCount,
          total: n.total,
          buttonText: context.tr('ثبت نهایی فروش', 'Finalize sale'),
          onConfirm: lines.isEmpty ? null : () => _finalize(context, ref),
          onClear: lines.isEmpty
              ? null
              : () async {
                  final ok = await confirmDialog(context,
                      title: context.tr('خالی کردن سبد', 'Clear cart'),
                      message: context.tr('همه اقلام سبد حذف شوند؟', 'Remove all items from the cart?'),
                      danger: true);
                  if (ok) n.clear();
                },
        ),
      ),
    );
  }
}
