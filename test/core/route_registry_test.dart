import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/router/app_router.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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

    test('external route names resolve to registered canonical routes', () {
      expect(AppRouter.legacyRouteRedirects, isNotEmpty);
      for (final MapEntry<String, String> alias
          in AppRouter.legacyRouteRedirects.entries) {
        expect(AppRouter.routes.containsKey(alias.value), isTrue,
            reason: '${alias.key} resolves to unregistered ${alias.value}');
        expect(AppRouter.resolveRouteName(alias.key), alias.value);
      }

      expect(AppRouter.resolveRouteName(' /home '), AppRouter.launcherHome);
      expect(AppRouter.resolveRouteName(AppRouter.chat), AppRouter.chat);
      expect(AppRouter.resolveRouteName('/does-not-exist'), '/does-not-exist');
      expect(AppRouter.resolveRouteName(null), isEmpty);
    });

    test('notification and deep-link inputs resolve through one registry', () {
      expect(
        AppRouter.resolveExternalRouteName('/home'),
        AppRouter.launcherHome,
      );
      expect(AppRouter.resolveExternalRouteName('o2anime://chat'),
          AppRouter.chat);
      expect(
        AppRouter.resolveExternalRouteName('anime_waifu://action/voice_chat'),
        AppRouter.voiceCall,
      );
      expect(
        AppRouter.resolveExternalRouteName('voice_chat'),
        AppRouter.voiceCall,
      );
      expect(
        AppRouter.resolveExternalRouteName(' /profile '),
        AppRouter.profile,
      );
      expect(AppRouter.resolveExternalRouteName('/does-not-exist'), isNull);
      expect(AppRouter.resolveExternalRouteName(null), isNull);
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

  });
}