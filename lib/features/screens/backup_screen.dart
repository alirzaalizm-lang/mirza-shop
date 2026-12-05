import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import '../../core/l10n/lang.dart';
import '../../core/models/app_settings.dart';
import '../../core/models/records.dart';
import '../../core/providers/providers.dart';
import '../../core/services/backup_service.dart';
import '../../core/services/logging_service.dart';
import '../../core/services/maintenance_service.dart';
import '../../core/utils/formatters.dart';
import '../themes/app_theme.dart';
import '../widgets/common.dart';
import 'product_actions.dart';

/// Backup & restore (spec §7.1–7.5, §13.5, §27.2–27.3, §27.5, §27.8):
/// manual and automatic multi-version backups, optional encryption,
/// restore with confirmation, export/share, full wipe with multi-step
/// confirmation.
class BackupScreen extends ConsumerStatefulWidget {
  final bool startRestore;
  const BackupScreen({super.key, this.startRestore = false});
  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.startRestore) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _restoreChooser());
    }
  }

  String _kindLabel(String kind) => switch (kind) {
        BackupKind.manual => context.tr('دستی', 'Manual'),
        BackupKind.daily => context.tr('خودکار روزانه', 'Daily auto'),
        BackupKind.weekly => context.tr('خودکار هفتگی', 'Weekly auto'),
        BackupKind.exit => context.tr('هنگام خروج', 'On exit'),
        BackupKind.preUpdate => context.tr('قبل از به‌روزرسانی', 'Before update'),
        BackupKind.preRestore => context.tr('قبل از بازیابی', 'Before restore'),
        BackupKind.preWipe => context.tr('قبل از پاک‌سازی', 'Before wipe'),
        _ => kind,
      };

  // ---------------------------------------------------------------- create --
  Future<void> _create() async {
    final encrypt = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.backup_rounded, color: ctx.mz.neon, size: 36),
        title: Text(ctx.tr('ایجاد نسخه پشتیبان', 'Create backup')),
        content: Text(ctx.tr('نسخه پشتیبان شامل همه محصولات، دسته‌بندی‌ها، تصاویر، تنظیمات و سوابق است. رمزگذاری شود؟',
            'The backup includes all products, categories, images, settings and records. Encrypt it?')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('انصراف', 'Cancel'))),
          OutlinedButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('بدون رمز', 'No password'))),
          FilledButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.lock_rounded, size: 18),
            label: Text(ctx.tr('رمزگذاری', 'Encrypt')),
          ),
        ],
      ),
    );
    if (encrypt == null || !mounted) return;
    String? password;
    if (encrypt) {
      password = await askSecret(context,
          title: context.tr('رمز فایل پشتیبان', 'Backup password'),
          message: context.tr('این رمز قابل بازیابی نیست؛ آن را فراموش نکنید.', 'This password cannot be recovered; do not forget it.'),
          confirm: true);
      if (password == null || !mounted) return;
    }
    try {
      final rec = await runWithProgress(context, context.tr('در حال ایجاد نسخه پشتیبان...', 'Creating backup...'),
          () => ref.read(servicesProvider).backups.createBackup(kind: BackupKind.manual, password: password));
      ref.read(dataVersionProvider.notifier).bump();
      if (!mounted) return;
      showToast(context, context.tr('نسخه پشتیبان ایجاد شد ✓', 'Backup created ✓'),
          action: SnackBarAction(label: context.tr('ارسال', 'Share'), onPressed: () => _share(rec)));
    } catch (e, st) {
      LoggingService.instance.error('backup.create', e, st);
      if (mounted) showToast(context, context.tr('مشکلی پیش آمد. لطفاً دوباره تلاش کنید.', 'A problem occurred. Please try again.'), kind: ToastKind.error);
    }
  }

  Future<void> _share(BackupRecord b) async {
    if (!File(b.filePath).existsSync()) {
      showToast(context, context.tr('فایل پیدا نشد.', 'File not found.'), kind: ToastKind.error);
      return;
    }
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      final dir = await FilePicker.platform.getDirectoryPath(dialogTitle: context.tr('محل ذخیره نسخه پشتیبان', 'Where to save the backup'));
      if (dir == null) return;
      final target = p.join(dir, p.basename(b.filePath));
      await File(b.filePath).copy(target);
      if (mounted) showToast(context, '${context.tr('ذخیره شد', 'Saved')}: $target');
      return;
    }
    await Share.shareXFiles([XFile(b.filePath)], subject: 'Mirza Shop backup', text: p.basename(b.filePath));
  }

  // --------------------------------------------------------------- restore --
  Future<void> _restoreChooser() async {
    final latest = ref.read(servicesProvider).backups.latest();
    final r = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(ctx.tr('بازیابی اطلاعات', 'Restore data'), style: ctx.tt.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (latest != null)
            ListTile(
              leading: Icon(Icons.history_rounded, color: ctx.mz.neon),
              title: Text(ctx.tr('آخرین نسخه پشتیبان', 'Latest backup')),
              subtitle: Text('${Fmt.date(latest.createdAt, withTime: true)} • ${Fmt.number(latest.productCount)} ${ctx.tr('کالا', 'items')}'),
              onTap: () => Navigator.pop(ctx, 'latest'),
            ),
          ListTile(
            leading: Icon(Icons.folder_open_rounded, color: ctx.mz.neon),
            title: Text(ctx.tr('انتخاب فایل پشتیبان', 'Choose a backup file')),
            subtitle: const Text('.msbak'),
            onTap: () => Navigator.pop(ctx, 'file'),
          ),
          ListTile(
            leading: Icon(Icons.list_rounded, color: ctx.mz.neon),
            title: Text(ctx.tr('انتخاب از فهرست نسخه‌ها', 'Choose from the list')),
            onTap: () => Navigator.pop(ctx, 'list'),
          ),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (!mounted) return;
    if (r == 'latest' && latest != null) await _restore(latest.filePath);
    if (r == 'file') await _restoreFromFile();
  }

  Future<void> _restoreFromFile() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.any, dialogTitle: context.tr('انتخاب فایل پشتیبان', 'Choose a backup file'));
    final path = res?.files.single.path;
    if (path == null || !mounted) return;
    await _restore(path);
  }

  Future<void> _restore(String path) async {
    if (!await requireManager(context, ref)) return;
    if (!mounted) return;
    final ok = await confirmDialog(
      context,
      title: context.tr('بازیابی اطلاعات', 'Restore data'),
      message: context.tr('اطلاعات فعلی جایگزین خواهد شد. ادامه می‌دهید؟', 'Current information will be replaced. Do you continue?'),
      confirmText: context.tr('بازیابی', 'Restore'),
      danger: true,
      icon: Icons.settings_backup_restore_rounded,
    );
    if (!ok || !mounted) return;
    final services = ref.read(servicesProvider);
    String? password;
    for (var attempt = 0; attempt < 4; attempt++) {
      try {
        final prepared = await runWithProgress(context, context.tr('در حال بررسی فایل...', 'Checking the file...'),
            () => services.backups.prepareRestore(path, password: password));
        if (!mounted) return;
        await runWithProgress(context, context.tr('در حال بازیابی...', 'Restoring...'), () async {
          // Safety copy of the current data first (spec §27.3).
          try {
            if (services.products.count() > 0) await services.backups.createBackup(kind: BackupKind.preRestore);
          } catch (_) {}
          services.closeDb();
          try {
            await services.backups.applyRestore(prepared);
          } finally {
            services.reopen();
          }
          services.lastHealth = MaintenanceService.check(services.db);
          services.backups.syncWithFolder();
        });
        ref.read(settingsProvider.notifier).reload();
        ref.read(dataVersionProvider.notifier).bump();
        if (mounted) showToast(context, context.tr('اطلاعات با موفقیت بازیابی شد ✓', 'Data restored successfully ✓'));
        return;
      } on BackupException catch (e) {
        if (!mounted) return;
        if (e.code == 'password-required' || e.code == 'wrong-password') {
          if (e.code == 'wrong-password') showToast(context, context.tr('رمز اشتباه است.', 'Wrong password.'), kind: ToastKind.error);
          password = await askSecret(context,
              title: context.tr('رمز فایل پشتیبان', 'Backup password'),
              message: context.tr('این فایل رمزگذاری شده است.', 'This file is encrypted.'),
              minLength: 1);
          if (password == null) return;
          continue;
        }
        showToast(
          context,
          e.code == 'newer-version'
              ? context.tr('این فایل با نسخه جدیدتر برنامه ساخته شده است. ابتدا برنامه را به‌روزرسانی کنید.',
                  'This file was made by a newer app version. Update the app first.')
              : context.tr('بازیابی ناموفق بود. فایل معتبر نیست.', 'Restore failed. The file is not valid.'),
          kind: ToastKind.error,
        );
        return;
      } catch (e, st) {
        LoggingService.instance.error('backup.restore', e, st);
        if (mounted) showToast(context, context.tr('بازیابی ناموفق بود. فایل معتبر نیست.', 'Restore failed. The file is not valid.'), kind: ToastKind.error);
        return;
      }
    }
  }

  Future<void> _delete(BackupRecord b) async {
    final ok = await confirmDialog(context,
        title: context.tr('حذف نسخه پشتیبان', 'Delete backup'),
        message: '${Fmt.date(b.createdAt, withTime: true)} – ${context.tr('حذف شود؟', 'delete it?')}',
        danger: true,
        icon: Icons.delete_rounded);
    if (!ok) return;
    ref.read(servicesProvider).backups.deleteBackup(b);
    ref.read(dataVersionProvider.notifier).bump();
  }

  // ------------------------------------------------------------------ wipe --
  /// Full deletion: manager password + multi-step confirmation (spec §27.5).
  Future<void> _wipe() async {
    if (!await requireManager(context, ref, always: true)) return;
    if (!mounted) return;
    final step1 = await confirmDialog(
      context,
      title: context.tr('حذف کامل اطلاعات', 'Delete all data'),
      message: context.tr('همه محصولات، فروش‌ها، خریدها و سوابق حذف می‌شوند. قبل از حذف یک نسخه پشتیبان خودکار ساخته می‌شود. ادامه می‌دهید؟',
          'All products, sales, purchases and records will be deleted. An automatic backup is made first. Continue?'),
      danger: true,
      icon: Icons.warning_amber_rounded,
    );
    if (!step1 || !mounted) return;
    final word = context.tr('حذف', 'DELETE');
    final c = TextEditingController();
    final step2 = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.dangerous_rounded, color: ctx.mz.error, size: 40),
        title: Text(ctx.tr('تأیید نهایی', 'Final confirmation')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(ctx.tr('برای تأیید، کلمه «$word» را تایپ کنید.', 'To confirm, type «$word».'), textAlign: TextAlign.center),
          const SizedBox(height: 10),
          TextField(controller: c, autofocus: true, textAlign: TextAlign.center),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('انصراف', 'Cancel'))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: ctx.mz.error, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, c.text.trim().toUpperCase() == word.toUpperCase()),
            child: Text(ctx.tr('حذف کامل', 'Delete everything')),
          ),
        ],
      ),
    );
    if (step2 != true || !mounted) {
      if (step2 == false && mounted) showToast(context, context.tr('عملیات لغو شد.', 'Cancelled.'), kind: ToastKind.info);
      return;
    }
    try {
      await runWithProgress(context, context.tr('در حال حذف...', 'Deleting...'), () => ref.read(servicesProvider).wipeAllData());
      ref.read(cartProvider.notifier).clear();
      ref.read(purchaseCartProvider.notifier).clear();
      ref.read(dataVersionProvider.notifier).bump();
      if (mounted) showToast(context, context.tr('همه اطلاعات حذف شد. نسخه پشتیبان قبل از حذف ذخیره شده است.', 'All data deleted. A backup was saved before deleting.'));
    } catch (e, st) {
      LoggingService.instance.error('wipe', e, st);
      if (mounted) showToast(context, context.tr('مشکلی پیش آمد. لطفاً دوباره تلاش کنید.', 'A problem occurred. Please try again.'), kind: ToastKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(backupsProvider);
    final s = ref.watch(settingsProvider);
    final mz = context.mz;
    final notifier = ref.read(settingsProvider.notifier);
    final last = list.isEmpty ? null : list.first;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('پشتیبان‌گیری و بازیابی', 'Backup & restore'))),
      body: AppBackground(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                GlassCard(
                  neonBorder: true,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      Icon(Icons.verified_user_rounded, color: mz.success, size: 30),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          last == null
                              ? context.tr('هنوز نسخه پشتیبانی ساخته نشده است.', 'No backup has been made yet.')
                              : '${context.tr('آخرین پشتیبان', 'Last backup')}: ${Fmt.date(last.createdAt, withTime: true)}',
                          style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _create,
                          icon: const Icon(Icons.backup_rounded),
                          label: Text(context.tr('پشتیبان‌گیری', 'Back up now')),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _restoreChooser,
                          icon: const Icon(Icons.settings_backup_restore_rounded),
                          label: Text(context.tr('بازیابی اطلاعات', 'Restore')),
                        ),
                      ),
                    ]),
                  ]),
                ),
                const SizedBox(height: 12),
                SettingsGroup(
                  title: context.tr('پشتیبان‌گیری خودکار', 'Automatic backup'),
                  icon: Icons.schedule_rounded,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: SegmentedButton<AutoBackupMode>(
                        segments: [
                          ButtonSegment(value: AutoBackupMode.off, label: Text(context.tr('خاموش', 'Off'))),
                          ButtonSegment(value: AutoBackupMode.daily, label: Text(context.tr('روزانه', 'Daily'))),
                          ButtonSegment(value: AutoBackupMode.weekly, label: Text(context.tr('هفتگی', 'Weekly'))),
                        ],
                        selected: {s.autoBackupMode},
                        onSelectionChanged: (v) => notifier.update({'autoBackupMode': v.first.name}),
                      ),
                    ),
                    SwitchListTile(
                      value: s.backupOnExit,
                      onChanged: (v) => notifier.update({'backupOnExit': v}),
                      title: Text(context.tr('پشتیبان‌گیری هنگام خروج', 'Back up on exit')),
                    ),
                    SwitchListTile(
                      value: s.backupBeforeUpdate,
                      onChanged: (v) => notifier.update({'backupBeforeUpdate': v}),
                      title: Text(context.tr('پشتیبان‌گیری قبل از به‌روزرسانی', 'Back up before updates')),
                    ),
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.info_outline_rounded),
                      title: Text(context.tr('۷ نسخه آخر روزانه، ۵ هفتگی و ۶ ماهانه نگهداری می‌شوند؛ نسخه‌های دستی حذف نمی‌شوند.',
                          'The last 7 daily, 5 weekly and 6 monthly copies are kept; manual backups are never removed.')),
                    ),
                  ],
                ),
                SectionTitle('${context.tr('نسخه‌های پشتیبان', 'Backups')} (${Fmt.number(list.length)})'),
                if (list.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(context.tr('فهرست خالی است.', 'The list is empty.'), textAlign: TextAlign.center),
                  ),
                for (final b in list)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: GlassCard(
                      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                      child: Row(children: [
                        Icon(b.encrypted ? Icons.lock_rounded : Icons.inventory_rounded, color: mz.neon),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(Fmt.date(b.createdAt, withTime: true), style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                            Text(
                              '${_kindLabel(b.kind)} • ${Fmt.number(b.productCount)} ${context.tr('کالا', 'items')} • ${Fmt.fileSize(b.sizeBytes)} • v${b.appVersion}',
                              style: context.tt.bodySmall,
                            ),
                          ]),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (v) {
                            switch (v) {
                              case 'restore':
                                _restore(b.filePath);
                              case 'share':
                                _share(b);
                              case 'delete':
                                _delete(b);
                            }
                          },
                          itemBuilder: (ctx) => [
                            PopupMenuItem(value: 'restore', child: Text(ctx.tr('بازیابی', 'Restore'))),
                            PopupMenuItem(value: 'share', child: Text(Platform.isAndroid ? ctx.tr('ارسال / ذخیره', 'Share / save') : ctx.tr('ذخیره در...', 'Save to...'))),
                            PopupMenuItem(value: 'delete', child: Text(ctx.tr('حذف', 'Delete'))),
                          ],
                        ),
                      ]),
                    ),
                  ),
                const SizedBox(height: 12),
                SettingsGroup(
                  title: context.tr('منطقه خطر', 'Danger zone'),
                  icon: Icons.warning_amber_rounded,
                  children: [
                    ListTile(
                      leading: Icon(Icons.delete_forever_rounded, color: mz.error),
                      title: Text(context.tr('حذف کامل اطلاعات', 'Delete all data'), style: TextStyle(color: mz.error)),
                      subtitle: Text(context.tr('نیاز به رمز مدیر و تأیید چندمرحله‌ای', 'Requires the manager password and multi-step confirmation')),
                      onTap: _wipe,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
