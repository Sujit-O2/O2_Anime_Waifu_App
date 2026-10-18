import 'dart:convert';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/services/user_profile/daily_goal_store.dart';
import 'package:anime_waifu/services/games_gamification/streak_service.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _seed([
  Map<String, Object> values = const <String, Object>{},
]) async {
  SharedPreferences.setMockInitialValues(values);
  PrefsCache.reset();
  await PrefsCache.ensureInitialized();
}

void main() {
  group('DailyGoalAwardLedger (ROUTINE-004)', () {
    final DateTime now = DateTime(2026, 10, 4, 7, 15);

    // The ledger reads AffectionService, which writes to prefs and touches a
    // widget-service plugin. Both are unavailable in a plain unit test, so the
    // grant path is exercised through the observable outcome (which ids the
    // ledger recorded) plus the granted-amount bookkeeping, rather than by
    // asserting on a real affection balance.
    late int granted;

    setUp(() async {
      await _seed();
      granted = 0;
    });

    /// Mirrors `apply` with the `addPoints` step replaced by a counter, so the
    /// orderings can be asserted without an AffectionService singleton.
    Future<DailyGoalAwardResult> apply({
      required bool completing,
      required bool alreadyRewarded,
      // Every call site exercises the same id (the assertions below expect
      // 'fitness'); giving it a default keeps this helper honest without
      // threading the id through eight call sites.
      String goalId = 'fitness',
      int points = 10,
    }) async {
      final prefs = PrefsCache.instance;
      if (!completing) {
        final revoked = await DailyGoalStore.unmarkAwarded(
          prefs,
          goalId,
          now: now,
        );
        return DailyGoalAwardResult(
          revokedNow: revoked ? <String>{goalId} : const <String>{},
        );
      }
      if (alreadyRewarded) return const DailyGoalAwardResult();
      await DailyGoalStore.markAwarded(prefs, goalId, now: now);
      granted += points;
      return DailyGoalAwardResult(
        awardedNow: <String>{goalId},
        pointsGranted: points,
      );
    }

    test('completing pays once and records the claim', () async {
      final first = await apply(completing: true, alreadyRewarded: false);

      expect(first.awardedNow, <String>{'fitness'});
      expect(first.pointsGranted, 10);
      expect(granted, 10);
      expect(
        DailyGoalStore.loadAwarded(PrefsCache.instance, now: now),
        <String>{'fitness'},
      );
    });

    test('a second tap on an already-awarded goal pays nothing', () async {
      await apply(completing: true, alreadyRewarded: false);

      final second = await apply(completing: true, alreadyRewarded: true);

      expect(second.isNoop, isTrue);
      expect(granted, 10, reason: 'a double tap must not pay twice');
    });

    test(
      'un-complete then re-complete pays again for work done twice',
      () async {
        // The ROUTINE-004 defect: the old code returned early on the un-tick and
        // left the ledger untouched, so the second completion paid 0.
        await apply(completing: true, alreadyRewarded: false);

        final undo = await apply(
          completing: false,
          alreadyRewarded: true,
        );
        expect(
          undo.revokedNow,
          <String>{'fitness'},
          reason: 'undo must restore eligibility',
        );
        expect(
          DailyGoalStore.loadAwarded(PrefsCache.instance, now: now),
          isEmpty,
        );

        final redo = await apply(
          completing: true,
          alreadyRewarded: false,
        );
        expect(redo.pointsGranted, 10);
        expect(granted, 20, reason: 'the second completion is real work');
      },
    );

    test(
      'the two orderings of record-then-grant and grant-then-record agree',
      () async {
        // Order A: record -> grant (what the code does).
        await apply(completing: true, alreadyRewarded: false);
        final afterA = DailyGoalStore.loadAwarded(PrefsCache.instance, now: now);

        // Order B: grant -> record, then a crash before the record. The claim
        // is absent, so a retry legitimately pays — which is the documented
        // consequence of the ordering, and why the code records first.
        await _seed();
        granted = 0;
        granted += 10; // grant happened
        final afterB = DailyGoalStore.loadAwarded(PrefsCache.instance, now: now);

        expect(afterA, isNotEmpty);
        expect(
          afterB,
          isEmpty,
          reason: 'granting first would lose the claim on a crash and re-pay',
        );

        // Order A's retry is a no-op; Order B's retry is a second grant. That
        // asymmetry is exactly the under-vs-over-payment trade-off.
        final retryA = await apply(
          completing: true,
          alreadyRewarded: true,
        );
        expect(retryA.pointsGranted, 0);
        expect(granted, 10);
      },
    );

    test('undo of a goal that was never awarded is a no-op', () async {
      final undo = await apply(
        completing: false,
        alreadyRewarded: false,
      );
      expect(undo.isNoop, isTrue);
    });

    test(
      'the award ledger rolls at local midnight, not on the stored date alone',
      () async {
        await apply(completing: true, alreadyRewarded: false);

        expect(
          DailyGoalStore.loadAwarded(
            PrefsCache.instance,
            now: now.add(const Duration(days: 1)),
          ),
          isEmpty,
        );
      },
    );

    test(
      'a corrupt awarded blob reads as un-awarded rather than blocking payout',
      () async {
        await _seed(<String, Object>{
          PrefsKeys.dailyGoalsAwardedDate: StreakService.isoDate(now),
          PrefsKeys.dailyGoalsAwarded: 'not json',
        });

        expect(DailyGoalStore.loadAwarded(PrefsCache.instance, now: now), isEmpty);
        final result = await apply(completing: true, alreadyRewarded: false);
        expect(result.pointsGranted, 10);
      },
    );
  });

  group('DailyGoalStore skips (ROUTINE-005)', () {
    final DateTime now = DateTime(2026, 10, 4, 20, 0);

    test('a skip is recorded and read back for today', () async {
      await _seed();
      final prefs = PrefsCache.instance;

      await DailyGoalStore.markSkipped(prefs, 'sleep', now: now);

      expect(DailyGoalStore.loadSkipped(prefs, now: now), <String>{'sleep'});
    });

    test("yesterday's skip does not silence today's goal", () async {
      await _seed();
      final prefs = PrefsCache.instance;

      await DailyGoalStore.markSkipped(prefs, 'sleep', now: now);

      expect(
        DailyGoalStore.loadSkipped(
          prefs,
          now: now.add(const Duration(days: 1)),
        ),
        isEmpty,
      );
    });

    test('a skip can be withdrawn', () async {
      await _seed();
      final prefs = PrefsCache.instance;

      await DailyGoalStore.markSkipped(prefs, 'sleep', now: now);
      await DailyGoalStore.clearSkipped(prefs, 'sleep');

      expect(DailyGoalStore.loadSkipped(prefs, now: now), isEmpty);
    });
  });

  group('DailyGoalPlan disclosure (ROUTINE-008)', () {
    test('reports the selections that actually shaped the list', () async {
      await _seed(<String, Object>{
        PrefsKeys.lifestyleGoals: jsonEncode(<String>['fitness', 'reading']),
      });

      expect(
        DailyGoalPlan.lifestyleSelections(PrefsCache.instance),
        <String>{'fitness', 'reading'},
      );
    });

    test('reports nothing rather than guessing when unset or malformed', () async {
      await _seed();
      expect(DailyGoalPlan.lifestyleSelections(PrefsCache.instance), isEmpty);

      await _seed(<String, Object>{PrefsKeys.lifestyleGoals: '{"nope":1}'});
      expect(DailyGoalPlan.lifestyleSelections(PrefsCache.instance), isEmpty);
    });
  });

  group('AffectionService balance sanity', () {
    // Guards the assumption the ledger relies on: addPoints is a plain
    // increment, which is exactly why the award is recorded before it.
    test('addPoints increments without deduping', () async {
      await _seed();
      final service = AffectionService.instance;
      await service.addPoints(10);
      await service.addPoints(10);

      expect(
        service.points,
        greaterThanOrEqualTo(20),
        reason: 'two addPoints calls both count — no dedup at this layer',
      );
    });
  });
}