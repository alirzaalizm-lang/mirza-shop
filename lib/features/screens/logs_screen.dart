import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/lang.dart';
import '../../core/models/records.dart';
import '../../core/providers/providers.dart';
import '../../core/services/logging_service.dart';
import '../../core/utils/formatters.dart';
import '../themes/app_theme.dart';
import '../widgets/common.dart';

/// Error & event log (spec §13.6) plus the product change history (§3.5).
class LogsScreen extends ConsumerStatefulWidget {
  const LogsScreen({super.key});
  @override
  ConsumerState<LogsScreen> createState() => _LogsScreenState();
}

class _LogsScreenState extends ConsumerState<LogsScreen> {
  int _v = 0;

  String _op(String op) => switch (op) {
        'insert' => context.tr('ثبت', 'Added'),
        'update' => context.tr('ویرایش', 'Edited'),
        'delete' => context.tr('حذف (سطل بازیافت)', 'Deleted (Recycle Bin)'),
        'restore' => context.tr('بازگردانی', 'Restored'),
        'purge' => context.tr('حذف دائمی', 'Permanently deleted'),
        'empty-recycle-bin' => context.tr('خالی کردن سطل بازیافت', 'Recycle Bin emptied'),
        'sale' => context.tr('فروش', 'Sale'),
        'purchase' => context.tr('خرید', 'Purchase'),
        _ => op,
      };

  @override
  Widget build(BuildContext context) {
    final mz = context.mz;
    final logs = LoggingService.instance.recent();
    final changes = ref.read(servicesProvider).products.changeLog();
    Color levelColor(LogEntry e) => switch (e.level) {
          'error' => mz.error,
          'warn' => mz.warning,
          _ => mz.neon,
        };
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          key: ValueKey(_v),
          title: Text(context.tr('گزارش‌ها و تاریخچه', 'Logs & history')),
          bottom: TabBar(tabs: [
            Tab(text: context.tr('تاریخچه تغییرات', 'Change history')),
            Tab(text: context.tr('خطاها و رویدادها', 'Errors & events')),
          ]),
          actions: [
            IconButton(
              tooltip: context.tr('کپی', 'Copy'),
              icon: const Icon(Icons.copy_rounded),
              onPressed: () {
                final text = logs.map((e) => '${e.createdAt.toIso8601String()} [${e.level}] ${e.section}: ${e.message}').join('\n');
                Clipboard.setData(ClipboardData(text: text));
                showToast(context, context.tr('کپی شد', 'Copied'), kind: ToastKind.info);
              },
            ),
            IconButton(
              tooltip: context.tr('پاک کردن گزارش خطاها', 'Clear error log'),
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () async {
                final ok = await confirmDialog(context,
                    title: context.tr('پاک کردن گزارش', 'Clear log'), message: context.tr('گزارش خطاها پاک شود؟', 'Clear the error log?'), danger: true);
                if (!ok) return;
                LoggingService.instance.clear();
                setState(() => _v++);
              },
            ),
          ],
        ),
        body: AppBackground(
          child: TabBarView(children: [
            changes.isEmpty
                ? EmptyState(icon: Icons.history_rounded, title: context.tr('تاریخچه‌ای ثبت نشده است', 'No history yet'))
                : ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: changes.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final c = changes[i];
                      return ListTile(
                        dense: true,
                        leading: Icon(Icons.edit_note_rounded, color: mz.neon),
                        title: Text('${_op(c.operation)} • ${c.productName}'),
                        subtitle: Text('${Fmt.date(c.changedAt, withTime: true)}${c.details.isEmpty ? '' : ' • ${c.details}'}',
                            maxLines: 2, overflow: TextOverflow.ellipsis),
                      );
                    },
                  ),
            logs.isEmpty
                ? EmptyState(icon: Icons.check_circle_outline_rounded, title: context.tr('خطایی ثبت نشده است', 'No errors logged'))
                : ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: logs.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final e = logs[i];
                      return ListTile(
                        dense: true,
                        leading: Icon(
                          e.level == 'error' ? Icons.error_rounded : (e.level == 'warn' ? Icons.warning_rounded : Icons.info_rounded),
                          color: levelColor(e),
                        ),
                        title: Text('${e.section} • ${e.type}'),
                        subtitle: Text('${Fmt.date(e.createdAt, withTime: true)}\n${e.message}', maxLines: 4, overflow: TextOverflow.ellipsis),
                        isThreeLine: true,
                      );
                    },
                  ),
          ]),
        ),
      ),
    );
  }
}
