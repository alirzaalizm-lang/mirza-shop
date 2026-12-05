import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/l10n/lang.dart';
import '../../core/models/product.dart';
import '../../core/providers/providers.dart';
import '../../core/services/link_service.dart';
import '../../core/utils/formatters.dart';
import '../themes/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/product_showcase.dart';
import 'product_actions.dart';
import 'product_form_screen.dart';

/// What happens with a scanned code.
enum ScanMode {
  /// Show product information (home page second mode – spec §2.9, §6.4).
  lookup,

  /// Return the code to the caller (product form – spec §6.3).
  pick,

  /// Add to the point-of-sale cart (Pro §4, §6).
  pos,

  /// Add to the purchase registration list (Pro §5).
  purchase,

  /// Phone used as a wireless scanner for the computer (spec §6.7–6.8).
  remote,
}

bool get cameraScanSupported => Platform.isAndroid || Platform.isIOS || Platform.isMacOS;

/// Plays the scan feedback configured in settings (spec §12.9, §12.10).
void scanFeedback(WidgetRef ref, {bool success = true}) {
  final s = ref.read(settingsProvider);
  if (s.scanSound && !s.soundMuted) {
    SystemSound.play(Platform.isWindows ? SystemSoundType.alert : SystemSoundType.click);
  }
  if (s.scanVibrate && s.hapticsEnabled) {
    if (success) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.heavyImpact();
    }
  }
}

/// Barcode scan page (spec §6.2, §17.5): live camera, neon frame, moving
/// scan line, flashlight, back button; single & continuous scanning.
/// On Windows (no camera plugin) it accepts USB barcode readers / typing.
class ScannerScreen extends ConsumerStatefulWidget {
  final ScanMode mode;
  final bool? continuous;
  const ScannerScreen({super.key, this.mode = ScanMode.lookup, this.continuous});

  /// How many «scan & send to computer» scanners are open (so the computer's
  /// «open scanner» command never stacks a second one).
  static int remoteOpen = 0;

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen> with SingleTickerProviderStateMixin {
  MobileScannerController? _controller;
  late final AnimationController _line = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));
  final _manual = TextEditingController();
  final _manualFocus = FocusNode();
  StreamSubscription<LinkEvent>? _linkSub;

  late bool _continuous;
  bool _torch = false;
  String? _lastCode;
  DateTime _lastAt = DateTime.fromMillisecondsSinceEpoch(0);
  Product? _found;
  String? _notFoundCode;
  bool _handled = false;
  int _count = 0;
  Map<String, Object?>? _remoteProduct;
  String? _remoteCode;
  bool _remoteWaiting = false;

  @override
  void initState() {
    super.initState();
    final s = ref.read(settingsProvider);
    _continuous = widget.continuous ?? (widget.mode == ScanMode.pos || widget.mode == ScanMode.purchase || widget.mode == ScanMode.remote
        ? true
        : s.scannerContinuous);
    if (widget.mode == ScanMode.pick) _continuous = false;
    _torch = s.scannerTorchOnStart;
    if (cameraScanSupported) {
      // «Quick camera» (spec §12.9): lower resolution + faster detection so
      // the camera opens and reads codes immediately.
      _controller = MobileScannerController(
        detectionSpeed: DetectionSpeed.normal,
        detectionTimeoutMs: s.scannerQuickOpen ? 120 : 250,
        cameraResolution: s.scannerQuickOpen ? const Size(1280, 720) : null,
        torchEnabled: _torch,
        formats: const [BarcodeFormat.all],
      );
    }
    _line.repeat(reverse: true);
    if (widget.mode == ScanMode.remote) {
      ScannerScreen.remoteOpen++;
      _linkSub = ref.read(linkProvider).events.listen((e) {
        if (e is LinkResultEvent && mounted) {
          setState(() {
            _remoteWaiting = false;
            _remoteCode = e.code;
            _remoteProduct = e.product;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    if (widget.mode == ScanMode.remote) ScannerScreen.remoteOpen--;
    _linkSub?.cancel();
    _line.dispose();
    _controller?.dispose();
    _manual.dispose();
    _manualFocus.dispose();
    super.dispose();
  }

  void _onCode(String raw) {
    final code = raw.trim();
    if (code.isEmpty) return;
    final now = DateTime.now();
    // Ignore the same code read again within 1.5 s (continuous scanning).
    if (code == _lastCode && now.difference(_lastAt).inMilliseconds < 1500) return;
    if (!_continuous && _handled) return;
    _lastCode = code;
    _lastAt = now;
    _handled = true;

    final services = ref.read(servicesProvider);
    switch (widget.mode) {
      case ScanMode.pick:
        scanFeedback(ref);
        Navigator.of(context).pop(code);
        return;
      case ScanMode.remote:
        scanFeedback(ref);
        ref.read(linkProvider).sendScan(code);
        setState(() {
          _count++;
          _remoteWaiting = true;
          _remoteCode = code;
          _remoteProduct = null;
        });
        return;
      case ScanMode.lookup:
      case ScanMode.pos:
      case ScanMode.purchase:
        final p = services.products.findByBarcode(code);
        scanFeedback(ref, success: p != null);
        if (p != null) services.products.incrementViews(p.id!);
        if (p != null && widget.mode == ScanMode.pos) {
          ref.read(cartProvider.notifier).addProduct(p, purchase: false);
        } else if (p != null && widget.mode == ScanMode.purchase) {
          ref.read(purchaseCartProvider.notifier).addProduct(p, purchase: true);
        }
        setState(() {
          _found = p;
          _notFoundCode = p == null ? code : null;
          if (p != null) _count++;
        });
        if (!_continuous && widget.mode != ScanMode.lookup && p != null) {
          Navigator.of(context).pop(code);
        }
    }
  }

  Future<void> _register(String code) async {
    final saved = await showQuickAddSheet(context, barcode: code);
    if (saved == null || !mounted) return;
    setState(() {
      _found = saved;
      _notFoundCode = null;
    });
    if (widget.mode == ScanMode.pos) ref.read(cartProvider.notifier).addProduct(saved, purchase: false);
    if (widget.mode == ScanMode.purchase) ref.read(purchaseCartProvider.notifier).addProduct(saved, purchase: true);
  }

  void _scanAgain() => setState(() {
        _handled = false;
        _found = null;
        _notFoundCode = null;
        _lastCode = null;
      });

  String _title(BuildContext context) => switch (widget.mode) {
        ScanMode.lookup => context.tr('اسکن بارکد', 'Scan barcode'),
        ScanMode.pick => context.tr('اسکن بارکد محصول', 'Scan product barcode'),
        ScanMode.pos => context.tr('اسکن برای فروش', 'Scan to sell'),
        ScanMode.purchase => context.tr('اسکن برای ثبت خرید', 'Scan for purchase'),
        ScanMode.remote => context.tr('اسکنر بی‌سیم کامپیوتر', 'Wireless scanner for PC'),
      };

  @override
  Widget build(BuildContext context) {
    final mz = context.mz;
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        foregroundColor: Colors.white,
        backgroundColor: Colors.black.withValues(alpha: 0.25),
        title: Text(_title(context), style: const TextStyle(color: Colors.white)),
        actions: [
          if (widget.mode != ScanMode.pick)
            IconButton(
              tooltip: context.tr('اسکن پیوسته', 'Continuous scan'),
              onPressed: () => setState(() {
                _continuous = !_continuous;
                _handled = false;
              }),
              icon: Icon(_continuous ? Icons.repeat_on_rounded : Icons.repeat_rounded,
                  color: _continuous ? mz.neon : Colors.white),
            ),
          if (_controller != null)
            IconButton(
              tooltip: context.tr('چراغ قوه', 'Flashlight'),
              onPressed: () async {
                try {
                  await _controller!.toggleTorch();
                  setState(() => _torch = !_torch);
                } catch (_) {
                  if (context.mounted) {
                    showToast(context, context.tr('چراغ قوه در دسترس نیست.', 'Flashlight not available.'), kind: ToastKind.warning);
                  }
                }
              },
              icon: Icon(_torch ? Icons.flash_on_rounded : Icons.flash_off_rounded, color: _torch ? mz.neon : Colors.white),
            ),
          IconButton(
            tooltip: context.tr('ورود دستی', 'Manual entry'),
            onPressed: _manualEntryDialog,
            icon: const Icon(Icons.keyboard_rounded, color: Colors.white),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_controller != null)
            MobileScanner(
              controller: _controller!,
              onDetect: (capture) {
                for (final b in capture.barcodes) {
                  final v = b.rawValue;
                  if (v != null && v.isNotEmpty) {
                    _onCode(v);
                    break;
                  }
                }
              },
              errorBuilder: (context, error, child) => _CameraError(
                message: error.errorCode == MobileScannerErrorCode.permissionDenied
                    ? context.tr('اجازه دسترسی به دوربین داده نشده است.', 'Camera permission was not granted.')
                    : context.tr('دوربین در دسترس نیست.', 'The camera is not available.'),
                onManual: _manualEntryDialog,
              ),
            )
          else
            _UsbReaderInput(controller: _manual, focus: _manualFocus, onSubmit: (v) {
              _onCode(v);
              _manual.clear();
              _manualFocus.requestFocus();
            }),
          if (_controller != null) IgnorePointer(child: _ScanOverlay(line: _line, color: mz.neon)),
          if (_count > 0 && _continuous)
            PositionedDirectional(
              top: MediaQuery.paddingOf(context).top + kToolbarHeight + 12,
              start: 16,
              child: Chip(
                avatar: Icon(Icons.done_all_rounded, color: mz.neon, size: 18),
                label: Text('${Fmt.number(_count)} ${context.tr('اسکن', 'scans')}'),
              ),
            ),
          Align(alignment: Alignment.bottomCenter, child: _resultPanel(context)),
        ],
      ),
    );
  }

  Widget _resultPanel(BuildContext context) {
    final mz = context.mz;
    Widget? child;
    if (widget.mode == ScanMode.remote) {
      final link = ref.watch(linkProvider);
      child = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(children: [
            Icon(Icons.circle, size: 12, color: link.status == LinkStatus.connected ? mz.success : mz.error),
            const SizedBox(width: 8),
            Expanded(
              child: Text(link.status == LinkStatus.connected
                  ? '${context.tr('متصل به', 'Connected to')} ${link.hostName ?? ''}'
                  : context.tr('اتصال برقرار نیست – اسکن‌ها ذخیره و بعداً ارسال می‌شوند.',
                      'Not connected – scans are kept and sent later.')),
            ),
            if (link.pendingCount > 0) Chip(label: Text('${Fmt.number(link.pendingCount)} ${context.tr('در صف', 'queued')}')),
          ]),
          if (_remoteCode != null) ...[
            const SizedBox(height: 10),
            if (_remoteWaiting)
              const LinearProgressIndicator()
            else if (_remoteProduct != null)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${_remoteProduct!['name']}', style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                subtitle: Text(_remoteCode!),
                trailing: Text(Fmt.price((_remoteProduct!['price'] as num?) ?? 0),
                    style: context.tt.titleLarge?.copyWith(color: mz.neon, fontWeight: FontWeight.w900)),
              )
            else
              Text('${context.tr('این محصول هنوز ثبت نشده است', 'This product has not been registered yet')} ($_remoteCode)',
                  style: TextStyle(color: mz.warning)),
          ],
        ],
      );
    } else if (_found != null) {
      final p = _found!;
      child = widget.mode == ScanMode.lookup
          ? ProductShowcase(
              product: p,
              actions: [
                OutlinedButton.icon(
                  onPressed: () => openProductDetails(context, p),
                  icon: const Icon(Icons.open_in_new_rounded),
                  label: Text(context.tr('جزئیات', 'Details')),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    ref.read(cartProvider.notifier).addProduct(p, purchase: false);
                    showToast(context, context.tr('به سبد فروش اضافه شد', 'Added to POS cart'), kind: ToastKind.info);
                  },
                  icon: const Icon(Icons.point_of_sale_rounded),
                  label: Text(context.tr('افزودن به صندوق', 'Add to POS')),
                ),
                if (!_continuous)
                  FilledButton.icon(
                    onPressed: _scanAgain,
                    icon: const Icon(Icons.qr_code_scanner_rounded),
                    label: Text(context.tr('اسکن دوباره', 'Scan again')),
                  ),
              ],
            )
          : ListTile(
              leading: ProductImage(path: p.imagePath, size: 48, categoryIcon: p.categoryIcon, categoryColor: p.categoryColor),
              title: Text(p.name, style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              subtitle: Text(widget.mode == ScanMode.pos
                  ? context.tr('به سبد فروش اضافه شد ✓', 'Added to cart ✓')
                  : context.tr('به لیست خرید اضافه شد ✓', 'Added to purchase list ✓')),
              trailing: Text(Fmt.price(widget.mode == ScanMode.purchase ? p.purchasePrice : p.price),
                  style: context.tt.titleMedium?.copyWith(color: mz.neon, fontWeight: FontWeight.w900)),
            );
    } else if (_notFoundCode != null) {
      child = Column(mainAxisSize: MainAxisSize.min, children: [
        NotFoundPanel(code: _notFoundCode!, onRegister: () => _register(_notFoundCode!)),
        if (!_continuous) TextButton(onPressed: _scanAgain, child: Text(context.tr('اسکن دوباره', 'Scan again'))),
      ]);
    }
    if (widget.mode != ScanMode.lookup && widget.mode != ScanMode.remote && _continuous) {
      final count = widget.mode == ScanMode.pos ? ref.watch(cartProvider).length : ref.watch(purchaseCartProvider).length;
      child = Column(mainAxisSize: MainAxisSize.min, children: [
        if (child != null) child,
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.check_rounded),
          label: Text('${context.tr('تمام', 'Done')} (${Fmt.number(count)})'),
        ),
      ]);
    }
    if (child == null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 40),
        child: Text(
          cameraScanSupported
              ? context.tr('بارکد را داخل کادر قرار دهید', 'Place the barcode inside the frame')
              : '',
          style: const TextStyle(color: Colors.white70, fontSize: 16),
        ),
      );
    }
    return SafeArea(
      child: AnimatedSwitcher(
        duration: mz.fast,
        transitionBuilder: (c, a) => FadeTransition(
          opacity: a,
          child: SlideTransition(position: Tween(begin: const Offset(0, 0.2), end: Offset.zero).animate(a), child: c),
        ),
        child: Container(
          key: ValueKey('${_found?.id}_${_notFoundCode}_$_remoteCode$_remoteWaiting'),
          margin: const EdgeInsets.all(12),
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.62, maxWidth: 640),
          child: GlassCard(
            neonBorder: true,
            padding: const EdgeInsets.all(16),
            child: SingleChildScrollView(child: child),
          ),
        ),
      ),
    );
  }

  Future<void> _manualEntryDialog() async {
    final c = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('ورود دستی بارکد', 'Enter barcode manually')),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: TextInputType.text,
          decoration: InputDecoration(prefixIcon: const Icon(Icons.qr_code_2_rounded), labelText: ctx.tr('بارکد', 'Barcode')),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('انصراف', 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: Text(ctx.tr('تأیید', 'OK'))),
        ],
      ),
    );
    if (code != null && code.trim().isNotEmpty && mounted) {
      _lastCode = null;
      _handled = false;
      _onCode(code);
    }
  }
}

class _CameraError extends StatelessWidget {
  final String message;
  final VoidCallback onManual;
  const _CameraError({required this.message, required this.onManual});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.no_photography_rounded, color: Colors.white70, size: 64),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 16)),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onManual,
              icon: const Icon(Icons.keyboard_rounded),
              label: Text(context.tr('ورود دستی بارکد', 'Enter barcode manually')),
            ),
          ]),
        ),
      );
}

/// Windows: USB barcode readers act as a keyboard and end with Enter.
class _UsbReaderInput extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focus;
  final ValueChanged<String> onSubmit;
  const _UsbReaderInput({required this.controller, required this.focus, required this.onSubmit});

  @override
  Widget build(BuildContext context) {
    final mz = context.mz;
    return Container(
      color: mz.background,
      alignment: Alignment.center,
      padding: const EdgeInsets.fromLTRB(24, 120, 24, 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.qr_code_scanner_rounded, size: 72, color: mz.neon),
            const SizedBox(height: 12),
            Text(
              context.tr('بارکد را با بارکدخوان USB اسکن کنید یا تایپ کرده و Enter بزنید.',
                  'Scan with a USB barcode reader, or type the code and press Enter.'),
              textAlign: TextAlign.center,
              style: context.tt.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              context.tr('برای اسکن با دوربین گوشی، از «اتصال گوشی» استفاده کنید.',
                  'To scan with a phone camera, use “Connect phone”.'),
              textAlign: TextAlign.center,
              style: context.tt.bodySmall,
            ),
            const SizedBox(height: 18),
            TextField(
              controller: controller,
              focusNode: focus,
              autofocus: true,
              textAlign: TextAlign.center,
              style: context.tt.headlineSmall,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.qr_code_2_rounded)),
              onSubmitted: onSubmit,
            ),
          ],
        ),
      ),
    );
  }
}

/// Neon frame + moving scan line (spec §6.2).
class _ScanOverlay extends StatelessWidget {
  final Animation<double> line;
  final Color color;
  const _ScanOverlay({required this.line, required this.color});
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final w = (c.maxWidth * 0.72).clamp(200.0, 380.0);
      final h = w * 0.62;
      return Stack(children: [
        ColorFiltered(
          colorFilter: ColorFilter.mode(Colors.black.withValues(alpha: 0.45), BlendMode.srcOut),
          child: Stack(children: [
            Container(decoration: const BoxDecoration(color: Colors.black, backgroundBlendMode: BlendMode.dstOut)),
            Center(
              child: Container(
                width: w,
                height: h,
                decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(22)),
              ),
            ),
          ]),
        ),
        Center(
          child: SizedBox(
            width: w,
            height: h,
            child: AnimatedBuilder(
              animation: line,
              builder: (context, _) => CustomPaint(painter: _FramePainter(color: color, t: line.value)),
            ),
          ),
        ),
      ]);
    });
  }
}

class _FramePainter extends CustomPainter {
  final Color color;
  final double t;
  _FramePainter({required this.color, required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    final glow = Paint()
      ..color = color.withValues(alpha: 0.55)
      ..strokeWidth = 8
      ..style = PaintingStyle.stroke
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    final p = Paint()
      ..color = color
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const l = 34.0;
    const r = 22.0;
    final path = Path()
      // top-left
      ..moveTo(0, l)
      ..lineTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(l, 0)
      // top-right
      ..moveTo(size.width - l, 0)
      ..lineTo(size.width - r, 0)
      ..quadraticBezierTo(size.width, 0, size.width, r)
      ..lineTo(size.width, l)
      // bottom-right
      ..moveTo(size.width, size.height - l)
      ..lineTo(size.width, size.height - r)
      ..quadraticBezierTo(size.width, size.height, size.width - r, size.height)
      ..lineTo(size.width - l, size.height)
      // bottom-left
      ..moveTo(l, size.height)
      ..lineTo(r, size.height)
      ..quadraticBezierTo(0, size.height, 0, size.height - r)
      ..lineTo(0, size.height - l);
    canvas.drawPath(path, glow);
    canvas.drawPath(path, p);

    final y = 12 + (size.height - 24) * t;
    final linePaint = Paint()
      ..shader = LinearGradient(colors: [color.withValues(alpha: 0), color, color.withValues(alpha: 0)])
          .createShader(Rect.fromLTWH(0, y - 2, size.width, 4))
      ..strokeWidth = 3;
    canvas.drawLine(Offset(14, y), Offset(size.width - 14, y), linePaint);
    final glowLine = Paint()
      ..color = color.withValues(alpha: 0.35)
      ..strokeWidth = 12
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    canvas.drawLine(Offset(30, y), Offset(size.width - 30, y), glowLine);
  }

  @override
  bool shouldRepaint(covariant _FramePainter old) => old.t != t || old.color != color;
}
