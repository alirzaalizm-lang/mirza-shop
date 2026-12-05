import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_info.dart';
import '../../core/l10n/lang.dart';
import '../../core/models/app_settings.dart';
import '../../core/models/product.dart';
import '../../core/providers/providers.dart';
import '../../core/services/backup_service.dart';
import '../../core/services/link_service.dart';
import '../../core/services/logging_service.dart';
import '../../core/services/maintenance_service.dart';
import '../../core/utils/formatters.dart';
import '../themes/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/product_card.dart';
import '../widgets/search_widgets.dart';
import 'backup_screen.dart';
import 'cashier_screen.dart';
import 'connection_screen.dart';
import 'home_screen.dart';
import 'pos_screen.dart';
import 'product_actions.dart';
import 'product_details_screen.dart';
import 'product_form_screen.dart';
import 'purchase_screen.dart';
import 'remote_display_screen.dart';
import 'reports_screen.dart';
import 'scanner_screen.dart';
import 'settings_screen.dart';

/// Last barcode received from a connected phone (host side).
class RemoteScan {
  final String code;
  final Product? product;
  final String from;
  final DateTime at;
  const RemoteScan(this.code, this.product, this.from, this.at);
}

final remoteScanProvider = StateProvider<RemoteScan?>((ref) => null);

/// True while a screen that already shows remote scans is visible.
final remoteViewerOpenProvider = StateProvider<int>((ref) => 0);

final currentSectionProvider = StateProvider<AppSection>((ref) => AppSection.products);

/// Root layout: phone (bottom navigation) or Windows/wide (navigation rail +
/// 3-pane products page with keyboard shortcuts – spec §11.2–11.3, §11.11).
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});
  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  StreamSubscription<LinkEvent>? _linkSub;
  Timer? _healthTimer;
  bool _lostDialogOpen = false;
  DateTime? _lastExitBackup;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onExitRequested: _onExitRequested,
      onStateChange: _onLifecycle,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _startup());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _linkSub?.cancel();
    _healthTimer?.cancel();
    super.dispose();
  }

  Future<void> _startup() async {
    final services = ref.read(servicesProvider);
    final link = ref.read(linkProvider);
    final s = ref.read(settingsProvider);

    // Host lookup for phones (spec §6.8): barcode → product json.
    link.lookup = (code) async {
      final p = services.products.findByBarcode(code);
      return p == null
          ? null
          : {
              'id': p.id,
              'name': p.name,
              'price': p.price,
              'barcode': p.barcode,
              'category': p.categoryName,
              'description': p.description,
              'stock': p.stock,
            };
    };
    _linkSub = link.events.listen(_onLinkEvent);

    // Emergency recovery (spec §27.8): damaged database at start.
    if (services.corruptedFile != null && mounted) {
      await _offerEmergencyRestore();
    }
    // Health check repaired something (spec §27.6).
    final h = services.lastHealth;
    if (h != null && h.repaired.isNotEmpty && mounted) {
      showToast(context, context.tr('بررسی سلامت پایگاه داده: مشکل پیدا و برطرف شد.', 'Database health check: a problem was found and repaired.'),
          kind: ToastKind.warning);
    }

    // Pre-update backup & version bookkeeping (spec §27.2, §27.9).
    if (services.updatedFromOlderVersion && s.backupBeforeUpdate) {
      await _safeBackup(BackupKind.preUpdate);
    }
    if (s.lastVersion != AppInfo.version) {
      ref.read(settingsProvider.notifier).update({'lastVersion': AppInfo.version});
    }

    // Scheduled automatic backup (daily / weekly).
    await _autoBackupIfDue();

    // Phone ↔ PC link (Pro §7 automatic connection).
    if (s.linkHostOnStart) {
      try {
        await link.startHost(port: s.linkServerPort, code: s.linkHostCode ?? LinkService.newCode());
      } catch (e) {
        LoggingService.instance.warn('link', 'host start failed: $e');
      }
    } else if (s.linkAutoConnect && s.linkLastHost != null && s.linkLastPort != null && s.linkLastToken != null) {
      unawaited(link
          .connect(LinkPairing(
            host: s.linkLastHost!,
            port: s.linkLastPort!,
            code: s.linkLastToken!,
            name: s.linkLastName ?? '',
            deviceId: s.linkLastDeviceId ?? '',
          ))
          .then((ok) {
        if (!ok) link.reconnect();
      }));
    }

    // Fast Store Mode: straight to the scanner (spec §8.6, §25.10).
    if (s.storeMode && cameraScanSupported && mounted) {
      unawaited(openScanner(context));
    }

    // Periodic health check & clean-up (spec §7.8, §13.4, §27.6).
    _healthTimer = Timer.periodic(const Duration(minutes: 30), (_) async {
      final svc = ref.read(servicesProvider);
      final r = MaintenanceService.check(svc.db);
      MaintenanceService.optimize(svc.db);
      await _autoBackupIfDue();
      if (!r.healthy && mounted) {
        showToast(context, context.tr('هشدار: مشکلی در پایگاه داده شناسایی شد.', 'Warning: a database problem was detected.'),
            kind: ToastKind.warning);
      }
    });
    unawaited(services.images.cleanOrphans({
      ...services.products.allImagePaths(),
      if (s.backgroundImage != null) s.backgroundImage!,
      for (final t in s.customThemes)
        if (t.backgroundImage != null) t.backgroundImage!,
    }));
  }

  Future<void> _autoBackupIfDue() async {
    final s = ref.read(settingsProvider);
    final mode = s.storeProtectionMode && s.autoBackupMode == AutoBackupMode.off ? 'daily' : s.autoBackupMode.name;
    if (!BackupService.isDue(mode: mode, lastAt: s.lastAutoBackupAt)) return;
    final ok = await _safeBackup(mode == 'weekly' ? BackupKind.weekly : BackupKind.daily);
    if (ok) ref.read(settingsProvider.notifier).update({'lastAutoBackupAt': DateTime.now().millisecondsSinceEpoch});
  }

  Future<bool> _safeBackup(String kind) async {
    try {
      final services = ref.read(servicesProvider);
      if (services.products.count() == 0 && services.products.count(deleted: true) == 0) return false;
      await services.backups.createBackup(kind: kind);
      ref.read(dataVersionProvider.notifier).bump();
      return true;
    } catch (e, st) {
      LoggingService.instance.error('auto-backup', e, st);
      return false;
    }
  }

  Future<AppExitResponse> _onExitRequested() async {
    final s = ref.read(settingsProvider);
    if (s.backupOnExit) await _safeBackup(BackupKind.exit);
    ref.read(servicesProvider).db.checkpoint();
    return AppExitResponse.exit;
  }

  void _onLifecycle(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      final services = ref.read(servicesProvider);
      services.db.checkpoint();
      final s = ref.read(settingsProvider);
      final now = DateTime.now();
      if (s.backupOnExit && (_lastExitBackup == null || now.difference(_lastExitBackup!).inMinutes > 60)) {
        _lastExitBackup = now;
        _safeBackup(BackupKind.exit);
      }
    }
  }

  void _onLinkEvent(LinkEvent e) {
    if (!mounted) return;
    if (e is LinkScanEvent) {
      final p = ref.read(servicesProvider).products.findByBarcode(e.code);
      ref.read(remoteScanProvider.notifier).state = RemoteScan(e.code, p, e.peer.name, DateTime.now());
      scanFeedback(ref, success: p != null);
      if (ref.read(remoteViewerOpenProvider) == 0) {
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RemoteDisplayScreen()));
      }
    } else if (e is LinkOpenScannerEvent) {
      // The computer pressed «Scanner» – open the phone's barcode reader.
      if (cameraScanSupported && ScannerScreen.remoteOpen == 0) {
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ScannerScreen(mode: ScanMode.remote)));
      }
    } else if (e is LinkSyncEvent) {
      ref.read(dataVersionProvider.notifier).bump();
      final r = e.received, sent = e.sent;
      final msg = context.tr(
        'همگام‌سازی کالاها انجام شد • دریافت: ${Fmt.number(r.added)} جدید، ${Fmt.number(r.updated)} به‌روز • ارسال: ${Fmt.number(sent.added)} جدید، ${Fmt.number(sent.updated)} به‌روز',
        'Products synced • received: ${r.added} new, ${r.updated} updated • sent: ${sent.added} new, ${sent.updated} updated',
      );
      showToast(context, msg, kind: ToastKind.success);
    } else if (e is LinkSyncFailedEvent) {
      showToast(context, context.tr('همگام‌سازی کالاها انجام نشد. دوباره تلاش کنید.', 'Product sync failed. Please try again.'),
          kind: ToastKind.warning);
    } else if (e is LinkLostEvent) {
      _showConnectionLost();
    } else if (e is LinkPeersChangedEvent) {
      final link = ref.read(linkProvider);
      if (link.peers.isNotEmpty) {
        showToast(context, '${context.tr('گوشی متصل شد', 'Phone connected')}: ${link.peers.last.name}', kind: ToastKind.info);
      }
    }
  }

  /// «Connection lost» with Reconnect / Check network / Exit (spec §11.10).
  Future<void> _showConnectionLost() async {
    if (_lostDialogOpen) return;
    _lostDialogOpen = true;
    final link = ref.read(linkProvider);
    final r = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.link_off_rounded, color: ctx.mz.error, size: 40),
        title: Text(ctx.tr('اتصال قطع شد', 'Connection lost'), textAlign: TextAlign.center),
        content: Text(
          ctx.tr('ارتباط با دستگاه دیگر قطع شد. برنامه در حال تلاش برای اتصال مجدد است و اطلاعات ذخیره‌شده از بین نمی‌رود.',
              'The connection to the other device was lost. The app is trying to reconnect and saved information is not lost.'),
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, 'exit'), child: Text(ctx.tr('خروج', 'Exit'))),
          OutlinedButton(onPressed: () => Navigator.pop(ctx, 'network'), child: Text(ctx.tr('بررسی شبکه', 'Check network'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, 'reconnect'), child: Text(ctx.tr('اتصال مجدد', 'Reconnect'))),
        ],
      ),
    );
    _lostDialogOpen = false;
    if (!mounted) return;
    switch (r) {
      case 'reconnect':
        final ok = await link.reconnect();
        if (mounted) {
          showToast(context, ok ? context.tr('اتصال برقرار شد ✓', 'Connected ✓') : context.tr('اتصال برقرار نشد.', 'Could not connect.'),
              kind: ok ? ToastKind.success : ToastKind.error);
        }
      case 'network':
        await openPage(context, const ConnectionScreen());
      case 'exit':
        await link.disconnect();
    }
  }

  Future<void> _offerEmergencyRestore() async {
    final services = ref.read(servicesProvider);
    final latest = services.backups.latest();
    final go = await confirmDialog(
      context,
      title: context.tr('بازیابی اضطراری', 'Emergency recovery'),
      message: latest == null
          ? context.tr('فایل پایگاه داده آسیب دیده بود و یک پایگاه داده جدید ساخته شد. اگر فایل پشتیبان دارید، از بخش پشتیبان‌گیری آن را بازیابی کنید.',
              'The database file was damaged and a new one was created. If you have a backup file, restore it from the Backup section.')
          : context.tr('فایل پایگاه داده آسیب دیده بود. آیا آخرین نسخه پشتیبان بازیابی شود؟',
              'The database file was damaged. Restore the latest backup?'),
      confirmText: context.tr('رفتن به پشتیبان‌گیری', 'Open backups'),
      icon: Icons.health_and_safety_rounded,
    );
    if (go && mounted) await openPage(context, const BackupScreen(startRestore: true));
  }

  void _setSection(AppSection s) => ref.read(currentSectionProvider.notifier).state = s;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    return wide ? _desktop(context) : _mobile(context);
  }

  // ------------------------------------------------------------------ phone --
  Widget _mobile(BuildContext context) {
    final s = ref.watch(settingsProvider);
    var section = ref.watch(currentSectionProvider);
    if (!s.salesModuleEnabled) section = AppSection.products;
    final cartCount = ref.watch(cartProvider).length;
    final purchaseCount = ref.watch(purchaseCartProvider).length;
    final pages = {
      AppSection.products: MobileHome(onSection: _setSection),
      AppSection.pos: const PosScreen(),
      AppSection.purchase: const PurchaseScreen(),
      AppSection.reports: const ReportsScreen(),
    };
    return PopScope(
      canPop: section == AppSection.products,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _setSection(AppSection.products);
      },
      child: Scaffold(
        body: AppBackground(child: SafeArea(bottom: false, child: pages[section]!)),
        bottomNavigationBar: !s.salesModuleEnabled
            ? null
            : NavigationBar(
                selectedIndex: section.index,
                onDestinationSelected: (i) => _setSection(AppSection.values[i]),
                destinations: [
                  NavigationDestination(icon: const Icon(Icons.inventory_2_outlined), selectedIcon: const Icon(Icons.inventory_2_rounded), label: context.tr('کالاها', 'Products')),
                  NavigationDestination(
                    icon: Badge(isLabelVisible: cartCount > 0, label: Text('$cartCount'), child: const Icon(Icons.point_of_sale_outlined)),
                    selectedIcon: const Icon(Icons.point_of_sale_rounded),
                    label: context.tr('فروش', 'POS'),
                  ),
                  NavigationDestination(
                    icon: Badge(isLabelVisible: purchaseCount > 0, label: Text('$purchaseCount'), child: const Icon(Icons.add_shopping_cart_outlined)),
                    selectedIcon: const Icon(Icons.add_shopping_cart_rounded),
                    label: context.tr('خرید', 'Purchase'),
                  ),
                  NavigationDestination(icon: const Icon(Icons.bar_chart_outlined), selectedIcon: const Icon(Icons.bar_chart_rounded), label: context.tr('گزارش‌ها', 'Reports')),
                ],
              ),
      ),
    );
  }

  // ---------------------------------------------------------------- windows --
  Future<void> _editSelected() async {
    final id = ref.read(selectedProductProvider);
    if (id == null) return;
    final p = ref.read(servicesProvider).products.getById(id);
    if (p != null && mounted) await handleProductAction(context, ref, p, ProductAction.edit);
  }

  Future<void> _deleteSelected() async {
    final id = ref.read(selectedProductProvider);
    if (id == null) return;
    final p = ref.read(servicesProvider).products.getById(id);
    if (p == null || !mounted) return;
    final ok = await deleteProductFlow(context, ref, p);
    if (ok) ref.read(selectedProductProvider.notifier).state = null;
  }

  bool _isTyping() {
    final ctx = FocusManager.instance.primaryFocus?.context;
    if (ctx == null) return false;
    return ctx.widget is EditableText || ctx.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  Widget _desktop(BuildContext context) {
    final s = ref.watch(settingsProvider);
    var section = ref.watch(currentSectionProvider);
    if (!s.salesModuleEnabled) section = AppSection.products;
    final mz = context.mz;

    Widget content = switch (section) {
      AppSection.products => const _DesktopProducts(),
      AppSection.pos => const PosScreen(),
      AppSection.purchase => const PurchaseScreen(),
      AppSection.reports => const ReportsScreen(),
    };

    final destinations = <NavigationRailDestination>[
      NavigationRailDestination(icon: const Icon(Icons.inventory_2_outlined), selectedIcon: const Icon(Icons.inventory_2_rounded), label: Text(context.tr('کالاها', 'Products'))),
      if (s.salesModuleEnabled) ...[
        NavigationRailDestination(icon: const Icon(Icons.point_of_sale_outlined), selectedIcon: const Icon(Icons.point_of_sale_rounded), label: Text(context.tr('فروش', 'POS'))),
        NavigationRailDestination(icon: const Icon(Icons.add_shopping_cart_outlined), selectedIcon: const Icon(Icons.add_shopping_cart_rounded), label: Text(context.tr('خرید', 'Purchase'))),
        NavigationRailDestination(icon: const Icon(Icons.bar_chart_outlined), selectedIcon: const Icon(Icons.bar_chart_rounded), label: Text(context.tr('گزارش‌ها', 'Reports'))),
      ],
    ];

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        final k = event.logicalKey;
        final ctrl = HardwareKeyboard.instance.isControlPressed;
        if (ctrl && k == LogicalKeyboardKey.keyF) {
          _setSection(AppSection.products);
          ref.read(searchFocusProvider).requestFocus();
          return KeyEventResult.handled;
        }
        if (ctrl && k == LogicalKeyboardKey.keyN) {
          showQuickAddSheet(context);
          return KeyEventResult.handled;
        }
        if (k == LogicalKeyboardKey.f2) {
          _editSelected();
          return KeyEventResult.handled;
        }
        if (k == LogicalKeyboardKey.f3) {
          openScanner(context);
          return KeyEventResult.handled;
        }
        // Delete must keep working normally inside text fields.
        if (k == LogicalKeyboardKey.delete && !_isTyping() && ref.read(selectedProductProvider) != null) {
          _deleteSelected();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
        child: Scaffold(
          body: AppBackground(
            child: Row(
              children: [
                NavigationRail(
                  extended: MediaQuery.sizeOf(context).width > 1400,
                  selectedIndex: section.index.clamp(0, destinations.length - 1),
                  onDestinationSelected: (i) => _setSection(AppSection.values[i]),
                  labelType: MediaQuery.sizeOf(context).width > 1400 ? NavigationRailLabelType.none : NavigationRailLabelType.all,
                  leading: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Column(children: [
                      const LogoMark(size: 44),
                      const SizedBox(height: 8),
                      Text('Mirza Shop', style: context.tt.labelSmall?.copyWith(color: mz.neon, fontWeight: FontWeight.w800)),
                    ]),
                  ),
                  trailing: Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(
                            tooltip: context.tr('حالت صندوق‌دار', 'Cashier mode'),
                            icon: const Icon(Icons.storefront_rounded),
                            onPressed: () => openPage(context, const CashierScreen()),
                          ),
                          IconButton(
                            tooltip: context.tr('اتصال گوشی', 'Connect phone'),
                            icon: const Icon(Icons.phonelink_rounded),
                            onPressed: () => openPage(context, const ConnectionScreen()),
                          ),
                          IconButton(
                            tooltip: context.tr('تنظیمات', 'Settings'),
                            icon: const Icon(Icons.settings_rounded),
                            onPressed: () => openPage(context, const SettingsScreen()),
                          ),
                        ]),
                      ),
                    ),
                  ),
                  destinations: destinations,
                ),
                VerticalDivider(width: 1, color: context.cs.outlineVariant),
                Expanded(child: content),
              ],
            ),
          ),
        ),
    );
  }
}

/// Windows products page: search bar at the top; product list on the left,
/// search tools & categories in the middle, details on the right
/// (spec §4.11, §11.3).
class _DesktopProducts extends ConsumerWidget {
  const _DesktopProducts();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedProductProvider);
    final product = selected == null ? null : ref.watch(productByIdProvider(selected));
    final dir = Directionality.of(context);
    final mz = context.mz;
    final d = ref.watch(dashboardProvider);
    final s = ref.watch(settingsProvider);

    Widget pane(Widget child) => Directionality(
          textDirection: dir,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: GlassCard(padding: EdgeInsets.zero, child: child),
          ),
        );

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_desktop',
        onPressed: () => showQuickAddSheet(context),
        icon: const Icon(Icons.add_rounded),
        label: Text('${context.tr('افزودن سریع کالا', 'Quick add')}  (Ctrl+N)'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 10),
            child: Row(
              children: [
                Text(context.tr('میرزا شاپ', 'Mirza Shop'), style: context.tt.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(width: 24),
                Expanded(
                  child: ProductSearchBar(onScan: () => openScanner(context)),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () => openPage(context, const ConnectionScreen()),
                  icon: const Icon(Icons.phonelink_ring_rounded),
                  label: Text(context.tr('اتصال گوشی', 'Connect phone')),
                ),
                const LinkStatusIcon(),
                const MainMenuButton(),
              ],
            ),
          ),
          Expanded(
            child: Row(
              textDirection: TextDirection.ltr,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Left: product list.
                Expanded(
                  flex: 5,
                  child: pane(
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: ProductResults(
                        selectedId: selected,
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 90),
                        onOpen: (p) => ref.read(selectedProductProvider.notifier).state = p.id,
                      ),
                    ),
                  ),
                ),
                // Middle: search tools & categories.
                SizedBox(
                  width: 300,
                  child: pane(
                    ListView(
                      padding: const EdgeInsets.all(14),
                      children: [
                        StatTile(icon: Icons.inventory_2_rounded, label: context.tr('تعداد کالاها', 'Products'), value: Fmt.number(d.productCount)),
                        if (s.salesModuleEnabled) ...[
                          const SizedBox(height: 8),
                          StatTile(
                            icon: Icons.payments_rounded,
                            label: context.tr('فروش امروز', "Today's sales"),
                            value: Fmt.price(d.today.total),
                            color: mz.success,
                          ),
                        ],
                        const SizedBox(height: 12),
                        const FilterPanel(embedded: true),
                        const SizedBox(height: 12),
                        Text(context.tr('میانبرها', 'Shortcuts'), style: context.tt.labelLarge?.copyWith(color: mz.neon)),
                        const SizedBox(height: 6),
                        _shortcut(context, 'Ctrl + F', context.tr('جستجو', 'Search')),
                        _shortcut(context, 'F2', context.tr('ویرایش محصول', 'Edit product')),
                        _shortcut(context, 'F3', context.tr('اسکن بارکد', 'Barcode scan')),
                        _shortcut(context, 'Delete', context.tr('حذف با تأیید', 'Delete with confirmation')),
                        _shortcut(context, 'Ctrl + N', context.tr('افزودن سریع', 'Quick add')),
                      ],
                    ),
                  ),
                ),
                // Right: details.
                Expanded(
                  flex: 5,
                  child: pane(
                    product == null || product.isDeleted
                        ? EmptyState(
                            icon: Icons.touch_app_rounded,
                            title: context.tr('یک محصول را انتخاب کنید', 'Select a product'),
                            subtitle: context.tr('جزئیات محصول اینجا نمایش داده می‌شود.', 'Product details are shown here.'),
                          )
                        : ProductDetailsView(
                            key: ValueKey(product.id),
                            product: product,
                            onDeleted: () => ref.read(selectedProductProvider.notifier).state = null,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _shortcut(BuildContext context, String keys, String label) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: context.mz.neon.withValues(alpha: 0.5)),
            ),
            child: Text(keys, textDirection: TextDirection.ltr, style: context.tt.labelSmall),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(label, style: context.tt.bodySmall)),
        ]),
      );
}
