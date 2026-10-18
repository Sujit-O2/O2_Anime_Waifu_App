import 'package:flutter/material.dart';

/// Context preserved during dashboard navigation (HOME-009).
class DashboardNavigationContext {
  final String route;
  final String originatingModuleId;
  final Map<String, dynamic> arguments;
  final DateTime tappedAt;

  DashboardNavigationContext({
    required this.route,
    required this.originatingModuleId,
    this.arguments = const {},
    DateTime? tappedAt,
  }) : tappedAt = tappedAt ?? DateTime.now();

  Map<String, dynamic> toRouteArguments() => {
        'source': 'dashboard',
        'moduleId': originatingModuleId,
        'timestamp': tappedAt.toIso8601String(),
        ...arguments,
      };
}

/// HOME-007, HOME-009: Manages scroll position retention across section reloads
/// and contextual shortcut routing.
class DashboardScrollPreserver {
  static const PageStorageKey<String> dashboardStorageKey = PageStorageKey<String>('o2_home_dashboard_scroll');

  double _savedScrollOffset = 0.0;

  double get savedScrollOffset => _savedScrollOffset;

  /// Saves the current scroll offset before refreshing (HOME-007).
  void recordOffset(double offset) {
    if (offset >= 0.0) {
      _savedScrollOffset = offset;
    }
  }

  /// Restores the saved scroll position on the ScrollController.
  void restoreOffset(ScrollController controller) {
    if (controller.hasClients && _savedScrollOffset > 0.0) {
      final max = controller.position.maxScrollExtent;
      final target = _savedScrollOffset.clamp(0.0, max);
      controller.jumpTo(target);
    }
  }

  /// Generates contextual route arguments for a dashboard shortcut (HOME-009).
  DashboardNavigationContext buildShortcutContext({
    required String targetRoute,
    required String originatingModuleId,
    Map<String, dynamic>? extraArgs,
  }) {
    return DashboardNavigationContext(
      route: targetRoute,
      originatingModuleId: originatingModuleId,
      arguments: extraArgs ?? {},
    );
  }
}
