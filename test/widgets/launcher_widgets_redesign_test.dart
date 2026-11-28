import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anime_waifu/core/providers/settings_provider.dart';
import 'package:anime_waifu/core/router/app_router.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/widgets/launcher/launcher_notifications_section.dart';
import 'package:anime_waifu/widgets/launcher/music_player_widget.dart';
import 'package:anime_waifu/widgets/launcher/recent_apps_widget.dart';
import 'package:anime_waifu/widgets/launcher/combined_date_weather_widget.dart';

GoRouter _musicTestRouter() {
  return GoRouter(
    initialLocation: '/launcher',
    routes: [
      GoRoute(
        path: '/launcher',
        builder: (context, state) => const Scaffold(
          body: SingleChildScrollView(child: MusicPlayerWidget()),
        ),
      ),
      GoRoute(
        path: AppRouter.musicPlayer,
        builder: (context, state) => const Text('full music player'),
      ),
    ],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Launcher Widget Configuration', () {
    test('SettingsProvider removes obsolete launcher widgets', () {
      final sp = SettingsProvider();

      // quick_settings and countdown removed
      expect(sp.launcherWidgetsEnabled.containsKey('quick_settings'), isFalse);
      expect(sp.launcherWidgetsEnabled.containsKey('countdown'), isFalse);
      expect(sp.launcherWidgetOrder.contains('quick_settings'), isFalse);
      expect(sp.launcherWidgetOrder.contains('countdown'), isFalse);

      // conversation_context and quick_notes removed
      expect(
        sp.launcherWidgetsEnabled.containsKey('conversation_context'),
        isFalse,
      );
      expect(sp.launcherWidgetsEnabled.containsKey('quick_notes'), isFalse);
      expect(sp.launcherWidgetOrder.contains('conversation_context'), isFalse);
      expect(sp.launcherWidgetOrder.contains('quick_notes'), isFalse);

      // music_player and recent_apps configured as large widgets
      expect(sp.launcherWidgetSizes['music_player'], 'large');
      expect(sp.launcherWidgetSizes['recent_apps'], 'large');
    });
  });

  group('Redesigned MusicPlayerWidget', () {
    testWidgets(
      'renders larger player with vinyl art, slider, and full controls',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(child: MusicPlayerWidget()),
            ),
          ),
        );
        await tester.pump();

        // Header
        expect(find.text('MUSIC PLAYER'), findsOneWidget);

        // Full controls: shuffle, previous, play/pause, next, repeat
        expect(find.byIcon(Icons.shuffle_rounded), findsOneWidget);
        expect(find.byIcon(Icons.skip_previous_rounded), findsOneWidget);
        expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
        expect(find.byIcon(Icons.skip_next_rounded), findsOneWidget);
        expect(find.byIcon(Icons.repeat_rounded), findsOneWidget);

        // Seeking slider
        expect(find.byType(Slider), findsOneWidget);

        // Library / shortcut
        expect(find.text('Open Player'), findsOneWidget);
      },
    );

    testWidgets('open player shortcut navigates to the full player', (
      tester,
    ) async {
      final router = _musicTestRouter();
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pump();

      await tester.tap(find.text('Open Player'));
      await tester.pumpAndSettle();

      expect(find.text('full music player'), findsOneWidget);
    });

    testWidgets('header icon, title, and card tap open the full player', (
      tester,
    ) async {
      final router = _musicTestRouter();
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pump();

      for (final finder in [
        find.byIcon(Icons.open_in_new_rounded),
        find.text('Media remote'),
        find.text('MUSIC PLAYER'),
      ]) {
        await tester.tap(finder);
        await tester.pumpAndSettle();
        expect(find.text('full music player'), findsOneWidget);
        router.go('/launcher');
        await tester.pumpAndSettle();
      }
    });

    testWidgets('control buttons do not open the full player', (tester) async {
      final router = _musicTestRouter();
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pump();

      await tester.tap(find.byIcon(Icons.shuffle_rounded));
      await tester.pumpAndSettle();

      expect(find.text('full music player'), findsNothing);
      expect(find.text('MUSIC PLAYER'), findsOneWidget);
    });
  });

  group('Redesigned RecentAppsWidget (List Format)', () {
    testWidgets('renders recent apps header and container cleanly', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: RecentAppsWidget()),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('RECENT APPS'), findsOneWidget);
      expect(find.byIcon(Icons.history_rounded), findsOneWidget);
      expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
    });
  });

  group('CombinedDateWeatherWidget', () {
    testWidgets('renders unified single card with date and weather sections', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: CombinedDateWeatherWidget()),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('DATE & WEATHER'), findsOneWidget);
      expect(find.byIcon(Icons.calendar_today_rounded), findsOneWidget);
      expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
    });
  });

  group('Launcher recent notifications', () {
    test('NotificationInfo reads native title and body keys', () {
      final info = NotificationInfo.fromMap({
        'appName': 'WhatsApp',
        'title': 'Asha',
        'body': 'See you tonight 💕',
        'timestamp': 1760000000000,
      });

      expect(info.appName, 'WhatsApp');
      expect(info.title, 'Asha');
      expect(info.body, 'See you tonight 💕');
      expect(info.timestamp.millisecondsSinceEpoch, 1760000000000);
    });

    test('NotificationInfo still reads legacy app and text keys', () {
      final info = NotificationInfo.fromMap({
        'app': 'com.whatsapp',
        'text': 'Legacy body text',
        'time': '1760000000000',
      });

      expect(info.appName, 'com.whatsapp');
      expect(info.title, isEmpty);
      expect(info.body, 'Legacy body text');
      expect(info.timestamp.millisecondsSinceEpoch, 1760000000000);
    });

    testWidgets('recent card shows notification title and body text', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: LauncherNotificationsSection(
                notifications: const [
                  LauncherNotification(
                    appName: 'WhatsApp',
                    title: 'Asha',
                    body: 'See you tonight 💕',
                  ),
                ],
                dismissedIndices: const <int>{},
                onDismiss: (_) {},
                onUndo: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('RECENT'), findsOneWidget);
      expect(find.text('Asha'), findsOneWidget);
      expect(find.text('See you tonight 💕'), findsOneWidget);
      expect(find.text('WhatsApp'), findsOneWidget);
    });
  });
}
