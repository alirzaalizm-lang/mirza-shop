import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/lang.dart';
import '../../core/providers/providers.dart';
import '../animations/animations.dart';
import '../themes/app_theme.dart';
import '../widgets/common.dart';

/// Optional app lock (spec §7.6, §12.12, §13.7): password, PIN or
/// fingerprint / Windows Hello.
class LockScreen extends ConsumerStatefulWidget {
  final VoidCallback onUnlocked;
  const LockScreen({super.key, required this.onUnlocked});
  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  final _c = TextEditingController();
  String? _error;
  int _fails = 0;
  DateTime? _blockedUntil;
  bool _bioAvailable = false;

  @override
  void initState() {
    super.initState();
    _initBio();
  }

  Future<void> _initBio() async {
    final s = ref.read(settingsProvider);
    if (!s.biometricEnabled) return;
    final ok = await ref.read(servicesProvider).security.biometricAvailable();
    if (!mounted) return;
    setState(() => _bioAvailable = ok);
    if (ok) unawaited(_bio());
  }

  Future<void> _bio() async {
    final ok = await ref.read(servicesProvider).security.authenticateBiometric(context.tr('برای باز کردن میرزا شاپ تأیید کنید', 'Confirm to open Mirza Shop'));
    if (ok && mounted) widget.onUnlocked();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _submit() {
    final now = DateTime.now();
    if (_blockedUntil != null && now.isBefore(_blockedUntil!)) {
      setState(() => _error = context.tr('چند لحظه صبر کنید و دوباره تلاش کنید.', 'Wait a moment and try again.'));
      return;
    }
    final s = ref.read(settingsProvider);
    final ok = ref.read(servicesProvider).security.verify(_c.text, s.lockHash, s.lockSalt);
    if (ok) {
      widget.onUnlocked();
      return;
    }
    _fails++;
    if (_fails % 5 == 0) _blockedUntil = now.add(Duration(seconds: 30 * (_fails ~/ 5)));
    Haptics.error();
    setState(() {
      _error = context.tr('رمز اشتباه است.', 'Wrong password.');
      _c.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    final mz = context.mz;
    final pin = s.lockType == 'pin';
    return Scaffold(
      body: AppBackground(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: FadeSlideIn(
                child: GlassCard(
                  neonBorder: true,
                  glow: true,
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    NeonPulse(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Image.asset('assets/branding/logo.png', width: 84, height: 84),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(context.tr('برنامه قفل است', 'The app is locked'), style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _c,
                      autofocus: true,
                      obscureText: true,
                      textAlign: TextAlign.center,
                      keyboardType: pin ? TextInputType.number : TextInputType.visiblePassword,
                      style: const TextStyle(fontSize: 22, letterSpacing: 6),
                      decoration: InputDecoration(
                        hintText: pin ? context.tr('پین', 'PIN') : context.tr('رمز عبور', 'Password'),
                        errorText: _error,
                        prefixIcon: Icon(pin ? Icons.pin_rounded : Icons.lock_rounded, color: mz.neon),
                      ),
                      onSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton(onPressed: _submit, child: Text(context.tr('ورود', 'Unlock'))),
                    ),
                    if (_bioAvailable) ...[
                      const SizedBox(height: 10),
                      TextButton.icon(
                        onPressed: _bio,
                        icon: Icon(Platform.isWindows ? Icons.face_rounded : Icons.fingerprint_rounded, size: 30),
                        label: Text(Platform.isWindows ? 'Windows Hello' : context.tr('اثر انگشت', 'Fingerprint')),
                      ),
                    ],
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
