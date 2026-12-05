import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/lang.dart';
import '../../core/providers/providers.dart';
import '../../core/repositories/commerce_repository.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/jalali.dart';
import '../themes/app_theme.dart';
import '../widgets/common.dart';
import 'product_actions.dart';

/// Reports (Pro §12): daily & monthly sales, number of sales, total amount,
/// purchase report, item stock, best-selling items.
class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(dataVersionProvider);
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(context.tr('گزارش‌ها', 'Reports')),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: context.tr('فروش', 'Sales')),
              Tab(text: context.tr('پرفروش‌ها', 'Best sellers')),
              Tab(text: context.tr('خرید', 'Purchases')),
              Tab(text: context.tr('موجودی', 'Stock')),
            ],
          ),
        ),
        body: const TabBarView(children: [_SalesTab(), _BestTab(), _PurchasesTab(), _StockTab()]),
      ),
    );
  }
}

class _SalesTab extends ConsumerStatefulWidget {
  const _SalesTab();
  @override
  ConsumerState<_SalesTab> createState() => _SalesTabState();
}

class _SalesTabState extends ConsumerState<_SalesTab> {
  bool _monthly = false;

  @override
  Widget build(BuildContext context) {
    ref.watch(dataVersionProvider);
    final r = ref.read(servicesProvider).reports;
    final today = r.today();
    final now = DateTime.now();
    final month = r.salesBetween(DateTime(now.year, now.month, 1), DateTime(now.year, now.month + 1, 1));
    final all = r.allTimeSales();
    final series = _monthly ? r.monthly(months: 12) : r.daily(days: 14);
    final fa = context.isFa;
    final mz = context.mz;
    final recent = ref.read(servicesProvider).commerce.recentSales(limit: 30);
    final cols = MediaQuery.sizeOf(context).width > 900 ? 4 : 2;

    String label(PeriodTotal p) {
      if (_monthly) {
        if (fa) {
          final j = JalaliDate.fromDateTime(p.start.add(const Duration(days: 15)));
          return JalaliDate.monthNames[j.month - 1];
        }
        return '${p.start.month}/${p.start.year % 100}';
      }
      if (fa) return Fmt.digits('${JalaliDate.fromDateTime(p.start).day}');
      return '${p.start.day}';
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        GridView.count(
          crossAxisCount: cols,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: cols == 4 ? 3.2 : 2.2,
          children: [
            StatTile(icon: Icons.today_rounded, label: context.tr('فروش امروز', "Today's sales"), value: Fmt.price(today.total), color: mz.success),
            StatTile(icon: Icons.receipt_rounded, label: context.tr('تعداد فروش امروز', "Today's sales count"), value: Fmt.number(today.count)),
            StatTile(icon: Icons.calendar_month_rounded, label: context.tr('فروش این ماه', 'This month'), value: Fmt.price(month.total)),
            StatTile(icon: Icons.trending_up_rounded, label: context.tr('سود این ماه', 'Profit this month'), value: Fmt.price(month.profit), color: mz.success),
            StatTile(icon: Icons.summarize_rounded, label: context.tr('مجموع کل فروش', 'Total sales amount'), value: Fmt.price(all.total)),
            StatTile(icon: Icons.numbers_rounded, label: context.tr('تعداد کل فروش', 'Number of sales'), value: Fmt.number(all.count)),
          ],
        ),
        const SizedBox(height: 14),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Expanded(
                  child: Text(_monthly ? context.tr('فروش ماهانه', 'Monthly sales') : context.tr('فروش روزانه (۱۴ روز)', 'Daily sales (14 days)'),
                      style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                ),
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(value: false, label: Text(context.tr('روزانه', 'Daily'))),
                    ButtonSegment(value: true, label: Text(context.tr('ماهانه', 'Monthly'))),
                  ],
                  selected: {_monthly},
                  onSelectionChanged: (v) => setState(() => _monthly = v.first),
                ),
              ]),
              const SizedBox(height: 16),
              SizedBox(
                height: 220,
                child: BarChart(values: [for (final p in series) p.total.toDouble()], labels: [for (final p in series) label(p)]),
              ),
            ],
          ),
        ),
        SectionTitle(context.tr('آخرین فروش‌ها', 'Recent sales')),
        if (recent.isEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(context.tr('هنوز فروشی ثبت نشده است.', 'No sales yet.'), textAlign: TextAlign.center),
          )
        else
          GlassCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(children: [
              for (final s in recent)
                ExpansionTile(
                  leading: Icon(Icons.receipt_long_rounded, color: mz.neon),
                  title: Text(Fmt.price(s.total), style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text('${Fmt.date(s.createdAt, withTime: true)} • ${Fmt.qty(s.itemCount)} ${context.tr('قلم', 'units')}'),
                  children: [
                    for (final it in ref.read(servicesProvider).commerce.saleItems(s.id))
                      ListTile(
                        dense: true,
                        title: Text('${it['product_name']}'),
                        subtitle: Text('${Fmt.qty((it['quantity'] as num).toDouble())} × ${Fmt.price(it['unit_price'] as num)}'),
                        trailing: Text(Fmt.price(it['line_total'] as num)),
                      ),
                  ],
                ),
            ]),
          ),
      ],
    );
  }
}

class _BestTab extends ConsumerWidget {
  const _BestTab();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(dataVersionProvider);
    final services = ref.read(servicesProvider);
    final best = services.reports.bestSellers(limit: 20);
    final mz = context.mz;
    if (best.isEmpty) {
      return EmptyState(icon: Icons.emoji_events_outlined, title: context.tr('هنوز فروشی ثبت نشده است.', 'No sales yet.'));
    }
    final maxQ = best.first.quantity <= 0 ? 1.0 : best.first.quantity;
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: best.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final b = best[i];
        return GlassCard(
          padding: const EdgeInsets.all(12),
          onTap: b.productId == null
              ? null
              : () {
                  final p = services.products.getById(b.productId!);
                  if (p != null) openProductDetails(context, p);
                },
          child: Row(children: [
            CircleAvatar(
              backgroundColor: (i < 3 ? mz.neon : context.cs.outline).withValues(alpha: 0.18),
              child: Text(Fmt.number(i + 1), style: TextStyle(color: i < 3 ? mz.neon : null, fontWeight: FontWeight.w900)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(b.name, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(value: (b.quantity / maxQ).clamp(0, 1), minHeight: 6),
                ),
              ]),
            ),
            const SizedBox(width: 12),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('${Fmt.qty(b.quantity)} ${context.tr('عدد', 'pcs')}', style: const TextStyle(fontWeight: FontWeight.w800)),
              Text(Fmt.price(b.amount), style: context.tt.bodySmall),
            ]),
          ]),
        );
      },
    );
  }
}

class _PurchasesTab extends ConsumerWidget {
  const _PurchasesTab();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(dataVersionProvider);
    final services = ref.read(servicesProvider);
    final now = DateTime.now();
    final month = services.reports.purchasesBetween(DateTime(now.year, now.month, 1), DateTime(now.year, now.month + 1, 1));
    final all = services.reports.purchasesBetween(DateTime(2000), DateTime(2200));
    final list = services.commerce.recentPurchases(limit: 50);
    final mz = context.mz;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(children: [
          Expanded(child: StatTile(icon: Icons.calendar_month_rounded, label: context.tr('خرید این ماه', 'Purchases this month'), value: Fmt.price(month.total))),
          const SizedBox(width: 10),
          Expanded(child: StatTile(icon: Icons.summarize_rounded, label: context.tr('مجموع خریدها', 'Total purchases'), value: Fmt.price(all.total))),
        ]),
        SectionTitle(context.tr('آخرین خریدها', 'Recent purchases')),
        if (list.isEmpty)
          Padding(padding: const EdgeInsets.all(16), child: Text(context.tr('هنوز خریدی ثبت نشده است.', 'No purchases yet.'), textAlign: TextAlign.center))
        else
          GlassCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(children: [
              for (final p in list)
                ExpansionTile(
                  leading: Icon(Icons.local_shipping_rounded, color: mz.neon),
                  title: Text(Fmt.price(p.total), style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text('${Fmt.date(p.createdAt, withTime: true)}${p.supplier.isEmpty ? '' : ' • ${p.supplier}'}'),
                  children: [
                    for (final it in services.commerce.purchaseItems(p.id))
                      ListTile(
                        dense: true,
                        title: Text('${it['product_name']}'),
                        subtitle: Text('${Fmt.qty((it['quantity'] as num).toDouble())} × ${Fmt.price(it['unit_cost'] as num)}'),
                        trailing: Text(Fmt.price(it['line_total'] as num)),
                      ),
                  ],
                ),
            ]),
          ),
      ],
    );
  }
}

class _StockTab extends ConsumerWidget {
  const _StockTab();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(dataVersionProvider);
    final services = ref.read(servicesProvider);
    final st = services.reports.stockSummary();
    final low = services.products.lowStock();
    final mz = context.mz;
    final cols = MediaQuery.sizeOf(context).width > 900 ? 4 : 2;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        GridView.count(
          crossAxisCount: cols,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: cols == 4 ? 3.2 : 2.2,
          children: [
            StatTile(icon: Icons.inventory_2_rounded, label: context.tr('تعداد کالاها', 'Items'), value: Fmt.number(st['count'] ?? 0)),
            StatTile(icon: Icons.stacked_bar_chart_rounded, label: context.tr('مجموع موجودی', 'Total units'), value: Fmt.qty((st['units'] ?? 0).toDouble())),
            StatTile(icon: Icons.account_balance_wallet_rounded, label: context.tr('ارزش خرید موجودی', 'Stock value (cost)'), value: Fmt.price(st['cost'] ?? 0)),
            StatTile(icon: Icons.sell_rounded, label: context.tr('ارزش فروش موجودی', 'Stock value (price)'), value: Fmt.price(st['value'] ?? 0), color: mz.success),
          ],
        ),
        SectionTitle(context.tr('کالاهای با موجودی کم', 'Low stock items')),
        if (low.isEmpty)
          Padding(padding: const EdgeInsets.all(16), child: Text(context.tr('همه کالاها موجودی کافی دارند ✓', 'All items have enough stock ✓'), textAlign: TextAlign.center))
        else
          GlassCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(children: [
              for (final p in low)
                ListTile(
                  leading: ProductImage(path: p.imagePath, size: 40, categoryIcon: p.categoryIcon, categoryColor: p.categoryColor),
                  title: Text(p.name),
                  subtitle: Text('${context.tr('حداقل', 'Min')}: ${Fmt.qty(p.minStock)}'),
                  trailing: Text(Fmt.qty(p.stock), style: TextStyle(color: mz.warning, fontWeight: FontWeight.w900, fontSize: 18)),
                  onTap: () => openProductDetails(context, p),
                ),
            ]),
          ),
      ],
    );
  }
}

/// Minimal neon bar chart.
class BarChart extends StatelessWidget {
  final List<double> values;
  final List<String> labels;
  const BarChart({super.key, required this.values, required this.labels});

  @override
  Widget build(BuildContext context) {
    final mz = context.mz;
    final maxV = values.fold<double>(0, (m, v) => v > m ? v : m);
    return LayoutBuilder(builder: (context, c) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: Tooltip(
                message: Fmt.price(values[i]),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: maxV <= 0 ? 0 : values[i] / maxV),
                        duration: mz.medium,
                        curve: Curves.easeOutCubic,
                        builder: (context, t, _) => Container(
                          height: (c.maxHeight - 28) * t + 3,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [mz.neon.withValues(alpha: 0.35), mz.neon],
                            ),
                            boxShadow: values[i] > 0 ? mz.glowShadow(0.4) : const [],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        height: 16,
                        child: FittedBox(child: Text(labels[i], style: context.tt.labelSmall)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    });
  }
}
