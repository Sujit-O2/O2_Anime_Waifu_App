import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:android_intent_plus/android_intent.dart';

/// Handles setting native Android alarms through the alarm manager plugin.
///
/// An alarm is the one notification the user explicitly asked to interrupt
/// them with, so quiet hours and sleep mode deliberately do NOT apply here
/// (SAFETY-013): suppressing a 07:00 alarm because "07:00 is quiet hours"
/// would break the feature the user asked for.
///
/// Known limitation (NOTIF-002 / NOTIF-013): the callback runs in a background
/// isolate that `android_alarm_manager_plus` creates *without* registering the
/// app's plugins, so [PrefsCache] and [AndroidIntent] are unavailable there
/// unless the host app installs a plugin registrant for the AlarmService. The
/// callback therefore fails closed — see [_alarmCallback].
class WaifuAlarmService {
  static const int _alarmId = 42; // fixed ID for waifu alarm

  /// Must match `applicationId` in `android/app/build.gradle.kts`. Used to
  /// build the launch intent for the alarm callback.
  static const String packageName = 'com.example.anime_waifu';

  /// Parses time like "7 AM", "07:30", "7:30 PM" from user text.
  static DateTime? parseTime(String text) {
    // Match "7 AM", "7:30 AM", "07:30", "19:00"
    final regexAmPm = RegExp(
      r'(\d{1,2})(?::(\d{2}))?\s*(AM|PM)',
      caseSensitive: false,
    );
    final regex24 = RegExp(r'\b(\d{1,2}):(\d{2})\b');

    final now = DateTime.now();

    final amPmMatch = regexAmPm.firstMatch(text);
    if (amPmMatch != null) {
      final hourStr = amPmMatch.group(1);
      if (hourStr == null) return null;
      int hour = int.parse(hourStr);
      final min = int.tryParse(amPmMatch.group(2) ?? '0') ?? 0;
      final amPm = (amPmMatch.group(3) ?? 'AM').toUpperCase();
      if (amPm == 'PM' && hour != 12) hour += 12;
      if (amPm == 'AM' && hour == 12) hour = 0;
      var alarm = DateTime(now.year, now.month, now.day, hour, min);
      if (alarm.isBefore(now)) alarm = alarm.add(const Duration(days: 1));
      return alarm;
    }

    final match24 = regex24.firstMatch(text);
    if (match24 != null) {
      final hStr = match24.group(1);
      final mStr = match24.group(2);
      if (hStr == null || mStr == null) return null;
      final hour = int.parse(hStr);
      final min = int.parse(mStr);
      var alarm = DateTime(now.year, now.month, now.day, hour, min);
      if (alarm.isBefore(now)) alarm = alarm.add(const Duration(days: 1));
      return alarm;
    }
    return null;
  }

  /// Sets an alarm for the given [time] and stores the persona name.
  ///
  /// Idempotent for retries: re-setting the same time replaces the pending
  /// alarm (same [_alarmId]) and clears any leftover "alarm triggered" flag
  /// from a previous alarm that was never consumed, so the user never gets a
  /// stale wake-up routine for the alarm they just replaced.
  static Future<String> setAlarm(DateTime time, String persona) async {
    final now = DateTime.now();
    if (!time.isAfter(now)) {
      return '❌ That time has already passed today, darling. Try a later time~';
    }
    try {
      final prefs = PrefsCache.instance;
      await prefs.setString('alarm_persona', persona);
      await prefs.setString('alarm_time', time.toIso8601String());
      // NOTIF-012: a flag left over from an earlier alarm must not trigger a
      // morning routine for this one.
      await prefs.setBool('alarm_triggered', false);

      final armed = await AndroidAlarmManager.oneShotAt(
        time,
        _alarmId,
        _alarmCallback,
        // An alarm is exempt from Doze and shows the system's alarm icon, which
        // is what the user expects from "wake me up at 7".
        alarmClock: true,
        exact: true,
        wakeup: true,
      );
      if (!armed) {
        AppLogger.warn('WaifuAlarm', 'AlarmManager refused the schedule');
        return "❌ Couldn't arm the alarm — the system didn't accept it.";
      }

      final hhmm =
          '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
      return "⏰ Alarm set for **$hhmm**! I'll wake you up then, darling~ 💕";
    } catch (e, st) {
      if (kDebugMode) AppLogger.debug('Auto', 'Alarm error: $e\n$st');
      return "❌ Couldn't set the alarm. Make sure you allowed the app to schedule alarms in settings.";
    }
  }

  @pragma('vm:entry-point')
  static Future<void> _alarmCallback() async {
    // This runs in a background isolate — flag it and launch the app.
    if (kDebugMode) AppLogger.debug('Auto', 'WaifuAlarm: callback triggered!');
    try {
      // `android_alarm_manager_plus` starts this isolate with a bare
      // FlutterEngine, so plugins are only reachable when the host app
      // registered them for the AlarmService (MainActivity →
      // AndroidAlarmManager.plugin.setPluginRegistrant). Initialise defensively:
      // without prefs there is nothing safe to flag.
      await PrefsCache.ensureInitialized();
      final prefs = PrefsCache.instance;
      // NOTIF-012: never re-flag an alarm whose wake-up routine has not been
      // consumed yet — a duplicated callback must not wake the user twice.
      if ((prefs.getBool('alarm_triggered') ?? false) == true) {
        if (kDebugMode) {
          AppLogger.debug('Auto', 'WaifuAlarm: already flagged — ignoring');
        }
        return;
      }
      await prefs.setBool('alarm_triggered', true);
    } catch (e) {
      if (kDebugMode) {
        AppLogger.debug(
          'Auto',
          'WaifuAlarm: prefs unavailable in alarm isolate, '
          'cannot flag the alarm: $e',
        );
      }
      return;
    }

    try {
      // Background activity starts are blocked on Android 10+ unless the app
      // holds SYSTEM_ALERT_WINDOW *and* currently has a visible window, so this
      // launch can be refused. When it is, `alarm_triggered` stays set and the
      // next normal app launch still runs the user's morning routine.
      const intent = AndroidIntent(
        action: 'android.intent.action.MAIN',
        package: packageName,
        componentName: '$packageName.MainActivity',
        flags: <int>[268435456], // FLAG_ACTIVITY_NEW_TASK
      );
      await intent.launch();
    } catch (e) {
      if (kDebugMode) {
        AppLogger.debug(
          'Auto',
          'WaifuAlarm: could not launch app from background '
          '(Android background-start restriction?): $e',
        );
      }
    }
  }
}
