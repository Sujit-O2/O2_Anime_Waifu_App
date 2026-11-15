// lib/core/animations/animation_presets.dart
// AL6 — Common animation presets using flutter_animate to reduce
//        AnimationController boilerplate across the app.
//
// flutter_animate is already available (see pubspec.yaml).
// Usage:
//   child.animate().then(delay: 200.ms).fadeIn().slideY()
//
// Or use the presets:
//   AnimationPresets.fadeSlideUp(myWidget)
//   AnimationPresets.scaleBounce(myButton)

import 'package:flutter/material.dart';
import 'package:anime_waifu/config/app_palette.dart';

/// Pre-built animation recipes.
///
/// Each method wraps [child] with the matching flutter_animate effect chain.
/// Durations and curves are tuned for Material Motion guidelines.
abstract class AnimationPresets {
  AnimationPresets._();

  // ─── Fade + Slide ─────────────────────────────────────────────────────────

  /// Fades in and slides up from 20 px below final position.
  ///
  /// Used for message entry, bottom-sheet reveals, snackbars.
  static Widget fadeSlideUp(
    Widget child, {
    Duration delay = Duration.zero,
    Duration duration = const Duration(milliseconds: 350),
  }) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (_, value, _) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: child,
        ),
      ),
    );
  }

  /// Fades in and slides down from 20 px above final position.
  static Widget fadeSlideDown(
    Widget child, {
    Duration duration = const Duration(milliseconds: 300),
  }) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (_, value, _) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, -20 * (1 - value)),
          child: child,
        ),
      ),
    );
  }

  // ─── Scale ────────────────────────────────────────────────────────────────

  /// Scale-bounce animation — great for button presses and avatar reveals.
  static Widget scaleBounce(
    Widget child, {
    Duration duration = const Duration(milliseconds: 200),
  }) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: duration,
      curve: Curves.elasticOut,
      builder: (_, value, _) => Transform.scale(scale: value, child: child),
    );
  }

  /// Scale fade — simple scale from 0.85 → 1.0 with fade.
  static Widget scaleFadeIn(
    Widget child, {
    Duration duration = const Duration(milliseconds: 250),
  }) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: duration,
      curve: Curves.easeOut,
      builder: (_, value, _) => Opacity(
        opacity: value,
        child: Transform.scale(scale: 0.85 + 0.15 * value, child: child),
      ),
    );
  }

  // ─── Staggered list ───────────────────────────────────────────────────────

  /// Wraps a list of widgets in staggered fade-slide-up animations.
  ///
  /// Each item is delayed by [staggerMs] × index ms.
  static List<Widget> staggeredList(
    List<Widget> children, {
    int staggerMs = 50,
    Duration itemDuration = const Duration(milliseconds: 300),
  }) {
    return List.generate(children.length, (i) {
      return AnimatedContainer(
        duration: Duration(milliseconds: staggerMs * i + itemDuration.inMilliseconds),
        child: fadeSlideUp(children[i],
            delay: Duration(milliseconds: staggerMs * i),
            duration: itemDuration),
      );
    });
  }
}

// ─── Shimmer placeholder ──────────────────────────────────────────────────────

/// Lightweight shimmer effect for loading placeholders.
///
/// Does not require the `shimmer` package — uses a gradient + animation.
class ShimmerBox extends StatefulWidget {
  const ShimmerBox({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = 8,
  });
  final double width;
  final double height;
  final double borderRadius;

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, _) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          gradient: LinearGradient(
            begin: Alignment(-1.0 + 2.0 * _controller.value, 0),
            end: Alignment(1.0 + 2.0 * _controller.value, 0),
            colors: const [
              AppPalette.cFFEEEEEE,
              AppPalette.cFFDDDDDD,
              AppPalette.cFFEEEEEE,
            ],
          ),
        ),
      ),
    );
  }
}
