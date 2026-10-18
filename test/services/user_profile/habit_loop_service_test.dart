import 'dart:convert';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/services/games_gamification/streak_service.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/services/user_profile/habit_loop_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// P7 daily loops: one claimable action per loop per day, never two.
///
/// The award side reads the real AffectionService singleton (mocked prefs, no
/// Firebase), so the points assertions are exact rather than bookkeeping
/// estimates — and the reset below starts every test from 0 so a double-grant
/// cannot hide inside an accumulated balance.
///
/// Note: `HydrationNutritionService.instance` caches its parsed blob in memory
/// and exposes no reset, so glasses accumulate across this file's tests; the
/// water-log assertion below therefore filters to the day it taps on rather
/// than summing the whole blob.
Future<void> _seed([Map<String, Object> values = const <String, Object>{}]) async {
  SharedPreferences.setMockInitialValues(values);
  PrefsCache.reset();
  await PrefsCache.ensureInitialized();
  AffectionService.instance.reset();
}

// DateTime's constructor is NOT const in dart:core, so these are final.
final DateTime _day = DateTime(2026, 10, 18, 8, 0); // a Sunday morning
final DateTime _day2 = DateTime(2026, 10, 19, 8, 0);
final DateTime _day3 = DateTime(2026, 10, 20, 8, 0);
final DateTime _day4 = DateTime(2026, 10, 21, 8, 0);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('HabitLoopService morning loop', () {
    test('showing up checks the morning loop in, once per day', () async {
      await _seed();

      final first = await HabitLoopService.instance
          .recordMorningOpen(now: _day);
      final morning = first.byId(HabitLoopIds.morning);
      expect(morning.completed, isTrue);
      expect(morning.awarded, isTrue);
      expect(morning.currentStreak, 1);
      expect(AffectionService.instance.points, 10);

      // A second open the same day is the same arrival — nothing extra.
      final second = await HabitLoopService.instance
          .recordMorningOpen(now: _day);
      expect(second.byId(HabitLoopIds.morning).awarded, isTrue);
      expect(AffectionService.instance.points, 10);
    });

    test('un-tick does not claw back points, but re-completion pays again',
        () async {
      await _seed();

      await HabitLoopService.instance.recordMorningOpen(now: _day);
      expect(AffectionService.instance.points, 10);

      // Undo: eligibility is restored, money already earned stays earned.
      final unticked =
          await HabitLoopService.instance.tap(HabitLoopIds.morning, now: _day);
      expect(unticked.byId(HabitLoopIds.morning).completed, isFalse);
      expect(unticked.byId(HabitLoopIds.morning).awarded, isFalse);
      expect(
        AffectionService.instance.points,
        10,
        reason: 'undo restores eligibility, it does not claw back the grant',
      );

      // A genuine second completion is real work and pays again (ROUTINE-004).
      final redone =
          await HabitLoopService.instance.tap(HabitLoopIds.morning, now: _day);
      expect(redone.byId(HabitLoopIds.morning).completed, isTrue);
      expect(AffectionService.instance.points, 20);
    });

    test('a second tapping of an already-completed one-tap loop unticks it',
        () async {
      await _seed();
      await HabitLoopService.instance.tap(HabitLoopIds.evening, now: _day);

      final snapshot =
          await HabitLoopService.instance.tap(HabitLoopIds.evening, now: _day);
      final evening = snapshot.byId(HabitLoopIds.evening);
      expect(evening.count, 0);
      expect(evening.awarded, isFalse);
      expect(AffectionService.instance.points, 10);
    });
  });

  group('HabitLoopService hydration counter', () {
    test('each tap logs a real glass, caps at 3/day, pays once', () async {
      await _seed();

      for (var i = 1; i <= HabitLoopService.hydrationCapPerDay; i++) {
        final snapshot =
            await HabitLoopService.instance.tap(HabitLoopIds.hydration,
                now: _day);
        expect(snapshot.byId(HabitLoopIds.hydration).count, i);
      }
      final capped = await HabitLoopService.instance
          .tap(HabitLoopIds.hydration, now: _day);

      final loop = capped.byId(HabitLoopIds.hydration);
      expect(loop.count, 3,
          reason: 'the counter honestly stops at the cap');
      expect(loop.completed, isTrue);
      expect(loop.awarded, isTrue,
          reason: 'the 0→1 transition claimed the day award');
      expect(loop.currentStreak, 1);
      expect(AffectionService.instance.points, 10,
          reason: 'once-per-day per loop, however many glasses');

      // Each tap recorded a REAL glass into the wellness tracker.
      final raw = PrefsCache.instance.getString('hydration_nutrition_v1');
      expect(raw, isNotNull);
      final logs = (jsonDecode(raw!) as Map)['hydrationLogs'] as List;
      final dayWater = logs
          .where(
            (log) =>
                (log['timestamp'] as String).startsWith(StreakService.isoDate(_day)),
          )
          .fold<int>(0, (sum, log) => sum + (log['amountMl'] as int));
      expect(
        dayWater,
        HabitLoopService.hydrationCapPerDay * HabitLoopService.glassMl,
      );
    });

    test('the counter resets at day change; ledger and streak roll forward',
        () async {
      await _seed();
      await HabitLoopService.instance.tap(HabitLoopIds.hydration, now: _day);

      // The next day starts honestly at zero — no stale glasses pretending.
      final nextDay = await HabitLoopService.instance
          .snapshot(now: _day2);
      final hydration = nextDay.byId(HabitLoopIds.hydration);
      expect(hydration.count, 0);
      expect(hydration.completed, isFalse);
      expect(hydration.currentStreak, 1,
          reason: 'yesterday still counts toward the run');

      // Completing again on the new day pays its own once-per-day award.
      final tapped =
          await HabitLoopService.instance.tap(HabitLoopIds.hydration,
              now: _day2);
      expect(tapped.byId(HabitLoopIds.hydration).count, 1);
      expect(tapped.byId(HabitLoopIds.hydration).currentStreak, 2);
      expect(AffectionService.instance.points, 20,
          reason: 'a new day is a new claim');
    });

    test('a skipped day resets the run', () async {
      await _seed();
      await HabitLoopService.instance.tap(HabitLoopIds.hydration, now: _day);
      await HabitLoopService.instance.tap(HabitLoopIds.hydration, now: _day2);
      expect(
        (await HabitLoopService.instance
                .tap(HabitLoopIds.hydration, now: _day4))
            .byId(HabitLoopIds.hydration)
            .currentStreak,
        1,
        reason: 'day3 skipped — the run restarts rather than inflating',
      );
    });
  });

  group('HabitLoopService evening loop', () {
    test('a one-tap reflection completes and pays exactly once per day',
        () async {
      await _seed();

      final first =
          await HabitLoopService.instance.tap(HabitLoopIds.evening, now: _day);
      expect(first.byId(HabitLoopIds.evening).completed, isTrue);
      expect(first.byId(HabitLoopIds.evening).awarded, isTrue);
      expect(AffectionService.instance.points, 10);

      // Re-completion after an un-tick restores the payout (as with goals).
      await HabitLoopService.instance.tap(HabitLoopIds.evening, now: _day);
      final third =
          await HabitLoopService.instance.tap(HabitLoopIds.evening, now: _day);
      expect(third.byId(HabitLoopIds.evening).completed, isTrue);
      expect(AffectionService.instance.points, 20);
    });
  });

  group('HabitLoopService day bookkeeping', () {
    test('corrupt state degrades to nothing-done and still pays on completion',
        () async {
      await _seed(<String, Object>{
        PrefsKeys.habitLoopsDate: StreakService.isoDate(_day),
        PrefsKeys.habitLoopsState: 'not json',
      });

      final snapshot =
          await HabitLoopService.instance.tap(HabitLoopIds.morning, now: _day);
      expect(snapshot.byId(HabitLoopIds.morning).completed, isTrue);
      expect(AffectionService.instance.points, 10);
    });

    test('snapshot reports the owning date it was built for', () async {
      await _seed();
      final snapshot = await HabitLoopService.instance.snapshot(now: _day2);
      expect(snapshot.day, '2026-10-19');
      expect(snapshot.loops, hasLength(3));
    });
  });

  group('RitualGratitude (P31)', () {
    test('five points once per day; edits never re-pay', () async {
      await _seed();
      final prefs = PrefsCache.instance;

      await RitualGratitude.save(prefs, 'Clean water', now: _day);
      expect(await RitualGratitude.claimOncePerDay(prefs, now: _day), 5);
      expect(AffectionService.instance.points, 5);

      // Editing the same-day note claims nothing again...
      await RitualGratitude.save(prefs, 'Clean water and quiet', now: _day);
      expect(await RitualGratitude.claimOncePerDay(prefs, now: _day), 0);
      expect(AffectionService.instance.points, 5);

      // ...but a new day is a new moment.
      await RitualGratitude.save(prefs, 'Rain', now: _day2);
      expect(await RitualGratitude.claimOncePerDay(prefs, now: _day2), 5);
    });

    test("yesterday's note and ledger do not pretend to be today's",
        () async {
      await _seed();
      final prefs = PrefsCache.instance;

      await RitualGratitude.save(prefs, 'a good book', now: _day);
      expect(RitualGratitude.loadToday(prefs, now: _day), 'a good book');
      expect(RitualGratitude.loadToday(prefs, now: _day2), isNull);
      expect(RitualGratitude.awardedToday(prefs, now: _day), isFalse);
      expect(await RitualGratitude.claimOncePerDay(prefs, now: _day), 5);
      expect(
        RitualGratitude.awardedToday(prefs, now: _day2),
        isFalse,
        reason: 'the flag is owned by its day, like every other ledger',
      );
    });

    test('a corrupt blob reads as nothing written', () async {
      await _seed(<String, Object>{
        PrefsKeys.ritualGratitude: 'not json',
      });
      expect(RitualGratitude.loadToday(PrefsCache.instance, now: _day), isNull);
    });
  });

  group('HabitLoopService consecutive-day streaks (multi-day)', () {
    test('morning streak grows on consecutive days, resets after a gap',
        () async {
      await _seed();
      final service = HabitLoopService.instance;

      // Day 1+2: morning opens back to back → current 2.
      await service.recordMorningOpen(now: _day);
      await service.recordMorningOpen(now: _day2);
      final day3 = await service.recordMorningOpen(now: _day3);
      expect(day3.byId(HabitLoopIds.morning).currentStreak, 3);

      // Day 4 skipped; day 5 restarts the run at 1.
      final day5 =
          await service.recordMorningOpen(now: _day4.add(const Duration(days: 1)));
      final morning = day5.byId(HabitLoopIds.morning);
      expect(morning.currentStreak, 1);
      expect(morning.bestStreak, 3,
          reason: 'the best run is kept even when the current one restarts');
    });
  });
}
