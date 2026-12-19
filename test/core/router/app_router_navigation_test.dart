import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:anime_waifu/core/router/app_router.dart';
import 'package:anime_waifu/core/router/app_router_go.dart';

GoRouter _testRouter({String initialLocation = AppRouter.launcherHome}) {
  return GoRouter(
    initialLocation: initialLocation,
    redirect: (context, state) => resolveGoRedirectLocation(state.uri),
    routes: <RouteBase>[
      GoRoute(path: '/', redirect: (context, state) => AppRouter.launcherHome),
      for (final MapEntry<String, WidgetBuilder> entry
          in AppRouter.routes.entries)
        GoRoute(
          path: entry.key,
          builder: (context, state) => Scaffold(
            body: Center(child: Text('route:${entry.key}')),
          ),
        ),
    ],
  );
}

void main() {
  test('GoRouter redirects external names to registered routes', () {
    expect(
      resolveGoRedirectLocation(Uri.parse('/home')),
      AppRouter.launcherHome,
    );
    expect(
      resolveGoRedirectLocation(
        Uri.parse('o2anime://chat?character=zero_two'),
      ),
      '/chat?character=zero_two',
    );
    expect(
      resolveGoRedirectLocation(Uri.parse('/voice_chat')),
      AppRouter.voiceCall,
    );
    expect(resolveGoRedirectLocation(Uri.parse(AppRouter.chat)), isNull);
    expect(resolveGoRedirectLocation(Uri.parse('/does-not-exist')), isNull);
  });

  testWidgets('legacy deep link opens the canonical route', (tester) async {
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: _testRouter(initialLocation: '/home'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('route:${AppRouter.launcherHome}'), findsOneWidget);
  });

  testWidgets('AppRouter.push resolves legacy names', (tester) async {
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: _testRouter(initialLocation: AppRouter.chat),
      ),
    );
    await tester.pumpAndSettle();

    final BuildContext context = tester.element(
      find.text('route:${AppRouter.chat}'),
    );
    unawaited(AppRouter.push(context, '/home'));
    await tester.pumpAndSettle();

    expect(find.text('route:${AppRouter.launcherHome}'), findsOneWidget);
  });
}
