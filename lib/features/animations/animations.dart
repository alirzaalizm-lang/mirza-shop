import 'package:flutter/material.dart';

import '../themes/app_theme.dart';

/// Entrance animation for cards and list items (spec §4.10, §8.3):
/// fade + slight upward slide, 200–300 ms, optional stagger by [index].
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final int index;
  final Offset offset;
  const FadeSlideIn({super.key, required this.child, this.index = 0, this.offset = const Offset(0, 0.06)});

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 260));
  late final Animation<double> _a = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final enabled = context.mz.animations;
    if (!enabled) {
      _c.value = 1;
      return;
    }
    final delay = Duration(milliseconds: (widget.index.clamp(0, 8)) * 35);
    Future.delayed(delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _a,
        child: SlideTransition(
          position: Tween<Offset>(begin: widget.offset, end: Offset.zero).animate(_a),
          child: widget.child,
        ),
      );
}

/// Gentle breathing neon glow (spec §8.3 light effect on neon elements).
class NeonPulse extends StatefulWidget {
  final Widget child;
  final double radius;
  final Color? color;
  const NeonPulse({super.key, required this.child, this.radius = 20, this.color});

  @override
  State<NeonPulse> createState() => _NeonPulseState();
}

class _NeonPulseState extends State<NeonPulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.mz.glow && context.mz.animations) {
      if (!_c.isAnimating) _c.repeat(reverse: true);
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mz = context.mz;
    if (!mz.glow) return widget.child;
    final color = widget.color ?? mz.neon;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.18 + 0.22 * _c.value),
              blurRadius: 14 + 12 * _c.value,
              spreadRadius: 0.5,
            ),
          ],
        ),
        child: child,
      ),
      child: widget.child,
    );
  }
}

/// Scale-down press feedback for custom buttons/cards (spec §8.3 touch effect).
class PressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  const PressScale({super.key, required this.child, this.onTap, this.onLongPress});

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    final anim = context.mz.animations;
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _down && anim ? 0.97 : 1,
        duration: const Duration(milliseconds: 120),
        child: widget.child,
      ),
    );
  }
}
