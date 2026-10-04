library;

import 'package:anime_waifu/utils/app_logger.dart';

/// AL18 + AL22 + AL33 — Disposal mixins for subscriptions and controllers.
///
/// Ownership rule: whoever *creates* a [StreamSubscription],
/// [ScrollController], or [AnimationController] must dispose it. Controllers
/// received as constructor parameters are caller-owned and must NOT be
/// disposed here (that is why several `*_top_bar.dart` / orb widgets hold
/// controllers without a `dispose()` — verified intentional, AL33 audit).

import 'dart:async' show StreamSubscription;

import 'package:flutter/widgets.dart';

/// Tracks every [StreamSubscription] and cancels them in [dispose] (AL18).
///
/// ```dart
/// class _MyState extends State<MyWidget> with SubscriptionTrackerMixin {
///   @override
///   void initState() {
///     super.initState();
///     track(myStream.listen(_onEvent));
///   }
/// }
/// ```
mixin SubscriptionTrackerMixin<T extends StatefulWidget> on State<T> {
  final List<StreamSubscription<dynamic>> _subscriptions =
      <StreamSubscription<dynamic>>[];

  /// Registers [subscription] for automatic cancellation in [dispose].
  @protected
  void track(StreamSubscription<dynamic> subscription) {
    _subscriptions.add(subscription);
  }

  /// Cancels and removes [subscription] early (e.g. on logout).
  @protected
  Future<void> untrack(StreamSubscription<dynamic> subscription) async {
    _subscriptions.remove(subscription);
    try {
      await subscription.cancel();
    } catch (_, st) {
      // Cancellation is best-effort during teardown.
    }
  }

  @mustCallSuper
  @override
  void dispose() {
    for (final sub in _subscriptions) {
      try {
        sub.cancel();
      } catch (_, st) {
        // Never let a failed cancel crash teardown.
      }
    }
    _subscriptions.clear();
    super.dispose();
  }
}

/// Owns a [ScrollController] and disposes it (AL22).
///
/// Use only when the State *creates* the controller. When the controller is
/// passed in (e.g. `ChatMessageList.scrollController`), the creator disposes.
mixin OwnedScrollControllerMixin<T extends StatefulWidget> on State<T> {
  /// The owned controller. Created lazily on first access.
  late final ScrollController ownedScrollController = ScrollController();

  @mustCallSuper
  @override
  void dispose() {
    ownedScrollController.dispose();
    super.dispose();
  }
}

/// Owns [AnimationController]s and disposes them (AL33).
///
/// Register every created controller via [trackAnimation]; all are disposed
/// in reverse creation order.
mixin OwnedAnimationMixin<T extends StatefulWidget>
    on State<T>, TickerProviderStateMixin<T> {
  final List<AnimationController> _animations = <AnimationController>[];

  /// Creates an [AnimationController] owned by this State.
  @protected
  AnimationController createAnimation({Duration? duration, double? value}) {
    final controller = AnimationController(
      vsync: this,
      duration: duration ?? const Duration(milliseconds: 300),
      value: value,
    );
    _animations.add(controller);
    return controller;
  }

  /// Registers an externally created controller for disposal here.
  @protected
  void trackAnimation(AnimationController controller) {
    _animations.add(controller);
  }

  @mustCallSuper
  @override
  void dispose() {
    for (final controller in _animations.reversed) {
      try {
        controller.dispose();
      } catch (_, st) {
        // Never let a failed dispose crash teardown.
      }
    }
    _animations.clear();
    super.dispose();
  }
}
