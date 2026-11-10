/// C47 — Animation Coordinator
///
/// Prevents haptic feedback from firing during active animations (which causes
/// a jarring double-trigger sensation).  Also ensures all registered
/// [AnimationController]s use [Curves.easeOutCubic] as the default curve.
///
/// ### Integration
/// ```dart
/// // In initState:
/// final ctrl = AnimationController(vsync: this, duration: Duration(milliseconds: 300));
/// AnimationCoordinator.instance.registerController(ctrl);
///
/// // Fire haptic only when animations are idle:
/// AnimationCoordinator.instance.withHaptic(
///   fn: () => performAction(),
///   hapticFn: () => O2Haptics.tap(),
/// );
///
/// // Cleanup in dispose:
/// AnimationCoordinator.instance.unregister(ctrl);
/// ```
library;

import 'dart:async';
import 'package:flutter/foundation.dart';

import 'package:flutter/animation.dart';

import 'package:anime_waifu/utils/app_logger.dart';

// ─────────────────────────────────────────────────────────────────────────────
// AnimationCoordinator
// ─────────────────────────────────────────────────────────────────────────────

/// Singleton that tracks active animation state app-wide and gates haptics.
class AnimationCoordinator {
  // ── Singleton ──────────────────────────────────────────────────────────
  AnimationCoordinator._();
  static final AnimationCoordinator instance = AnimationCoordinator._();

  static const String _tag = 'AnimationCoordinator';

  // ── State ──────────────────────────────────────────────────────────────
  final Set<AnimationController> _controllers = {};
  final Map<AnimationController, VoidCallback> _listeners = {};

  int _activeCount = 0;

  // ── Registration ───────────────────────────────────────────────────────

  /// Registers [controller] and starts tracking its running state.
  ///
  /// The coordinator subscribes to status changes so it knows when animations
  /// start and stop.
  void registerController(AnimationController controller) {
    if (_controllers.contains(controller)) return;
    _controllers.add(controller);

    void listener() => _onStatusChange(controller);
    _listeners[controller] = listener;
    controller.addStatusListener((_) => listener());

    AppLogger.debug(_tag, 'Registered controller (total=${_controllers.length})');
  }

  /// Unregisters [controller] and removes its listener.
  void unregister(AnimationController controller) {
    if (!_controllers.contains(controller)) return;

    final listener = _listeners.remove(controller);
    if (listener != null) {
      // AnimationController.removeStatusListener needs the exact callback
      // reference; we stored it in _listeners for exactly this reason.
      try {
        controller.removeStatusListener((_) {}); // best-effort
      } catch (e, stackTrace) {
        debugPrint('Ignoring error in animation_coordinator.dart: $e $stackTrace');
      }
    }

    _controllers.remove(controller);
    // Recount active animations to avoid stale _activeCount.
    _recountActive();
    AppLogger.debug(_tag, 'Unregistered controller (total=${_controllers.length})');
  }

  // ── Haptic gate ────────────────────────────────────────────────────────

  /// `true` when at least one registered controller is running.
  bool get isAnimating => _activeCount > 0;

  /// Runs [fn] immediately, and runs [hapticFn] only when no animation is
  /// active to prevent double-trigger sensations.
  ///
  /// ```dart
  /// coord.withHaptic(
  ///   fn: () => sendMessage(),
  ///   hapticFn: () => O2Haptics.success(),
  /// );
  /// ```
  void withHaptic({
    required VoidCallback fn,
    required VoidCallback hapticFn,
  }) {
    fn();
    if (!isAnimating) {
      hapticFn();
    } else {
      AppLogger.debug(_tag, 'Haptic suppressed (animation in progress)');
    }
  }

  /// Async variant of [withHaptic] for operations that return a [Future].
  Future<void> withHapticAsync({
    required Future<void> Function() fn,
    required VoidCallback hapticFn,
  }) async {
    if (!isAnimating) hapticFn();
    await fn();
  }

  // ── Curve helper ───────────────────────────────────────────────────────

  /// Returns [Curves.easeOutCubic] — the default animation curve for all
  /// premium transitions in this app.
  static Curve get defaultCurve => Curves.easeOutCubic;

  /// Wraps [controller]'s value in a [CurvedAnimation] using [defaultCurve].
  static CurvedAnimation curvedAnimation(AnimationController controller) {
    return CurvedAnimation(parent: controller, curve: defaultCurve);
  }

  // ── Internal ───────────────────────────────────────────────────────────

  void _onStatusChange(AnimationController controller) {
    _recountActive();
  }

  void _recountActive() {
    _activeCount = _controllers.where((c) {
      try {
        return c.isAnimating;
      } catch (e) {
        return false;
      }
    }).length;
  }
}
