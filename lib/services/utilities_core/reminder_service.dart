import 'package:anime_waifu/core/async/safe_async.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kDebugMode, visibleForTesting;
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'package:anime_waifu/services/notifications/notification_policy.dart';

/// Replacement for the platform `show()` call, used by tests.
typedef ReminderOsNotificationSink =
    Future<void> Function(String title, String body);

enum ReminderContext { task, habit, emotionalCheckIn }

extension ReminderContextLabel on ReminderContext {
  String get label => switch (this) {
    ReminderContext.task => 'Task reminder',
    ReminderContext.habit => 'Habit reminder',
    ReminderContext.emotionalCheckIn => 'Gentle check-in',
  };
}

class ReminderItem {
  final String id;
  final String text;
  final DateTime triggerAt;
  final bool fired;
  final ReminderContext context;

  ReminderItem({
    required this.id,
    required this.text,
    required this.triggerAt,
    this.fired = false,
    this.context = ReminderContext.task,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    'triggerAt': triggerAt.toIso8601String(),
    'fired': fired,
    'context': context.name,
  };

  factory ReminderItem.fromJson(Map<String, dynamic> map) => ReminderItem(
    id: map['id']?.toString() ?? '',
    text: map['text']?.toString() ?? '',
    triggerAt: map['triggerAt'] != null
        ? DateTime.tryParse(map['triggerAt'].toString()) ?? DateTime.now()
        : DateTime.now(),
    fired: map['fired'] == true,
    context: ReminderContext.values.firstWhere(
      (value) => value.name == map['context']?.toString(),
      orElse: () => ReminderContext.task,
    ),
  );
}

class ReminderService {
  static final ReminderService instance = ReminderService._();
  ReminderService._();

  static const MethodChannel _assistantChannel = MethodChannel(
    'anime_waifu/assistant_mode',
  );
  static const String _assistantRemindersKey = 'assistant_reminders_v1';

  static Future<String> scheduleReminder({
    required String text,
    required int delayMinutes,
    ReminderContext context = ReminderContext.task,
  }) async {
    if (delayMinutes <= 0) return 'Delay must be at least 1 minute.';
    final cleanText = text.trim();
    if (cleanText.isEmpty) return 'Please add what the reminder is for.';
    final triggerAt = DateTime.now().add(Duration(minutes: delayMinutes));
    final id = 'rem_${DateTime.now().millisecondsSinceEpoch}';

    final reminderText = buildContextualReminder(context, cleanText);
    final item = ReminderItem(
      id: id,
      text: reminderText,
      triggerAt: triggerAt,
      context: context,
    );
    await _saveReminder(item);

    try {
      await _assistantChannel.invokeMethod('scheduleReminder', {
        'id': id,
        'text': reminderText,
        'delayMs': delayMinutes * 60 * 1000,
      });
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug(
          'Auto',
          '[Reminder] scheduleReminder native failed: $e',
        );
    }

    final h = delayMinutes ~/ 60;
    final m = delayMinutes % 60;
    final timeStr = h > 0 ? '${h}h ${m}m' : '${m}m';
    return '${context.label} set for $cleanText in $timeStr.';
  }

  static ReminderContext parseContext(String? value) {
    final normalized = value?.trim().toLowerCase().replaceAll('-', '_');
    return switch (normalized) {
      'habit' || 'routine' => ReminderContext.habit,
      'emotional_check_in' ||
      'check_in' ||
      'wellbeing' => ReminderContext.emotionalCheckIn,
      _ => ReminderContext.task,
    };
  }

  static String buildContextualReminder(ReminderContext context, String text) {
    final cleanText = text.trim();
    return switch (context) {
      ReminderContext.task => 'Task reminder: $cleanText',
      ReminderContext.habit => 'Habit check-in: $cleanText',
      ReminderContext.emotionalCheckIn =>
        'A gentle check-in you planned: $cleanText. Take it at your own pace.',
    };
  }

  static Future<void> _saveReminder(ReminderItem item) async {
    final prefs = PrefsCache.instance;
    final raw = prefs.getString(_assistantRemindersKey);
    final List<dynamic> list = [];
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) list.addAll(decoded);
      } catch (_) { /* skip corrupt stored entry; keep defaults */ }
    }
    list.add(item.toJson());
    await prefs.setString(_assistantRemindersKey, jsonEncode(list));
  }

  static Future<List<ReminderItem>> getAllReminders() async {
    final prefs = PrefsCache.instance;
    final raw = prefs.getString(_assistantRemindersKey);
    if (raw == null) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map<dynamic, dynamic>>()
          .map((e) {
            try {
              return ReminderItem.fromJson(Map<String, dynamic>.from(e));
            } catch (_) {
              return null;
            }
          })
          .whereType<ReminderItem>()
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> clearFired() async {
    final prefs = PrefsCache.instance;
    final all = await getAllReminders();
    final now = DateTime.now();
    final pending = all
        .where(
          (r) =>
              !r.fired &&
              r.triggerAt.isAfter(now.subtract(const Duration(hours: 1))),
        )
        .toList();
    await prefs.setString(
      _assistantRemindersKey,
      jsonEncode(pending.map((r) => r.toJson()).toList()),
    );
  }

  static int? parseDelayMinutes(String input) {
    final s = input.toLowerCase().trim();
    final mMins = RegExp(r'(\d+)\s*min').firstMatch(s);
    final mHours = RegExp(r'(\d+)\s*hour').firstMatch(s);
    int mins = 0;
    final hStr = mHours?.group(1);
    if (hStr != null) mins += int.parse(hStr) * 60;
    final mStr = mMins?.group(1);
    if (mStr != null) mins += int.parse(mStr);
    return mins > 0 ? mins : null;
  }

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  Timer? _gratitudeTimer;
  Timer? _hydrationTimer;

  /// Counters that make the gate observable (tests + diagnostics).
  int notificationsPosted = 0;
  int notificationsSuppressed = 0;
  NotificationBlockReason? lastBlockReason;

  /// Test seam: when set it replaces the platform `show()` call.
  @visibleForTesting
  ReminderOsNotificationSink? osNotificationSink;

  static const int _hydrationId = 9000;
  static const int _gratitudeId = 9100;

  static const String _hydrationReminderKey = 'reminder_hydration_enabled_v1';
  static const String _gratitudeReminderKey = 'reminder_gratitude_enabled_v1';

  bool get hydrationEnabled =>
      PrefsCache.instance.getBool(_hydrationReminderKey) ?? false;
  bool get gratitudeEnabled =>
      PrefsCache.instance.getBool(_gratitudeReminderKey) ?? false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    try {
      const AndroidInitializationSettings androidSettings =
          AndroidInitializationSettings('@drawable/ic_stat_waifu');
      await _plugin.initialize(
        settings: const InitializationSettings(android: androidSettings),
      );
      _initialized = true;
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[ReminderService] Init failed: $e');
    }
  }

  // K7/timezone: hydration + gratitude reminders are immediate `show()` calls
  // driven by in-process `Timer`s, so they never touch `tz.local` and need no
  // time-zone initialisation. The moment one of these becomes a
  // `zonedSchedule`, it must first await
  // `NotificationService().ensureTimeZoneInitialized()` (which points
  // `tz.local` at the device zone) or it will fire at UTC wall-clock time.
  //
  // NOTIF-002/NOTIF-010: these reminders only exist while the process is
  // alive. There is no `zonedSchedule` in the app, so a hydration nudge the
  // user would have received at 15:00 with the app killed is simply lost.

  Future<void> setHydrationReminder(bool enabled) async {
    await PrefsCache.instance.setBool(_hydrationReminderKey, enabled);
    _hydrationTimer?.cancel();
    if (enabled) {
      await _startHydrationTimer();
    }
    if (kDebugMode) {
      AppLogger.debug(
        'Auto',
        '[ReminderService] Hydration ${enabled ? 'enabled' : 'disabled'}',
      );
    }
  }

  Future<void> _startHydrationTimer() async {
    _hydrationTimer?.cancel();
    await _tickHydration();
    _scheduleNextHydrationTick();
  }

  void _scheduleNextHydrationTick() {
    _hydrationTimer?.cancel();
    final now = DateTime.now();
    Duration delay = const Duration(minutes: 30);
    if (now.hour >= 22) {
      final tomorrowEight = DateTime(now.year, now.month, now.day + 1, 8);
      delay = tomorrowEight.difference(now);
    } else if (now.hour < 8) {
      final todayEight = DateTime(now.year, now.month, now.day, 8);
      delay = todayEight.difference(now);
    }
    _hydrationTimer = Timer(delay, () {
      safeUnawaited(_tickHydration, context: 'ReminderService.hydrationTick');
      _scheduleNextHydrationTick();
    });
  }

  Future<void> _tickHydration() async {
    final now = await NotificationPolicy.currentTime();
    if (now.hour < 8 || now.hour > 22) return;
    final hourKey =
        'hydr_notif_fired_${now.year}_${now.month}_${now.day}_${now.hour}';
    // Claim before posting so two overlapping ticks cannot both notify.
    if (!await NotificationPolicy.claimOnce(hourKey)) return;
    if (!await _showReminder(
      kind: NotificationKind.hydration,
      title: 'Hydration Reminder',
      body: _hydrationMessages[now.hour % _hydrationMessages.length],
      id: _hydrationId,
      channelId: 'hydration_reminders_v2',
      channelName: 'Hydration Reminders',
      channelDescription: 'Reminders to drink water throughout the day',
    )) {
      await NotificationPolicy.releaseClaim(hourKey);
    }
  }

  static const List<String> _hydrationMessages = [
    '💧 Time to hydrate! Your body needs water to stay sharp.',
    '💦 Water break! Stay hydrated, stay focused.',
    '🥤 Drink some water! Your future self will thank you.',
    '💧 Hydration check! Have you had water recently?',
    '💦 Water time! Keep your energy levels up.',
    '💧 Don\'t forget to drink water! Stay refreshed.',
  ];

  Future<void> setGratitudeReminder(bool enabled) async {
    await PrefsCache.instance.setBool(_gratitudeReminderKey, enabled);
    _gratitudeTimer?.cancel();
    if (enabled) {
      _scheduleNextGratitudeCheck();
    }
    if (kDebugMode) {
      AppLogger.debug(
        'Auto',
        '[ReminderService] Gratitude ${enabled ? 'enabled' : 'disabled'}',
      );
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
      AppLogger.debug(
        'Auto',
        '[ReminderService] Gratitude in ${delay.inMinutes} min',
      );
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
    final now = await NotificationPolicy.currentTime();
    final claimKey =
        'gratitude_reminder_claim_${NotificationPolicy.dayKey(now)}';
    if (!await NotificationPolicy.claimOnce(claimKey)) return;
    if (!await _showReminder(
      kind: NotificationKind.gratitude,
      title: 'Gratitude Journal',
      body: _gratitudeMessages[now.day % _gratitudeMessages.length],
      id: _gratitudeId,
      channelId: 'gratitude_reminders_v2',
      channelName: 'Gratitude Reminders',
      channelDescription: 'Evening reminder to log gratitude entries',
    )) {
      await NotificationPolicy.releaseClaim(claimKey);
    }
  }

  /// Single funnel for every reminder notification: honours quiet hours, sleep
  /// mode, the master switch and the OS permission, and only reports success
  /// once the notification actually reached the user.
  Future<bool> _showReminder({
    required NotificationKind kind,
    required String title,
    required String body,
    required int id,
    required String channelId,
    required String channelName,
    required String channelDescription,
  }) async {
    final decision = await NotificationPolicy.resolve(kind);
    lastBlockReason = decision.reason;
    if (decision.isBlocked) {
      notificationsSuppressed++;
      if (kDebugMode) {
        AppLogger.debug(
          'Auto',
          '[ReminderService] ${kind.name} notification suppressed: '
              '${decision.reason.name}',
        );
      }
      return false;
    }

    final sink = osNotificationSink;
    if (sink != null) {
      await sink(title, body);
      notificationsPosted++;
      return true;
    }

    await _ensureInitialized();
    if (!_initialized) return false;
    if (!await NotificationPolicy.osNotificationsAllowed(_plugin)) {
      notificationsSuppressed++;
      return false;
    }
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: channelDescription,
            playSound: true,
            sound: const RawResourceAndroidNotificationSound('dar'),
            icon: '@drawable/ic_stat_waifu',
          ),
        ),
      );
      notificationsPosted++;
      return true;
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[ReminderService] $kind notif failed: $e');
      return false;
    }
  }

  void restoreActiveReminders() {
    if (hydrationEnabled) {
      safeUnawaited(
        _startHydrationTimer,
        context: 'ReminderService.restoreHydration',
      );
    }
    if (gratitudeEnabled) _scheduleNextGratitudeCheck();
  }

  /// Test seam: fires the gratitude reminder without waiting for the 21:00
  /// in-process timer.
  @visibleForTesting
  Future<void> debugTickGratitude() => _showGratitudeReminder();

  /// Test seam: fires a hydration tick without waiting for the 30-minute timer.
  @visibleForTesting
  Future<void> debugTickHydration() => _tickHydration();

  void dispose() {
    _hydrationTimer?.cancel();
    _gratitudeTimer?.cancel();
  }
}
