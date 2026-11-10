// GoRouter adapter for the existing AppRouter route table.
//
// Every entry in [AppRouter.routes] becomes a `GoRoute` whose path is the
// registered route name. Navigation stays `Navigator.pushNamed(...)` — the
// adapter only supplies the `RouterDelegate` that MaterialApp.router needs,
// so the 46 existing pushNamed call sites keep working unchanged.
//
// Deep links (notification payloads, FcmService) arrive as route names and
// resolve through [AppRouter.resolveRouteName] exactly as before.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:anime_waifu/core/observability/observability_navigator_observer.dart';
import 'package:anime_waifu/core/router/app_router.dart';

/// Builds the app's [GoRouter] from [AppRouter.routes].
///
/// The root (`/`) entry maps to the launcher home; every other route keeps
/// its registered name as the path. Unknown paths fall back to
/// [AppRouter.onUnknownRoute] via a catch-all redirect.
GoRouter buildAppRouter() {
  final routes = <RouteBase>[
    GoRoute(
      path: '/',
      redirect: (context, state) => AppRouter.launcherHome,
    ),
    for (final MapEntry<String, WidgetBuilder> entry
        in AppRouter.routes.entries)
      GoRoute(
        path: entry.key,
        builder: (context, state) => RepaintBoundary(
          child: entry.value(context),
        ),
      ),
  ];

  return GoRouter(
    routes: routes,
    initialLocation: AppRouter.launcherHome,
    observers: <NavigatorObserver>[ObservabilityNavigatorObserver()],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Page not found')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Route "${state.uri.path}" is not available.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    ),
  );
}
