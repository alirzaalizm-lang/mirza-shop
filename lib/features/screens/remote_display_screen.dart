import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/lang.dart';
import '../../core/providers/providers.dart';
import '../../core/utils/formatters.dart';
import '../animations/animations.dart';
import '../themes/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/product_showcase.dart';
import 'app_shell.dart';
import 'product_actions.dart';
import 'product_form_screen.dart';

/// Large, readable display on the computer for barcodes scanned with the
/// phone (spec §6.8, §11.5–11.6).
class RemoteDisplayScreen extends ConsumerStatefulWidget {
  const RemoteDisplayScreen({super.key});
  @override
  ConsumerState<RemoteDisplayScreen> createState() => _RemoteDisplayScreenState();
}

class _RemoteDisplayScreenState extends ConsumerState<RemoteDisplayScreen> {
  late final StateController<int> _viewers;

  @override
  void initState() {
    super.initState();
    _viewers = ref.read(remoteViewerOpenProvider.notifier);
    Future.microtask(() {
      if (_viewers.mounted) _viewers.state++;
    });
  }

  @override
  void dispose() {
    final v = _viewers;
    Future.microtask(() {
      if (v.mounted) v.state = (v.state - 1).clamp(0, 1 << 20);
    });
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scan = ref.watch(remoteScanProvider);
    ref.watch(dataVersionProvider);
    final mz = context.mz;
    final product = scan?.product == null ? null : ref.read(servicesProvider).products.getById(scan!.product!.id!);

    Widget body;
    if (scan == null) {
      body = Column(mainAxisSize: MainAxisSize.min, children: [
        NeonPulse(child: Icon(Icons.phonelink_ring_rounded, size: 110, color: mz.neon)),
        const SizedBox(height: 16),
        Text(context.tr('منتظر اسکن از گوشی...', 'Waiting for a scan from the phone...'), style: context.tt.headlineSmall),
      ]);
    } else if (product != null) {
      body = ProductShowcase(
        key: ValueKey('rd_${product.id}_${scan.at.microsecondsSinceEpoch}'),
        product: product,
        huge: true,
        actions: [
          OutlinedButton.icon(
            onPressed: () => openProductForm(context, product: product),
            icon: const Icon(Icons.edit_rounded),
            label: Text(context.tr('ویرایش', 'Edit')),
          ),
          if (ref.read(settingsProvider).salesModuleEnabled)
            FilledButton.icon(
              onPressed: () {
                ref.read(cartProvider.notifier).addProduct(product, purchase: false);
                showToast(context, context.tr('به سبد فروش اضافه شد', 'Added to the sales cart'));
              },
              icon: const Icon(Icons.add_shopping_cart_rounded),
              label: Text(context.tr('افزودن به سبد', 'Add to cart')),
            ),
        ],
      );
    } else {
      body = NotFoundPanel(
        key: ValueKey('rdnf_${scan.code}_${scan.at.microsecondsSinceEpoch}'),
        code: scan.code,
        huge: true,
        onRegister: () async {
          final saved = await showQuickAddSheet(context, barcode: scan.code);
          if (saved != null) {
            ref.read(remoteScanProvider.notifier).state = RemoteScan(scan.code, saved, scan.from, DateTime.now());
          }
        },
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('نمایش اسکن گوشی', 'Phone scan display')),
        actions: [
          if (scan != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 16),
              child: Center(
                child: Text('${scan.from} • ${Fmt.date(scan.at, withTime: true)}', style: context.tt.bodySmall),
              ),
            ),
        ],
      ),
      body: AppBackground(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: AnimatedSwitcher(duration: mz.medium, child: body),
            ),
          ),
        ),
      ),
    );
  }
}
