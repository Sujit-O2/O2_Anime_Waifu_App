import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
  // ── Double Tap Detection ────────────────────────────────────────────
  DateTime? _lastTap;
  static const _doubleTapTimeout = Duration(milliseconds: 300);

  // ── Swipe Detection ─────────────────────────────────────────────────
  double _swipeStartX = 0;
  double _swipeStartY = 0;
  static const _swipeThreshold = 80.0;

  // ── Pinch Detection ─────────────────────────────────────────────────
  double _initialPinchDistance = 0;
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
    HapticFeedback.mediumImpact();
    widget.onDoubleTap?.call();
  }

  void _handleLongPress() {
    HapticFeedback.heavyImpact();
    widget.onLongPress?.call();
  }

  void _handleScaleStart(ScaleStartDetails details) {
    _swipeStartX = details.focalPoint.dx;
    _swipeStartY = details.focalPoint.dy;

    if (details.pointerCount == 2) {
      _initialPinchDistance = _getPinchDistance(details);
    }
  }

  void _handleScaleUpdate(ScaleUpdateDetails details) {
    // Pinch detection (2 fingers)
    if (details.pointerCount == 2 && _initialPinchDistance > 0) {
      final currentDistance = _getPinchDistance(details);
      final scale = (currentDistance - _initialPinchDistance) /
          MediaQuery.of(context).size.width;

      if (scale.abs() > _pinchThreshold) {
        HapticFeedback.selectionClick();
        _initialPinchDistance = 0;
        widget.onPinch?.call();
      }
    }
  }

  void _handleScaleEnd(ScaleEndDetails details) {
    // Swipe detection (1 finger)
    if (details.pointerCount <= 1) {
      final dx = details.velocity.pixelsPerSecond.dx;
      final dy = details.velocity.pixelsPerSecond.dy;

      // Only detect horizontal swipes (not vertical)
      if (dx.abs() > _swipeThreshold && dx.abs() > dy.abs()) {
        if (dx > 0) {
          // Swipe right → open app drawer
          HapticFeedback.lightImpact();
          widget.onSwipeRight?.call();
        } else {
          // Swipe left → open chat
          HapticFeedback.lightImpact();
          widget.onSwipeLeft?.call();
        }
      }
    }

    _initialPinchDistance = 0;
  }

  double _getPinchDistance(ScaleStartDetails details) {
    final pointers = details.pointerCount;
    if (pointers < 2) return 0;

    // Approximate distance between two fingers
    return (details.focalPoint.dx - _swipeStartX).abs() +
        (details.focalPoint.dy - _swipeStartY).abs();
  }
}
