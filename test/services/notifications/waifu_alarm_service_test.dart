import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/services/notifications_email/waifu_alarm_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<void> seed() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.reset();
    await PrefsCache.ensureInitialized();
  }

  setUp(seed);

  group('parseTime', () {
    test('parses 12-hour and 24-hour input', () {
      expect(WaifuAlarmService.parseTime('wake me up at 7 AM')!.hour, 7);
      expect(WaifuAlarmService.parseTime('7:30 PM')!.hour, 19);
      expect(WaifuAlarmService.parseTime('set alarm for 06:45')!.hour, 6);
      expect(WaifuAlarmService.parseTime('alarm at 12 AM')!.hour, 0);
      expect(WaifuAlarmService.parseTime('alarm at 12 PM')!.hour, 12);
    });

    test('rolls a past time over to tomorrow', () {
      final past = WaifuAlarmService.parseTime('00:01');
      expect(past!.isAfter(DateTime.now()), isTrue);
    });

    test('returns null for text without a time', () {
      expect(WaifuAlarmService.parseTime('wake me up'), isNull);
    });
  });

  group('setAlarm guards', () {
    test('refuses a time that is already in the past', () async {
      final result = await WaifuAlarmService.setAlarm(
        DateTime.now().subtract(const Duration(hours: 1)),
        'Zero Two',
      );

      expect(result, contains('already passed'));
      // Nothing was armed, so no stale trigger flag was created either.
      expect(
        PrefsCache.instance.getBool(PrefsKeys.alarmTriggered),
        isNull,
      );
    });

    test('the package name used by the alarm intent matches the app id', () {
      // android/app/build.gradle.kts → applicationId = com.example.anime_waifu
      expect(WaifuAlarmService.packageName, 'com.example.anime_waifu');
    });
  });
}
