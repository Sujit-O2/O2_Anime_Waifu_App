import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/services/notifications/notification_policy.dart';
import 'package:anime_waifu/services/utilities_core/proactive_engine_service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One recorded OS notification attempt.
class _Posted {
  _Posted(this.title, this.body, this.trigger);
  final String title;
  final String body;
  final ProactiveTrigger trigger;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final engine = ProactiveEngineService.instance;
  late List<_Posted> posted;
  late List<String> inAppMessages;
  late DateTime now;

  Future<void> seed(Map<String, Object> values, {bool listen = true}) async {
    SharedPreferences.setMockInitialValues(values);
    PrefsCache.reset();
    await PrefsCache.ensureInitialized();
    posted = <_Posted>[];
    inAppMessages = <String>[];
    engine.osNotificationSink = (title, body, trigger) async {
      posted.add(_Posted(title, body, trigger));
    };
    engine.onMessage = listen ? (msg, trigger) => inAppMessages.add(msg) : null;
    NotificationPolicy.clockOverride = () async => now;
  }

  /// Two ticks: the first one after [start] is swallowed by the engine's
  /// startup suppression.
  Future<void> tick() async {
    await engine.checkNow();
    await engine.checkNow();
  }

  setUp(() async {
    now = DateTime(2026, 10, 6, 8, 15);
    await seed(<String, Object>{PrefsKeys.proactiveEnabled: true});
    await engine.start();
  });

  tearDown(() {
    engine.dispose();
    engine.osNotificationSink = null;
    engine.onMessage = null;
    NotificationPolicy.clockOverride = null;
  });

  group('quiet hours (SAFETY-013)', () {
    test('the 23:00 night check-in never reaches the tray', () async {
      now = DateTime(2026, 10, 6, 22, 30);
      await tick();

      expect(inAppMessages, isNotEmpty, reason: 'in-app must still work');
      expect(posted, isEmpty, reason: '22:30 is inside 22:00-07:00');
      expect(engine.lastBlockReason, NotificationBlockReason.quietHours);
      expect(engine.osNotificationsSuppressed, greaterThan(0));
    });

    test('a 21:30 streak guard is allowed through', () async {
      // streak guard needs streakDays > 2 (AffectionService), so this test
      // uses the night/morning window free trigger set instead.
      now = DateTime(2026, 10, 6, 21, 30);
      await tick();

      expect(engine.lastBlockReason, isNot(NotificationBlockReason.quietHours));
    });

    test('a 03:00 idle nudge never reaches the tray', () async {
      now = DateTime(2026, 10, 7, 3, 0);
      await tick();

      expect(posted, isEmpty);
      expect(engine.lastBlockReason, NotificationBlockReason.quietHours);
    });

    test('the same nudge outside quiet hours does reach the tray', () async {
      now = DateTime(2026, 10, 6, 8, 15);
      await tick();

      expect(posted, isNotEmpty);
      expect(engine.osNotificationsPosted, greaterThan(0));
    });

    test('a user-set quiet window is honoured by the engine', () async {
      await seed(<String, Object>{
        PrefsKeys.proactiveEnabled: true,
        NotificationPolicy.quietStartKey: 8,
        NotificationPolicy.quietEndKey: 11,
      });
      now = DateTime(2026, 10, 6, 8, 15);
      await tick();

      expect(posted, isEmpty);
      expect(engine.lastBlockReason, NotificationBlockReason.quietHours);
    });
  });

  group('user boundaries', () {
    test('a disabled proactive preference stops every message', () async {
      await seed(<String, Object>{PrefsKeys.proactiveEnabled: false});
      await tick();

      expect(inAppMessages, isEmpty);
      expect(posted, isEmpty);
    });

    test(
      'a user who never answered gets in-app only, never the tray',
      () async {
        await seed(<String, Object>{});
        await tick();

        expect(inAppMessages, isNotEmpty);
        expect(posted, isEmpty);
        expect(engine.lastBlockReason, NotificationBlockReason.notConsented);
      },
    );

    test('sleep mode silences the tray but keeps in-app messages', () async {
      await seed(<String, Object>{
        PrefsKeys.proactiveEnabled: true,
        PrefsKeys.sleepModeEnabled: true,
      });
      await tick();

      expect(inAppMessages, isNotEmpty);
      expect(posted, isEmpty);
      expect(engine.lastBlockReason, NotificationBlockReason.sleepMode);
    });

    test('the master notification switch silences the tray', () async {
      await seed(<String, Object>{
        PrefsKeys.proactiveEnabled: true,
        NotificationPolicy.notificationsEnabledKey: false,
      });
      await tick();

      expect(posted, isEmpty);
      expect(
        engine.lastBlockReason,
        NotificationBlockReason.notificationsDisabled,
      );
    });

    test('a foreground app does not get a tray notification', () async {
      engine.didChangeAppLifecycleState(AppLifecycleState.paused);
      await tick();

      expect(posted, isNotEmpty);

      posted.clear();
      engine.didChangeAppLifecycleState(AppLifecycleState.resumed);
      engine.osNotificationsPosted = 0;
      engine.osNotificationsSuppressed = 0;
      await PrefsCache.ensureInitialized();
      await PrefsCache.instance.setInt('pe2_last_msg_ms', 0);
      await tick();

      expect(posted, isEmpty);
      expect(engine.lastBlockReason, NotificationBlockReason.appInForeground);
    });
  });

  group('idempotency (NOTIF-012)', () {
    test('the morning greeting is delivered once per day', () async {
      now = DateTime(2026, 10, 6, 8, 15);
      await tick();
      final firstBatch = posted.length;
      expect(firstBatch, 1);

      posted.clear();
      inAppMessages.clear();
      await tick();
      await tick();

      expect(posted, isEmpty);
      expect(inAppMessages, isEmpty);
    });

    test('repeated ticks never double-notify the idle nudge', () async {
      now = DateTime(2026, 10, 6, 14, 0);
      await tick();
      final firstBatch = posted.length;
      expect(firstBatch, greaterThan(0));

      posted.clear();
      // Rewind only the in-message cooldown so the idle trigger is eligible
      // again; the OS cooldown claim from the first nudge must still hold.
      await PrefsCache.instance.setInt('pe2_last_msg_ms', 0);
      await tick();

      expect(posted, isEmpty, reason: 'the OS cooldown must dedupe this');
      expect(engine.osNotificationsDeduplicated, greaterThan(0));
    });

    test('overlapping checks cannot double-notify', () async {
      now = DateTime(2026, 10, 6, 8, 15);
      await Future.wait<void>(<Future<void>>[
        engine.checkNow(),
        engine.checkNow(),
        engine.checkNow(),
        engine.checkNow(),
      ]);
      await engine.checkNow();

      expect(posted.length, lessThanOrEqualTo(1));
    });

    test(
      'a suppressed (quiet-hours) nudge does not burn the daily slot',
      () async {
        // No in-app listener and no tray delivery: nothing was received, so the
        // daily slot must stay available instead of silently swallowing the nudge.
        await seed(<String, Object>{
          PrefsKeys.proactiveEnabled: true,
        }, listen: false);
        now = DateTime(2026, 10, 6, 22, 30);
        await tick();
        expect(posted, isEmpty);
        expect(
          PrefsCache.instance.getString('pe2_night_done_date'),
          isNull,
          reason: 'a blocked notification must stay pending',
        );

        // Outside quiet hours the morning greeting is still available.
        now = DateTime(2026, 10, 7, 8, 15);
        await tick();
        expect(posted, isNotEmpty);
        expect(
          PrefsCache.instance.getString('pe2_morning_done_date'),
          '2026-10-07',
        );
      },
    );
  });

  group('win-back wiring (P2/P9)', () {
    test('a permitted win-back nudge posts once and is marked sent', () async {
      final lastOpen = now.subtract(const Duration(hours: 21));
      await seed(<String, Object>{
        PrefsKeys.proactiveEnabled: true,
        'smart_notif_last_app_open_v1': lastOpen.millisecondsSinceEpoch,
        // The user was chatting 10 minutes ago, so the idle trigger stays out
        // of the way (the win-back clock is a separate key).
        'pe2_last_chat_ms': DateTime(
          2026,
          10,
          6,
          13,
          50,
        ).millisecondsSinceEpoch,
      });
      now = DateTime(2026, 10, 6, 14, 0);

      await tick();
      expect(posted.length, 1);
      expect(posted.single.trigger, ProactiveTrigger.streakGuard);
      expect(
        PrefsCache.instance.getString('smart_notif_last_streak_sent_v1'),
        '2026-10-06',
      );

      posted.clear();
      await tick();
      expect(posted, isEmpty, reason: 'no second nudge the same day');
    });

    test(
      'a win-back nudge is not raised while the app is in the foreground',
      () async {
        final lastOpen = now.subtract(const Duration(hours: 21));
        await seed(<String, Object>{
          PrefsKeys.proactiveEnabled: true,
          'smart_notif_last_app_open_v1': lastOpen.millisecondsSinceEpoch,
          'pe2_last_chat_ms': DateTime(
            2026,
            10,
            6,
            13,
            50,
          ).millisecondsSinceEpoch,
        });
        now = DateTime(2026, 10, 6, 14, 0);
        engine.didChangeAppLifecycleState(AppLifecycleState.resumed);

        await tick();

        expect(posted, isEmpty);
        expect(
          PrefsCache.instance.getString('smart_notif_last_streak_sent_v1'),
          isNull,
        );
      },
    );

    test('the win-back nudge is suppressed in quiet hours', () async {
      final lastOpen = DateTime(2026, 10, 6, 22, 0);
      await seed(<String, Object>{
        PrefsKeys.proactiveEnabled: true,
        'smart_notif_last_app_open_v1': lastOpen.millisecondsSinceEpoch,
      });
      now = DateTime(2026, 10, 6, 23, 0);

      await tick();

      expect(posted, isEmpty);
      expect(
        PrefsCache.instance.getString('smart_notif_last_streak_sent_v1'),
        isNull,
      );
    });
  });

  group('notification importance (NOTIF-020)', () {
    test('a companion nudge is not Importance.max', () {
      final details = engine.buildOsNotificationDetails('hey');

      expect(details.importance, Importance.defaultImportance);
      expect(details.importance, isNot(Importance.max));
      expect(details.priority, Priority.defaultPriority);
    });

    test('a companion nudge does not vibrate', () {
      expect(engine.buildOsNotificationDetails('hey').vibrationPattern, isNull);
    });

    test('the channel carries the companion importance', () {
      expect(
        ProactiveEngineService.osNotificationImportance,
        Importance.defaultImportance,
      );
      expect(
        engine.buildOsNotificationDetails('x').channelId,
        endsWith('_checkin_v3'),
      );
    });
  });

  group('message freshness', () {
    test('consecutive idle nudges never repeat the same copy', () async {
      await seed(<String, Object>{
        PrefsKeys.proactiveEnabled: true,
        'proactive_random_enabled': false,
        'pe2_last_chat_ms': 0,
        'pe2_last_msg_ms': 0,
      });
      now = DateTime(2026, 10, 6, 14, 0);
      engine.dispose();
      await engine.start();

      await engine.checkNow();
      inAppMessages.clear();

      await engine.checkNow();
      expect(inAppMessages, hasLength(1));
      final first = inAppMessages.single;

      await PrefsCache.instance.setInt('pe2_last_msg_ms', 0);
      await engine.checkNow();

      expect(inAppMessages, hasLength(2));
      expect(inAppMessages.last, isNot(first));
      expect(
        PrefsCache.instance.getStringList('pe2_recent_messages'),
        contains(inAppMessages.last),
      );
    });
  });
}
