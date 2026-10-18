import 'dart:convert';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/services/games_gamification/streak_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Seeds the mocked SharedPreferences and clears the one-shot migration memo so
/// every test starts from a known state.
Future<void> _seed(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  PrefsCache.reset();
  StreakService.resetMigrationForTests();
  await PrefsCache.ensureInitialized();
}

void main() {
  group('StreakService.deriveFromDates', () {
    final DateTime now = DateTime(2026, 10, 4, 13, 45);
    final DateTime today = DateTime(2026, 10, 4);
    final DateTime yesterday = DateTime(2026, 10, 3);

    test('an empty history has no streak at all', () {
      final stats = StreakService.deriveFromDates(const <DateTime>[], now: now);
      expect(stats.current, 0);
      expect(stats.longest, 0);
      expect(stats.total, 0);
    });

    test('counts consecutive days ending today', () {
      final stats = StreakService.deriveFromDates(<DateTime>[
        DateTime(2026, 10, 1),
        DateTime(2026, 10, 2),
        yesterday,
        today,
      ], now: now);
      expect(stats.current, 4);
      expect(stats.longest, 4);
      expect(stats.total, 4);
    });

    test('a streak that ended yesterday is still alive', () {
      final stats = StreakService.deriveFromDates(<DateTime>[
        DateTime(2026, 10, 1),
        DateTime(2026, 10, 2),
        yesterday,
      ], now: now);
      expect(stats.current, 3);
      expect(stats.total, 3);
    });

    test(
      'a gap resets the current streak to 1 while keeping the longest run',
      () {
        final stats = StreakService.deriveFromDates(<DateTime>[
          DateTime(2026, 9, 20),
          DateTime(2026, 9, 21),
          DateTime(2026, 9, 22),
          DateTime(2026, 10, 1),
          today,
        ], now: now);
        expect(
          stats.current,
          1,
          reason:
              'the skipped days must break the streak instead of growing it',
        );
        expect(stats.longest, 3);
        expect(stats.total, 5);
      },
    );

    test('a streak that ended two days ago is dead', () {
      final stats = StreakService.deriveFromDates(<DateTime>[
        DateTime(2026, 10, 1),
        DateTime(2026, 10, 2),
      ], now: now);
      expect(stats.current, 0);
      expect(stats.longest, 2);
    });

    test('the same day checked in twice counts once', () {
      final stats = StreakService.deriveFromDates(<DateTime>[
        today,
        today,
        today,
      ], now: now);
      expect(stats.current, 1);
      expect(stats.total, 1);
    });

    test('time of day does not affect the day boundaries', () {
      final stats = StreakService.deriveFromDates(<DateTime>[
        DateTime(2026, 10, 3, 23, 59),
        DateTime(2026, 10, 4, 0, 1),
      ], now: DateTime(2026, 10, 4, 0, 2));
      expect(stats.current, 2);
    });
  });

  group('StreakService legacy migration', () {
    test('folds the previous StreakService keys into the v2 keys', () async {
      await _seed(<String, Object>{
        'streak_current': 5,
        'streak_best': 9,
        'streak_total_days': 12,
        'streak_last_date': '2026-10-04',
      });

      await StreakService.migrateLegacyIfNeeded();

      final prefs = PrefsCache.instance;
      expect(prefs.getInt(PrefsKeys.streakCurrentDays), 5);
      expect(prefs.getInt(PrefsKeys.streakBestDays), 9);
      expect(prefs.getInt(PrefsKeys.streakTotalDays), 12);
      expect(prefs.getString(PrefsKeys.streakLastActivityDate), '2026-10-04');
    });

    test(
      'folds the DailyStreakRewardsPage keys and normalises the date',
      () async {
        await _seed(<String, Object>{
          'streak_current': 7,
          'streak_longest': 7,
          'streak_total': 21,
          'streak_last': '2026-10-04T09:12:00.000',
        });

        await StreakService.migrateLegacyIfNeeded();

        final prefs = PrefsCache.instance;
        expect(prefs.getInt(PrefsKeys.streakCurrentDays), 7);
        expect(prefs.getInt(PrefsKeys.streakBestDays), 7);
        expect(prefs.getInt(PrefsKeys.streakTotalDays), 21);
        expect(prefs.getString(PrefsKeys.streakLastActivityDate), '2026-10-04');
      },
    );

    test('keeps the highest value when the legacy writers disagree', () async {
      await _seed(<String, Object>{
        PrefsKeys.streakCurrentDays: 3,
        PrefsKeys.streakBestDays: 4,
        PrefsKeys.streakTotalDays: 30,
        'streak_current': 11,
        'streak_longest': 12,
        'streak_total': 30,
      });

      await StreakService.migrateLegacyIfNeeded();

      final prefs = PrefsCache.instance;
      // 'streak_longest' is folded into both counters: the legacy page used it
      // as its best, and at a personal best it *is* the current streak.
      expect(prefs.getInt(PrefsKeys.streakCurrentDays), 12);
      expect(prefs.getInt(PrefsKeys.streakBestDays), 12);
      expect(prefs.getInt(PrefsKeys.streakTotalDays), 30);
    });

    test(
      'an already-migrated v2 last-activity date is never overwritten',
      () async {
        await _seed(<String, Object>{
          PrefsKeys.streakLastActivityDate: '2026-10-04',
          'streak_last_date': '2026-01-01',
        });

        await StreakService.migrateLegacyIfNeeded();

        expect(
          PrefsCache.instance.getString(PrefsKeys.streakLastActivityDate),
          '2026-10-04',
        );
      },
    );

    test('runs only once, so later legacy writes are ignored', () async {
      await _seed(<String, Object>{'streak_current': 4});
      await StreakService.migrateLegacyIfNeeded();
      expect(PrefsCache.instance.getInt(PrefsKeys.streakCurrentDays), 4);

      await PrefsCache.instance.setInt('streak_current', 99);
      // The migration flag alone must stop a second fold.
      StreakService.resetMigrationForTests();
      await StreakService.migrateLegacyIfNeeded();

      expect(PrefsCache.instance.getInt(PrefsKeys.streakCurrentDays), 4);
    });

    test('converts a usable legacy week list into ISO dates', () async {
      await _seed(<String, Object>{
        'streak_week': jsonEncode(<bool>[
          true,
          false,
          true,
          false,
          false,
          false,
          false,
        ]),
      });

      await StreakService.migrateLegacyIfNeeded();

      final raw = PrefsCache.instance.getString(PrefsKeys.streakWeekCheckins);
      final days = (jsonDecode(raw!) as List).cast<String>();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final daysBackToMonday = today.weekday - 1;
      expect(days.toSet(), <String>{
        // index 0 is Monday and index 2 is Wednesday.
        StreakService.isoDate(today.subtract(Duration(days: daysBackToMonday))),
        StreakService.isoDate(
          today.subtract(Duration(days: daysBackToMonday - 2)),
        ),
      });
    });

    test('ignores a legacy week value that is not a seven-flag list', () async {
      await _seed(<String, Object>{'streak_week': 'not json'});

      await StreakService.migrateLegacyIfNeeded();

      expect(
        PrefsCache.instance.getString(PrefsKeys.streakWeekCheckins),
        isNull,
      );
    });
  });

  group('StreakService.recordActivity', () {
    test(
      'records a day once and keeps the streak across consecutive days',
      () async {
        await _seed(<String, Object>{});

        final first = await StreakService.recordActivity();
        expect(first.current, 1);
        expect(first.totalDays, 1);

        final sameDay = await StreakService.recordActivity();
        expect(sameDay.current, 1, reason: 'a second call today is a no-op');
        expect(sameDay.totalDays, 1);

        final prefs = PrefsCache.instance;
        await prefs.setString(
          PrefsKeys.streakLastActivityDate,
          StreakService.isoDate(
            DateTime.now().subtract(const Duration(days: 1)),
          ),
        );
        final nextDay = await StreakService.recordActivity();
        expect(nextDay.current, 2);
        expect(nextDay.totalDays, 2);
        expect(nextDay.best, 2);
        expect(nextDay.week.where((done) => done), isNotEmpty);
      },
    );

    test('restarts at 1 after a missed day', () async {
      await _seed(<String, Object>{
        PrefsKeys.streakLastActivityDate: StreakService.isoDate(
          DateTime.now().subtract(const Duration(days: 4)),
        ),
        PrefsKeys.streakCurrentDays: 9,
        PrefsKeys.streakBestDays: 9,
        PrefsKeys.streakTotalDays: 9,
      });

      final info = await StreakService.recordActivity();

      expect(info.current, 1);
      expect(info.best, 9, reason: 'the best streak is never lost');
      expect(info.totalDays, 10);
    });

    test('getStreak reports 0 once the streak went cold', () async {
      await _seed(<String, Object>{
        PrefsKeys.streakLastActivityDate: StreakService.isoDate(
          DateTime.now().subtract(const Duration(days: 3)),
        ),
        PrefsKeys.streakCurrentDays: 6,
        PrefsKeys.streakBestDays: 6,
      });

      final info = await StreakService.getStreak();

      expect(info.current, 0);
      expect(info.best, 6);
    });
  });
}
