import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/lang.dart';
import '../../core/providers/providers.dart';
import '../themes/app_theme.dart';
import 'category_icons.dart';

/// Frosted glass panel (spec §4.2 Glassmorphism) with optional neon border.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool neonBorder;
  final Color? tint;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool glow;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 20,
    this.neonBorder = false,
    this.tint,
    this.onTap,
    this.onLongPress,
    this.glow = false,
  });

  @override
  Widget build(BuildContext context) {
    final mz = context.mz;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fill = (tint ?? mz.card).withValues(alpha: mz.glass ? (dark ? 0.72 : 0.86) : 1);
    final border = neonBorder
        ? mz.neon.withValues(alpha: 0.55)
        : (dark ? Colors.white.withValues(alpha: 0.07) : Colors.black.withValues(alpha: 0.06));
    Widget content = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(radius),
        child: Padding(padding: padding, child: child),
      ),
    );
    final box = Container(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: border, width: neonBorder ? 1.3 : 1),
        gradient: mz.glass
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [fill, Color.alphaBlend(mz.neon.withValues(alpha: dark ? 0.05 : 0.03), fill)],
              )
            : null,
      ),
      child: content,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: glow ? mz.glowShadow(0.8) : const [],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: mz.glass && dark
            ? BackdropFilter(filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12), child: box)
            : box,
      ),
    );
  }
}

/// Page background: plain colour or user image with opacity + soft neon
/// light spots (spec §12.4 – the image must not reduce readability).
class AppBackground extends ConsumerWidget {
  final Widget child;
  const AppBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mz = context.mz;
    final s = ref.watch(settingsProvider);
    final services = ref.read(servicesProvider);
    final imagePath = services.paths.resolveImage(s.backgroundImage);
    final hasImage = imagePath != null && File(imagePath).existsSync();
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: mz.background),
        if (hasImage)
          Opacity(
            opacity: s.backgroundOpacity.clamp(0.0, 0.6),
            child: Image.file(File(imagePath), fit: BoxFit.cover, gaplessPlayback: true),
          ),
        if (mz.glow) ...[
          Positioned(
            top: -120,
            right: -80,
            child: _Blob(color: mz.neon.withValues(alpha: 0.10), size: 320),
          ),
          Positioned(
            bottom: -140,
            left: -100,
            child: _Blob(color: context.cs.primary.withValues(alpha: 0.08), size: 360),
          ),
        ],
        child,
      ],
    );
  }
}

class _Blob extends StatelessWidget {
  final Color color;
  final double size;
  const _Blob({required this.color, required this.size});
  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
          ),
        ),
      );
}

/// Product image from its stored relative path, with a category icon
/// placeholder (spec §3.7 – images are loaded from the Images folder).
class ProductImage extends ConsumerWidget {
  final String? path;
  final double size;
  final double radius;
  final int? categoryIcon;
  final int? categoryColor;
  final BoxFit fit;
  final bool expand;

  const ProductImage({
    super.key,
    required this.path,
    this.size = 56,
    this.radius = 14,
    this.categoryIcon,
    this.categoryColor,
    this.fit = BoxFit.cover,
    this.expand = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final abs = ref.read(servicesProvider).paths.resolveImage(path);
    final color = categoryColor != null ? Color(categoryColor!) : context.mz.neon;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    Widget placeholder() => Container(
          width: expand ? null : size,
          height: expand ? null : size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [color.withValues(alpha: 0.22), color.withValues(alpha: 0.06)],
            ),
          ),
          child: Center(
            child: Icon(CategoryIcons.of(categoryIcon), color: color, size: expand ? 64 : size * 0.45),
          ),
        );
    if (abs == null) return placeholder();
    final file = File(abs);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.file(
        file,
        width: expand ? null : size,
        height: expand ? null : size,
        fit: fit,
        gaplessPlayback: true,
        cacheWidth: expand ? null : (size * dpr).round(),
        errorBuilder: (_, __, ___) => placeholder(),
      ),
    );
  }
}

/// Empty / not-found states.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;
  const EmptyState({super.key, required this.icon, required this.title, this.subtitle, this.action});

  @override
  Widget build(BuildContext context) {
    final mz = context.mz;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: mz.neon.withValues(alpha: 0.10),
                boxShadow: mz.glowShadow(0.6),
              ),
              child: Icon(icon, size: 44, color: mz.neon),
            ),
            const SizedBox(height: 18),
            Text(title, textAlign: TextAlign.center, style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(subtitle!, textAlign: TextAlign.center, style: context.tt.bodyMedium?.copyWith(color: context.cs.onSurface.withValues(alpha: 0.65))),
            ],
            if (action != null) ...[const SizedBox(height: 18), action!],
          ],
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;
  const SectionTitle(this.text, {super.key, this.trailing, this.padding = const EdgeInsets.fromLTRB(4, 18, 4, 8)});
  @override
  Widget build(BuildContext context) => Padding(
        padding: padding,
        child: Row(
          children: [
            Container(
              width: 4,
              height: 18,
              decoration: BoxDecoration(
                color: context.mz.neon,
                borderRadius: BorderRadius.circular(4),
                boxShadow: context.mz.glowShadow(0.5),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(text, style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
            if (trailing != null) trailing!,
          ],
        ),
      );
}

/// Round neon icon button.
class NeonIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final double size;
  final bool filled;
  const NeonIconButton({super.key, required this.icon, this.onPressed, this.tooltip, this.size = 48, this.filled = true});

  @override
  Widget build(BuildContext context) {
    final mz = context.mz;
    final btn = Material(
      color: filled ? mz.neon.withValues(alpha: 0.14) : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(size / 3),
        side: BorderSide(color: mz.neon.withValues(alpha: 0.5)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(size / 3),
        onTap: onPressed == null
            ? null
            : () {
                Haptics.light(context);
                onPressed!();
              },
        child: SizedBox(width: size, height: size, child: Icon(icon, color: mz.neon, size: size * 0.5)),
      ),
    );
    final glowBox = DecoratedBox(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(size / 3), boxShadow: mz.glowShadow(0.6)),
      child: btn,
    );
    return tooltip == null ? glowBox : Tooltip(message: tooltip!, child: glowBox);
  }
}

/// Small statistic tile used on the dashboard and reports.
class StatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? color;
  final VoidCallback? onTap;
  const StatTile({super.key, required this.icon, required this.label, required this.value, this.color, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.mz.neon;
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: c.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: c, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.tt.bodySmall?.copyWith(color: context.cs.onSurface.withValues(alpha: 0.65))),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(value, style: context.tt.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Vibration helpers that respect the haptics setting (spec §12.7).
class Haptics {
  Haptics._();
  static bool enabled = true;
  static void light(BuildContext context) {
    if (enabled) HapticFeedback.selectionClick();
  }

  static void success() {
    if (enabled) HapticFeedback.mediumImpact();
  }

  static void error() {
    if (enabled) HapticFeedback.heavyImpact();
  }
}

enum ToastKind { success, info, warning, error }

/// Small self-dismissing message (spec §8.4, §25.8).
void showToast(BuildContext context, String message, {ToastKind kind = ToastKind.success, SnackBarAction? action}) {
  final mz = context.mz;
  final color = switch (kind) {
    ToastKind.success => mz.success,
    ToastKind.info => mz.neon,
    ToastKind.warning => mz.warning,
    ToastKind.error => mz.error,
  };
  final icon = switch (kind) {
    ToastKind.success => Icons.check_circle_rounded,
    ToastKind.info => Icons.info_rounded,
    ToastKind.warning => Icons.warning_amber_rounded,
    ToastKind.error => Icons.error_rounded,
  };
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(SnackBar(
    duration: Duration(milliseconds: kind == ToastKind.error ? 3500 : 2200),
    action: action,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: color.withValues(alpha: 0.6))),
    content: Row(
      children: [
        Icon(icon, color: color),
        const SizedBox(width: 10),
        Expanded(child: Text(message)),
      ],
    ),
  ));
}

/// Confirmation dialog for every important operation (spec §4.12, §13.8, §27.2).
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String? confirmText,
  bool danger = false,
  IconData icon = Icons.help_outline_rounded,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      final mz = ctx.mz;
      final color = danger ? mz.error : mz.neon;
      return AlertDialog(
        icon: Icon(icon, color: color, size: 36),
        title: Text(title, textAlign: TextAlign.center),
        content: Text(message, textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('انصراف', 'Cancel'))),
          FilledButton(
            style: danger ? FilledButton.styleFrom(backgroundColor: mz.error, foregroundColor: Colors.white) : null,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmText ?? ctx.tr('تأیید', 'Confirm')),
          ),
        ],
      );
    },
  );
  return r ?? false;
}

/// Asks for a secret (manager password / backup password).
Future<String?> askSecret(
  BuildContext context, {
  required String title,
  String? message,
  bool confirm = false,
  bool numeric = false,
  int minLength = 4,
}) async {
  final c1 = TextEditingController();
  final c2 = TextEditingController();
  String? error;
  final r = await showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        void submit() {
          if (c1.text.length < minLength) {
            setState(() => error = ctx.tr('حداقل $minLength کاراکتر وارد کنید.', 'Enter at least $minLength characters.'));
            return;
          }
          if (confirm && c1.text != c2.text) {
            setState(() => error = ctx.tr('تکرار رمز مطابقت ندارد.', 'The passwords do not match.'));
            return;
          }
          Navigator.pop(ctx, c1.text);
        }

        return AlertDialog(
          icon: Icon(Icons.lock_rounded, color: ctx.mz.neon, size: 34),
          title: Text(title, textAlign: TextAlign.center),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (message != null) ...[Text(message, textAlign: TextAlign.center), const SizedBox(height: 14)],
              TextField(
                controller: c1,
                autofocus: true,
                obscureText: true,
                keyboardType: numeric ? TextInputType.number : TextInputType.visiblePassword,
                decoration: InputDecoration(labelText: ctx.tr('رمز', 'Password'), errorText: confirm ? null : error),
                onSubmitted: (_) => confirm ? null : submit(),
              ),
              if (confirm) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: c2,
                  obscureText: true,
                  keyboardType: numeric ? TextInputType.number : TextInputType.visiblePassword,
                  decoration: InputDecoration(labelText: ctx.tr('تکرار رمز', 'Repeat password'), errorText: error),
                  onSubmitted: (_) => submit(),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('انصراف', 'Cancel'))),
            FilledButton(onPressed: submit, child: Text(ctx.tr('تأیید', 'OK'))),
          ],
        );
      },
    ),
  );
  return r;
}

/// Simple modal progress while a long operation runs.
Future<T> runWithProgress<T>(BuildContext context, String message, Future<T> Function() task) async {
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(
          children: [
            const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3)),
            const SizedBox(width: 18),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    ),
  );
  try {
    return await task();
  } finally {
    if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
  }
}

/// Section of a settings page.
class SettingsGroup extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final IconData? icon;
  const SettingsGroup({super.key, required this.title, required this.children, this.icon});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: GlassCard(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
                child: Row(
                  children: [
                    if (icon != null) ...[Icon(icon, size: 20, color: context.mz.neon), const SizedBox(width: 8)],
                    Text(title, style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w800, color: context.mz.neon)),
                  ],
                ),
              ),
              ...children,
            ],
          ),
        ),
      );
}
