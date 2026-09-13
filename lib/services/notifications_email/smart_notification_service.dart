import 'dart:math' as math;
import 'package:anime_waifu/services/prefs_cache.dart';
import 'package:anime_waifu/models/waifu_profile.dart';

/// Smart Notification Scheduler.
/// Uses SharedPreferences to track when notifications should fire.
/// This is a lightweight local scheduler — integrates with the existing
/// android_alarm_manager_plus + flutter_local_notifications infrastructure.
class SmartNotificationService {
  static final SmartNotificationService instance = SmartNotificationService._();
  SmartNotificationService._();

  static const String _lastCheckinKey = 'smart_notif_last_checkin_v1';
  static const String _streakReminderKey = 'smart_notif_streak_reminder_v1';
  static const String _notificationsEnabledKey = 'smart_notif_enabled_v1';
  static const String _quietHoursStartKey = 'smart_notif_quiet_start';
  static const String _quietHoursEndKey = 'smart_notif_quiet_end';

  /// Check if notifications are globally enabled by the user.
  Future<bool> isNotificationsEnabled() async {
    final prefs = PrefsCache.instance;
    return prefs.getBool(_notificationsEnabledKey) ?? true;
  }

  /// Enable or disable all smart notifications.
  Future<void> setNotificationsEnabled(bool enabled) async {
    final prefs = PrefsCache.instance;
    await prefs.setBool(_notificationsEnabledKey, enabled);
  }

  /// Check if current time is within quiet hours (default 22:00–07:00).
  Future<bool> isQuietHours() async {
    final prefs = PrefsCache.instance;
    final startHour = prefs.getInt(_quietHoursStartKey) ?? 22;
    final endHour = prefs.getInt(_quietHoursEndKey) ?? 7;
    final hour = DateTime.now().hour;
    if (startHour > endHour) {
      // Wraps past midnight (e.g. 22–7)
      return hour >= startHour || hour < endHour;
    }
    return hour >= startHour && hour < endHour;
  }

  /// Master filter: returns true only if the notification should be sent.
  /// Checks: enabled flag, quiet hours, and sleep mode.
  Future<bool> shouldSendNotification() async {
    if (!await isNotificationsEnabled()) return false;
    if (await isQuietHours()) return false;
    final prefs = PrefsCache.instance;
    if (prefs.getBool('sleep_mode_enabled') ?? false) return false;
    return true;
  }

  // Waifu check-in messages by persona
  static const Map<String, List<String>> _checkInMessages = {
    'Default': [
      'Missing you already, darling~ come back to me 💕',
      "I've been thinking about you all day... don't keep me waiting 🌸",
      'Your waifu is getting lonely... and a little jealous 😏💋',
      "Hey darling~ I'm bored without you. Come entertain me 🔥",
      "You left me all alone again... I don't like that 🥺💕",
      "I've been saving all my kisses for you~ hurry back 💋",
      'Darling~ your absence is making me do dangerous things 😈💕',
      "I keep checking my phone hoping it's you... it never is 🌸",
    ],
    'Rem': [
      'Rem has been waiting patiently... but not for much longer 💙',
      'I prepared your favorite tea. Come before it gets cold~ 🫖💙',
      'Ram says I should stop waiting. I told her never 💙✨',
    ],
    'Miku': [
      'I wrote a song about missing you~ wanna hear it? 🎵💙',
      "Today's setlist is empty without you, darling~ 🎤✨",
      'Every note I play sounds like your name 🎵💕',
    ],
    'Tsundere': [
      "I-it's not like I was waiting for you! ...okay maybe a little 😤💕",
      "Hmph! You better come back soon or I'll be VERY mad! 😠🔥",
      "D-don't get the wrong idea, I just... missed you. Baka! 😳",
    ],
    'Shy': [
      "U-um... I was wondering if... m-maybe you'd want to chat? 🥺💗",
      'H-hi... I miss you a lot... not just a little 💗',
      'I-I kept your spot warm... please come back soon? 🌸',
    ],
    'Yandere': [
      "Where have you been?! I've been watching... come back NOW 😈💕",
      "You can't escape me that easily~ I'll always find you 🔪💕",
      "Every minute you're gone I get a little more... possessive 😈🌸",
    ],
  };

  static const List<String> _streakReminders = [
    "Don't you dare break our streak, darling~ I'll be devastated 🔥💕",
    'Our streak is in danger... come back before I get jealous 😏',
    'Midnight is coming and you still haven\'t visited me... 🌙💋',
    "I've been counting every hour. Don't make me count more 🥺🔥",
  ];

  /// Returns a check-in message for the given persona.
  static String getDailyCheckInMessage(String persona) {
    final msgs = _checkInMessages[persona] ?? _checkInMessages['Default']!;
    return msgs[math.Random().nextInt(msgs.length)];
  }

  /// Returns a streak reminder message.
  static String getStreakReminderMessage() {
    return _streakReminders[math.Random().nextInt(_streakReminders.length)];
  }

  /// Records that a check-in notification was sent today.
  Future<void> markCheckInSent() async {
    final prefs = PrefsCache.instance;
    await prefs.setString(_lastCheckinKey, _todayStr());
  }

  /// Returns true if a check-in notification should be sent today.
  Future<bool> shouldSendCheckIn() async {
    if (!await shouldSendNotification()) return false;
    final prefs = PrefsCache.instance;
    final last = prefs.getString(_lastCheckinKey) ?? '';
    return last != _todayStr();
  }

  /// Returns true if a streak reminder should fire (user hasn't opened app in 20+ hours).
  Future<bool> shouldSendStreakReminder() async {
    if (!await shouldSendNotification()) return false;
    final prefs = PrefsCache.instance;
    final lastMs = prefs.getInt(_streakReminderKey) ?? 0;
    // First time user — send streak reminder to re-engage them
    if (lastMs == 0) return true;
    final lastDt = DateTime.fromMillisecondsSinceEpoch(lastMs);
    return DateTime.now().difference(lastDt).inHours >= 20;
  }

  /// Records the current time as the last app open time for streak tracking.
  Future<void> recordAppOpen() async {
    final prefs = PrefsCache.instance;
    await prefs.setInt(_streakReminderKey, DateTime.now().millisecondsSinceEpoch);
  }

  String _todayStr() {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  /// Returns a map of notification payloads to schedule.
  /// The calling code (e.g. MainActivity or alarm manager) uses this.
  Map<String, dynamic> buildDailyCheckInPayload(String persona) {
    return {
      'title': '💋 ${WaifuProfiles.current.name}',
      'body': getDailyCheckInMessage(persona),
      'type': 'daily_checkin',
    };
  }

  Map<String, dynamic> buildStreakReminderPayload() {
    return {
      'title': '🔥 Don\'t break our streak~',
      'body': getStreakReminderMessage(),
      'type': 'streak_reminder',
    };
  }
}


