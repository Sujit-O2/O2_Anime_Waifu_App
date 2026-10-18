/// AN5 — Canonical UTC clock for all database operations.
///
/// Firestore, SQLite, and in-memory DBs must never store local-timezone
/// `DateTime.now()` values: DST shifts and device timezone changes corrupt
/// ordering, streak math, and cross-device sync. Use [DbClock.nowUtc]
/// (or the derived helpers) at every DB write site; UI-only display code
/// may keep local time.
library;

/// Single source of truth for DB timestamps.
class DbClock {
  DbClock._();

  /// Current UTC time. Use for all DB writes (Firestore maps, SQLite rows,
  /// in-memory DB entries).
  static DateTime nowUtc() => DateTime.now().toUtc();

  /// Milliseconds since epoch in UTC — timezone-independent by definition,
  /// but routed here so call sites are auditable via [DbClock] references.
  static int nowMsUtc() => nowUtc().millisecondsSinceEpoch;

  /// Returns the consecutive UTC-day usage streak after another usage event.
  /// Repeated use on the same UTC date keeps the streak unchanged; a one-day
  /// gap increments it, and a longer gap starts a new streak.
  static int nextDailyStreak({
    required int currentStreakDays,
    required int previousUsageAtMs,
    required int currentUsageAtMs,
  }) {
    if (previousUsageAtMs <= 0) return 1;
    const millisecondsPerDay = 24 * 60 * 60 * 1000;
    final previousUtcDay = previousUsageAtMs ~/ millisecondsPerDay;
    final currentUtcDay = currentUsageAtMs ~/ millisecondsPerDay;
    final elapsedDays = currentUtcDay - previousUtcDay;
    if (elapsedDays <= 0) return currentStreakDays > 0 ? currentStreakDays : 1;
    if (elapsedDays == 1)
      return (currentStreakDays > 0 ? currentStreakDays : 1) + 1;
    return 1;
  }

  /// ISO-8601 UTC string (`...Z`) for TEXT columns / JSON payloads.
  static String nowIsoUtc() => nowUtc().toIso8601String();
}
