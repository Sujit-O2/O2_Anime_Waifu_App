import 'package:anime_waifu/services/app_log.dart' show LogLevel;
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/widgets.dart';

/// Measures completed Navigator transitions without recording route arguments.
class ObservabilityNavigatorObserver extends NavigatorObserver {
  static const Duration transitionBudget = Duration(seconds: 1);

  final Map<Route<dynamic>, _RouteTransition> _transitions =
      <Route<dynamic>, _RouteTransition>{};

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _track(route, 'push', AnimationStatus.completed);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _track(route, 'pop', AnimationStatus.dismissed);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _cancel(route);
    super.didRemove(route, previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (oldRoute != null) _cancel(oldRoute);
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    if (newRoute != null) _track(newRoute, 'replace', AnimationStatus.completed);
  }

  void _track(
    Route<dynamic> route,
    String action,
    AnimationStatus completedStatus,
  ) {
    final animation = route is PageRoute<dynamic> ? route.animation : null;
    final stopwatch = Stopwatch()..start();
    if (animation == null || animation.status == completedStatus) {
      _record(route, action, stopwatch.elapsed);
      return;
    }

    late final AnimationStatusListener listener;
    listener = (status) {
      if (status != completedStatus) return;
      animation.removeStatusListener(listener);
      _transitions.remove(route);
      stopwatch.stop();
      _record(route, action, stopwatch.elapsed);
    };
    _transitions[route] = _RouteTransition(animation, listener);
    animation.addStatusListener(listener);
  }

  void _cancel(Route<dynamic> route) {
    final transition = _transitions.remove(route);
    if (transition != null) {
      transition.animation.removeStatusListener(transition.listener);
    }
  }

  void _record(Route<dynamic> route, String action, Duration duration) {
    final overBudget = duration > transitionBudget;
    AppLogger.event(
      category: 'navigation',
      name: 'route_transition.completed',
      level: overBudget ? LogLevel.warn : LogLevel.info,
      fields: <String, Object?>{
        'routeType': route.runtimeType.toString(),
        'action': action,
        'durationMs': duration.inMilliseconds,
        'budgetMs': transitionBudget.inMilliseconds,
        'overBudget': overBudget,
      },
    );
  }
}

class _RouteTransition {
  const _RouteTransition(this.animation, this.listener);

  final Animation<double> animation;
  final AnimationStatusListener listener;
}