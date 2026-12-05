import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_info.dart';
import '../../core/l10n/lang.dart';
import '../../core/utils/formatters.dart';
import '../animations/animations.dart';
import '../themes/app_theme.dart';
import '../widgets/common.dart';
import 'guide_screen.dart';

/// About page (spec §8.8, §15, Ch.28): logo, version, short description,
/// developer, terms of use and the mandatory credit line.
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mz = context.mz;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('درباره برنامه', 'About'))),
      body: AppBackground(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const SizedBox(height: 12),
                FadeSlideIn(
                  child: Center(
                    child: NeonPulse(
                      child: Container(
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(32), boxShadow: mz.glowShadow(1.2)),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(32),
                          child: Image.asset('assets/branding/logo.png', width: 120, height: 120),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(context.tr(AppInfo.nameFa, AppInfo.name),
                    textAlign: TextAlign.center, style: context.tt.headlineMedium?.copyWith(fontWeight: FontWeight.w900, color: mz.neon)),
                const SizedBox(height: 4),
                Text('${context.tr('نسخه', 'Version')} ${Fmt.digits(AppInfo.version)}',
                    textAlign: TextAlign.center, style: context.tt.bodyMedium),
                const SizedBox(height: 18),
                GlassCard(
                  child: Text(
                    context.tr(
                        'میرزا شاپ یک برنامه حرفه‌ای و کاملاً آفلاین برای مدیریت کالاها، قیمت‌ها و بارکدها در فروشگاه است. با جستجوی سریع، اسکن بارکد، فروش، ثبت خرید، گزارش‌ها، پشتیبان‌گیری امن و اتصال گوشی به کامپیوتر، کار فروشگاه را سریع، ساده و دقیق می‌کند.',
                        'Mirza Shop is a professional, fully offline app for managing store products, prices and barcodes. With fast search, barcode scanning, sales, purchase registration, reports, secure backups and phone-to-PC connection it makes store work fast, simple and accurate.'),
                    style: context.tt.bodyLarge?.copyWith(height: 1.8),
                    textAlign: TextAlign.justify,
                  ),
                ),
                const SizedBox(height: 12),
                GlassCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(children: [
                    ListTile(
                      leading: Icon(Icons.person_rounded, color: mz.neon),
                      title: Text(context.tr('توسعه‌دهنده', 'Developer')),
                      subtitle: const Text(AppInfo.developer),
                    ),
                    ListTile(
                      leading: Icon(Icons.wifi_off_rounded, color: mz.neon),
                      title: Text(context.tr('حالت کار', 'Mode')),
                      subtitle: Text(context.tr('کاملاً آفلاین – اطلاعات فقط روی دستگاه شما ذخیره می‌شود', 'Fully offline – data is stored only on your device')),
                    ),
                    ListTile(
                      leading: Icon(Icons.devices_rounded, color: mz.neon),
                      title: Text(context.tr('پلتفرم‌ها', 'Platforms')),
                      subtitle: const Text('Android • Windows'),
                    ),
                    ListTile(
                      leading: Icon(Icons.menu_book_rounded, color: mz.neon),
                      title: Text(context.tr('راهنمای برنامه', 'App guide')),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GuideScreen())),
                    ),
                    ListTile(
                      leading: Icon(Icons.gavel_rounded, color: mz.neon),
                      title: Text(context.tr('قوانین استفاده', 'Terms of use')),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _terms(context),
                    ),
                    ListTile(
                      leading: Icon(Icons.description_rounded, color: mz.neon),
                      title: Text(context.tr('مجوزهای نرم‌افزاری', 'Software licenses')),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => showLicensePage(
                        context: context,
                        applicationName: AppInfo.name,
                        applicationVersion: AppInfo.version,
                        applicationLegalese: AppInfo.copyright,
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 28),
                Text(AppInfo.credit,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.ltr,
                    style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: mz.neon)),
                const SizedBox(height: 4),
                Text(AppInfo.copyright, textAlign: TextAlign.center, textDirection: TextDirection.ltr, style: context.tt.bodySmall),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _terms(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('قوانین استفاده', 'Terms of use')),
        content: SingleChildScrollView(
          child: Text(
            ctx.tr(
                '۱. اطلاعات فروشگاه فقط روی دستگاه شما ذخیره می‌شود و برای هیچ سروری ارسال نمی‌شود.\n'
                    '۲. مسئولیت نگهداری فایل‌های پشتیبان و رمزهای عبور با کاربر است.\n'
                    '۳. رمز فایل‌های پشتیبان رمزگذاری‌شده قابل بازیابی نیست؛ آن را فراموش نکنید.\n'
                    '۴. استفاده از برنامه برای امور قانونی فروشگاه مجاز است.\n'
                    '۵. حقوق برنامه متعلق به توسعه‌دهنده است.',
                '1. Store data is stored only on your device and is never sent to any server.\n'
                    '2. Keeping backup files and passwords safe is the user\'s responsibility.\n'
                    '3. Passwords of encrypted backups cannot be recovered; do not forget them.\n'
                    '4. The app may be used for lawful store business.\n'
                    '5. All rights to the app belong to the developer.'),
            style: const TextStyle(height: 1.8),
          ),
        ),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('متوجه شدم', 'Got it')))],
      ),
    );
  }
}
