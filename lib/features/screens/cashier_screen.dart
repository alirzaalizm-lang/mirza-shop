import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/lang.dart';
import '../../core/models/product.dart';
import '../../core/providers/providers.dart';
import '../animations/animations.dart';
import '../themes/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/product_showcase.dart';
import 'app_shell.dart';
import 'product_form_screen.dart';
import 'scanner_screen.dart';

/// Cashier Mode (spec §11.4): a simple, large page that shows the scanned
/// product's name, price and photo very clearly, with a quick scan button.
/// Barcodes from USB readers (keyboard input) and from a connected phone are
/// displayed too.
class CashierScreen extends ConsumerStatefulWidget {
  const CashierScreen({super.key});
  @override
  ConsumerState<CashierScreen> createState() => _CashierScreenState();
}

class _CashierScreenState extends ConsumerState<CashierScreen> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  String? _code;
  Product? _product;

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
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _show(String code) {
    final c = code.trim();
    if (c.isEmpty) return;
    final services = ref.read(servicesProvider);
    final p = services.products.findByBarcode(c);
    if (p != null) services.products.incrementViews(p.id!);
    scanFeedback(ref, success: p != null);
    setState(() {
      _code = c;
      _product = p;
    });
    _input.clear();
    _focus.requestFocus();
  }

  Future<void> _scan() async {
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const ScannerScreen(mode: ScanMode.pick)),
    );
    if (code != null) _show(code);
  }

  @override
  Widget build(BuildContext context) {
    final mz = context.mz;
    final s = ref.watch(settingsProvider);
    ref.watch(dataVersionProvider);

    // Phone scans arriving while this page is open.
    ref.listen<RemoteScan?>(remoteScanProvider, (prev, next) {
      if (next != null && next != prev) {
        setState(() {
          _code = next.code;
          _product = next.product;
        });
      }
    });

    final product = _product == null ? null : ref.read(servicesProvider).products.getById(_product!.id!) ?? _product;

    Widget body;
    if (_code == null) {
      body = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          NeonPulse(child: Icon(Icons.qr_code_scanner_rounded, size: 120, color: mz.neon)),
          const SizedBox(height: 20),
          Text(context.tr('بارکد کالا را اسکن کنید', 'Scan a product barcode'),
              style: context.tt.headlineSmall?.copyWith(fontWeight: FontWeight.w800), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(
            context.tr('دوربین، بارکدخوان USB یا گوشی متصل', 'Camera, USB barcode reader or a connected phone'),
            style: context.tt.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ],
      );
    } else if (product != null) {
      body = ProductShowcase(
        key: ValueKey('cash_${product.id}_$_code'),
        product: product,
        huge: true,
        actions: [
          if (s.salesModuleEnabled)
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
        key: ValueKey('nf_$_code'),
        code: _code!,
        huge: true,
        onRegister: () async {
          final saved = await showQuickAddSheet(context, barcode: _code);
          if (saved != null && mounted) {
            setState(() => _product = saved);
          }
        },
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('حالت صندوق‌دار', 'Cashier mode')),
        actions: [
          if (_code != null)
            IconButton(
              tooltip: context.tr('پاک کردن', 'Clear'),
              icon: const Icon(Icons.clear_all_rounded),
              onPressed: () => setState(() {
                _code = null;
                _product = null;
              }),
            ),
        ],
      ),
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 900),
                      child: AnimatedSwitcher(duration: mz.medium, child: body),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _input,
                        focusNode: _focus,
                        autofocus: Platform.isWindows,
                        onSubmitted: _show,
                        textInputAction: TextInputAction.search,
                        style: const TextStyle(fontSize: 18),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.keyboard_rounded),
                          hintText: context.tr('بارکد (بارکدخوان USB یا تایپ + Enter)', 'Barcode (USB reader or type + Enter)'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      height: 64,
                      child: FilledButton.icon(
                        onPressed: _scan,
                        style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 28)),
                        icon: const Icon(Icons.qr_code_scanner_rounded, size: 30),
                        label: Text(context.tr('اسکن سریع', 'Quick scan'), style: const TextStyle(fontSize: 18)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
