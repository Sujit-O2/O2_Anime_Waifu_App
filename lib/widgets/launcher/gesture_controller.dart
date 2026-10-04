import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// GestureController — Handles launcher-specific gesture interactions.
///
/// Gestures:
/// - Double tap: Open AI chat
/// - Swipe left: Open chat
/// - Swipe right: Open app drawer
/// - Pinch: Open search
/// - Long press: Open app drawer
class GestureController extends StatefulWidget {
  final Widget child;
  final VoidCallback? onDoubleTap;
  final VoidCallback? onSwipeLeft;
  final VoidCallback? onSwipeRight;
  final VoidCallback? onPinch;
  final VoidCallback? onLongPress;
  final bool enabled;

  const GestureController({
    super.key,
    required this.child,
    this.onDoubleTap,
    this.onSwipeLeft,
    this.onSwipeRight,
    this.onPinch,
    this.onLongPress,
    this.enabled = true,
  });

  @override
  State<GestureController> createState() => _GestureControllerState();
}

class _GestureControllerState extends State<GestureController>
    with SingleTickerProviderStateMixin {
  // ── Swipe Detection ─────────────────────────────────────────────────
  // Compared against fling velocity (pixels/second), so it needs to be a
  // real velocity bar — otherwise every finger-lift registers as a swipe.
  static const _swipeVelocityThreshold = 400.0;

  // ── Pinch Detection ─────────────────────────────────────────────────
  // details.scale is a ratio around 1.0 (1.0 = no change). A pinch-in/out of
  // 30% triggers the callback.
  bool _pinchFired = false;
  static const _pinchThreshold = 0.3;

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onDoubleTap: _handleDoubleTap,
      onLongPress: _handleLongPress,
      onScaleStart: _handleScaleStart,
      onScaleUpdate: _handleScaleUpdate,
      onScaleEnd: _handleScaleEnd,
      child: widget.child,
    );
  }

  void _handleDoubleTap() {
    HapticGate.run(HapticFeedback.mediumImpact);
    widget.onDoubleTap?.call();
  }

  void _handleLongPress() {
    HapticGate.run(HapticFeedback.heavyImpact);
    widget.onLongPress?.call();
  }

  void _handleScaleStart(ScaleStartDetails details) {
    _pinchFired = false;
  }

  void _handleScaleUpdate(ScaleUpdateDetails details) {
    // Pinch detection (2 fingers). details.scale is the ratio of the current
    // finger spread to the spread at gesture start (1.0 = unchanged).
    if (details.pointerCount >= 2 && !_pinchFired) {
      if ((details.scale - 1.0).abs() > _pinchThreshold) {
        _pinchFired = true;
        HapticGate.run(HapticFeedback.selectionClick);
        widget.onPinch?.call();
      }
    }
  }

  void _handleScaleEnd(ScaleEndDetails details) {
    // Swipe detection (1 finger) — driven by fling velocity, not raw distance.
    if (details.pointerCount <= 1 && !_pinchFired) {
      final dx = details.velocity.pixelsPerSecond.dx;
      final dy = details.velocity.pixelsPerSecond.dy;

      // Only detect horizontal flings (ignore vertical scrolling).
      if (dx.abs() > _swipeVelocityThreshold && dx.abs() > dy.abs()) {
        if (dx > 0) {
          // Swipe right → open app drawer
          HapticGate.run(HapticFeedback.lightImpact);
          widget.onSwipeRight?.call();
        } else {
          // Swipe left → open chat
          HapticGate.run(HapticFeedback.lightImpact);
          widget.onSwipeLeft?.call();
        }
      }
    }
  }
}
