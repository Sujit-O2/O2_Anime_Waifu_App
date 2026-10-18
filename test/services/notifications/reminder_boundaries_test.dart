import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/services/notifications/notification_policy.dart';
import 'package:anime_waifu/services/utilities_core/reminder_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final service = ReminderService.instance;
  late List<String> posted;
  late DateTime now;

  Future<void> seed(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    PrefsCache.reset();
    await PrefsCache.ensureInitialized();
    posted = <String>[];
    service.osNotificationSink = (title, body) async {
      posted.add('$title|$body');
    };
    NotificationPolicy.clockOverride = () async => now;
  }

  setUp(() => now = DateTime(2026, 10, 6, 10));

  tearDown(() {
    service.dispose();
    service.osNotificationSink = null;
    NotificationPolicy.clockOverride = null;
    service.notificationsPosted = 0;
    service.notificationsSuppressed = 0;
    service.lastBlockReason = null;
  });

  group('hydration reminders', () {
    test('posts during the day when enabled', () async {
      await seed(<String, Object>{'reminder_hydration_enabled_v1': true});

      await service.setHydrationReminder(true);

      expect(posted, hasLength(1));
      expect(posted.single, startsWith('Hydration Reminder|'));
      service.dispose();
    });

    test('turning the reminder off stops it immediately', () async {
      await seed(<String, Object>{'reminder_hydration_enabled_v1': true});

      await service.setHydrationReminder(false);

      expect(posted, isEmpty);
      expect(service.hydrationEnabled, isFalse);
      service.dispose();
    });

    test('a forced tick while the reminder is off is blocked', () async {
      await seed(<String, Object>{});

      await service.debugTickHydration();

      expect(posted, isEmpty);
      expect(service.lastBlockReason, NotificationBlockReason.kindDisabled);
    });

    test('quiet hours suppress the 22:00 nudge (the regression)', () async {
      now = DateTime(2026, 10, 6, 22, 30);
      await seed(<String, Object>{'reminder_hydration_enabled_v1': true});

      await service.setHydrationReminder(true);

      expect(posted, isEmpty);
      expect(service.lastBlockReason, NotificationBlockReason.quietHours);
      service.dispose();
    });

    test('sleep mode suppresses it in the middle of the day', () async {
      await seed(<String, Object>{
        'reminder_hydration_enabled_v1': true,
        PrefsKeys.sleepModeEnabled: true,
      });

      await service.setHydrationReminder(true);

      expect(posted, isEmpty);
      expect(service.lastBlockReason, NotificationBlockReason.sleepMode);
      service.dispose();
    });

    test('outside 08:00-22:00 it does not fire at all', () async {
      now = DateTime(2026, 10, 6, 7);
      await seed(<String, Object>{'reminder_hydration_enabled_v1': true});

      await service.setHydrationReminder(true);

      expect(posted, isEmpty);
      service.dispose();
    });

    test('a repeated tick in the same hour does not double-notify',
        () async {
      await seed(<String, Object>{'reminder_hydration_enabled_v1': true});

      await service.debugTickHydration();
      expect(posted, hasLength(1));

      await service.debugTickHydration();
      await service.debugTickHydration();

      expect(posted, hasLength(1));
    });

    test('the next hour is allowed again', () async {
      await seed(<String, Object>{'reminder_hydration_enabled_v1': true});

      await service.debugTickHydration();
      now = DateTime(2026, 10, 6, 11);
      await service.debugTickHydration();

      expect(posted, hasLength(2));
    });
  });

  group('gratitude reminders', () {
    test('posts in the evening when enabled', () async {
      now = DateTime(2026, 10, 6, 21);
      await seed(<String, Object>{'reminder_gratitude_enabled_v1': true});

      await service.debugTickGratitude();

      expect(posted, hasLength(1));
      expect(posted.single, startsWith('Gratitude Journal|'));
    });

    test('is silent while switched off', () async {
      now = DateTime(2026, 10, 6, 21);
      await seed(<String, Object>{});

      await service.debugTickGratitude();

      expect(posted, isEmpty);
      expect(service.lastBlockReason, NotificationBlockReason.kindDisabled);
    });

    test('quiet hours suppress it if the window was moved to cover 21:00',
        () async {
      now = DateTime(2026, 10, 6, 21);
      await seed(<String, Object>{
        'reminder_gratitude_enabled_v1': true,
        NotificationPolicy.quietStartKey: 20,
        NotificationPolicy.quietEndKey: 23,
      });

      await service.debugTickGratitude();

      expect(posted, isEmpty);
      expect(service.lastBlockReason, NotificationBlockReason.quietHours);
    });

    test('sleep mode suppresses it', () async {
      now = DateTime(2026, 10, 6, 21);
      await seed(<String, Object>{
        'reminder_gratitude_enabled_v1': true,
        PrefsKeys.sleepModeEnabled: true,
      });

      await service.debugTickGratitude();

      expect(posted, isEmpty);
      expect(service.lastBlockReason, NotificationBlockReason.sleepMode);
    });

    test('a suppressed attempt does not burn the day slot', () async {
      now = DateTime(2026, 10, 6, 21);
      await seed(<String, Object>{
        'reminder_gratitude_enabled_v1': true,
        NotificationPolicy.quietStartKey: 20,
        NotificationPolicy.quietEndKey: 23,
      });
      await service.debugTickGratitude();
      expect(posted, isEmpty);

      // Quiet window moved away, same day → the reminder is still pending.
      await PrefsCache.instance.setInt(NotificationPolicy.quietStartKey, 23);
      await PrefsCache.instance.setInt(NotificationPolicy.quietEndKey, 6);
      await service.debugTickGratitude();

      expect(posted, hasLength(1));
    });

    test('repeats the same day do not double-notify', () async {
      now = DateTime(2026, 10, 6, 21);
      await seed(<String, Object>{'reminder_gratitude_enabled_v1': true});

      await service.debugTickGratitude();
      await service.debugTickGratitude();

      expect(posted, hasLength(1));
    });

    test('a new day is allowed again', () async {
      now = DateTime(2026, 10, 6, 21);
      await seed(<String, Object>{'reminder_gratitude_enabled_v1': true});
      await service.debugTickGratitude();

      now = DateTime(2026, 10, 7, 21);
      await service.debugTickGratitude();

      expect(posted, hasLength(2));
    });
  });
}
