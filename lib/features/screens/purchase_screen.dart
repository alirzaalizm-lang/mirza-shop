import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/lang.dart';
import '../../core/providers/providers.dart';
import '../../core/repositories/commerce_repository.dart';
import '../../core/services/logging_service.dart';
import '../../core/utils/formatters.dart';
import '../widgets/cart_editor.dart';
import '../widgets/common.dart';

/// Purchase registration / stock in (Pro §5) – fully separate from sales.
/// Stock does not change until «Final purchase registration» is pressed.
class PurchaseScreen extends ConsumerStatefulWidget {
  const PurchaseScreen({super.key});
  @override
  ConsumerState<PurchaseScreen> createState() => _PurchaseScreenState();
}

class _PurchaseScreenState extends ConsumerState<PurchaseScreen> {
  final _supplier = TextEditingController();

  @override
  void dispose() {
    _supplier.dispose();
    super.dispose();
  }

  Future<void> _finalize() async {
    final lines = ref.read(purchaseCartProvider);
    if (lines.isEmpty) return;
    final total = ref.read(purchaseCartProvider.notifier).total;
    final ok = await confirmDialog(
      context,
      title: context.tr('ثبت نهایی خرید', 'Final purchase registration'),
      message: '${context.tr('مبلغ کل خرید', 'Total purchase amount')}: ${Fmt.price(total)}\n'
          '${context.tr('موجودی کالاها به‌روزرسانی می‌شود.', 'Item stock will be updated.')}',
      confirmText: context.tr('ثبت خرید', 'Register purchase'),
      icon: Icons.add_shopping_cart_rounded,
    );
    if (!ok || !mounted) return;
    try {
      ref.read(servicesProvider).commerce.finalizePurchase(
            lines,
            supplier: _supplier.text.trim(),
            recordPriceHistory: ref.read(settingsProvider).priceHistoryEnabled,
          );
      ref.read(purchaseCartProvider.notifier).clear();
      _supplier.clear();
      ref.read(dataVersionProvider.notifier).bump();
      Haptics.success();
      if (mounted) showToast(context, context.tr('خرید ثبت شد و موجودی به‌روزرسانی شد ✓', 'Purchase registered and stock updated ✓'));
    } on CommerceException {
      if (mounted) showToast(context, context.tr('لیست خرید معتبر نیست.', 'The purchase list is not valid.'), kind: ToastKind.error);
    } catch (e, st) {
      LoggingService.instance.error('purchase.finalize', e, st);
      if (mounted) {
        showToast(context, context.tr('مشکلی پیش آمد. لطفاً دوباره تلاش کنید.', 'A problem occurred. Please try again.'), kind: ToastKind.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lines = ref.watch(purchaseCartProvider);
    final n = ref.read(purchaseCartProvider.notifier);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(context.tr('ثبت خرید', 'Purchase registration'))),
      body: CartEditor(
        purchase: true,
        footer: CartTotalsBar(
          itemsCount: lines.length,
          units: n.itemCount,
          total: n.total,
          buttonText: context.tr('ثبت نهایی خرید', 'Final purchase registration'),
          onConfirm: lines.isEmpty ? null : _finalize,
          onClear: lines.isEmpty
              ? null
              : () async {
                  final ok = await confirmDialog(context,
                      title: context.tr('خالی کردن لیست', 'Clear list'),
                      message: context.tr('همه اقلام لیست خرید حذف شوند؟', 'Remove all items from the purchase list?'),
                      danger: true);
                  if (ok) n.clear();
                },
          extra: lines.isEmpty
              ? null
              : TextField(
                  controller: _supplier,
                  decoration: InputDecoration(
                    isDense: true,
                    prefixIcon: const Icon(Icons.local_shipping_rounded),
                    labelText: context.tr('تأمین‌کننده (اختیاری)', 'Supplier (optional)'),
                  ),
                ),
        ),
      ),
    );
  }
}
