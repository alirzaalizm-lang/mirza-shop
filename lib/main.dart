import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/app_info.dart';
import 'core/models/app_settings.dart';
import 'core/providers/providers.dart';
import 'core/services/app_services.dart';
import 'core/services/logging_service.dart';
import 'features/screens/app_shell.dart';
import 'features/screens/guide_screen.dart';
import 'features/screens/lock_screen.dart';
import 'features/themes/app_theme.dart';
import 'features/widgets/common.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Errors are logged, never crash the app (spec §13.2, §13.6).
  FlutterError.onError = (details) {
    LoggingService.instance.error('flutter', details.exception, details.stack);
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    LoggingService.instance.error('platform', error, stack);
    return true;
  };
  runApp(const MirzaBoot());
}

/// Shows the splash while the data layer starts, then the real app.
class MirzaBoot extends StatefulWidget {
  const MirzaBoot({super.key});
  @override
  State<MirzaBoot> createState() => _MirzaBootState();
}

class _MirzaBootState extends State<MirzaBoot> {
  AppServices? _services;
  Object? _error;
  bool _splashDone = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    setState(() {
      _error = null;
      _splashDone = false;
    });
    // Splash ≈ 2 seconds (spec §4.2, §17.1).
    final minSplash = Future<void>.delayed(const Duration(milliseconds: 2000));
    try {
      final s = await AppServices.init();
      await minSplash;
      if (!mounted) return;
      setState(() {
        _services = s;
        _splashDone = true;
      });
    } catch (e, st) {
      LoggingService.instance.error('startup', e, st);
      await minSplash;
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final services = _services;
    if (services != null && _splashDone) {
      return ProviderScope(
        overrides: [servicesProvider.overrideWithValue(services)],
        child: const MirzaApp(),
      );
    }
    final theme = AppTheme.build(const AppSettings(), Brightness.dark);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: AppInfo.name,
      theme: theme,
      locale: const Locale('fa'),
      supportedLocales: const [Locale('fa'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: _error == null ? const SplashView() : _StartupError(error: _error!, onRetry: _start),
    );
  }
}

/// Splash: the logo fades in, grows slightly and then glows (spec §4.2).
class SplashView extends StatefulWidget {
  const SplashView({super.key});
  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1700))..forward();
  late final Animation<double> _fade = CurvedAnimation(parent: _c, curve: const Interval(0, 0.45, curve: Curves.easeOut));
  late final Animation<double> _scale =
      Tween(begin: 0.86, end: 1.0).animate(CurvedAnimation(parent: _c, curve: const Interval(0.1, 0.65, curve: Curves.easeOutBack)));
  late final Animation<double> _glow = CurvedAnimation(parent: _c, curve: const Interval(0.55, 1, curve: Curves.easeInOut));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const neon = Color(0xFF00E5FF);
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: Center(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => Opacity(
            opacity: _fade.value,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Transform.scale(
                scale: _scale.value,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(40),
                    boxShadow: [
                      BoxShadow(color: neon.withValues(alpha: 0.55 * _glow.value), blurRadius: 50 * _glow.value, spreadRadius: 4 * _glow.value),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(40),
                    child: Image.asset('assets/branding/logo.png', width: 150, height: 150),
                  ),
                ),
              ),
              const SizedBox(height: 26),
              Text(
                'Mirza Shop',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  shadows: [Shadow(color: neon.withValues(alpha: _glow.value), blurRadius: 18 * _glow.value)],
                ),
              ),
              const SizedBox(height: 6),
              const Text('میرزا شاپ', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 18, color: Colors.white70)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _StartupError extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;
  const _StartupError({required this.error, required this.onRetry});
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.error_outline_rounded, size: 64, color: Color(0xFFFF1744)),
              const SizedBox(height: 16),
              const Text('مشکلی پیش آمد. لطفاً دوباره تلاش کنید.', textAlign: TextAlign.center, style: TextStyle(fontSize: 18)),
              const SizedBox(height: 8),
              Text('$error', textAlign: TextAlign.center, textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 12, color: Colors.white54)),
              const SizedBox(height: 20),
              FilledButton(onPressed: onRetry, child: const Text('تلاش دوباره')),
            ]),
          ),
        ),
      );
}

/// Root application widget: theme, language & direction from settings.
class MirzaApp extends ConsumerWidget {
  /// Optional start page (used by tests); defaults to guide → lock → shell.
  final Widget? home;
  const MirzaApp({super.key, this.home});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    Haptics.enabled = s.hapticsEnabled;
    final platform = MediaQuery.platformBrightnessOf(context);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: AppInfo.name,
      theme: AppTheme.build(s, platform),
      locale: Locale(s.language),
      supportedLocales: const [Locale('fa'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: TextScaler.linear(s.fontScale.clamp(0.8, 1.4))),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: home ?? const _Gate(),
    );
  }
}

/// First-run guide → app lock → main shell.
class _Gate extends ConsumerStatefulWidget {
  const _Gate();
  @override
  ConsumerState<_Gate> createState() => _GateState();
}

class _GateState extends ConsumerState<_Gate> {
  late bool _locked;
  DateTime? _pausedAt;
  late final AppLifecycleListener _life;

  @override
  void initState() {
    super.initState();
    final s = ref.read(settingsProvider);
    _locked = s.lockEnabled && s.hasLockSecret && s.lockOnStart;
    _life = AppLifecycleListener(
      onHide: () => _pausedAt = DateTime.now(),
      onShow: () {
        final s = ref.read(settingsProvider);
        final p = _pausedAt;
        _pausedAt = null;
        if (p != null && s.lockEnabled && s.hasLockSecret && DateTime.now().difference(p).inMinutes >= 1) {
          setState(() => _locked = true);
        }
      },
    );
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    final Widget child;
    if (!s.onboardingDone) {
      child = GuideScreen(key: const ValueKey('guide'), firstRun: true, onDone: () {});
    } else if (_locked && s.lockEnabled && s.hasLockSecret) {
      child = LockScreen(key: const ValueKey('lock'), onUnlocked: () => setState(() => _locked = false));
    } else {
      child = const AppShell(key: ValueKey('shell'));
    }
    return AnimatedSwitcher(duration: context.mz.medium, child: child);
  }
}
