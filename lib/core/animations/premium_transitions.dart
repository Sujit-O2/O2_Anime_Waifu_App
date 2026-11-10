/// C35 — Animations, Transitions & Micro-Interactions
///
/// Provides a consistent animation vocabulary for the entire app:
///
///   [PremiumPageTransition]  fade+scale page route (200ms, easeOutCubic)
///   [SlideUpTransition]      slide-from-bottom + fade page route (300ms)
///   [MicroInteraction]       press-scale (0.96) widget with haptic on tap
///   [PulseAnimation]         infinite subtle scale pulse for attention
///   [StaggerController]      drives staggered list-item entry animations
library;

import 'package:flutter/material.dart';

import 'package:anime_waifu/utils/o2_haptics.dart';

// ─────────────────────────────────────────────────────────────────────────────
// PremiumPageTransition
// ─────────────────────────────────────────────────────────────────────────────

/// Fade + scale-in page transition (200ms, [Curves.easeOutCubic]).
///
/// ```dart
/// Navigator.push(
///   context,
///   PremiumPageTransition(builder: (context) => TargetScreen()),
/// );
/// ```
class PremiumPageTransition<T> extends PageRouteBuilder<T> {
  final WidgetBuilder builder;

  PremiumPageTransition({
    required this.builder,
    super.settings,
    Duration duration = const Duration(milliseconds: 200),
  }) : super(
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionDuration: duration,
          reverseTransitionDuration:
              Duration(milliseconds: (duration.inMilliseconds * 0.7).round()),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );
            return FadeTransition(
              opacity: curved,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.95, end: 1.0).animate(curved),
                child: child,
              ),
            );
          },
        );
}

// ─────────────────────────────────────────────────────────────────────────────
// SlideUpTransition
// ─────────────────────────────────────────────────────────────────────────────

/// Slide-from-bottom + fade page transition (300ms, [Curves.easeOutCubic]).
///
/// Ideal for bottom-sheet-style push navigation.
class SlideUpTransition<T> extends PageRouteBuilder<T> {
  final WidgetBuilder builder;

  SlideUpTransition({
    required this.builder,
    super.settings,
    Duration duration = const Duration(milliseconds: 300),
  }) : super(
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionDuration: duration,
          reverseTransitionDuration:
              Duration(milliseconds: (duration.inMilliseconds * 0.7).round()),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.12),
                end: Offset.zero,
              ).animate(curved),
              child: FadeTransition(opacity: curved, child: child),
            );
          },
        );
}

// ─────────────────────────────────────────────────────────────────────────────
// MicroInteraction
// ─────────────────────────────────────────────────────────────────────────────

/// Wraps [child] with a press-scale effect (scale → 0.96) and optional haptic.
///
/// ```dart
/// MicroInteraction(
///   onTap: () => doSomething(),
///   child: Text('Tap me'),
/// )
/// ```
class MicroInteraction extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Scale applied while the pointer is pressed. Default 0.96.
  final double pressedScale;

  /// Duration of the scale animation. Default 100ms.
  final Duration duration;

  /// Whether to fire [O2Haptics.tap] on press. Default true.
  final bool haptic;

  const MicroInteraction({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.pressedScale = 0.96,
    this.duration = const Duration(milliseconds: 100),
    this.haptic = true,
  });

  @override
  State<MicroInteraction> createState() => _MicroInteractionState();
}

class _MicroInteractionState extends State<MicroInteraction>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scaleAnim;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: widget.duration,
      reverseDuration: Duration(milliseconds: widget.duration.inMilliseconds * 2),
    );
    _scaleAnim = Tween<double>(begin: 1.0, end: widget.pressedScale).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails _) {
    if (!_pressed) {
      _pressed = true;
      _ctrl.forward();
      if (widget.haptic) O2Haptics.tap();
    }
  }

  void _onTapUp(TapUpDetails _) => _release();
  void _onTapCancel() => _release();

  void _release() {
    if (_pressed) {
      _pressed = false;
      _ctrl.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: AnimatedBuilder(
        animation: _scaleAnim,
        builder: (_, child) =>
            Transform.scale(scale: _scaleAnim.value, child: child),
        child: widget.child,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PulseAnimation
// ─────────────────────────────────────────────────────────────────────────────

/// Infinite subtle scale pulse to draw attention (e.g. unread badge, wake-word
/// indicator). The scale oscillates between [minScale] and [maxScale].
///
/// ```dart
/// PulseAnimation(
///   child: Icon(Icons.mic, color: Colors.red),
/// )
/// ```
class PulseAnimation extends StatefulWidget {
  final Widget child;

  /// Minimum scale (resting). Default 0.97.
  final double minScale;

  /// Maximum scale (peak). Default 1.03.
  final double maxScale;

  /// Full cycle duration. Default 2 seconds.
  final Duration period;

  const PulseAnimation({
    super.key,
    required this.child,
    this.minScale = 0.97,
    this.maxScale = 1.03,
    this.period = const Duration(seconds: 2),
  });

  @override
  State<PulseAnimation> createState() => _PulseAnimationState();
}

class _PulseAnimationState extends State<PulseAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: widget.period)
      ..repeat(reverse: true);
    _scale = Tween<double>(
      begin: widget.minScale,
      end: widget.maxScale,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _scale,
      builder: (_, child) =>
          Transform.scale(scale: _scale.value, child: child),
      child: widget.child,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// StaggerController
// ─────────────────────────────────────────────────────────────────────────────

/// Manages staggered entry animations for a list of items.
///
/// Each item gets a [Animation<double>] that goes from 0→1 with a per-item
/// offset of [staggerMs] milliseconds.
///
/// ### Usage (inside a StatefulWidget)
/// ```dart
/// late final StaggerController _stagger;
///
/// @override
/// void initState() {
///   super.initState();
///   _stagger = StaggerController(vsync: this, itemCount: items.length);
///   _stagger.forward();
/// }
///
/// @override
/// void dispose() {
///   _stagger.dispose();
///   super.dispose();
/// }
///
/// @override
/// Widget build(BuildContext context) {
///   return ListView.builder(
///     itemCount: items.length,
///     itemBuilder: (context, i) => FadeTransition(
///       opacity: _stagger.itemAnimation(i),
///       child: ItemWidget(items[i]),
///     ),
///   );
/// }
/// ```
class StaggerController {
  final TickerProvider vsync;
  final int itemCount;

  /// Delay between consecutive item animations. Default 50ms.
  final Duration staggerDelay;

  /// Duration of each individual item animation. Default 300ms.
  final Duration itemDuration;

  late final AnimationController _ctrl;

  StaggerController({
    required this.vsync,
    required this.itemCount,
    this.staggerDelay = const Duration(milliseconds: 50),
    this.itemDuration = const Duration(milliseconds: 300),
  }) {
    final total = Duration(
      milliseconds:
          itemDuration.inMilliseconds + staggerDelay.inMilliseconds * itemCount,
    );
    _ctrl = AnimationController(vsync: vsync, duration: total);
  }

  /// Plays the stagger sequence forward.
  Future<void> forward({double? from}) => _ctrl.forward(from: from);

  /// Resets the controller.
  void reset() => _ctrl.reset();

  /// Returns the fade+slide [Animation<double>] for the item at [index].
  Animation<double> itemAnimation(int index) {
    final start = staggerDelay.inMilliseconds * index;
    final end = start + itemDuration.inMilliseconds;
    final durationMs = _ctrl.duration?.inMilliseconds ??
        (itemDuration.inMilliseconds + staggerDelay.inMilliseconds * itemCount);
    final totalMs = durationMs > 0 ? durationMs : 1;
    return CurvedAnimation(
      parent: _ctrl,
      curve: Interval(
        start / totalMs,
        end / totalMs,
        curve: Curves.easeOutCubic,
      ),
    );
  }

  /// Returns a slide-up [Animation<Offset>] for the item at [index].
  Animation<Offset> itemSlideAnimation(int index) {
    return Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(itemAnimation(index));
  }

  void dispose() => _ctrl.dispose();
}
