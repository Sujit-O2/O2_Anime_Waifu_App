/// Every OS notification the app raises on its own initiative goes through
/// this policy (SAFETY-013 / NOTIF-003 / NOTIF-013 / NOTIF-020).
///
/// The rule set is intentionally small and centralised so a new nudge cannot
/// accidentally bypass it: a notification is posted only when the user
/// answered "yes" (consent), left the feature switched on, is outside their
/// quiet hours, is not in sleep mode, and is not already looking at the app.
///
/// [evaluateNotificationPolicy] is pure (no I/O) so the whole rule set is unit
/// tested without any platform channel.
library;

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/services/notifications/notification_time_zone.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What kind of nudge is being considered. [kindEnabled] and the consent
/// requirement are resolved per kind.
enum NotificationKind {
  /// Companion messages from `ProactiveEngineService`.
  proactive,

  /// Daily "I miss you" check-in (`SmartNotificationService`).
  winBackCheckIn,

  /// Streak win-back reminder (`SmartNotificationService`).
  winBackStreak,

  /// Hydration reminder.
  hydration,

  /// Gratitude journal reminder.
  gratitude,
}

/// Why a notification was suppressed. [none] means "post it".
enum NotificationBlockReason {
  none,
  notificationsDisabled,
  kindDisabled,
  notConsented,
  quietHours,
  sleepMode,
  appInForeground,
}

/// Result of a policy evaluation.
class NotificationDecision {
  const NotificationDecision(this.reason);

  const NotificationDecision.allowed()
    : reason = NotificationBlockReason.none;

  const NotificationDecision.blocked(this.reason);

  final NotificationBlockReason reason;

  bool get isAllowed => reason == NotificationBlockReason.none;

  bool get isBlocked => !isAllowed;

  @override
  String toString() =>
      isAllowed ? 'NotificationDecision.allowed' : 'NotificationDecision.${reason.name}';
}

/// True when [now] falls inside the user's quiet hours.
///
/// A window that wraps midnight (the default 22:00–07:00) is handled by
/// splitting the day in two.
bool isWithinQuietHours(
  DateTime now, {
  int startHour = NotificationPolicy.defaultQuietStartHour,
  int endHour = NotificationPolicy.defaultQuietEndHour,
}) {
  final start = startHour.clamp(0, 23);
  final end = endHour.clamp(0, 23);
  final hour = now.hour;
  if (start > end) return hour >= start || hour < end;
  if (start == end) return false;
  return hour >= start && hour < end;
}

/// Pure interruption policy. Checks are ordered so the reported
/// [NotificationDecision.reason] is stable and the most specific first.
NotificationDecision evaluateNotificationPolicy({
  required DateTime now,
  required bool notificationsEnabled,
  required bool kindEnabled,
  required bool consented,
  bool appInForeground = false,
  bool sleepMode = false,
  int quietStartHour = NotificationPolicy.defaultQuietStartHour,
  int quietEndHour = NotificationPolicy.defaultQuietEndHour,
}) {
  if (!notificationsEnabled) {
    return const NotificationDecision.blocked(
      NotificationBlockReason.notificationsDisabled,
    );
  }
  if (!kindEnabled) {
    return const NotificationDecision.blocked(
      NotificationBlockReason.kindDisabled,
    );
  }
  if (!consented) {
    return const NotificationDecision.blocked(
      NotificationBlockReason.notConsented,
    );
  }
  if (isWithinQuietHours(now, startHour: quietStartHour, endHour: quietEndHour)) {
    return const NotificationDecision.blocked(
      NotificationBlockReason.quietHours,
    );
  }
  if (sleepMode) {
    return const NotificationDecision.blocked(
      NotificationBlockReason.sleepMode,
    );
  }
  if (appInForeground) {
    return const NotificationDecision.blocked(
      NotificationBlockReason.appInForeground,
    );
  }
  return const NotificationDecision.allowed();
}

/// Prefs-backed resolver for [evaluateNotificationPolicy] plus the shared
/// idempotency claims used by every notification path.
class NotificationPolicy {
  const NotificationPolicy._();

  static const String _tag = 'NotifPolicy';

  static const int defaultQuietStartHour = 22;
  static const int defaultQuietEndHour = 7;

  /// Quiet-hours window, shared with `SmartNotificationService` (same keys, so
  /// a window the user set there applies to every nudge, not just win-back).
  static const String quietStartKey = 'smart_notif_quiet_start';
  static const String quietEndKey = 'smart_notif_quiet_end';

  /// Master switch written by `SmartNotificationService.setNotificationsEnabled`.
  static const String notificationsEnabledKey = 'smart_notif_enabled_v1';

  /// `SleepTimerService`/older builds wrote this un-suffixed key; keep honouring
  /// it so an existing choice is never silently dropped.
  static const String legacySleepModeKey = 'sleep_mode_enabled';

  /// Explicit "yes, interrupt me" answer for proactive/win-back notifications.
  /// Absent means the user was never asked — see [osNotificationConsented].
  static const String osConsentKey = 'proactive_os_notifications_v1';

  /// Test seam: overrides the clock used by [now] so quiet-hours behaviour can
  /// be exercised without waiting for 22:00.
  @visibleForTesting
  static Future<DateTime> Function()? clockOverride;

  /// Current time in the user's own time zone (`tz.local`), so a quiet-hours
  /// window is evaluated against the wall clock the user configured rather
  /// than a UTC placeholder. Falls back to the device clock when the zone
  /// database cannot be loaded.
  static Future<DateTime> currentTime() async {
    final override = clockOverride;
    if (override != null) return override();
    try {
      return await NotificationTimeZone.now();
    } catch (e, st) {
      AppLogger.warn(
        _tag,
        'Time-zone lookup failed, using device clock: $e',
        e,
        st,
      );
      return DateTime.now();
    }
  }

  static int get quietStartHour => _hour(quietStartKey, defaultQuietStartHour);

  static int get quietEndHour => _hour(quietEndKey, defaultQuietEndHour);

  static int _hour(String key, int fallback) {
    final raw = _prefs()?.getInt(key);
    if (raw == null) return fallback;
    return raw.clamp(0, 23);
  }

  /// Sleep mode is a hard "do not talk to me" boundary.
  static bool get sleepModeEnabled =>
      (_prefs()?.getBool(PrefsKeys.sleepModeEnabled) ?? false) ||
      (_prefs()?.getBool(legacySleepModeKey) ?? false);

  static bool get notificationsEnabled =>
      _prefs()?.getBool(notificationsEnabledKey) ?? true;

  /// Null when the user has never been asked about proactive messages.
  static bool? get proactiveEnabled => _prefs()?.getBool(PrefsKeys.proactiveEnabled);

  /// Random check-ins have their own user-facing toggle.
  static bool get proactiveRandomEnabled =>
      _prefs()?.getBool(PrefsKeys.proactiveRandomEnabled) ?? true;

  /// Whether the user agreed to be interrupted by proactive/win-back
  /// notifications.
  ///
  /// Resolution order: the explicit [osConsentKey] answer, then the stored
  /// `proactiveEnabled` choice when one exists. Absent both means the user was
  /// never asked, which is *not* consent.
  static bool get osNotificationConsented =>
      _prefs()?.getBool(osConsentKey) ?? proactiveEnabled ?? false;

  /// Called from the settings row that asks the user for permission to post
  /// proactive notifications, so the answer survives restarts.
  static Future<void> setOsNotificationConsent(bool granted) async {
    await _prefsWrite((p) => p.setBool(osConsentKey, granted));
  }

  /// Per-kind feature switch. Proactive/win-back default to on (unchanged
  /// behaviour); the reminder toggles default to off because they are opt-in.
  static bool kindEnabled(NotificationKind kind) {
    switch (kind) {
      case NotificationKind.hydration:
        return _prefs()?.getBool('reminder_hydration_enabled_v1') ?? false;
      case NotificationKind.gratitude:
        return _prefs()?.getBool('reminder_gratitude_enabled_v1') ?? false;
      case NotificationKind.proactive:
      case NotificationKind.winBackCheckIn:
      case NotificationKind.winBackStreak:
        return proactiveEnabled ?? true;
    }
  }

  /// Whether this kind needs the separate "may I interrupt you" answer.
  static bool requiresConsent(NotificationKind kind) => switch (kind) {
    NotificationKind.hydration || NotificationKind.gratitude => false,
    NotificationKind.proactive ||
    NotificationKind.winBackCheckIn ||
    NotificationKind.winBackStreak => true,
  };

  /// Reads every boundary out of prefs and evaluates the policy.
  /// Fails closed: an unreadable prefs layer means "do not interrupt".
  ///
  /// [requireConsent] is only turned off for paths that are not companion
  /// nudges (e.g. a reply to something the user just did).
  static Future<NotificationDecision> resolve(
    NotificationKind kind, {
    DateTime? now,
    bool appInForeground = false,
    bool requireConsent = true,
  }) async {
    final prefs = _prefs();
    if (prefs == null) {
      AppLogger.warn(
        _tag,
        'Prefs unavailable — blocking ${kind.name} notification',
      );
      return const NotificationDecision.blocked(
        NotificationBlockReason.notConsented,
      );
    }
    final decision = evaluateNotificationPolicy(
      now: now ?? await NotificationPolicy.currentTime(),
      notificationsEnabled: notificationsEnabled,
      kindEnabled: kindEnabled(kind),
      consented: requireConsent && requiresConsent(kind)
          ? osNotificationConsented
          : true,
      appInForeground: appInForeground,
      sleepMode: sleepModeEnabled,
      quietStartHour: quietStartHour,
      quietEndHour: quietEndHour,
    );
    if (decision.isBlocked) {
      AppLogger.info(
        _tag,
        'Suppressed ${kind.name} notification: ${decision.reason.name}',
      );
    }
    return decision;
  }

  // ── Idempotency claims (NOTIF-012) ─────────────────────────────────────────

  static String dayKey(DateTime now) =>
      '${now.year}-${now.month.toString().padLeft(2, '0')}-'
      '${now.day.toString().padLeft(2, '0')}';

  /// One-shot claim. Returns `false` when [key] was already claimed, so a
  /// retried action, a rebuild or an overlapping timer tick cannot
  /// double-notify.
  static Future<bool> claimOnce(String key) async {
    final prefs = _prefs();
    if (prefs == null) return false;
    if (prefs.getBool(key) == true) return false;
    await prefs.setBool(key, true);
    return true;
  }

  /// One-shot-per-day claim. Returns `false` when [key] was already claimed on
  /// the same day, so a retried action, a rebuild or a duplicated trigger
  /// cannot double-notify.
  static Future<bool> claimOncePerDay(String key, {DateTime? now}) async {
    final prefs = _prefs();
    if (prefs == null) return false;
    final day = dayKey(now ?? await NotificationPolicy.currentTime());
    if (prefs.getString(key) == day) return false;
    await prefs.setString(key, day);
    return true;
  }

  /// Cooldown claim — returns `true` at most once per [cooldown].
  static Future<bool> claimWithCooldown(
    String key,
    Duration cooldown, {
    DateTime? now,
  }) async {
    final prefs = _prefs();
    if (prefs == null) return false;
    final at = now ?? await NotificationPolicy.currentTime();
    final last = prefs.getInt(key) ?? 0;
    if (last != 0 &&
        at.difference(DateTime.fromMillisecondsSinceEpoch(last)) < cooldown) {
      return false;
    }
    await prefs.setInt(key, at.millisecondsSinceEpoch);
    return true;
  }

  /// Undoes a claim so a failed post can be retried later instead of silently
  /// burning the slot for the whole day.
  static Future<void> releaseClaim(String key) async {
    await _prefsWrite((p) => p.remove(key));
  }

  // ── Platform helpers ──────────────────────────────────────────────────────

  /// `false` when the user denied notifications at the OS level (Android 13+
  /// `POST_NOTIFICATIONS`). Unknown platforms/plugins answer `true` so we
  /// never silently swallow a notification on a device we cannot query.
  static Future<bool> osNotificationsAllowed(
    FlutterLocalNotificationsPlugin plugin,
  ) async {
    try {
      final android = plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android == null) return true;
      return await android.areNotificationsEnabled() ?? true;
    } catch (e, st) {
      AppLogger.warn(_tag, 'Notification-permission query failed: $e', e, st);
      return true;
    }
  }

  // ── Prefs plumbing ─────────────────────────────────────────────────────────

  static SharedPreferences? _prefs() {
    try {
      return PrefsCache.instance;
    } catch (_) {
      return null;
    }
  }

  static Future<void> _prefsWrite(
    Future<bool> Function(SharedPreferences p) write,
  ) async {
    final prefs = _prefs();
    if (prefs == null) {
      AppLogger.warn(_tag, 'Prefs unavailable — write skipped');
      return;
    }
    try {
      await write(prefs);
    } catch (e, st) {
      AppLogger.warn(_tag, 'Prefs write failed: $e', e, st);
    }
  }
}
