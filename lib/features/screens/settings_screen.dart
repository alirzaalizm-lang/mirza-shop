import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_info.dart';
import '../../core/l10n/lang.dart';
import '../../core/models/app_settings.dart';
import '../../core/providers/providers.dart';
import '../../core/services/logging_service.dart';
import '../../core/services/maintenance_service.dart';
import '../../core/utils/formatters.dart';
import '../themes/app_theme.dart';
import '../widgets/color_picker.dart';
import '../widgets/common.dart';
import 'about_screen.dart';
import 'backup_screen.dart';
import 'categories_screen.dart';
import 'connection_screen.dart';
import 'guide_screen.dart';
import 'logs_screen.dart';
import 'product_actions.dart';
import 'recycle_bin_screen.dart';

/// Settings (spec Ch.12, §8.7, §25.11, Pro §8–§11). Every change is applied
/// instantly and saved permanently.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});
  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

enum _Page { appearance, display, scanner, language, security, data, advanced }

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  _Page _page = _Page.appearance;

  void _set(Map<String, Object?> changes) => ref.read(settingsProvider.notifier).update(changes);

  String _title(_Page p) => switch (p) {
        _Page.appearance => context.tr('ظاهر و تم', 'Appearance & theme'),
        _Page.display => context.tr('نمایش و صفحه اصلی', 'Display & home'),
        _Page.scanner => context.tr('اسکنر، صدا و لرزش', 'Scanner, sound & vibration'),
        _Page.language => context.tr('زبان و واحد پول', 'Language & currency'),
        _Page.security => context.tr('امنیت', 'Security'),
        _Page.data => context.tr('اطلاعات و پشتیبان', 'Data & backup'),
        _Page.advanced => context.tr('پیشرفته', 'Advanced'),
      };

  IconData _icon(_Page p) => switch (p) {
        _Page.appearance => Icons.palette_rounded,
        _Page.display => Icons.dashboard_customize_rounded,
        _Page.scanner => Icons.qr_code_scanner_rounded,
        _Page.language => Icons.translate_rounded,
        _Page.security => Icons.shield_rounded,
        _Page.data => Icons.storage_rounded,
        _Page.advanced => Icons.tune_rounded,
      };

  Widget _content(_Page p) => switch (p) {
        _Page.appearance => _appearance(),
        _Page.display => _display(),
        _Page.scanner => _scanner(),
        _Page.language => _language(),
        _Page.security => _security(),
        _Page.data => _data(),
        _Page.advanced => _advanced(),
      };

  @override
  Widget build(BuildContext context) {
    ref.watch(settingsProvider);
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final mz = context.mz;
    if (wide) {
      return Scaffold(
        appBar: AppBar(title: Text(context.tr('تنظیمات', 'Settings'))),
        body: AppBackground(
          child: Row(children: [
            SizedBox(
              width: 280,
              child: ListView(padding: const EdgeInsets.all(12), children: [
                for (final p in _Page.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: ListTile(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      selected: _page == p,
                      selectedTileColor: mz.neon.withValues(alpha: 0.12),
                      leading: Icon(_icon(p)),
                      title: Text(_title(p)),
                      onTap: () => setState(() => _page = p),
                    ),
                  ),
              ]),
            ),
            VerticalDivider(width: 1, color: context.cs.outlineVariant),
            Expanded(
              child: ListView(
                key: ValueKey(_page),
                padding: const EdgeInsets.all(20),
                children: [Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 760), child: _content(_page)))],
              ),
            ),
          ]),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('تنظیمات', 'Settings'))),
      body: AppBackground(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final p in _Page.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GlassCard(
                  padding: EdgeInsets.zero,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => Scaffold(
                      appBar: AppBar(title: Text(_title(p))),
                      body: AppBackground(child: _SubPage(builder: () => _content(p))),
                    ),
                  )),
                  child: ListTile(
                    leading: Icon(_icon(p), color: mz.neon),
                    title: Text(_title(p), style: const TextStyle(fontWeight: FontWeight.w700)),
                    trailing: const Icon(Icons.chevron_right_rounded),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            GlassCard(
              padding: EdgeInsets.zero,
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AboutScreen())),
              child: ListTile(
                leading: Icon(Icons.info_rounded, color: mz.neon),
                title: Text(context.tr('درباره برنامه', 'About')),
                subtitle: Text('${AppInfo.name} ${AppInfo.version}'),
                trailing: const Icon(Icons.chevron_right_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------ appearance --
  Widget _appearance() => Consumer(builder: (context, ref, _) {
        final s = ref.watch(settingsProvider);
        final mz = context.mz;
        final services = ref.read(servicesProvider);
        Widget colorTile(String title, String key, int value, {List<int>? swatches}) => Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: context.tt.labelLarge),
                const SizedBox(height: 8),
                ColorSwatchRow(
                  colors: swatches ?? ThemePresets.swatches,
                  selected: value,
                  pickerTitle: title,
                  onSelected: (c) => _set({key: c, 'presetId': 'custom'}),
                ),
              ]),
            );
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SettingsGroup(
            title: context.tr('تم برنامه', 'App theme'),
            icon: Icons.brightness_6_rounded,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: SegmentedButton<AppThemeMode>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(value: AppThemeMode.dark, icon: const Icon(Icons.dark_mode_rounded), label: Text(context.tr('تیره', 'Dark'))),
                    ButtonSegment(value: AppThemeMode.light, icon: const Icon(Icons.light_mode_rounded), label: Text(context.tr('روشن', 'Light'))),
                    ButtonSegment(value: AppThemeMode.reading, icon: const Icon(Icons.menu_book_rounded), label: Text(context.tr('مطالعه', 'Reading'))),
                    ButtonSegment(value: AppThemeMode.system, icon: const Icon(Icons.brightness_auto_rounded), label: Text(context.tr('خودکار', 'Auto'))),
                  ],
                  selected: {s.themeMode},
                  onSelectionChanged: (v) => _set({'themeMode': v.first.name}),
                ),
              ),
            ],
          ),
          SettingsGroup(
            title: context.tr('تم‌های آماده', 'Ready-made themes'),
            icon: Icons.auto_awesome_rounded,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                child: Wrap(spacing: 10, runSpacing: 10, children: [
                  for (final p in ThemePresets.all)
                    _PresetTile(
                      name: context.isFa ? p.fa : p.en,
                      bg: Color(p.background),
                      neon: Color(p.neon),
                      card: Color(p.card),
                      selected: s.presetId == p.id,
                      onTap: () => _set({
                        'presetId': p.id,
                        'primaryColor': p.primary,
                        'neonColor': p.neon,
                        'buttonColor': p.button,
                        'cardColor': p.card,
                        'searchBarColor': p.searchBar,
                        'backgroundColor': p.background,
                      }),
                    ),
                ]),
              ),
            ],
          ),
          SettingsGroup(
            title: context.tr('رنگ‌ها', 'Colours'),
            icon: Icons.color_lens_rounded,
            children: [
              colorTile(context.tr('رنگ اصلی', 'Primary colour'), 'primaryColor', s.primaryColor),
              colorTile(context.tr('رنگ نئون (دکمه‌ها، حاشیه‌ها، افکت‌ها و آیکون‌ها)', 'Neon colour (buttons, borders, effects, icons)'), 'neonColor', s.neonColor),
              colorTile(context.tr('رنگ دکمه‌ها', 'Button colour'), 'buttonColor', s.buttonColor),
              colorTile(context.tr('رنگ نوار جستجو', 'Search bar colour'), 'searchBarColor', s.searchBarColor,
                  swatches: const [0xFF1E1E24, 0xFF26262E, 0xFF14202A, 0xFF231938, 0xFF172B26, 0xFFFFFFFF, 0xFFF1F3F6]),
              colorTile(context.tr('رنگ کارت‌ها', 'Card colour'), 'cardColor', s.cardColor,
                  swatches: const [0xFF1E1E24, 0xFF17142A, 0xFF1A1A1A, 0xFF1F1530, 0xFF142420, 0xFFFFFFFF]),
              colorTile(context.tr('رنگ پس‌زمینه', 'Background colour'), 'backgroundColor', s.backgroundColor == 0 ? 0xFF121212 : s.backgroundColor,
                  swatches: const [0xFF121212, 0xFF000000, 0xFF0B0A14, 0xFF120B1C, 0xFF0B1512, 0xFF101826]),
            ],
          ),
          SettingsGroup(
            title: context.tr('تصویر پس‌زمینه', 'Background image'),
            icon: Icons.wallpaper_rounded,
            children: [
              ListTile(
                leading: Icon(Icons.image_rounded, color: mz.neon),
                title: Text(s.backgroundImage == null ? context.tr('رنگ ساده', 'Plain colour') : context.tr('تصویر از گالری', 'Gallery image')),
                trailing: Wrap(spacing: 4, children: [
                  TextButton(
                    onPressed: () async {
                      final old = s.backgroundImage;
                      final path = await services.images.pickBackground();
                      if (path != null) {
                        _set({'backgroundImage': path});
                        final usedByThemes = s.customThemes.any((t) => t.backgroundImage == old);
                        if (old != null && !usedByThemes) await services.images.delete(old);
                      }
                    },
                    child: Text(context.tr('انتخاب', 'Choose')),
                  ),
                  if (s.backgroundImage != null)
                    TextButton(
                      onPressed: () => _set({'backgroundImage': null}),
                      child: Text(context.tr('حذف', 'Remove'), style: TextStyle(color: mz.error)),
                    ),
                ]),
              ),
              if (s.backgroundImage != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(children: [
                    Text(context.tr('شفافیت', 'Opacity')),
                    Expanded(
                      child: Slider(
                        value: s.backgroundOpacity.clamp(0.05, 0.6),
                        min: 0.05,
                        max: 0.6,
                        divisions: 11,
                        label: Fmt.digits('${(s.backgroundOpacity * 100).round()}%'),
                        onChanged: (v) => _set({'backgroundOpacity': v}),
                      ),
                    ),
                  ]),
                ),
            ],
          ),
          SettingsGroup(
            title: context.tr('فونت', 'Font'),
            icon: Icons.font_download_rounded,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final f in AppFonts.all)
                    ChoiceChip(
                      label: Text(context.isFa ? f.$2 : f.$1, style: TextStyle(fontFamily: f.$1)),
                      selected: s.fontFamily == f.$1,
                      onSelected: (_) => _set({'fontFamily': f.$1}),
                    ),
                ]),
              ),
              ListTile(
                title: Text(context.tr('اندازه متن', 'Text size')),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: SegmentedButton<double>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(value: 0.9, label: Text(context.tr('کوچک', 'Small'))),
                      ButtonSegment(value: 1.0, label: Text(context.tr('متوسط', 'Medium'))),
                      ButtonSegment(value: 1.15, label: Text(context.tr('بزرگ', 'Large'))),
                      ButtonSegment(value: 1.3, label: Text(context.tr('خیلی بزرگ', 'X-Large'))),
                    ],
                    selected: {const [0.9, 1.0, 1.15, 1.3].reduce((a, b) => (a - s.fontScale).abs() < (b - s.fontScale).abs() ? a : b)},
                    onSelectionChanged: (v) => _set({'fontScale': v.first}),
                  ),
                ),
              ),
              ListTile(
                title: Text(context.tr('ضخامت متن', 'Text weight')),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(value: 300, label: Text(context.tr('نازک', 'Light'))),
                      ButtonSegment(value: 400, label: Text(context.tr('معمولی', 'Normal'))),
                      ButtonSegment(value: 500, label: Text(context.tr('متوسط', 'Medium'))),
                      ButtonSegment(value: 700, label: Text(context.tr('ضخیم', 'Bold'))),
                    ],
                    selected: {s.fontWeight},
                    onSelectionChanged: (v) => _set({'fontWeight': v.first}),
                  ),
                ),
              ),
            ],
          ),
          SettingsGroup(
            title: context.tr('جلوه‌ها', 'Effects'),
            icon: Icons.blur_on_rounded,
            children: [
              SwitchListTile(value: s.animationsEnabled, onChanged: (v) => _set({'animationsEnabled': v}), title: Text(context.tr('انیمیشن‌ها', 'Animations'))),
              SwitchListTile(value: s.neonGlowEnabled, onChanged: (v) => _set({'neonGlowEnabled': v}), title: Text(context.tr('درخشش نئونی', 'Neon glow'))),
              SwitchListTile(value: s.cardMotionEnabled, onChanged: (v) => _set({'cardMotionEnabled': v}), title: Text(context.tr('حرکت کارت‌ها', 'Card motion'))),
              SwitchListTile(value: s.hapticsEnabled, onChanged: (v) => _set({'hapticsEnabled': v}), title: Text(context.tr('لرزش لمسی', 'Haptic feedback'))),
            ],
          ),
          SettingsGroup(
            title: context.tr('تم‌های ذخیره‌شده', 'Saved themes'),
            icon: Icons.bookmarks_rounded,
            children: [
              for (final t in s.customThemes)
                ListTile(
                  leading: CircleAvatar(backgroundColor: Color(t.background), child: Icon(Icons.circle, color: Color(t.neon), size: 18)),
                  title: Text(t.name),
                  subtitle: Text(t.fontFamily),
                  onTap: () => _set({
                    'presetId': 'custom',
                    'primaryColor': t.primary,
                    'neonColor': t.neon,
                    'buttonColor': t.button,
                    'searchBarColor': t.searchBar,
                    'cardColor': t.card,
                    'backgroundColor': t.background,
                    'fontFamily': t.fontFamily,
                    'backgroundImage': t.backgroundImage,
                    'backgroundOpacity': t.backgroundOpacity,
                  }),
                  trailing: IconButton(
                    icon: Icon(Icons.delete_outline_rounded, color: mz.error),
                    onPressed: () => _set({'customThemes': s.customThemes.where((e) => e != t).map((e) => e.toJson()).toList()}),
                  ),
                ),
              ListTile(
                leading: Icon(Icons.save_rounded, color: mz.neon),
                title: Text(context.tr('ذخیره تم فعلی با نام دلخواه', 'Save the current theme with a name')),
                onTap: () async {
                  final c = TextEditingController();
                  final name = await showDialog<String>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text(ctx.tr('نام تم', 'Theme name')),
                      content: TextField(controller: c, autofocus: true, onSubmitted: (v) => Navigator.pop(ctx, v)),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('انصراف', 'Cancel'))),
                        FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: Text(ctx.tr('ذخیره', 'Save'))),
                      ],
                    ),
                  );
                  if (name == null || name.trim().isEmpty) return;
                  final t = CustomTheme(
                    name: name.trim(),
                    primary: s.primaryColor,
                    neon: s.neonColor,
                    button: s.buttonColor,
                    searchBar: s.searchBarColor,
                    card: s.cardColor,
                    background: s.backgroundColor == 0 ? 0xFF121212 : s.backgroundColor,
                    fontFamily: s.fontFamily,
                    backgroundImage: s.backgroundImage,
                    backgroundOpacity: s.backgroundOpacity,
                  );
                  _set({
                    'customThemes': [...s.customThemes.where((e) => e.name != t.name).map((e) => e.toJson()), t.toJson()]
                  });
                  if (context.mounted) showToast(context, context.tr('تم ذخیره شد ✓', 'Theme saved ✓'));
                },
              ),
              ListTile(
                leading: const Icon(Icons.restart_alt_rounded),
                title: Text(context.tr('بازگشت به تم پیش‌فرض', 'Reset to the default theme')),
                onTap: () {
                  const d = AppSettings();
                  _set({
                    'themeMode': d.themeMode.name,
                    'presetId': d.presetId,
                    'primaryColor': d.primaryColor,
                    'neonColor': d.neonColor,
                    'buttonColor': d.buttonColor,
                    'searchBarColor': d.searchBarColor,
                    'cardColor': d.cardColor,
                    'backgroundColor': d.backgroundColor,
                    'backgroundImage': null,
                    'fontFamily': d.fontFamily,
                    'fontScale': d.fontScale,
                    'fontWeight': d.fontWeight,
                  });
                },
              ),
            ],
          ),
        ]);
      });

  // --------------------------------------------------------------- display --
  Widget _display() => Consumer(builder: (context, ref, _) {
        final s = ref.watch(settingsProvider);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SettingsGroup(
            title: context.tr('نمایش محصولات', 'Product display'),
            icon: Icons.view_list_rounded,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: SegmentedButton<ProductViewMode>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(value: ProductViewMode.list, icon: const Icon(Icons.view_agenda_rounded), label: Text(context.tr('لیستی', 'List'))),
                    ButtonSegment(value: ProductViewMode.largeCard, icon: const Icon(Icons.grid_view_rounded), label: Text(context.tr('کارت بزرگ', 'Large card'))),
                    ButtonSegment(value: ProductViewMode.smallCard, icon: const Icon(Icons.apps_rounded), label: Text(context.tr('کارت کوچک', 'Small card'))),
                  ],
                  selected: {s.viewMode},
                  onSelectionChanged: (v) => _set({'viewMode': v.first.name}),
                ),
              ),
              SwitchListTile(value: s.showImages, onChanged: (v) => _set({'showImages': v}), title: Text(context.tr('نمایش تصویر', 'Show image'))),
              SwitchListTile(value: s.showBarcode, onChanged: (v) => _set({'showBarcode': v}), title: Text(context.tr('نمایش بارکد', 'Show barcode'))),
            ],
          ),
          SettingsGroup(
            title: context.tr('صفحه اصلی', 'Home page'),
            icon: Icons.home_rounded,
            children: [
              SwitchListTile(value: s.showDashboard, onChanged: (v) => _set({'showDashboard': v}), title: Text(context.tr('داشبورد و آمار', 'Dashboard & stats'))),
              SwitchListTile(value: s.showQuickActions, onChanged: (v) => _set({'showQuickActions': v}), title: Text(context.tr('دسترسی سریع', 'Quick access'))),
              SwitchListTile(value: s.showFrequent, onChanged: (v) => _set({'showFrequent': v}), title: Text(context.tr('محصولات پرکاربرد و جدید', 'Frequent & new products'))),
              SwitchListTile(
                value: s.salesModuleEnabled,
                onChanged: (v) => _set({'salesModuleEnabled': v}),
                title: Text(context.tr('فروش، خرید و گزارش‌ها', 'Sales, purchases & reports')),
                subtitle: Text(context.tr('خاموش = فقط مدیریت کالا و قیمت', 'Off = product & price management only')),
              ),
            ],
          ),
          SettingsGroup(
            title: context.tr('حالت‌ها و حرکات', 'Modes & gestures'),
            icon: Icons.swipe_rounded,
            children: [
              SwitchListTile(
                value: s.storeMode,
                onChanged: (v) => _set({'storeMode': v}),
                title: Text(context.tr('حالت فروشگاه سریع', 'Fast store mode')),
                subtitle: Text(context.tr('اسکنر مستقیم، دکمه‌های بزرگ‌تر، قیمت درشت', 'Direct scanner, bigger buttons, large price')),
              ),
              SwitchListTile(
                value: s.oneHandMode,
                onChanged: (v) => _set({'oneHandMode': v}),
                title: Text(context.tr('حالت استفاده با یک دست', 'One-handed mode')),
                subtitle: Text(context.tr('اسکن، جستجو و افزودن در پایین صفحه', 'Scan, search and add at the bottom')),
              ),
              SwitchListTile(
                value: s.swipeActionsEnabled,
                onChanged: (v) => _set({'swipeActionsEnabled': v}),
                title: Text(context.tr('کشیدن کارت‌ها به چپ و راست', 'Swipe cards left / right')),
              ),
              SwitchListTile(
                value: s.longPressMenuEnabled,
                onChanged: (v) => _set({'longPressMenuEnabled': v}),
                title: Text(context.tr('منوی لمس طولانی', 'Long-press menu')),
              ),
              SwitchListTile(
                value: s.lowStockWarnings,
                onChanged: (v) => _set({'lowStockWarnings': v}),
                title: Text(context.tr('هشدار موجودی کم', 'Low stock warnings')),
              ),
              SwitchListTile(
                value: s.priceHistoryEnabled,
                onChanged: (v) => _set({'priceHistoryEnabled': v}),
                title: Text(context.tr('ثبت تاریخچه تغییر قیمت', 'Record price history')),
              ),
            ],
          ),
        ]);
      });

  // --------------------------------------------------------------- scanner --
  Widget _scanner() => Consumer(builder: (context, ref, _) {
        final s = ref.watch(settingsProvider);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SettingsGroup(
            title: context.tr('اسکنر', 'Scanner'),
            icon: Icons.qr_code_scanner_rounded,
            children: [
              SwitchListTile(value: s.scannerQuickOpen, onChanged: (v) => _set({'scannerQuickOpen': v}), title: Text(context.tr('دوربین سریع', 'Quick camera'))),
              SwitchListTile(value: s.scannerTorchOnStart, onChanged: (v) => _set({'scannerTorchOnStart': v}), title: Text(context.tr('چراغ قوه هنگام شروع', 'Flashlight on start'))),
              SwitchListTile(
                value: s.scannerContinuous,
                onChanged: (v) => _set({'scannerContinuous': v}),
                title: Text(context.tr('اسکن پیوسته', 'Continuous scanning')),
                subtitle: Text(context.tr('اسکن چند کالا پشت سر هم بدون بستن دوربین', 'Scan several items in a row without closing the camera')),
              ),
              SwitchListTile(value: s.scanSound, onChanged: (v) => _set({'scanSound': v}), title: Text(context.tr('صدای اسکن', 'Scan sound'))),
              SwitchListTile(value: s.scanVibrate, onChanged: (v) => _set({'scanVibrate': v}), title: Text(context.tr('لرزش هنگام اسکن', 'Vibrate on scan'))),
            ],
          ),
          SettingsGroup(
            title: context.tr('صدا و اعلان', 'Sound & notifications'),
            icon: Icons.volume_up_rounded,
            children: [
              SwitchListTile(value: s.soundMuted, onChanged: (v) => _set({'soundMuted': v}), title: Text(context.tr('بی‌صدا', 'Mute'))),
              SwitchListTile(value: s.scanSound, onChanged: (v) => _set({'scanSound': v}), title: Text(context.tr('صدای موفقیت', 'Success sound'))),
              ListTile(
                title: Text(context.tr('شدت اعلان‌ها', 'Notification intensity')),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(value: 0, label: Text(context.tr('کم', 'Low'))),
                      ButtonSegment(value: 1, label: Text(context.tr('متوسط', 'Medium'))),
                      ButtonSegment(value: 2, label: Text(context.tr('زیاد', 'High'))),
                    ],
                    selected: {s.notificationIntensity.clamp(0, 2)},
                    onSelectionChanged: (v) {
                      _set({'notificationIntensity': v.first});
                      if (s.hapticsEnabled) {
                        switch (v.first) {
                          case 0:
                            HapticFeedback.selectionClick();
                          case 1:
                            HapticFeedback.mediumImpact();
                          default:
                            HapticFeedback.heavyImpact();
                        }
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
        ]);
      });

  // -------------------------------------------------------------- language --
  Widget _language() => Consumer(builder: (context, ref, _) {
        final s = ref.watch(settingsProvider);
        final currency = TextEditingController(text: s.currency);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SettingsGroup(
            title: context.tr('زبان برنامه', 'App language'),
            icon: Icons.translate_rounded,
            children: [
              RadioListTile<String>(value: 'fa', groupValue: s.language, onChanged: (v) => _set({'language': v}), title: const Text('فارسی (راست به چپ)')),
              RadioListTile<String>(value: 'en', groupValue: s.language, onChanged: (v) => _set({'language': v}), title: const Text('English (left to right)')),
              if (s.language == 'fa')
                SwitchListTile(value: s.persianDigits, onChanged: (v) => _set({'persianDigits': v}), title: const Text('نمایش اعداد فارسی (۱۲۳)')),
            ],
          ),
          SettingsGroup(
            title: context.tr('واحد پول', 'Currency'),
            icon: Icons.payments_rounded,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final c in const ['تومان', 'ریال', 'افغانی', 'USD', 'EUR', ''])
                    ChoiceChip(
                      label: Text(c.isEmpty ? context.tr('بدون واحد', 'None') : c),
                      selected: s.currency == c,
                      onSelected: (_) => _set({'currency': c}),
                    ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: TextField(
                  controller: currency,
                  decoration: InputDecoration(labelText: context.tr('واحد دلخواه', 'Custom unit'), isDense: true),
                  onSubmitted: (v) => _set({'currency': v.trim()}),
                ),
              ),
              ListTile(dense: true, title: Text('${context.tr('نمونه', 'Example')}: ${Fmt.price(1250000)}')),
            ],
          ),
        ]);
      });

  // -------------------------------------------------------------- security --
  Future<void> _setLock() async {
    final s = ref.read(settingsProvider);
    final type = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(ctx.tr('نوع قفل', 'Lock type')),
        children: [
          SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 'pin'), child: ListTile(leading: const Icon(Icons.pin_rounded), title: Text(ctx.tr('پین عددی', 'Numeric PIN')))),
          SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 'password'), child: ListTile(leading: const Icon(Icons.password_rounded), title: Text(ctx.tr('رمز عبور', 'Password')))),
        ],
      ),
    );
    if (type == null || !mounted) return;
    final secret = await askSecret(context,
        title: type == 'pin' ? context.tr('پین جدید', 'New PIN') : context.tr('رمز عبور جدید', 'New password'),
        confirm: true,
        numeric: type == 'pin');
    if (secret == null) return;
    final (hash, salt) = ref.read(servicesProvider).security.createSecret(secret);
    _set({'lockEnabled': true, 'lockType': type, 'lockHash': hash, 'lockSalt': salt, 'lockOnStart': s.lockOnStart});
    if (mounted) showToast(context, context.tr('قفل برنامه فعال شد ✓', 'App lock enabled ✓'));
  }

  Future<bool> _verifyLock() async {
    final s = ref.read(settingsProvider);
    if (!s.hasLockSecret) return true;
    final pw = await askSecret(context, title: context.tr('رمز فعلی قفل', 'Current lock secret'), numeric: s.lockType == 'pin', minLength: 1);
    if (pw == null) return false;
    final ok = ref.read(servicesProvider).security.verify(pw, s.lockHash, s.lockSalt);
    if (!ok && mounted) showToast(context, context.tr('رمز اشتباه است.', 'Wrong password.'), kind: ToastKind.error);
    return ok;
  }

  Future<void> _setManager() async {
    final s = ref.read(settingsProvider);
    if (s.hasManagerPassword) {
      final ok = await requireManager(context, ref, always: true);
      if (!ok || !mounted) return;
    }
    final pw = await askSecret(context,
        title: context.tr('رمز مدیر جدید', 'New manager password'),
        message: context.tr('برای حذف کامل اطلاعات، بازیابی و حالت محافظت فروشگاه لازم است.', 'Needed for full data deletion, restore and Store Protection Mode.'),
        confirm: true);
    if (pw == null) return;
    final (hash, salt) = ref.read(servicesProvider).security.createSecret(pw);
    _set({'managerHash': hash, 'managerSalt': salt});
    if (mounted) showToast(context, context.tr('رمز مدیر ذخیره شد ✓', 'Manager password saved ✓'));
  }

  Widget _security() => Consumer(builder: (context, ref, _) {
        final s = ref.watch(settingsProvider);
        final mz = context.mz;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SettingsGroup(
            title: context.tr('قفل برنامه', 'App lock'),
            icon: Icons.lock_rounded,
            children: [
              SwitchListTile(
                value: s.lockEnabled && s.hasLockSecret,
                title: Text(context.tr('قفل برنامه (اختیاری)', 'App lock (optional)')),
                subtitle: Text(s.lockEnabled && s.hasLockSecret
                    ? (s.lockType == 'pin' ? context.tr('پین عددی', 'Numeric PIN') : context.tr('رمز عبور', 'Password'))
                    : context.tr('خاموش', 'Off')),
                onChanged: (v) async {
                  if (v) {
                    await _setLock();
                  } else if (await _verifyLock()) {
                    _set({'lockEnabled': false, 'lockHash': null, 'lockSalt': null, 'biometricEnabled': false});
                  }
                },
              ),
              if (s.lockEnabled && s.hasLockSecret) ...[
                ListTile(
                  leading: Icon(Icons.edit_rounded, color: mz.neon),
                  title: Text(context.tr('تغییر رمز / پین', 'Change password / PIN')),
                  onTap: () async {
                    if (await _verifyLock()) await _setLock();
                  },
                ),
                FutureBuilder<bool>(
                  future: ref.read(servicesProvider).security.biometricAvailable(),
                  builder: (context, snap) => SwitchListTile(
                    value: s.biometricEnabled && (snap.data ?? false),
                    onChanged: (snap.data ?? false)
                        ? (v) async {
                            if (v) {
                              final ok = await ref.read(servicesProvider).security.authenticateBiometric(
                                  context.tr('برای فعال‌سازی اثر انگشت تأیید کنید', 'Confirm to enable fingerprint'));
                              if (!ok) return;
                            }
                            _set({'biometricEnabled': v});
                          }
                        : null,
                    title: Text(Platform.isWindows ? 'Windows Hello' : context.tr('اثر انگشت', 'Fingerprint')),
                    subtitle: (snap.data ?? false) ? null : Text(context.tr('در این دستگاه در دسترس نیست', 'Not available on this device')),
                  ),
                ),
              ],
            ],
          ),
          SettingsGroup(
            title: context.tr('مدیر فروشگاه', 'Store manager'),
            icon: Icons.admin_panel_settings_rounded,
            children: [
              ListTile(
                leading: Icon(Icons.key_rounded, color: mz.neon),
                title: Text(s.hasManagerPassword ? context.tr('تغییر رمز مدیر', 'Change manager password') : context.tr('تعیین رمز مدیر', 'Set manager password')),
                onTap: _setManager,
              ),
              SwitchListTile(
                value: s.storeProtectionMode,
                title: Text(context.tr('حالت محافظت فروشگاه', 'Store Protection Mode')),
                subtitle: Text(context.tr('حذف، ویرایش قیمت، بازیابی و تغییرات مهم نیاز به رمز مدیر دارند و پشتیبان‌گیری خودکار همیشه فعال است.',
                    'Deleting, editing prices, restoring and important changes require the manager password; automatic backup is always on.')),
                onChanged: (v) async {
                  if (v && !s.hasManagerPassword) {
                    await _setManager();
                    if (!ref.read(settingsProvider).hasManagerPassword) return;
                  } else if (!v) {
                    if (!await requireManager(context, ref, always: true)) return;
                  }
                  _set({'storeProtectionMode': v});
                },
              ),
              if (s.hasManagerPassword)
                ListTile(
                  leading: Icon(Icons.key_off_rounded, color: mz.error),
                  title: Text(context.tr('حذف رمز مدیر', 'Remove manager password')),
                  onTap: () async {
                    if (!await requireManager(context, ref, always: true)) return;
                    _set({'managerHash': null, 'managerSalt': null, 'storeProtectionMode': false});
                  },
                ),
            ],
          ),
        ]);
      });

  // ------------------------------------------------------------------ data --
  Widget _data() => Consumer(builder: (context, ref, _) {
        final mz = context.mz;
        Widget link(IconData i, String t, Widget page, {String? sub}) => ListTile(
              leading: Icon(i, color: mz.neon),
              title: Text(t),
              subtitle: sub == null ? null : Text(sub),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => page)),
            );
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SettingsGroup(
            title: context.tr('اطلاعات', 'Data'),
            icon: Icons.storage_rounded,
            children: [
              link(Icons.backup_rounded, context.tr('پشتیبان‌گیری و بازیابی', 'Backup & restore'), const BackupScreen()),
              link(Icons.category_rounded, context.tr('دسته‌بندی‌ها', 'Categories'), const CategoriesScreen()),
              link(Icons.delete_sweep_rounded, context.tr('سطل بازیافت', 'Recycle Bin'), const RecycleBinScreen()),
              link(Icons.phonelink_rounded, context.tr('اتصال گوشی و کامپیوتر', 'Phone ↔ PC connection'), const ConnectionScreen()),
            ],
          ),
        ]);
      });

  // -------------------------------------------------------------- advanced --
  Widget _advanced() => Consumer(builder: (context, ref, _) {
        ref.watch(dataVersionProvider);
        final services = ref.read(servicesProvider);
        final mz = context.mz;
        final paths = services.paths;
        int dirSize(String path) {
          try {
            final d = Directory(path);
            if (!d.existsSync()) return 0;
            return d.listSync(recursive: true).whereType<File>().fold<int>(0, (s, f) {
              try {
                return s + f.lengthSync();
              } catch (_) {
                return s;
              }
            });
          } catch (_) {
            return 0;
          }
        }

        final dbSize = dirSize(paths.database);
        final imgSize = dirSize(paths.images);
        final bakSize = dirSize(paths.backup);
        final cacheSize = dirSize(paths.cache) + dirSize(paths.logs);
        final health = services.lastHealth;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SettingsGroup(
            title: context.tr('اطلاعات پایگاه داده', 'Database information'),
            icon: Icons.dns_rounded,
            children: [
              ListTile(dense: true, title: Text(context.tr('تعداد محصولات', 'Products')), trailing: Text(Fmt.number(services.products.count()))),
              ListTile(dense: true, title: Text(context.tr('در سطل بازیافت', 'In Recycle Bin')), trailing: Text(Fmt.number(services.products.count(deleted: true)))),
              ListTile(dense: true, title: Text(context.tr('دسته‌بندی‌ها', 'Categories')), trailing: Text(Fmt.number(services.categories.all().length))),
              ListTile(dense: true, title: Text(context.tr('حجم پایگاه داده', 'Database size')), trailing: Text(Fmt.fileSize(dbSize))),
              ListTile(dense: true, title: Text(context.tr('تصاویر', 'Images')), trailing: Text(Fmt.fileSize(imgSize))),
              ListTile(dense: true, title: Text(context.tr('نسخه‌های پشتیبان', 'Backups')), trailing: Text(Fmt.fileSize(bakSize))),
              ListTile(
                dense: true,
                title: Text(context.tr('فضای استفاده‌شده کل', 'Total storage used')),
                trailing: Text(Fmt.fileSize(dbSize + imgSize + bakSize + cacheSize), style: TextStyle(color: mz.neon, fontWeight: FontWeight.w800)),
              ),
              ListTile(
                dense: true,
                leading: Icon(health?.healthy ?? true ? Icons.check_circle_rounded : Icons.error_rounded,
                    color: health?.healthy ?? true ? mz.success : mz.warning),
                title: Text(context.tr('وضعیت سلامت', 'Health status')),
                trailing: Text(health?.healthy ?? true ? context.tr('سالم', 'Healthy') : context.tr('نیاز به بررسی', 'Needs attention')),
              ),
            ],
          ),
          SettingsGroup(
            title: context.tr('ابزارها', 'Tools'),
            icon: Icons.build_rounded,
            children: [
              ListTile(
                leading: Icon(Icons.health_and_safety_rounded, color: mz.neon),
                title: Text(context.tr('بررسی و تعمیر پایگاه داده', 'Check & repair database')),
                onTap: () async {
                  final r = await runWithProgress(context, context.tr('در حال بررسی...', 'Checking...'), () async {
                    final h = MaintenanceService.check(services.db);
                    MaintenanceService.optimize(services.db);
                    return h;
                  });
                  services.lastHealth = r;
                  ref.read(dataVersionProvider.notifier).bump();
                  if (!context.mounted) return;
                  showToast(
                    context,
                    r.repaired.isEmpty
                        ? context.tr('پایگاه داده سالم است ✓', 'The database is healthy ✓')
                        : '${context.tr('برطرف شد', 'Repaired')}: ${r.repaired.join('، ')}',
                    kind: r.healthy || r.repaired.isNotEmpty ? ToastKind.success : ToastKind.warning,
                  );
                },
              ),
              ListTile(
                leading: Icon(Icons.cleaning_services_rounded, color: mz.neon),
                title: Text(context.tr('پاک کردن حافظه موقت', 'Clear cache')),
                subtitle: Text(Fmt.fileSize(dirSize(paths.cache))),
                onTap: () async {
                  final keep = {
                    ...services.products.allImagePaths(),
                    if (ref.read(settingsProvider).backgroundImage != null) ref.read(settingsProvider).backgroundImage!,
                    for (final t in ref.read(settingsProvider).customThemes)
                      if (t.backgroundImage != null) t.backgroundImage!,
                  };
                  final removed = await runWithProgress(context, context.tr('در حال پاک‌سازی...', 'Cleaning...'), () async {
                    final d = Directory(paths.cache);
                    if (d.existsSync()) {
                      for (final e in d.listSync()) {
                        try {
                          e.deleteSync(recursive: true);
                        } catch (_) {}
                      }
                    }
                    return services.images.cleanOrphans(keep);
                  });
                  ref.read(dataVersionProvider.notifier).bump();
                  if (context.mounted) {
                    showToast(context, '${context.tr('حافظه موقت پاک شد', 'Cache cleared')} (${Fmt.number(removed)} ${context.tr('تصویر بلااستفاده', 'unused images')})');
                  }
                },
              ),
              ListTile(
                leading: Icon(Icons.folder_rounded, color: mz.neon),
                title: Text(context.tr('مدیریت فایل‌ها', 'File management')),
                subtitle: Text(paths.root, textDirection: TextDirection.ltr, maxLines: 2, overflow: TextOverflow.ellipsis),
                trailing: const Icon(Icons.copy_rounded, size: 18),
                onTap: () {
                  if (Platform.isWindows) {
                    Process.run('explorer', [paths.root]);
                  } else {
                    Clipboard.setData(ClipboardData(text: paths.root));
                    showToast(context, context.tr('مسیر کپی شد', 'Path copied'), kind: ToastKind.info);
                  }
                },
              ),
              ListTile(
                leading: Icon(Icons.receipt_long_rounded, color: mz.neon),
                title: Text(context.tr('گزارش خطاها و رویدادها', 'Error & event log')),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LogsScreen())),
              ),
              ListTile(
                leading: Icon(Icons.school_rounded, color: mz.neon),
                title: Text(context.tr('نمایش دوباره راهنما', 'Show the guide again')),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GuideScreen())),
              ),
              ListTile(
                leading: const Icon(Icons.settings_backup_restore_rounded),
                title: Text(context.tr('بازگشت همه تنظیمات به پیش‌فرض', 'Reset all settings to default')),
                onTap: () async {
                  final ok = await confirmDialog(context,
                      title: context.tr('بازنشانی تنظیمات', 'Reset settings'),
                      message: context.tr('همه تنظیمات (به جز رمزها و اطلاعات فروشگاه) به حالت اولیه برمی‌گردند.',
                          'All settings (except passwords and store data) return to defaults.'));
                  if (!ok) return;
                  final cur = ref.read(settingsProvider);
                  const d = AppSettings();
                  final m = d.toMap().map((k, v) => MapEntry(k, v));
                  final keep = cur.toMap();
                  for (final k in [
                    'lockEnabled', 'lockType', 'lockHash', 'lockSalt', 'biometricEnabled', 'managerHash', 'managerSalt',
                    'storeProtectionMode', 'deviceId', 'linkHostCode', 'onboardingDone', 'lastVersion', 'lastAutoBackupAt',
                    'linkLastHost', 'linkLastPort', 'linkLastToken', 'linkLastName', 'linkLastDeviceId', 'language',
                  ]) {
                    if (keep.containsKey(k)) m[k] = keep[k]!;
                  }
                  ref.read(settingsProvider.notifier).replace(AppSettings.fromMap(m));
                  LoggingService.instance.info('settings', 'reset to defaults');
                },
              ),
            ],
          ),
          SettingsGroup(
            title: context.tr('نسخه برنامه', 'App version'),
            icon: Icons.info_rounded,
            children: [
              ListTile(
                title: Text('${AppInfo.name} ${AppInfo.version} (${AppInfo.build})'),
                subtitle: Text('${Platform.operatingSystem} • ${AppInfo.credit}'),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AboutScreen())),
              ),
            ],
          ),
        ]);
      });
}

/// Rebuilds the sub-page content whenever settings change.
class _SubPage extends ConsumerWidget {
  final Widget Function() builder;
  const _SubPage({required this.builder});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(settingsProvider);
    return ListView(padding: const EdgeInsets.all(16), children: [builder()]);
  }
}

class _PresetTile extends StatelessWidget {
  final String name;
  final Color bg;
  final Color neon;
  final Color card;
  final bool selected;
  final VoidCallback onTap;
  const _PresetTile({required this.name, required this.bg, required this.neon, required this.card, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        width: 120,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? neon : Colors.white24, width: selected ? 2.5 : 1),
          boxShadow: selected ? [BoxShadow(color: neon.withValues(alpha: 0.5), blurRadius: 16)] : null,
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(height: 10, width: 60, decoration: BoxDecoration(color: neon, borderRadius: BorderRadius.circular(6))),
          const SizedBox(height: 6),
          Container(height: 22, decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(8))),
          const SizedBox(height: 8),
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
        ]),
      ),
    );
  }
}
