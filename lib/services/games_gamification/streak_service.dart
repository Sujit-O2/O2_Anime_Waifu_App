import 'dart:convert';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode, visibleForTesting;
import 'package:shared_preferences/shared_preferences.dart';

/// Tracks daily watching/reading streaks for gamification.
///
/// Owns the canonical `streak_*_v2` keys declared in [PrefsKeys]. The older
/// `streak_*` keys — written both by the previous version of this service and
/// by `DailyStreakRewardsPage` — are folded into the v2 values exactly once by
/// [migrateLegacyIfNeeded], so the two legacy writers can no longer clobber
/// each other.
class StreakService {
  StreakService._();

  /// Set once [migrateLegacyIfNeeded] has folded the legacy keys in.
  static const String _migrationFlagKey = 'streak_v2_migrated_v1';

  static Future<void>? _migration;

  /// ISO date (`yyyy-MM-dd`) for [d] — the canonical streak key format.
  static String isoDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Day index that stays stable across DST and time-zone offsets.
  static int dayOrdinal(DateTime d) =>
      DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;

  /// [dayOrdinal] for a `yyyy-MM-dd` string, or `-1` when unparseable.
  static int dayOrdinalOf(String isoDateString) {
    final parts = isoDateString.split('-');
    if (parts.length != 3) return -1;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) return -1;
    return dayOrdinal(DateTime(year, month, day));
  }

  // ── Legacy migration ──────────────────────────────────────────────────────

  /// Folds the pre-v2 streak values into the [PrefsKeys] `*_v2` keys, once.
  ///
  /// Idempotent and guarded by [_migrationFlagKey]: counters take the maximum
  /// of the old and the new value, the last-activity date keeps the value that
  /// is already stored (v2 first, then the legacy writers in a fixed order),
  /// and a usable legacy `streak_week` is converted into ISO dates.
  static Future<void> migrateLegacyIfNeeded() {
    return _migration ??= _runMigration().catchError((
      Object error,
      StackTrace st,
    ) {
      if (kDebugMode) {
        AppLogger.debug(
          'Auto',
          'StreakService legacy migration failed: $error',
        );
      }
    });
  }

  @visibleForTesting
  static void resetMigrationForTests() {
    _migration = null;
  }

  static Future<void> _runMigration() async {
    final prefs = PrefsCache.instance;
    if (prefs.getBool(_migrationFlagKey) ?? false) return;

    final current = _maxOf(prefs, const <String>[
      PrefsKeys.streakCurrentDays,
      'streak_current',
      'streak_longest',
    ]);
    final best = _maxOf(prefs, const <String>[
      PrefsKeys.streakBestDays,
      'streak_best',
      'streak_longest',
    ]);
    final totalDays = _maxOf(prefs, const <String>[
      PrefsKeys.streakTotalDays,
      'streak_total_days',
      'streak_total',
    ]);
    final lastActivity = _resolveLastActivity(prefs);

    final week = _readWeek(prefs);
    if (week.isEmpty) {
      week.addAll(_legacyWeekDates(prefs));
    }
    final trimmedWeek = _trimWeek(week);

    if (current > 0) await prefs.setInt(PrefsKeys.streakCurrentDays, current);
    if (best > 0) await prefs.setInt(PrefsKeys.streakBestDays, best);
    if (totalDays > 0) await prefs.setInt(PrefsKeys.streakTotalDays, totalDays);
    if (lastActivity != null) {
      await prefs.setString(PrefsKeys.streakLastActivityDate, lastActivity);
    }
    if (trimmedWeek.isNotEmpty) {
      await prefs.setString(
        PrefsKeys.streakWeekCheckins,
        jsonEncode(trimmedWeek),
      );
    }
    await prefs.setBool(_migrationFlagKey, true);
  }

  static int _maxOf(SharedPreferences prefs, List<String> keys) {
    var max = 0;
    for (final key in keys) {
      final value = prefs.getInt(key);
      if (value != null && value > max) max = value;
    }
    return max;
  }

  /// The v2 value wins; otherwise the first legacy writer that has a usable
  /// date (`streak_last_date` before `streak_last`).
  static String? _resolveLastActivity(SharedPreferences prefs) {
    final existing = prefs.getString(PrefsKeys.streakLastActivityDate);
    if (existing != null && existing.isNotEmpty) return existing;
    for (final key in const <String>['streak_last_date', 'streak_last']) {
      final raw = prefs.getString(key);
      if (raw == null || raw.length < 10) continue;
      final candidate = raw.substring(0, 10);
      if (dayOrdinalOf(candidate) >= 0) return candidate;
    }
    return null;
  }

  /// Legacy `streak_week` was a Mon..Sun list of booleans; only a usable JSON
  /// list of seven flags is converted, and each `true` maps onto that weekday
  /// inside the current week.
  static List<String> _legacyWeekDates(SharedPreferences prefs) {
    final raw = prefs.getString('streak_week');
    if (raw == null || raw.isEmpty) return const <String>[];
    List<dynamic> decoded;
    try {
      final value = jsonDecode(raw);
      if (value is! List || value.length != 7) return const <String>[];
      decoded = value;
    } on FormatException {
      return const <String>[];
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dates = <String>[];
    for (var i = 0; i < 7; i++) {
      if (decoded[i] != true) continue;
      final daysBack = (today.weekday - (i + 1) + 7) % 7;
      dates.add(isoDate(today.subtract(Duration(days: daysBack))));
    }
    return dates;
  }

  static List<String> _readWeek(SharedPreferences prefs) {
    final raw = prefs.getString(PrefsKeys.streakWeekCheckins);
    if (raw == null || raw.isEmpty) return <String>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <String>[];
      return decoded.whereType<String>().toList();
    } on FormatException {
      return <String>[];
    }
  }

  /// Drops unparseable entries and anything older than the last 7 days.
  static List<String> _trimWeek(List<String> dates) {
    final cutoff = dayOrdinal(DateTime.now()) - 6;
    final kept = <String, int>{};
    for (final date in dates) {
      final ordinal = dayOrdinalOf(date);
      if (ordinal < cutoff) continue;
      kept[date] = ordinal;
    }
    final sorted = kept.keys.toList()
      ..sort((a, b) => (kept[a] ?? 0).compareTo(kept[b] ?? 0));
    return sorted;
  }

  // ── Recording ─────────────────────────────────────────────────────────────

  /// Call this when user watches an episode or reads a chapter.
  static Future<StreakInfo> recordActivity() async {
    await migrateLegacyIfNeeded();
    final prefs = PrefsCache.instance;
    final now = DateTime.now();
    final today = isoDate(now);

    int current = prefs.getInt(PrefsKeys.streakCurrentDays) ?? 0;
    final int best = prefs.getInt(PrefsKeys.streakBestDays) ?? 0;
    int totalDays = prefs.getInt(PrefsKeys.streakTotalDays) ?? 0;

    final lastDate = prefs.getString(PrefsKeys.streakLastActivityDate) ?? '';
    if (lastDate != today) {
      final yesterday = isoDate(now.subtract(const Duration(days: 1)));
      current = lastDate == yesterday ? current + 1 : 1;
      totalDays++;

      await prefs.setString(PrefsKeys.streakLastActivityDate, today);
      await prefs.setInt(PrefsKeys.streakCurrentDays, current);
      await prefs.setInt(
        PrefsKeys.streakBestDays,
        current > best ? current : best,
      );
      await prefs.setInt(PrefsKeys.streakTotalDays, totalDays);

      final week = _readWeek(prefs)..add(today);
      await prefs.setString(
        PrefsKeys.streakWeekCheckins,
        jsonEncode(_trimWeek(week)),
      );
    }

    return StreakInfo(
      current: current,
      best: prefs.getInt(PrefsKeys.streakBestDays) ?? 0,
      totalDays: totalDays,
      lastActivity: lastDate,
      week: weekFlags(prefs),
    );
  }

  static Future<StreakInfo> getStreak() async {
    await migrateLegacyIfNeeded();
    final prefs = PrefsCache.instance;
    final lastDate = prefs.getString(PrefsKeys.streakLastActivityDate) ?? '';
    final now = DateTime.now();
    final today = isoDate(now);
    final yesterday = isoDate(now.subtract(const Duration(days: 1)));

    return StreakInfo(
      current: lastDate == today || lastDate == yesterday
          ? prefs.getInt(PrefsKeys.streakCurrentDays) ?? 0
          : 0,
      best: prefs.getInt(PrefsKeys.streakBestDays) ?? 0,
      totalDays: prefs.getInt(PrefsKeys.streakTotalDays) ?? 0,
      lastActivity: lastDate,
      week: weekFlags(prefs),
    );
  }

  /// Mon..Sun completion flags for the week containing today.
  static List<bool> weekFlags(SharedPreferences prefs) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = today.subtract(Duration(days: today.weekday - 1));
    final days = _readWeek(prefs).map(dayOrdinalOf).toSet();
    return List<bool>.generate(
      7,
      (i) => days.contains(dayOrdinal(start.add(Duration(days: i)))),
      growable: false,
    );
  }

  // ── Derivation from an explicit check-in history ───────────────────────────

  /// Derives the streak numbers from the days the user actually checked in,
  /// instead of trusting a stored counter that can only ever grow.
  ///
  /// [StreakStats.current] counts consecutive days ending today (or yesterday,
  /// so a streak does not die mid-day), [StreakStats.longest] is the longest
  /// run inside the history and [StreakStats.total] is the number of distinct
  /// check-in days.
  static StreakStats deriveFromDates(
    Iterable<DateTime> checkIns, {
    DateTime? now,
  }) {
    final reference = now ?? DateTime.now();
    final today = dayOrdinal(reference);
    final days = checkIns.map(dayOrdinal).toSet();
    if (days.isEmpty) {
      return const StreakStats(current: 0, longest: 0, total: 0);
    }

    final sorted = days.toList()..sort();
    var longest = 1;
    var run = 1;
    for (var i = 1; i < sorted.length; i++) {
      if (sorted[i] == sorted[i - 1] + 1) {
        run++;
        if (run > longest) longest = run;
      } else {
        run = 1;
      }
    }

    var cursor = days.contains(today) ? today : today - 1;
    var current = 0;
    while (days.contains(cursor)) {
      current++;
      cursor--;
    }

    return StreakStats(current: current, longest: longest, total: days.length);
  }

  /// Get the badge emoji for a streak level
  static String streakBadge(int streak) {
    if (streak >= 365) return '👑';
    if (streak >= 100) return '💎';
    if (streak >= 30) return '🏆';
    if (streak >= 14) return '⚡';
    if (streak >= 7) return '🔥';
    if (streak >= 3) return '✨';
    return '🌱';
  }
}

class StreakInfo {
  final int current;
  final int best;
  final int totalDays;

  /// ISO date of the last recorded activity day, or an empty string.
  final String lastActivity;

  /// Mon..Sun check-in flags for the current week.
  final List<bool> week;

  const StreakInfo({
    required this.current,
    required this.best,
    required this.totalDays,
    this.lastActivity = '',
    this.week = const <bool>[],
  });
}

/// Streak numbers derived from a check-in history.
class StreakStats {
  final int current;
  final int longest;
  final int total;

  const StreakStats({
    required this.current,
    required this.longest,
    required this.total,
  });
}
