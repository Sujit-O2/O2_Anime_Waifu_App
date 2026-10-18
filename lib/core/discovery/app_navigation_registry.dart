import 'package:flutter/material.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Navigation route descriptor (DISC-010, DISC-015).
class AppRouteDefinition {
  final String routePath;
  final String label;
  final IconData icon;
  final bool hasUsableEntryPoint;
  final bool requiresAuth;

  const AppRouteDefinition({
    required this.routePath,
    required this.label,
    required this.icon,
    this.hasUsableEntryPoint = true,
    this.requiresAuth = false,
  });
}

/// Result of evaluating a deep link destination (DISC-013).
class DeepLinkValidationResult {
  final bool isValid;
  final String targetRoute;
  final String? errorMessage;
  final bool isMissingOrDeleted;
  final bool isUnauthorized;

  const DeepLinkValidationResult({
    required this.isValid,
    required this.targetRoute,
    this.errorMessage,
    this.isMissingOrDeleted = false,
    this.isUnauthorized = false,
  });
}

/// Breadcrumb tracking originating screen for clean return navigation (DISC-011).
class NavigationBreadcrumb {
  final String returnRoute;
  final Map<String, dynamic> returnArguments;
  final DateTime pushedTime;

  NavigationBreadcrumb({
    required this.returnRoute,
    this.returnArguments = const {},
    DateTime? pushedTime,
  }) : pushedTime = pushedTime ?? DateTime.now();
}

/// DISC-006, DISC-010, DISC-011, DISC-013, DISC-015:
/// Canonical route catalog, deep link validator, breadcrumb manager, and orphaned route auditor.
class AppNavigationRegistry {
  static final AppNavigationRegistry instance = AppNavigationRegistry();

  /// Canonical route patterns and definitions (DISC-010).
  static const Map<String, AppRouteDefinition> canonicalRoutes = {
    '/home': AppRouteDefinition(routePath: '/home', label: 'Home', icon: Icons.home_rounded),
    '/chat': AppRouteDefinition(routePath: '/chat', label: 'Chat', icon: Icons.chat_bubble_rounded),
    '/routines': AppRouteDefinition(routePath: '/routines', label: 'Routines', icon: Icons.schedule_rounded),
    '/profile': AppRouteDefinition(routePath: '/profile', label: 'Profile', icon: Icons.person_rounded, requiresAuth: true),
    '/settings': AppRouteDefinition(routePath: '/settings', label: 'Settings', icon: Icons.settings_rounded),
    '/memories': AppRouteDefinition(routePath: '/memories', label: 'Companion Memories', icon: Icons.auto_awesome_rounded),
    '/weather': AppRouteDefinition(routePath: '/weather', label: 'Weather Glance', icon: Icons.cloud_rounded),
    '/games': AppRouteDefinition(routePath: '/games', label: 'Mini Games', icon: Icons.sports_esports_rounded),
    '/auth/login': AppRouteDefinition(routePath: '/auth/login', label: 'Login', icon: Icons.login_rounded),
    // Orphaned experimental route example for testing DISC-015 audit
    '/internal/legacy_debug': AppRouteDefinition(
      routePath: '/internal/legacy_debug',
      label: 'Legacy Debug',
      icon: Icons.bug_report,
      hasUsableEntryPoint: false,
    ),
  };

  final List<NavigationBreadcrumb> _breadcrumbStack = [];

  List<NavigationBreadcrumb> get breadcrumbs => List.unmodifiable(_breadcrumbStack);

  /// Pushes a breadcrumb before navigating away from search (DISC-011).
  void recordSearchOrigin({required String originRoute, Map<String, dynamic> arguments = const {}}) {
    _breadcrumbStack.add(NavigationBreadcrumb(
      returnRoute: originRoute,
      returnArguments: arguments,
    ));
  }

  /// Pops the originating screen context when returning from result (DISC-011).
  NavigationBreadcrumb? popSearchOrigin() {
    if (_breadcrumbStack.isNotEmpty) {
      return _breadcrumbStack.removeLast();
    }
    return null;
  }

  /// Validates deep links, gracefully redirecting missing or unauthorized targets (DISC-013).
  DeepLinkValidationResult validateDeepLink({
    required String uriString,
    required bool isAuthenticated,
    Set<String>? knownResourceIds,
  }) {
    final uri = Uri.tryParse(uriString);
    if (uri == null) {
      return const DeepLinkValidationResult(
        isValid: false,
        targetRoute: '/home',
        errorMessage: 'Invalid deep link format.',
      );
    }

    // Map path or host
    String cleanPath = uri.path;
    if (cleanPath.isEmpty && uri.host.isNotEmpty) {
      cleanPath = '/${uri.host}';
    }

    final routeDef = canonicalRoutes[cleanPath];

    // Missing destination
    if (routeDef == null) {
      AppLogger.warn('AppNavigation', 'Deep link to missing route: $cleanPath');
      return const DeepLinkValidationResult(
        isValid: false,
        targetRoute: '/home',
        errorMessage: 'The requested page does not exist.',
        isMissingOrDeleted: true,
      );
    }

    // Check specific resource ID existence (e.g. /chat?character=xyz)
    final resourceId = uri.queryParameters['id'] ?? uri.queryParameters['character'];
    if (resourceId != null && knownResourceIds != null && !knownResourceIds.contains(resourceId)) {
      AppLogger.warn('AppNavigation', 'Deep link to missing resource ID $resourceId');
      return DeepLinkValidationResult(
        isValid: false,
        targetRoute: routeDef.routePath,
        errorMessage: 'The requested item has been deleted or cannot be found.',
        isMissingOrDeleted: true,
      );
    }

    // Auth verification
    if (routeDef.requiresAuth && !isAuthenticated) {
      AppLogger.info('AppNavigation', 'Deep link requires auth: redirecting to /auth/login');
      return const DeepLinkValidationResult(
        isValid: false,
        targetRoute: '/auth/login',
        errorMessage: 'Please sign in to view this page.',
        isUnauthorized: true,
      );
    }

    return DeepLinkValidationResult(
      isValid: true,
      targetRoute: routeDef.routePath,
    );
  }

  /// Audits route registry to identify and clean up orphaned destinations (DISC-015).
  List<String> auditUnreachableDestinations() {
    final unreachable = <String>[];
    for (final entry in canonicalRoutes.entries) {
      if (!entry.value.hasUsableEntryPoint) {
        unreachable.add(entry.key);
      }
    }
    if (unreachable.isNotEmpty) {
      AppLogger.warn('AppNavigation', 'Audited ${unreachable.length} unreachable navigation routes: $unreachable');
    }
    return unreachable;
  }

  @visibleForTesting
  void reset() {
    _breadcrumbStack.clear();
  }
}
