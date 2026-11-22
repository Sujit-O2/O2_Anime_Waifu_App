import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/router/app_router.dart';

void main() {
  group('route registry', () {
    test('routeSpecs mirrors routes and marks arg-taking screens', () {
      final Map<String, AppRouteSpec> specs = AppRouter.routeSpecs;

      expect(specs.keys, containsAll(AppRouter.routes.keys));
      expect(specs.length, AppRouter.routes.length);

      for (final AppRouteSpec spec in specs.values) {
        expect(spec.name, isNotEmpty);
        // No builder registered today reads RouteSettings.arguments.
        expect(spec.requiresArgs, isFalse);
      }
    });

    test('feature catalog AI routes have builders', () {
      const catalogRoutes = <String>[
        AppRouter.aiTherapist,
        AppRouter.aiChef,
        AppRouter.aiFashionStylist,
        AppRouter.commands,
      ];

      for (final String route in catalogRoutes) {
        expect(AppRouter.routes[route], isNotNull, reason: 'missing builder for $route');
      }
    });

    test('redirects are rename-safe and currently a no-op', () {
      expect(AppRouter.legacyRouteRedirects, isEmpty);
      expect(AppRouter.resolveRouteName(AppRouter.chat), AppRouter.chat);
      expect(AppRouter.resolveRouteName('/does-not-exist'), '/does-not-exist');
      expect(AppRouter.resolveRouteName(null), isEmpty);
    });

    test('arg-taking screens are documented with a file and args', () {
      expect(AppRouter.argTakingScreens, isNotEmpty);
      for (final ArgTakingScreen screen in AppRouter.argTakingScreens) {
        expect(screen.screen, isNotEmpty);
        expect(screen.file, startsWith('lib/'));
        expect(screen.args, isNotEmpty);
      }
    });
  });

  group('page transitions', () {
    test('the theme installs a transition for every platform', () {
      final ThemeData theme = AppThemes.getDarkTheme(AppThemeMode.zeroTwo);

      for (final TargetPlatform platform in TargetPlatform.values) {
        // `PageTransitionsTheme` falls back to the legacy Zoom transition for
        // platforms that are not listed, so every platform must be listed.
        expect(theme.pageTransitionsTheme.builders[platform], isNotNull,
            reason: 'missing builder for $platform');
      }

      expect(
        theme.pageTransitionsTheme.builders[TargetPlatform.android],
        isA<FadeForwardsPageTransitionsBuilder>(),
      );
      // Predictive back needs a delegated transition.
      expect(
        theme.pageTransitionsTheme
            .delegatedTransition(TargetPlatform.android),
        isNotNull,
      );
    });

    testWidgets('onGenerateRoute keeps its public shape', (tester) async {
      final Route<dynamic>? generated = AppRouter.onGenerateRoute(
        const RouteSettings(name: AppRouter.chat),
      );

      expect(generated, isA<PageRoute<dynamic>>());
      final PageRoute<dynamic> route = generated! as PageRoute<dynamic>;
      expect(route.settings.name, AppRouter.chat);
      // Durations are part of the existing behaviour.
      expect(route.transitionDuration, const Duration(milliseconds: 300));
      expect(route.reverseTransitionDuration, const Duration(milliseconds: 250));
    });

    testWidgets('the generated route delegates its transition to the theme',
        (tester) async {
      final PageRoute<dynamic> route = AppRouter.onGenerateRoute(
        const RouteSettings(name: AppRouter.chat),
      )! as PageRoute<dynamic>;
      const Widget child = SizedBox.shrink();

      late Widget fromRoute;
      late Widget fromTheme;
      late ThemeData theme;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppThemes.getDarkTheme(AppThemeMode.zeroTwo),
          home: Builder(
            builder: (BuildContext context) {
              theme = Theme.of(context);
              fromRoute = route.buildTransitions(
                context,
                const AlwaysStoppedAnimation<double>(0.5),
                const AlwaysStoppedAnimation<double>(0.5),
                child,
              );
              fromTheme = theme.pageTransitionsTheme.buildTransitions<dynamic>(
                route,
                context,
                const AlwaysStoppedAnimation<double>(0.5),
                const AlwaysStoppedAnimation<double>(0.5),
                child,
              );
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      // If `onGenerateRoute` still built its own slide/fade/scale stack this
      // would be a `FadeTransition` instead of the theme's delegated transition.
      expect(fromRoute.runtimeType, fromTheme.runtimeType);
    });

    test('unknown route names still produce a not-found route', () {
      final Route<dynamic>? route =
          AppRouter.onGenerateRoute(const RouteSettings(name: '/nope'));

      expect(route, isNotNull);
      expect(route!.settings.name, '/nope');
      expect(route, isA<MaterialPageRoute<void>>());
    });
  });
}