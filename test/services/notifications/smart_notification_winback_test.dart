import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/services/notifications/notification_policy.dart';
import 'package:anime_waifu/services/notifications_email/smart_notification_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// User who answered "yes" to proactive notifications, at 14:00 on a Tuesday.
Map<String, Object> _consentingUser() => <String, Object>{
  PrefsKeys.proactiveEnabled: true,
};

Future<void> _seed(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  PrefsCache.reset();
  await PrefsCache.ensureInitialized();
}

void main() {
  final service = SmartNotificationService.instance;

  tearDown(() => NotificationPolicy.clockOverride = null);

  group('planWinBackNudge — boundaries', () {
    test('fires once a day when everything is agreed', () async {
      await _seed(_consentingUser());
      NotificationPolicy.clockOverride = () async => DateTime(2026, 10, 6, 14);

      final plan = await service.planWinBackNudge(appInForeground: false);

      expect(plan, isNotNull);
      expect(plan!.kind, NotificationKind.winBackCheckIn);
      expect(plan.title, isNotEmpty);
      expect(plan.body, isNotEmpty);
    });

    test('quiet hours suppress it — this is the 23:00 regression', () async {
      await _seed(_consentingUser());
      NotificationPolicy.clockOverride = () async => DateTime(2026, 10, 6, 23, 10);

      expect(await service.planWinBackNudge(appInForeground: false), isNull);
    });

    test('quiet hours at 03:00 suppress it too', () async {
      await _seed(_consentingUser());
      NotificationPolicy.clockOverride = () async => DateTime(2026, 10, 7, 3);

      expect(await service.planWinBackNudge(appInForeground: false), isNull);
    });

    test('a user who never consented gets nothing', () async {
      await _seed(<String, Object>{});
      NotificationPolicy.clockOverride = () async => DateTime(2026, 10, 6, 14);

      expect(await service.planWinBackNudge(appInForeground: false), isNull);
    });

    test("a user's disabled preference is honoured", () async {
      await _seed(<String, Object>{PrefsKeys.proactiveEnabled: false});
      NotificationPolicy.clockOverride = () async => DateTime(2026, 10, 6, 14);

      expect(await service.planWinBackNudge(appInForeground: false), isNull);
    });

    test('sleep mode suppresses it', () async {
      await _seed(<String, Object>{
        ..._consentingUser(),
        PrefsKeys.sleepModeEnabled: true,
      });
      NotificationPolicy.clockOverride = () async => DateTime(2026, 10, 6, 14);

      expect(await service.planWinBackNudge(appInForeground: false), isNull);
    });

    test('the master notification switch suppresses it', () async {
      await _seed(<String, Object>{
        ..._consentingUser(),
        NotificationPolicy.notificationsEnabledKey: false,
      });
      NotificationPolicy.clockOverride = () async => DateTime(2026, 10, 6, 14);

      expect(await service.planWinBackNudge(appInForeground: false), isNull);
    });

    test('never nags a user who is already in the app', () async {
      await _seed(_consentingUser());
      NotificationPolicy.clockOverride = () async => DateTime(2026, 10, 6, 14);

      expect(await service.planWinBackNudge(appInForeground: true), isNull);
    });
  });

  group('planWinBackNudge — once per day (NOTIF-012)', () {
    test('a delivered check-in is not repeated the same day', () async {
      await _seed(_consentingUser());
      NotificationPolicy.clockOverride = () async => DateTime(2026, 10, 6, 14);

      final first = await service.planWinBackNudge(appInForeground: false);
      expect(first, isNotNull);
      await service.markCheckInSent();

      expect(await service.planWinBackNudge(appInForeground: false), isNull);

      // ... but tomorrow it is available again.
      NotificationPolicy.clockOverride = () async => DateTime(2026, 10, 7, 14);
      expect(await service.planWinBackNudge(appInForeground: false), isNotNull);
    });

    test('a quiet-hours attempt does not burn the daily slot', () async {
      await _seed(_consentingUser());
      NotificationPolicy.clockOverride = () async => DateTime(2026, 10, 6, 23);
      expect(await service.planWinBackNudge(appInForeground: false), isNull);

      // Same day, later, outside quiet hours → the nudge still happens.
      NotificationPolicy.clockOverride = () async => DateTime(2026, 10, 6, 9);
      expect(await service.planWinBackNudge(appInForeground: false), isNotNull);
    });
  });

  group('planWinBackNudge — streak arm', () {
    test('does not fire before the user has been away long enough', () async {
      final now = DateTime(2026, 10, 6, 14);
      await _seed(<String, Object>{
        ..._consentingUser(),
        'smart_notif_last_app_open_v1': now
            .subtract(const Duration(hours: 5))
            .millisecondsSinceEpoch,
      });
      NotificationPolicy.clockOverride = () async => now;

      final plan = await service.planWinBackNudge(appInForeground: false);

      // Falls through to the daily check-in, not the streak reminder.
      expect(plan?.kind, NotificationKind.winBackCheckIn);
    });

    test('fires after 20h away', () async {
      final now = DateTime(2026, 10, 6, 14);
      await _seed(<String, Object>{
        ..._consentingUser(),
        'smart_notif_last_app_open_v1': now
            .subtract(const Duration(hours: 21))
            .millisecondsSinceEpoch,
      });
      NotificationPolicy.clockOverride = () async => now;

      final plan = await service.planWinBackNudge(appInForeground: false);

      expect(plan?.kind, NotificationKind.winBackStreak);
    });

    test('a first-time install is never treated as "away for 20h"', () async {
      await _seed(_consentingUser());
      NotificationPolicy.clockOverride = () async => DateTime(2026, 10, 6, 14);

      final plan = await service.planWinBackNudge(appInForeground: false);

      expect(plan?.kind, NotificationKind.winBackCheckIn);
    });

    test('a sent streak reminder is not repeated the same day', () async {
      final now = DateTime(2026, 10, 6, 14);
      await _seed(<String, Object>{
        ..._consentingUser(),
        'smart_notif_last_app_open_v1': now
            .subtract(const Duration(hours: 21))
            .millisecondsSinceEpoch,
      });
      NotificationPolicy.clockOverride = () async => now;

      expect((await service.planWinBackNudge(appInForeground: false))?.kind,
          NotificationKind.winBackStreak);
      await service.markStreakReminderSent();

      expect(await service.planWinBackNudge(appInForeground: false), isNull);
    });

    test('resuming the app resets the win-back clock', () async {
      final now = DateTime(2026, 10, 6, 14);
      await _seed(<String, Object>{
        ..._consentingUser(),
        'smart_notif_last_app_open_v1': now
            .subtract(const Duration(hours: 30))
            .millisecondsSinceEpoch,
      });
      NotificationPolicy.clockOverride = () async => now;

      await service.recordUserForeground();

      final plan = await service.planWinBackNudge(appInForeground: false);
      expect(plan?.kind, isNot(NotificationKind.winBackStreak));
    });

    test('the legacy last-open key is still read', () async {
      final now = DateTime(2026, 10, 6, 14);
      await _seed(<String, Object>{
        ..._consentingUser(),
        'smart_notif_streak_reminder_v1': now
            .subtract(const Duration(hours: 25))
            .millisecondsSinceEpoch,
      });
      NotificationPolicy.clockOverride = () async => now;

      expect(
        await service.shouldSendStreakReminder(),
        isTrue,
      );
    });
  });

  group('legacy decision helpers stay consistent with the policy', () {
    test('shouldSendNotification follows quiet hours', () async {
      await _seed(_consentingUser());
      NotificationPolicy.clockOverride = () async => DateTime(2026, 10, 6, 23);
      expect(await service.isQuietHours(), isTrue);
      expect(await service.shouldSendNotification(), isFalse);

      NotificationPolicy.clockOverride = () async => DateTime(2026, 10, 6, 15);
      expect(await service.isQuietHours(), isFalse);
      expect(await service.shouldSendNotification(), isTrue);
    });

    test('the master switch can be turned off and back on', () async {
      await _seed(_consentingUser());
      NotificationPolicy.clockOverride = () async => DateTime(2026, 10, 6, 15);
      await service.setNotificationsEnabled(false);
      expect(await service.isNotificationsEnabled(), isFalse);
      expect(await service.shouldSendNotification(), isFalse);
      await service.setNotificationsEnabled(true);
      expect(await service.shouldSendNotification(), isTrue);
    });

    test('payload builders still produce usable content', () {
      final checkIn = service.buildDailyCheckInPayload('Default');
      expect(checkIn['type'], 'daily_checkin');
      expect(checkIn['body'], isA<String>());
      expect((checkIn['body'] as String).isNotEmpty, isTrue);

      final streak = service.buildStreakReminderPayload();
      expect(streak['type'], 'streak_reminder');
      expect((streak['body'] as String).isNotEmpty, isTrue);
    });
  });
}
