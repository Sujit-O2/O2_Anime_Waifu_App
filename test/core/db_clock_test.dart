import 'package:anime_waifu/core/db_clock.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DbClock.nextDailyStreak', () {
    const dayMs = 24 * 60 * 60 * 1000;
    final firstDay = DateTime.utc(2026, 1, 10, 23, 59).millisecondsSinceEpoch;

    test('keeps same-day usage in the current streak', () {
      expect(
        DbClock.nextDailyStreak(
          currentStreakDays: 4,
          previousUsageAtMs: firstDay,
          currentUsageAtMs: firstDay + 30 * 1000,
        ),
        4,
      );
    });

    test('increments across the next UTC date, including midnight', () {
      expect(
        DbClock.nextDailyStreak(
          currentStreakDays: 4,
          previousUsageAtMs: firstDay,
          currentUsageAtMs: firstDay + 2 * 60 * 1000,
        ),
        5,
      );
      expect(
        DbClock.nextDailyStreak(
          currentStreakDays: 4,
          previousUsageAtMs: firstDay,
          currentUsageAtMs: firstDay + dayMs,
        ),
        5,
      );
    });

    test('starts a new streak after a missed UTC date', () {
      expect(
        DbClock.nextDailyStreak(
          currentStreakDays: 9,
          previousUsageAtMs: firstDay,
          currentUsageAtMs: firstDay + 2 * dayMs,
        ),
        1,
      );
    });

    test('initializes missing or invalid history to one day', () {
      expect(
        DbClock.nextDailyStreak(
          currentStreakDays: 0,
          previousUsageAtMs: 0,
          currentUsageAtMs: firstDay,
        ),
        1,
      );
    });
  });
}
