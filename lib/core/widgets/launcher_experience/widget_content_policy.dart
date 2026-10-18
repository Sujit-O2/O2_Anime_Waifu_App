/// LAUNCH-001: Widget content availability state.
enum WidgetContentState {
  authorized,
  signedOut,
  dataUnavailable,
  refreshing,
}

/// LAUNCH-001, LAUNCH-003, LAUNCH-005, LAUNCH-009: Content policy for home-screen widgets.
class WidgetContentPolicy {
  /// LAUNCH-005: Formats message preview respecting user privacy settings.
  static String formatMessagePreview({
    required String? rawMessage,
    required bool isPreviewPrivacyEnabled,
    String characterName = 'Zero Two',
  }) {
    if (rawMessage == null || rawMessage.trim().isEmpty) {
      return '$characterName is waiting to chat with you.';
    }

    if (isPreviewPrivacyEnabled) {
      return 'New message from $characterName';
    }

    // Sanitize message length for widget presentation
    final sanitized = rawMessage.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (sanitized.length > 80) {
      return '${sanitized.substring(0, 77)}...';
    }
    return sanitized;
  }

  /// LAUNCH-001: Resolves safe widget display text when user is signed out or data is missing.
  static Map<String, String> resolveWidgetCopy({
    required WidgetContentState state,
    required String? primaryContent,
    required String? secondaryContent,
    String characterName = 'Zero Two',
  }) {
    switch (state) {
      case WidgetContentState.signedOut:
        return {
          'title': 'Welcome to O2 Waifu',
          'subtitle': 'Sign in to sync your companion profile and stats',
          'action_label': 'Sign In',
          'deep_link': 'o2anime://auth/login',
        };
      case WidgetContentState.dataUnavailable:
        return {
          'title': '$characterName is resting',
          'subtitle': 'Tap to open the app and refresh your companion data',
          'action_label': 'Open App',
          'deep_link': 'o2anime://home',
        };
      case WidgetContentState.refreshing:
        return {
          'title': '$characterName is syncing...',
          'subtitle': 'Updating daily status and activities',
          'action_label': 'View',
          'deep_link': 'o2anime://home',
        };
      case WidgetContentState.authorized:
        return {
          'title': primaryContent ?? characterName,
          'subtitle': secondaryContent ?? 'Tap to chat with your companion',
          'action_label': 'Chat',
          'deep_link': 'o2anime://chat',
        };
    }
  }

  /// LAUNCH-003: Evaluates whether a widget action is safe given session expiration.
  static WidgetActionSafetyResult evaluateActionSafety({
    required bool isSessionValid,
    required String targetActionUri,
  }) {
    if (isSessionValid) {
      return WidgetActionSafetyResult(
        isSafe: true,
        resolvedUri: targetActionUri,
      );
    }

    // Actions that require authentication are safely redirected to re-authentication or home
    final uri = Uri.tryParse(targetActionUri);
    final host = uri?.host.toLowerCase() ?? '';
    final path = uri?.path.toLowerCase() ?? '';

    final requiresAuth = host == 'chat' || host == 'profile' || path.contains('affection') || path.contains('memory');

    if (requiresAuth) {
      return const WidgetActionSafetyResult(
        isSafe: true,
        redirectedToAuth: true,
        resolvedUri: 'o2anime://auth/login?redirect=session_expired',
        fallbackMessage: 'Session expired. Please sign in to continue.',
      );
    }

    return WidgetActionSafetyResult(
      isSafe: true,
      resolvedUri: targetActionUri,
    );
  }
}

/// Result of evaluating widget action safety.
class WidgetActionSafetyResult {
  final bool isSafe;
  final bool redirectedToAuth;
  final String resolvedUri;
  final String? fallbackMessage;

  const WidgetActionSafetyResult({
    required this.isSafe,
    this.redirectedToAuth = false,
    required this.resolvedUri,
    this.fallbackMessage,
  });
}
