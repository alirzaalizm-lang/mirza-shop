import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/lang.dart';
import '../../core/models/app_settings.dart';
import '../../core/models/product.dart';
import '../../core/providers/providers.dart';
import '../../core/services/link_service.dart';
import '../../core/utils/formatters.dart';
import '../themes/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/search_widgets.dart';
import 'about_screen.dart';
import 'app_shell.dart' show remoteViewerOpenProvider;
import 'backup_screen.dart';
import 'cashier_screen.dart';
import 'categories_screen.dart';
import 'connection_screen.dart';
import 'product_actions.dart';
import 'product_form_screen.dart';
import 'recycle_bin_screen.dart';
import 'remote_display_screen.dart';
import 'scanner_screen.dart';
import 'settings_screen.dart';

/// Sections reachable from the main navigation.
enum AppSection { products, pos, purchase, reports }

/// Opens the scanner in the home "second mode" (spec §2.9).
///
/// When this computer has phones connected, the scanner opens **on the phone**
/// instead and the computer shows what the phone scans.
Future<void> openScanner(BuildContext context, {ScanMode mode = ScanMode.lookup}) async {
  if (mode == ScanMode.lookup) {
    final container = ProviderScope.containerOf(context, listen: false);
    final link = container.read(linkProvider);
    if (link.role == LinkRole.host && link.peers.isNotEmpty) {
      final n = link.openScannerOnPhones();
      showToast(
        context,
        n > 1
            ? context.tr('بارکدخوان روی ${Fmt.number(n)} گوشی باز شد', 'Scanner opened on $n phones')
            : context.tr('بارکدخوان روی گوشی باز شد', 'Scanner opened on the phone'),
        kind: ToastKind.info,
      );
      if (container.read(remoteViewerOpenProvider) == 0) {
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RemoteDisplayScreen()));
      }
      return;
    }
  }
  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ScannerScreen(mode: mode)));
}

Future<void> openPage(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

/// The Mirza Shop logo mark.
class LogoMark extends StatelessWidget {
  final double size;
  const LogoMark({super.key, this.size = 34});
  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(size / 3.5), boxShadow: context.mz.glowShadow(0.6)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(size / 3.5),
          child: Image.asset('assets/branding/logo.png', width: size, height: size, filterQuality: FilterQuality.medium),
        ),
      );
}

/// Phone ↔ PC status dot (Connected / Connecting / Disconnected).
class LinkStatusIcon extends ConsumerWidget {
  const LinkStatusIcon({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final link = ref.watch(linkProvider);
    if (link.role == LinkRole.none) return const SizedBox.shrink();
    final mz = context.mz;
    final color = switch (link.status) {
      LinkStatus.connected => mz.success,
      LinkStatus.connecting => mz.warning,
      LinkStatus.disconnected => mz.error,
    };
    return IconButton(
      tooltip: switch (link.status) {
        LinkStatus.connected => context.tr('متصل', 'Connected'),
        LinkStatus.connecting => context.tr('در حال اتصال', 'Connecting'),
        LinkStatus.disconnected => context.tr('قطع', 'Disconnected'),
      },
      onPressed: () => openPage(context, const ConnectionScreen()),
      icon: Badge(
        backgroundColor: color,
        smallSize: 9,
        child: Icon(link.role == LinkRole.host ? Icons.computer_rounded : Icons.phonelink_ring_rounded),
      ),
    );
  }
}

/// Three-dot menu (spec §2.5: Settings, Backup, Restore, About + more).
class MainMenuButton extends ConsumerWidget {
  const MainMenuButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    PopupMenuItem<String> item(String v, IconData icon, String text) => PopupMenuItem(
          value: v,
          child: Row(children: [Icon(icon, size: 20, color: context.mz.neon), const SizedBox(width: 12), Text(text)]),
        );
    return PopupMenuButton<String>(
      tooltip: context.tr('منو', 'Menu'),
      icon: const Icon(Icons.more_vert_rounded),
      onSelected: (v) async {
        switch (v) {
          case 'settings':
            await openPage(context, const SettingsScreen());
          case 'backup':
            await openPage(context, const BackupScreen());
          case 'restore':
            await openPage(context, const BackupScreen(startRestore: true));
          case 'about':
            await openPage(context, const AboutScreen());
          case 'categories':
            await openPage(context, const CategoriesScreen());
          case 'bin':
            await openPage(context, const RecycleBinScreen());
          case 'connect':
            await openPage(context, const ConnectionScreen());
          case 'cashier':
            await openPage(context, const CashierScreen());
          case 'store':
            ref.read(settingsProvider.notifier).update({'storeMode': !s.storeMode});
            // Fast Store Mode opens the scanner directly (spec §8.6, §25.10).
            if (!s.storeMode && cameraScanSupported) await openScanner(context);
          case 'view':
            final next = ProductViewMode.values[(s.viewMode.index + 1) % ProductViewMode.values.length];
            ref.read(settingsProvider.notifier).update({'viewMode': next.name});
        }
      },
      itemBuilder: (ctx) => [
        item('settings', Icons.settings_rounded, ctx.tr('تنظیمات', 'Settings')),
        item('backup', Icons.backup_rounded, ctx.tr('پشتیبان‌گیری', 'Backup')),
        item('restore', Icons.settings_backup_restore_rounded, ctx.tr('بازیابی اطلاعات', 'Restore')),
        const PopupMenuDivider(),
        item('categories', Icons.category_rounded, ctx.tr('دسته‌بندی‌ها', 'Categories')),
        item('bin', Icons.delete_sweep_rounded, ctx.tr('سطل بازیافت', 'Recycle Bin')),
        item('connect', Icons.phonelink_rounded, ctx.tr('اتصال گوشی و کامپیوتر', 'Phone ↔ PC connection')),
        item('cashier', Icons.storefront_rounded, ctx.tr('حالت صندوق‌دار', 'Cashier mode')),
        item('store', s.storeMode ? Icons.toggle_on_rounded : Icons.toggle_off_rounded,
            s.storeMode ? ctx.tr('خروج از حالت فروشگاه سریع', 'Exit fast store mode') : ctx.tr('حالت فروشگاه سریع', 'Fast store mode')),
        item('view', Icons.view_agenda_rounded, ctx.tr('تغییر نمای محصولات', 'Change product view')),
        const PopupMenuDivider(),
        item('about', Icons.info_rounded, ctx.tr('درباره برنامه', 'About')),
      ],
    );
  }
}

/// Dashboard: new goods, today's sales, number of goods, store summary,
/// quick access (Pro §1, spec §17.2, §10.7 frequently used products).
class DashboardSection extends ConsumerWidget {
  final void Function(AppSection) onSection;
  const DashboardSection({super.key, required this.onSection});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final d = ref.watch(dashboardProvider);
    final mz = context.mz;
    final frequent = s.showFrequent ? ref.watch(frequentProductsProvider) : const <Product>[];
    final recent = ref.watch(recentProductsProvider);
    final width = MediaQuery.sizeOf(context).width;
    final cols = width > 900 ? 4 : 2;

    final stats = [
      StatTile(icon: Icons.inventory_2_rounded, label: context.tr('تعداد کالاها', 'Products'), value: Fmt.number(d.productCount)),
      if (s.salesModuleEnabled)
        StatTile(
          icon: Icons.payments_rounded,
          label: context.tr('فروش امروز', "Today's sales"),
          value: Fmt.price(d.today.total),
          color: mz.success,
          onTap: () => onSection(AppSection.reports),
        ),
      if (s.salesModuleEnabled)
        StatTile(
          icon: Icons.receipt_long_rounded,
          label: context.tr('تعداد فروش امروز', "Today's sales count"),
          value: Fmt.number(d.today.count),
          onTap: () => onSection(AppSection.reports),
        ),
      StatTile(
        icon: Icons.warning_amber_rounded,
        label: context.tr('موجودی کم', 'Low stock'),
        value: Fmt.number(d.lowStock),
        color: d.lowStock > 0 ? mz.warning : null,
        onTap: () => ref.read(productQueryProvider.notifier).update((q) => q.copyWith(onlyLowStock: !q.onlyLowStock)),
      ),
    ];

    final actions = <(IconData, String, VoidCallback)>[
      (Icons.flash_on_rounded, context.tr('افزودن سریع', 'Quick add'), () => showQuickAddSheet(context)),
      (Icons.qr_code_scanner_rounded, context.tr('اسکن', 'Scan'), () => openScanner(context)),
      if (s.salesModuleEnabled) (Icons.point_of_sale_rounded, context.tr('فروش', 'Sell'), () => onSection(AppSection.pos)),
      if (s.salesModuleEnabled) (Icons.add_shopping_cart_rounded, context.tr('ثبت خرید', 'Purchase'), () => onSection(AppSection.purchase)),
      (Icons.storefront_rounded, context.tr('صندوق‌دار', 'Cashier'), () => openPage(context, const CashierScreen())),
      (Icons.category_rounded, context.tr('دسته‌ها', 'Categories'), () => openPage(context, const CategoriesScreen())),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (s.showDashboard && !s.storeMode) ...[
          const SizedBox(height: 4),
          GridView.count(
            crossAxisCount: cols,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: width > 900 ? 3.4 : 2.3,
            children: stats,
          ),
        ],
        if (s.showQuickActions) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: s.storeMode ? 104 : 88,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: actions.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, i) {
                final (icon, label, onTap) = actions[i];
                return SizedBox(
                  width: s.storeMode ? 110 : 92,
                  child: GlassCard(
                    padding: const EdgeInsets.all(8),
                    onTap: onTap,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icon, color: mz.neon, size: s.storeMode ? 34 : 28),
                        const SizedBox(height: 6),
                        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
        if (frequent.isNotEmpty && !s.storeMode) ...[
          SectionTitle(context.tr('محصولات پرکاربرد', 'Frequently used products')),
          _HorizontalProducts(items: frequent),
        ],
        if (recent.isNotEmpty && !s.storeMode && s.showDashboard) ...[
          SectionTitle(context.tr('کالاهای جدید', 'New goods')),
          _HorizontalProducts(items: recent),
        ],
        SectionTitle(context.tr('همه محصولات', 'All products'), trailing: _ViewModeToggle(mode: s.viewMode)),
      ],
    );
  }
}

class _ViewModeToggle extends ConsumerWidget {
  final ProductViewMode mode;
  const _ViewModeToggle({required this.mode});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SegmentedButton<ProductViewMode>(
      showSelectedIcon: false,
      style: const ButtonStyle(visualDensity: VisualDensity.compact),
      segments: [
        ButtonSegment(value: ProductViewMode.list, icon: const Icon(Icons.view_list_rounded, size: 18), tooltip: context.tr('لیست', 'List')),
        ButtonSegment(value: ProductViewMode.largeCard, icon: const Icon(Icons.grid_view_rounded, size: 18), tooltip: context.tr('کارت بزرگ', 'Large card')),
        ButtonSegment(value: ProductViewMode.smallCard, icon: const Icon(Icons.apps_rounded, size: 18), tooltip: context.tr('کارت کوچک', 'Small card')),
      ],
      selected: {mode},
      onSelectionChanged: (v) => ref.read(settingsProvider.notifier).update({'viewMode': v.first.name}),
    );
  }
}

class _HorizontalProducts extends ConsumerWidget {
  final List<Product> items;
  const _HorizontalProducts({required this.items});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mz = context.mz;
    return SizedBox(
      height: 150,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final p = items[i];
          return SizedBox(
            width: 124,
            child: GlassCard(
              padding: const EdgeInsets.all(8),
              onTap: () => openProductDetails(context, p),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: ProductImage(path: p.imagePath, expand: true, categoryIcon: p.categoryIcon, categoryColor: p.categoryColor)),
                  const SizedBox(height: 6),
                  Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
                  Text(Fmt.price(p.price), maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.bodySmall?.copyWith(color: mz.neon, fontWeight: FontWeight.w800)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Phone home page (spec §2.5, §4.5, §17.2): search bar + scan button at
/// the top (or bottom in one-handed mode – §25.6), product list, floating +,
/// three-dot menu.
class MobileHome extends ConsumerWidget {
  final void Function(AppSection) onSection;
  const MobileHome({super.key, required this.onSection});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final q = ref.watch(productQueryProvider);
    final searching = q.text.isNotEmpty || q.hasFilters;
    final search = Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: ProductSearchBar(onScan: () => openScanner(context), onFilter: () => showFilterSheet(context, ref)),
    );
    final header = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CategoryChipsRow(),
          if (!searching) DashboardSection(onSection: onSection) else const SizedBox(height: 10),
        ],
      ),
    );
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(children: [
          const LogoMark(),
          const SizedBox(width: 10),
          Text(context.tr('میرزا شاپ', 'Mirza Shop')),
        ]),
        actions: const [LinkStatusIcon(), MainMenuButton()],
      ),
      body: Column(
        children: [
          if (!s.oneHandMode) search,
          Expanded(
            child: ProductResults(
              header: header,
              onOpen: (p) => openProductDetails(context, p),
            ),
          ),
          if (s.oneHandMode) search,
        ],
      ),
      floatingActionButtonLocation: s.oneHandMode ? FloatingActionButtonLocation.startFloat : FloatingActionButtonLocation.endFloat,
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: s.oneHandMode ? 72 : 0),
        child: GestureDetector(
          onLongPress: () => openProductForm(context),
          child: FloatingActionButton.extended(
            heroTag: 'fab_add',
            onPressed: () => showQuickAddSheet(context),
            icon: const Icon(Icons.add_rounded),
            label: Text(context.tr('افزودن سریع کالا', 'Quick add')),
          ),
        ),
      ),
    );
  }
}
