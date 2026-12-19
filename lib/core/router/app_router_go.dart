// GoRouter adapter for the existing AppRouter route table.
//
// Every entry in [AppRouter.routes] becomes a `GoRoute` whose path is the
// registered route name. AppRouter.push/go are the navigation helpers; screens
// should not call Navigator.pushNamed directly.
//
// External names (notification payloads, widget intents and deep links) are
// resolved once by [resolveGoRedirectLocation] before route matching.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:anime_waifu/core/observability/observability_navigator_observer.dart';
import 'package:anime_waifu/core/router/app_router.dart';

String? resolveGoRedirectLocation(Uri uri) {
  final resolved = AppRouter.resolveExternalRouteName(uri.toString());
  if (resolved == null || resolved == uri.path) return null;
  final redirect = StringBuffer(resolved);
  if (uri.query.isNotEmpty) redirect.write('?${uri.query}');
  if (uri.fragment.isNotEmpty) redirect.write('#${uri.fragment}');
  return redirect.toString();
}

/// Builds the app's [GoRouter] from [AppRouter.routes].
///
/// The root (`/`) entry maps to the launcher home; every other route keeps
/// its registered name as the path. Unknown paths are rendered by the
/// GoRouter error builder.
GoRouter buildAppRouter() {
  final routes = <RouteBase>[
    GoRoute(path: '/', redirect: (context, state) => AppRouter.launcherHome),
    for (final MapEntry<String, WidgetBuilder> entry
        in AppRouter.routes.entries)
      GoRoute(
        path: entry.key,
        builder: (context, state) =>
            RepaintBoundary(child: entry.value(context)),
      ),
  ];

  return GoRouter(
    routes: routes,
    redirect: (context, state) => resolveGoRedirectLocation(state.uri),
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
