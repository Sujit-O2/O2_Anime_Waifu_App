import 'package:flutter/material.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Supported widget action deep link targets (LAUNCH-011).
class WidgetDeepLinks {
  static const String chat = 'o2anime://chat';
  static const String home = 'o2anime://home';
  static const String affection = 'o2anime://affection';
  static const String quickAction = 'o2anime://action/quick';
  static const String quote = 'o2anime://quote';
  static const String weather = 'o2anime://weather';
  static const String login = 'o2anime://auth/login';

  static const List<String> allLinks = [
    chat,
    home,
    affection,
    quickAction,
    quote,
    weather,
    login,
  ];

  /// Resolves expected deep link outcome based on authentication status (LAUNCH-011).
  static String resolveForAuth({
    required String baseDeepLink,
    required bool isAuthenticated,
  }) {
    if (!isAuthenticated) {
      if (baseDeepLink == chat || baseDeepLink == affection) {
        return '$login?redirect=${Uri.encodeComponent(baseDeepLink)}';
      }
    }
    return baseDeepLink;
  }
}

/// LAUNCH-004, LAUNCH-010, LAUNCH-011: Dispatches and throttles widget tap actions,
/// enforcing minimum tap target bounds and deep link safety.
class WidgetActionDispatcher {
  static final WidgetActionDispatcher instance = WidgetActionDispatcher();

  /// Minimum Android/iOS touch target size (LAUNCH-004).
  static const double minTouchTargetSize = 48.0;

  final Duration actionThrottleWindow;
  DateTime? _lastActionTimestamp;
  String? _lastActionUri;

  String? get lastActionUri => _lastActionUri;

  WidgetActionDispatcher({
    this.actionThrottleWindow = const Duration(milliseconds: 800),
  });

  /// LAUNCH-010: Dispatches a widget action with rapid tap suppression.
  bool dispatchAction({
    required String actionUri,
    required void Function(String resolvedUri) onNavigate,
    bool isAuthenticated = true,
  }) {
    final now = DateTime.now();

    if (_lastActionTimestamp != null) {
      final elapsed = now.difference(_lastActionTimestamp!);
      if (elapsed < actionThrottleWindow) {
        AppLogger.warn(
          'WidgetActionDispatcher',
          'Suppressed rapid duplicate widget action ($actionUri). Only ${elapsed.inMilliseconds}ms elapsed.',
        );
        return false;
      }
    }

    _lastActionTimestamp = now;
    _lastActionUri = actionUri;

    final resolved = WidgetDeepLinks.resolveForAuth(
      baseDeepLink: actionUri,
      isAuthenticated: isAuthenticated,
    );

    AppLogger.info('WidgetActionDispatcher', 'Dispatching widget action: $actionUri -> $resolved');
    onNavigate(resolved);
    return true;
  }

  /// Wraps a widget action target with guaranteed minimum touch target dimensions (LAUNCH-004).
  static Widget makeAccessibleTapTarget({
    required Widget child,
    required VoidCallback onTap,
    String? semanticLabel,
    String? semanticHint,
  }) {
    return Semantics(
      label: semanticLabel,
      hint: semanticHint,
      button: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: minTouchTargetSize,
          minHeight: minTouchTargetSize,
        ),
        child: InkWell(
          onTap: onTap,
          child: Center(child: child),
        ),
      ),
    );
  }

  @visibleForTesting
  void reset() {
    _lastActionTimestamp = null;
    _lastActionUri = null;
  }
}
