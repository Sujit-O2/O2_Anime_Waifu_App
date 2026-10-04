import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';


class ReminderItem {
  final String id;
  final String text;
  final DateTime triggerAt;
  final bool fired;

  ReminderItem({
    required this.id,
    required this.text,
    required this.triggerAt,
    this.fired = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'triggerAt': triggerAt.toIso8601String(),
        'fired': fired,
      };

  factory ReminderItem.fromJson(Map<String, dynamic> map) => ReminderItem(
        id: map['id'] as String,
        text: map['text'] as String,
        triggerAt: DateTime.parse(map['triggerAt'] as String),
        fired: map['fired'] as bool? ?? false,
      );
}

class ReminderService {
  static final ReminderService instance = ReminderService._();
  ReminderService._();

  static const MethodChannel _assistantChannel =
      MethodChannel('anime_waifu/assistant_mode');
  static const String _assistantRemindersKey = 'assistant_reminders_v1';

  static Future<String> scheduleReminder({
    required String text,
    required int delayMinutes,
  }) async {
    if (delayMinutes <= 0) return 'Delay must be at least 1 minute.';
    final triggerAt = DateTime.now().add(Duration(minutes: delayMinutes));
    final id = 'rem_${DateTime.now().millisecondsSinceEpoch}';

    final item = ReminderItem(id: id, text: text, triggerAt: triggerAt);
    await _saveReminder(item);

    try {
      await _assistantChannel.invokeMethod('scheduleReminder', {
        'id': id,
        'text': text,
        'delayMs': delayMinutes * 60 * 1000,
      });
    } catch (e, st) {
      if (kDebugMode) AppLogger.debug('Auto', '[Reminder] scheduleReminder native failed: $e');
    }

    final h = delayMinutes ~/ 60;
    final m = delayMinutes % 60;
    final timeStr = h > 0 ? '${h}h ${m}m' : '${m}m';
    return 'Reminder set for $text in $timeStr.';
  }

  static Future<void> _saveReminder(ReminderItem item) async {
    final prefs = PrefsCache.instance;
    final raw = prefs.getString(_assistantRemindersKey);
    final List<dynamic> list = raw != null ? jsonDecode(raw) as List : [];
    list.add(item.toJson());
    await prefs.setString(_assistantRemindersKey, jsonEncode(list));
  }

  static Future<List<ReminderItem>> getAllReminders() async {
    final prefs = PrefsCache.instance;
    final raw = prefs.getString(_assistantRemindersKey);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List;
    return list
        .map((e) => ReminderItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<void> clearFired() async {
    final prefs = PrefsCache.instance;
    final all = await getAllReminders();
    final now = DateTime.now();
    final pending = all.where((r) => !r.fired && r.triggerAt.isAfter(now.subtract(const Duration(hours: 1)))).toList();
    await prefs.setString(
        _assistantRemindersKey, jsonEncode(pending.map((r) => r.toJson()).toList()));
  }

  static int? parseDelayMinutes(String input) {
    final s = input.toLowerCase().trim();
    final mMins = RegExp(r'(\d+)\s*min').firstMatch(s);
    final mHours = RegExp(r'(\d+)\s*hour').firstMatch(s);
    int mins = 0;
    if (mHours != null) mins += int.parse(mHours.group(1)!) * 60;
    if (mMins != null) mins += int.parse(mMins.group(1)!);
    return mins > 0 ? mins : null;
  }

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  Timer? _gratitudeTimer;
  Timer? _hydrationTimer;

  static const int _hydrationId = 9000;
  static const int _gratitudeId = 9100;

  static const String _hydrationReminderKey = 'reminder_hydration_enabled_v1';
  static const String _gratitudeReminderKey = 'reminder_gratitude_enabled_v1';

  bool get hydrationEnabled => // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.getBool(_hydrationReminderKey) ?? false;
  bool get gratitudeEnabled => // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.getBool(_gratitudeReminderKey) ?? false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    try {
      const AndroidInitializationSettings androidSettings = AndroidInitializationSettings('@drawable/ic_stat_waifu');
      await _plugin.initialize(
        settings: const InitializationSettings(android: androidSettings),
      );
      _initialized = true;
    } catch (e, st) {
      if (kDebugMode) AppLogger.debug('Auto', '[ReminderService] Init failed: $e');
    }
  }

  // K7/timezone: hydration + gratitude reminders are immediate `show()` calls
  // driven by in-process `Timer`s and `DateTime.now()`, so they never touch
  // `tz.local` and need no time-zone initialisation. The moment one of these
  // becomes a `zonedSchedule`, it must first await
  // `NotificationService().ensureTimeZoneInitialized()` (which points
  // `tz.local` at the device zone) or it will fire at UTC wall-clock time.

  Future<void> setHydrationReminder(bool enabled) async {
    await // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.setBool(_hydrationReminderKey, enabled);
    _hydrationTimer?.cancel();
    if (enabled) {
      _startHydrationTimer();
    }
    if (kDebugMode) {
      AppLogger.debug('Auto', '[ReminderService] Hydration ${enabled ? 'enabled' : 'disabled'}');
    }
  }

  void _startHydrationTimer() {
    _hydrationTimer?.cancel();
    _tickHydration();
    _hydrationTimer = Timer.periodic(const Duration(minutes: 30), (_) {
      _tickHydration();
    });
  }

  void _tickHydration() {
    final now = DateTime.now();
    if (now.hour < 8 || now.hour > 22) return;
    final hourKey = 'hydr_notif_fired_${now.year}_${now.month}_${now.day}_${now.hour}';
    if (// TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.getBool(hourKey) == true) return;
    _showHydrationReminder();
    // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.setBool(hourKey, true);
  }

  static const _hydrationMessages = [
    '💧 Time to hydrate! Your body needs water to stay sharp.',
    '💦 Water break! Stay hydrated, stay focused.',
    '🥤 Drink some water! Your future self will thank you.',
    '💧 Hydration check! Have you had water recently?',
    '💦 Water time! Keep your energy levels up.',
    '💧 Don\'t forget to drink water! Stay refreshed.',
  ];

  Future<void> _showHydrationReminder() async {
    await _ensureInitialized();
    if (!_initialized) return;
    final hour = DateTime.now().hour;
    final msg = _hydrationMessages[hour % _hydrationMessages.length];
    try {
      await _plugin.show(
        id: _hydrationId,
        title: 'Hydration Reminder',
        body: msg,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'hydration_reminders_v2',
            'Hydration Reminders',
            channelDescription: 'Reminders to drink water throughout the day',
            playSound: true,
            sound: RawResourceAndroidNotificationSound('dar'),
            icon: '@drawable/ic_stat_waifu',
          ),
        ),
      );
    } catch (e, st) {
      if (kDebugMode) AppLogger.debug('Auto', '[ReminderService] Hydration notif failed: $e');
    }
  }

  Future<void> setGratitudeReminder(bool enabled) async {
    await // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.setBool(_gratitudeReminderKey, enabled);
    _gratitudeTimer?.cancel();
    if (enabled) {
      _scheduleNextGratitudeCheck();
    }
    if (kDebugMode) {
      AppLogger.debug('Auto', '[ReminderService] Gratitude ${enabled ? 'enabled' : 'disabled'}');
    }
  }

  void _scheduleNextGratitudeCheck() {
    _gratitudeTimer?.cancel();
    final now = DateTime.now();
    var next9PM = DateTime(now.year, now.month, now.day, 21, 0);
    if (next9PM.isBefore(now)) {
      next9PM = next9PM.add(const Duration(days: 1));
    }
    final delay = next9PM.difference(now);
    _gratitudeTimer = Timer(delay, () async {
      await _showGratitudeReminder();
      _scheduleNextGratitudeCheck();
    });
    if (kDebugMode) {
      AppLogger.debug('Auto', '[ReminderService] Gratitude in ${delay.inMinutes} min');
    }
  }

  static const _gratitudeMessages = [
    '🙏 Time for your gratitude journal! What made today special?',
    '✨ Take a moment to reflect — what are you grateful for today?',
    '💛 Evening gratitude: Write down 3 things that brought you joy today.',
    '🌸 What made you smile today? Log it in your gratitude journal!',
    '🌟 Gratitude time! Reflect on the good moments from today.',
  ];

  Future<void> _showGratitudeReminder() async {
    await _ensureInitialized();
    if (!_initialized) return;
    final todayKey = _todayKey();
    final lastKey = 'gratitude_reminder_shown_$todayKey';
    if (// TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.getBool(lastKey) == true) return;
    final msg = _gratitudeMessages[DateTime.now().day % _gratitudeMessages.length];
    try {
      await _plugin.show(
        id: _gratitudeId,
        title: 'Gratitude Journal',
        body: msg,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'gratitude_reminders_v2',
            'Gratitude Reminders',
            channelDescription: 'Evening reminder to log gratitude entries',
            playSound: true,
            sound: RawResourceAndroidNotificationSound('dar'),
            icon: '@drawable/ic_stat_waifu',
          ),
        ),
      );
      await // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.setBool(lastKey, true);
    } catch (e, st) {
      if (kDebugMode) AppLogger.debug('Auto', '[ReminderService] Gratitude notif failed: $e');
    }
  }

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}_${now.month}_${now.day}';
  }

  void restoreActiveReminders() {
    if (hydrationEnabled) _startHydrationTimer();
    if (gratitudeEnabled) _scheduleNextGratitudeCheck();
  }

  void dispose() {
    _hydrationTimer?.cancel();
    _gratitudeTimer?.cancel();
  }
}