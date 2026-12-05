import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/l10n/lang.dart';
import '../../core/models/category.dart';
import '../../core/models/product.dart';
import '../../core/providers/providers.dart';
import '../../core/services/logging_service.dart';
import '../../core/utils/formatters.dart';
import '../widgets/common.dart';
import '../widgets/product_card.dart';
import 'product_details_screen.dart';
import 'product_form_screen.dart';

/// Store Protection Mode (spec §27.10): important changes require the
/// manager password. Returns true when the operation may continue.
Future<bool> requireManager(BuildContext context, WidgetRef ref, {bool always = false}) async {
  final s = ref.read(settingsProvider);
  if (!always && !s.storeProtectionMode) return true;
  if (!s.hasManagerPassword) {
    if (always) {
      showToast(context, context.tr('ابتدا رمز مدیر را در تنظیمات امنیت تعیین کنید.', 'Set a manager password in Security settings first.'),
          kind: ToastKind.warning);
      return false;
    }
    return true;
  }
  final pw = await askSecret(context,
      title: context.tr('رمز مدیر', 'Manager password'),
      message: context.tr('این عملیات نیاز به رمز مدیر دارد.', 'This operation requires the manager password.'),
      minLength: 1);
  if (pw == null) return false;
  final ok = ref.read(servicesProvider).security.verify(pw, s.managerHash, s.managerSalt);
  if (!ok && context.mounted) {
    showToast(context, context.tr('رمز اشتباه است.', 'Wrong password.'), kind: ToastKind.error);
  }
  return ok;
}

String productShareText(Product p, bool fa) {
  final b = StringBuffer()
    ..writeln(p.name)
    ..writeln('${fa ? 'قیمت' : 'Price'}: ${Fmt.price(p.price)}');
  if (p.categoryName != null) b.writeln('${fa ? 'دسته‌بندی' : 'Category'}: ${DefaultCategories.displayName(p.categoryName!, fa)}');
  if (p.barcode != null) b.writeln('${fa ? 'بارکد' : 'Barcode'}: ${p.barcode}');
  if (p.productCode != null) b.writeln('${fa ? 'کد کالا' : 'SKU'}: ${p.productCode}');
  if (p.description.isNotEmpty) b.writeln(p.description);
  b.write('— Mirza Shop');
  return b.toString();
}

Future<void> openProductDetails(BuildContext context, Product p) async {
  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProductDetailsScreen(productId: p.id!)));
}

Future<void> openProductForm(BuildContext context, {Product? product, String? barcode}) async {
  await Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => ProductFormScreen(product: product, initialBarcode: barcode),
  ));
}

/// Moves a product to the Recycle Bin after confirmation (spec §3.11, §27.4).
Future<bool> deleteProductFlow(BuildContext context, WidgetRef ref, Product p) async {
  final ok = await confirmDialog(
    context,
    title: context.tr('حذف محصول', 'Delete product'),
    message: context.tr('آیا از حذف این محصول مطمئن هستید؟\n«${p.name}»\n(به سطل بازیافت منتقل می‌شود)',
        'Are you sure you want to delete this product?\n“${p.name}”\n(it moves to the Recycle Bin)'),
    confirmText: context.tr('حذف', 'Delete'),
    danger: true,
    icon: Icons.delete_outline_rounded,
  );
  if (!ok || !context.mounted) return false;
  if (!await requireManager(context, ref)) return false;
  try {
    final services = ref.read(servicesProvider);
    services.products.softDelete(p.id!);
    ref.read(dataVersionProvider.notifier).bump();
    if (context.mounted) {
      showToast(
        context,
        context.tr('محصول به سطل بازیافت منتقل شد.', 'Product moved to the Recycle Bin.'),
        action: SnackBarAction(
          label: context.tr('بازگردانی', 'Undo'),
          onPressed: () {
            services.products.restore(p.id!);
            ref.read(dataVersionProvider.notifier).bump();
          },
        ),
      );
    }
    return true;
  } catch (e, st) {
    LoggingService.instance.error('product.delete', e, st);
    if (context.mounted) {
      showToast(context, context.tr('مشکلی پیش آمد. لطفاً دوباره تلاش کنید.', 'A problem occurred. Please try again.'),
          kind: ToastKind.error);
    }
    return false;
  }
}

Future<void> shareProduct(BuildContext context, WidgetRef ref, Product p) async {
  final fa = context.isFa;
  try {
    final text = productShareText(p, fa);
    final img = ref.read(servicesProvider).paths.resolveImage(p.imagePath);
    if (img != null && File(img).existsSync()) {
      await Share.shareXFiles([XFile(img)], text: text, subject: p.name);
    } else {
      await Share.share(text, subject: p.name);
    }
  } catch (e) {
    await Clipboard.setData(ClipboardData(text: productShareText(p, fa)));
    if (context.mounted) {
      showToast(context, context.tr('اطلاعات محصول کپی شد.', 'Product information copied.'), kind: ToastKind.info);
    }
  }
}

/// Central handler for product actions coming from menus & gestures.
Future<void> handleProductAction(BuildContext context, WidgetRef ref, Product p, ProductAction a) async {
  switch (a) {
    case ProductAction.view:
      await openProductDetails(context, p);
    case ProductAction.edit:
      if (!await requireManager(context, ref)) return;
      if (context.mounted) await openProductForm(context, product: p);
    case ProductAction.delete:
      await deleteProductFlow(context, ref, p);
    case ProductAction.copy:
      await Clipboard.setData(ClipboardData(text: productShareText(p, context.isFa)));
      if (context.mounted) showToast(context, context.tr('اطلاعات محصول کپی شد.', 'Product information copied.'), kind: ToastKind.info);
    case ProductAction.share:
      await shareProduct(context, ref, p);
    case ProductAction.addToCart:
      ref.read(cartProvider.notifier).addProduct(p, purchase: false);
      showToast(context, context.tr('به سبد فروش اضافه شد: ${p.name}', 'Added to POS cart: ${p.name}'), kind: ToastKind.info);
    case ProductAction.addToPurchase:
      ref.read(purchaseCartProvider.notifier).addProduct(p, purchase: true);
      showToast(context, context.tr('به لیست خرید اضافه شد: ${p.name}', 'Added to purchase list: ${p.name}'), kind: ToastKind.info);
  }
}
