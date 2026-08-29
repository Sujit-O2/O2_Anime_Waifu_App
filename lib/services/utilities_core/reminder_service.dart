// TODO(#150) Duplicate ReminderService — canonical periodic reminder service
// (hydration/gratitude) vs generic MethodChannel scheduler in
// lib/services/notifications_email/reminder_service.dart. Same class name
// causes collision. Consolidate by renaming this to WellnessReminderService
// or merging. This file is preferred for wellness timers.
import 'dart:async';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:anime_waifu/services/prefs_cache.dart';

class ReminderService {
  static final ReminderService instance = ReminderService._();
  ReminderService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  Timer? _gratitudeTimer;
  Timer? _hydrationTimer;

  static const int _hydrationId = 9000;
  static const int _gratitudeId = 9100;

  static const String _hydrationReminderKey = 'reminder_hydration_enabled_v1';
  static const String _gratitudeReminderKey = 'reminder_gratitude_enabled_v1';

  bool get hydrationEnabled => PrefsCache.instance.getBool(_hydrationReminderKey) ?? false;
  bool get gratitudeEnabled => PrefsCache.instance.getBool(_gratitudeReminderKey) ?? false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    try {
      const AndroidInitializationSettings androidSettings = AndroidInitializationSettings('@drawable/ic_stat_waifu');
      await _plugin.initialize(
        settings: const InitializationSettings(android: androidSettings),
      );
      _initialized = true;
    } catch (e) {
      if (kDebugMode) debugPrint('[ReminderService] Init failed: $e');
    }
  }

  Future<void> setHydrationReminder(bool enabled) async {
    await PrefsCache.instance.setBool(_hydrationReminderKey, enabled);
    _hydrationTimer?.cancel();
    if (enabled) {
      _startHydrationTimer();
    }
    if (kDebugMode) {
      debugPrint('[ReminderService] Hydration ${enabled ? 'enabled' : 'disabled'}');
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
    if (PrefsCache.instance.getBool(hourKey) == true) return;
    _showHydrationReminder();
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
    } catch (e) {
      if (kDebugMode) debugPrint('[ReminderService] Hydration notif failed: $e');
    }
  }

  Future<void> setGratitudeReminder(bool enabled) async {
    await PrefsCache.instance.setBool(_gratitudeReminderKey, enabled);
    _gratitudeTimer?.cancel();
    if (enabled) {
      _scheduleNextGratitudeCheck();
    }
    if (kDebugMode) {
      debugPrint('[ReminderService] Gratitude ${enabled ? 'enabled' : 'disabled'}');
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
      debugPrint('[ReminderService] Gratitude in ${delay.inMinutes} min');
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
    if (PrefsCache.instance.getBool(lastKey) == true) return;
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
      await PrefsCache.instance.setBool(lastKey, true);
    } catch (e) {
      if (kDebugMode) debugPrint('[ReminderService] Gratitude notif failed: $e');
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