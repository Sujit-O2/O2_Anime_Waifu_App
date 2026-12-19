import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:anime_waifu/core/router/app_router.dart';
import 'package:anime_waifu/services/notifications/notification_deep_link.dart';

GoRouter _notificationTestRouter() {
  return GoRouter(
    initialLocation: AppRouter.launcherHome,
    routes: <RouteBase>[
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
  test('notification routes resolve through the durable registry', () {
    expect(NotificationDeepLink.resolve('/chat'), AppRouter.chat);
    expect(NotificationDeepLink.resolve(' /profile '), AppRouter.profile);
    expect(NotificationDeepLink.resolve('/home'), AppRouter.launcherHome);
    expect(
      NotificationDeepLink.resolve('anime_waifu://action/voice_chat'),
      AppRouter.voiceCall,
    );
    expect(NotificationDeepLink.resolve('/does-not-exist'), isNull);
    expect(NotificationDeepLink.resolve(null), isNull);
  });

  testWidgets('tapped notification deep links push canonical routes',
      (tester) async {
    final GoRouter router = _notificationTestRouter();
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(find.text('route:${AppRouter.launcherHome}'), findsOneWidget);

    expect(NotificationDeepLink.push(router, 'o2anime://chat'), isTrue);
    await tester.pumpAndSettle();
    expect(find.text('route:${AppRouter.chat}'), findsOneWidget);

    expect(
      NotificationDeepLink.push(
        router,
        'anime_waifu://action/voice_chat',
      ),
      isTrue,
    );
    await tester.pumpAndSettle();
    expect(find.text('route:${AppRouter.voiceCall}'), findsOneWidget);
  });

  testWidgets('unregistered notification routes are rejected', (tester) async {
    final GoRouter router = _notificationTestRouter();
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(NotificationDeepLink.push(router, '/does-not-exist'), isFalse);
    await tester.pumpAndSettle();
    expect(find.text('route:${AppRouter.launcherHome}'), findsOneWidget);
  });
}
