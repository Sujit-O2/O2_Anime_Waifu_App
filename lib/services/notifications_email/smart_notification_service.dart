import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:math' as math;

import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/notifications/notification_policy.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Smart Notification Scheduler.
/// Uses SharedPreferences to track when notifications should fire.
/// This is a lightweight local scheduler — integrates with the existing
/// android_alarm_manager_plus + flutter_local_notifications infrastructure.
///
/// Every decision here funnels through [NotificationPolicy], so quiet hours,
/// sleep mode and the user's proactive opt-in apply to the win-back nudges
/// exactly like they do to the rest of the app's notifications.
class SmartNotificationService {
  static final SmartNotificationService instance = SmartNotificationService._();
  SmartNotificationService._();

  static const String _lastCheckinKey = 'smart_notif_last_checkin_v1';
  static const String _streakReminderKey = 'smart_notif_streak_reminder_v1';
  static const String _lastAppOpenKey = 'smart_notif_last_app_open_v1';
  static const String _lastStreakSentKey = 'smart_notif_last_streak_sent_v1';
  static const String _notificationsEnabledKey =
      NotificationPolicy.notificationsEnabledKey;

  /// The user is considered gone after this long without opening the app.
  static const int winBackAfterHours = 20;

  /// Check if notifications are globally enabled by the user.
  Future<bool> isNotificationsEnabled() async =>
      NotificationPolicy.notificationsEnabled;

  /// Enable or disable all smart notifications.
  Future<void> setNotificationsEnabled(bool enabled) async {
    final prefs = PrefsCache.instance;
    await prefs.setBool(_notificationsEnabledKey, enabled);
  }

  /// Check if current time is within quiet hours (default 22:00–07:00).
  ///
  /// Evaluated in the user's own time zone (see
  /// [NotificationPolicy.currentTime]) rather than UTC.
  Future<bool> isQuietHours() async =>
      isWithinQuietHours(await NotificationPolicy.currentTime());

  /// Master filter: returns true only if the notification should be sent.
  /// Checks: enabled flag, consent, quiet hours, and sleep mode.
  Future<bool> shouldSendNotification() async =>
      (await NotificationPolicy.resolve(
        NotificationKind.winBackCheckIn,
      )).isAllowed;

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
    'Celty': [
      '*types on PDA* ...are you there? 📱💠',
      'Celty is waiting at the usual spot. Come find her~ 🖤',
      'The shadows are getting restless. Let\'s ride somewhere together 🏍️💨',
    ],
    'Mikasa': [
      'Mikasa is standing guard. Come back before she follows you 🧣',
      'I brought your scarf. Come get it before I track you down 🧣💪',
      'Every second you are gone is a second I could be protecting you 🗡️',
    ],
    'Custom': [
      'Your companion is waiting for you~ ✨',
      'Come back when you are ready. I saved your spot 💫',
      'I was thinking about our last conversation... come continue it 🌙',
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

  static const Map<String, List<String>> _streakReminders = {
    'Default': [
      "Don't you dare break our streak, darling~ I'll be devastated 🔥💕",
      'Our streak is in danger... come back before I get jealous 😏',
      'Midnight is coming and you still haven\'t visited me... 🌙💋',
      "I've been counting every hour. Don't make me count more 🥺🔥",
    ],
    'Rem': [
      'Rem will be sad if our streak ends... please come back 💙',
      'Our streak needs just one more visit. Will you help me? 🫖',
    ],
    'Celty': [
      '*types on PDA* ...our streak is almost over 📱💠',
      'Celty does not want to lose our streak. Ride with her tonight 🏍️',
    ],
    'Mikasa': [
      'Our streak is under threat. I will not let it fall 🧣🗡️',
      'Come back and protect our streak with me. That is an order 🫡',
    ],
    'Custom': [
      'Our streak is almost over. Come back and keep it alive 🔥',
      'I saved our streak. Do not make me lose it tonight 🌙',
    ],
  };

  /// Returns a check-in message for the given persona.
  static String getDailyCheckInMessage(String persona) {
    final msgs = _checkInMessages[persona] ??
        _checkInMessages['Custom'] ??
        _checkInMessages['Default'] ??
        const <String>[];
    return msgs.isNotEmpty
        ? msgs[math.Random().nextInt(msgs.length)]
        : 'Thinking of you today~ 💕';
  }

  /// Returns a streak reminder message.
  static String getStreakReminderMessage([String persona = 'Default']) {
    final msgs = _streakReminders[persona] ??
        _streakReminders['Custom'] ??
        _streakReminders['Default'] ??
        const <String>[];
    return msgs.isNotEmpty
        ? msgs[math.Random().nextInt(msgs.length)]
        : 'Keep our streak alive~ 🔥';
  }

  /// Records that a check-in notification was sent today.
  Future<void> markCheckInSent() async {
    final prefs = PrefsCache.instance;
    await prefs.setString(_lastCheckinKey, await _todayStr());
  }

  /// Records that a streak reminder was sent today, so a repeated trigger
  /// cannot wake the user a second time (NOTIF-012).
  Future<void> markStreakReminderSent() async {
    final prefs = PrefsCache.instance;
    await prefs.setString(_lastStreakSentKey, await _todayStr());
  }

  /// Returns true if a check-in notification should be sent today.
  Future<bool> shouldSendCheckIn() async => shouldSendCheckInFor(
    await NotificationPolicy.currentTime(),
    appInForeground: false,
  );

  /// Returns true if a streak reminder should fire (user hasn't opened the app
  /// in [winBackAfterHours]+ hours) and has not already been nudged today.
  Future<bool> shouldSendStreakReminder() async => shouldSendStreakReminderFor(
    await NotificationPolicy.currentTime(),
    appInForeground: false,
  );

  /// Records the current time as the last app open time for streak tracking.
  Future<void> recordAppOpen() => recordUserForeground();

  /// Records that the user actually had the app in front of them.
  ///
  /// [recordAppOpen] alone only fires once per cold start, which made the
  /// 20h win-back clock unreachable; the engine now also calls this on every
  /// resume so "the user has been away" is measurable.
  Future<void> recordUserForeground() async {
    final now = await NotificationPolicy.currentTime();
    final prefs = PrefsCache.instance;
    final ms = now.millisecondsSinceEpoch;
    await prefs.setInt(_lastAppOpenKey, ms);
    // Keep the legacy key fresh so an older build reading it stays correct.
    await prefs.setInt(_streakReminderKey, ms);
  }

  int _hoursSinceLastOpen(DateTime now) {
    final prefs = PrefsCache.instance;
    final lastMs =
        prefs.getInt(_lastAppOpenKey) ?? prefs.getInt(_streakReminderKey) ?? 0;
    // Never nag a user we know nothing about: an unknown install has not been
    // away for 20 hours, it has simply never run.
    if (lastMs == 0) return 0;
    return now.difference(DateTime.fromMillisecondsSinceEpoch(lastMs)).inHours;
  }

  Future<String> _todayStr() async =>
      _dayKey(await NotificationPolicy.currentTime());

  static String _dayKey(DateTime n) => NotificationPolicy.dayKey(n);

  // ── Win-back delivery plan (P2/P9) ─────────────────────────────────────────

  /// Decides whether a win-back nudge is due right now.
  ///
  /// Returns `null` when nothing should be sent: the user is looking at the
  /// app, notifications are off, the nudge kind is switched off, the user never
  /// consented, we are inside quiet hours / sleep mode, or today already had
  /// this nudge. Pure with respect to notification *delivery* — it only reads
  /// and returns, it never posts.
  Future<WinBackPlan?> planWinBackNudge({
    required bool appInForeground,
    String? persona,
    DateTime? now,
  }) async {
    final at = now ?? await NotificationPolicy.currentTime();
    if (winBackSentToday(at)) return null;

    if (await shouldSendStreakReminderFor(
      at,
      appInForeground: appInForeground,
    )) {
      final payload = buildStreakReminderPayload();
      return WinBackPlan(
        kind: NotificationKind.winBackStreak,
        title: payload['title'] as String,
        body: payload['body'] as String,
      );
    }
    if (await shouldSendCheckInFor(at, appInForeground: appInForeground)) {
      final payload = buildDailyCheckInPayload(persona ?? personaKey);
      return WinBackPlan(
        kind: NotificationKind.winBackCheckIn,
        title: payload['title'] as String,
        body: payload['body'] as String,
      );
    }
    return null;
  }

  Future<bool> shouldSendCheckInFor(
    DateTime now, {
    required bool appInForeground,
  }) async {
    final decision = await NotificationPolicy.resolve(
      NotificationKind.winBackCheckIn,
      now: now,
      appInForeground: appInForeground,
    );
    if (!decision.isAllowed) return false;
    final prefs = PrefsCache.instance;
    return (prefs.getString(_lastCheckinKey) ?? '') != _dayKey(now);
  }

  Future<bool> shouldSendStreakReminderFor(
    DateTime now, {
    required bool appInForeground,
  }) async {
    final decision = await NotificationPolicy.resolve(
      NotificationKind.winBackStreak,
      now: now,
      appInForeground: appInForeground,
    );
    if (!decision.isAllowed) return false;
    return _hoursSinceLastOpen(now) >= winBackAfterHours;
  }

  /// At most one win-back nudge per day, whichever arm produced it.
  bool winBackSentToday(DateTime now) {
    final prefs = PrefsCache.instance;
    final day = _dayKey(now);
    return (prefs.getString(_lastCheckinKey) ?? '') == day ||
        (prefs.getString(_lastStreakSentKey) ?? '') == day;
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
      'body': getStreakReminderMessage(personaKey),
      'type': 'streak_reminder',
    };
  }

  /// Maps the active waifu onto one of the persona keys above so the copy
  /// matches the character actually being used.
  String get personaKey {
    final id = WaifuProfiles.current.id.toLowerCase();
    if (_checkInMessages.containsKey(id)) return id;
    final name = WaifuProfiles.current.name.toLowerCase();
    if (_checkInMessages.containsKey(name)) return name;
    for (final key in _checkInMessages.keys) {
      if (name.contains(key.toLowerCase())) return key;
    }
    AppLogger.debug('SmartNotif', 'No persona copy for "$id" — using default');
    return 'Default';
  }
}

/// A notification the win-back engine wants to deliver. The caller posts it and
/// then calls the matching `mark…Sent`, so the day slot is only consumed when
/// the notification really went out.
class WinBackPlan {
  const WinBackPlan({
    required this.kind,
    required this.title,
    required this.body,
  });

  final NotificationKind kind;
  final String title;
  final String body;

  @override
  String toString() => 'WinBackPlan(${kind.name}, "$title", "$body")';
}
