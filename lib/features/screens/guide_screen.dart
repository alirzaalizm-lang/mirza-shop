import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/lang.dart';
import '../../core/providers/providers.dart';
import '../animations/animations.dart';
import '../themes/app_theme.dart';
import '../widgets/common.dart';

/// In-app guide / first-run onboarding (spec §9.2, §25.9): add the first
/// product, scan a barcode, personalise settings. Optional – can be skipped.
class GuideScreen extends ConsumerStatefulWidget {
  /// True on first run (shows language selection and marks onboarding done).
  final bool firstRun;
  final VoidCallback? onDone;
  const GuideScreen({super.key, this.firstRun = false, this.onDone});
  @override
  ConsumerState<GuideScreen> createState() => _GuideScreenState();
}

class _GuideStep {
  final IconData icon;
  final String fa;
  final String en;
  final String faBody;
  final String enBody;
  const _GuideStep(this.icon, this.fa, this.en, this.faBody, this.enBody);
}

const _steps = [
  _GuideStep(Icons.storefront_rounded, 'به میرزا شاپ خوش آمدید', 'Welcome to Mirza Shop',
      'مدیریت سریع کالا، قیمت و بارکد – کاملاً آفلاین. همه اطلاعات فقط روی دستگاه شما ذخیره می‌شود.',
      'Fast product, price and barcode management – fully offline. All data is stored only on your device.'),
  _GuideStep(Icons.add_box_rounded, 'اولین محصول را اضافه کنید', 'Add your first product',
      'دکمه + را بزنید، نام و قیمت را وارد کنید و بارکد را اسکن کنید. فقط نام و قیمت ضروری است.',
      'Tap +, enter the name and price and scan the barcode. Only name and price are required.'),
  _GuideStep(Icons.qr_code_scanner_rounded, 'بارکد اسکن کنید', 'Scan a barcode',
      'دکمه اسکن کنار نوار جستجو همیشه در دسترس است. محصول در کمتر از یک ثانیه نمایش داده می‌شود.',
      'The scan button next to the search bar is always available. The product appears in under a second.'),
  _GuideStep(Icons.swipe_rounded, 'حرکات سریع', 'Quick gestures',
      'لمس طولانی روی کارت: مشاهده، ویرایش، حذف، کپی. کشیدن کارت به چپ: عملیات سریع؛ به راست: گزینه‌های بیشتر.',
      'Long-press a card: view, edit, delete, copy. Swipe left: quick operations; swipe right: more options.'),
  _GuideStep(Icons.phonelink_rounded, 'گوشی + کامپیوتر', 'Phone + computer',
      'در کامپیوتر «اتصال گوشی» را بزنید و QR را با گوشی اسکن کنید تا گوشی اسکنر بی‌سیم کامپیوتر شود.',
      'On the computer tap «Connect phone» and scan the QR with the phone to use it as a wireless scanner.'),
  _GuideStep(Icons.palette_rounded, 'برنامه را شخصی کنید', 'Personalise the app',
      'از تنظیمات، تم، رنگ نئون، فونت، اندازه متن، تصویر پس‌زمینه و نحوه نمایش محصولات را تغییر دهید.',
      'In Settings change the theme, neon colour, font, text size, background image and product view.'),
  _GuideStep(Icons.shield_rounded, 'اطلاعات شما امن است', 'Your data is safe',
      'پشتیبان‌گیری خودکار، سطل بازیافت، رمز مدیر و قفل برنامه از اطلاعات فروشگاه محافظت می‌کنند.',
      'Automatic backups, Recycle Bin, manager password and app lock protect your store data.'),
];

class _GuideScreenState extends ConsumerState<GuideScreen> {
  final _pc = PageController();
  int _i = 0;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  void _finish() {
    if (widget.firstRun) ref.read(settingsProvider.notifier).update({'onboardingDone': true});
    if (widget.onDone != null) {
      widget.onDone!();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final mz = context.mz;
    final s = ref.watch(settingsProvider);
    final fa = context.isFa;
    final last = _i == _steps.length - 1;
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Row(children: [
                if (widget.firstRun)
                  SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: const [ButtonSegment(value: 'fa', label: Text('فارسی')), ButtonSegment(value: 'en', label: Text('English'))],
                    selected: {s.language},
                    onSelectionChanged: (v) => ref.read(settingsProvider.notifier).update({'language': v.first}),
                  ),
                const Spacer(),
                TextButton(onPressed: _finish, child: Text(context.tr('رد کردن', 'Skip'))),
              ]),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pc,
                itemCount: _steps.length,
                onPageChanged: (i) => setState(() => _i = i),
                itemBuilder: (context, i) {
                  final st = _steps[i];
                  return Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(28),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: FadeSlideIn(
                          key: ValueKey('g$i'),
                          child: Column(children: [
                            NeonPulse(
                              child: Container(
                                width: 150,
                                height: 150,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: mz.neon.withValues(alpha: 0.10),
                                  border: Border.all(color: mz.neon.withValues(alpha: 0.6), width: 2),
                                  boxShadow: mz.glowShadow(1.3),
                                ),
                                child: Icon(st.icon, size: 72, color: mz.neon),
                              ),
                            ),
                            const SizedBox(height: 32),
                            Text(fa ? st.fa : st.en,
                                textAlign: TextAlign.center, style: context.tt.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
                            const SizedBox(height: 14),
                            Text(fa ? st.faBody : st.enBody,
                                textAlign: TextAlign.center, style: context.tt.bodyLarge?.copyWith(height: 1.8)),
                          ]),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < _steps.length; i++)
                AnimatedContainer(
                  duration: mz.fast,
                  margin: const EdgeInsets.all(4),
                  width: i == _i ? 22 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: i == _i ? mz.neon : context.cs.outlineVariant,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ]),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Row(children: [
                if (_i > 0)
                  TextButton(
                    onPressed: () => _pc.previousPage(duration: mz.medium, curve: Curves.easeOut),
                    child: Text(context.tr('قبلی', 'Back')),
                  ),
                const Spacer(),
                FilledButton.icon(
                  onPressed: last ? _finish : () => _pc.nextPage(duration: mz.medium, curve: Curves.easeOut),
                  icon: Icon(last ? Icons.check_rounded : Icons.arrow_forward_rounded),
                  label: Text(last ? context.tr('شروع کنید', 'Get started') : context.tr('بعدی', 'Next')),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
