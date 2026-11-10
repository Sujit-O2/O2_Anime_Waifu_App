import 'package:anime_waifu/utils/app_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ---------------------------------------------------------------------------
// C50 — Notification Logic & Grouping
// NotificationPreferencesService manages per-category notification toggles,
// quiet-hours windows, and provides isAllowed() gating for all notification
// dispatch paths.
// ---------------------------------------------------------------------------

const _kTag = 'NotificationPreferencesService';

/// The five canonical notification categories in the app.
enum NotificationCategory {
  aiMessages,
  reminders,
  achievements,
  system,
  promo,
}

extension _NotificationCategoryX on NotificationCategory {
  /// SharedPreferences key for the enabled toggle.
  String get enabledKey => 'notif_enabled_$name';
}

/// C50 — Per-category notification preferences with quiet-hours support.
///
/// All state is persisted to [SharedPreferences].  Every notification dispatch
/// path should call [isAllowed] before posting.
class NotificationPreferencesService {
  NotificationPreferencesService._();
  static final NotificationPreferencesService instance =
      NotificationPreferencesService._();

  // Cached prefs loaded lazily.
  SharedPreferences? _prefs;

  // ── Defaults ────────────────────────────────────────────────────────────────

  static const Map<NotificationCategory, bool> _defaults = {
    NotificationCategory.aiMessages: true,
    NotificationCategory.reminders: true,
    NotificationCategory.achievements: true,
    NotificationCategory.system: true,
    NotificationCategory.promo: false,
  };

  // ── Initialisation ──────────────────────────────────────────────────────────

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
    AppLogger.debug(_kTag, 'Initialized');
  }

  Future<SharedPreferences> get _p async {
    final prefs = _prefs;
    if (prefs != null) return prefs;
    final instance = await SharedPreferences.getInstance();
    _prefs = instance;
    return instance;
  }

  // ── Category toggles ────────────────────────────────────────────────────────

  /// Returns whether [category] notifications are enabled.
  Future<bool> isCategoryEnabled(NotificationCategory category) async {
    final p = await _p;
    return p.getBool(category.enabledKey) ?? _defaults[category] ?? true;
  }

  /// Enable or disable a [category].
  Future<void> setCategoryEnabled(
    NotificationCategory category,
    bool enabled,
  ) async {
    final p = await _p;
    await p.setBool(category.enabledKey, enabled);
    AppLogger.debug(_kTag, 'Category ${category.name} enabled=$enabled');
  }

  // ── Quiet hours ─────────────────────────────────────────────────────────────

  /// Quiet hours start (24-h, 0-23).  Defaults to 22 (10 PM).
  Future<int> get quietHoursStart async =>
      (await _p).getInt('notif_quiet_start') ?? 22;

  /// Quiet hours end (24-h, 0-23).  Defaults to 8 (8 AM).
  Future<int> get quietHoursEnd async =>
      (await _p).getInt('notif_quiet_end') ?? 8;

  Future<void> setQuietHours(int startHour, int endHour) async {
    assert(startHour >= 0 && startHour <= 23);
    assert(endHour >= 0 && endHour <= 23);
    final p = await _p;
    await p.setInt('notif_quiet_start', startHour);
    await p.setInt('notif_quiet_end', endHour);
    AppLogger.debug(_kTag, 'Quiet hours set $startHour:00–$endHour:00');
  }

  /// Days of week (1 = Mon … 7 = Sun, ISO 8601) on which quiet hours apply.
  /// Defaults to all days.
  Future<List<int>> get quietDaysOfWeek async {
    final p = await _p;
    final raw = p.getString('notif_quiet_days');
    if (raw == null) return List<int>.generate(7, (i) => i + 1);
    return raw.split(',').map(int.parse).toList();
  }

  Future<void> setQuietDaysOfWeek(List<int> days) async {
    final p = await _p;
    await p.setString('notif_quiet_days', days.join(','));
  }

  // ── Core gating ─────────────────────────────────────────────────────────────

  /// Returns `true` when [category] is enabled **and** the current (or
  /// provided) [at] time is outside quiet hours.
  ///
  /// [system] category always bypasses quiet hours.
  Future<bool> isAllowed(
    NotificationCategory category, {
    DateTime? at,
  }) async {
    final enabled = await isCategoryEnabled(category);
    if (!enabled) {
      AppLogger.debug(
        _kTag,
        'Blocked — ${category.name} disabled',
      );
      return false;
    }

    // System notifications are never silenced by quiet hours.
    if (category == NotificationCategory.system) return true;

    final now = at ?? DateTime.now();
    final inQuiet = await _isDuringQuietHours(now);
    if (inQuiet) {
      AppLogger.debug(_kTag, 'Blocked — quiet hours for ${category.name}');
      return false;
    }

    return true;
  }

  // ── Internal helpers ────────────────────────────────────────────────────────

  Future<bool> _isDuringQuietHours(DateTime dt) async {
    final days = await quietDaysOfWeek;
    final weekday = dt.weekday; // 1 = Mon, 7 = Sun
    if (!days.contains(weekday)) return false;

    final start = await quietHoursStart;
    final end = await quietHoursEnd;
    final hour = dt.hour;

    if (start < end) {
      // e.g. 08:00–12:00
      return hour >= start && hour < end;
    } else {
      // Overnight window: e.g. 22:00–08:00
      return hour >= start || hour < end;
    }
  }
}
