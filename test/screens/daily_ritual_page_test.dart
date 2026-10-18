import 'dart:convert';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/screens/utilities/daily_ritual_page.dart';
import 'package:anime_waifu/services/games_gamification/streak_service.dart';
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
  group('DailyGoalPlan', () {
    final DateTime monday = DateTime(2026, 10, 5);

    test(
      'falls back to a per-day rotation when no goals were chosen',
      () async {
        await _seed();

        final goals = DailyGoalPlan.forDay(PrefsCache.instance, now: monday);

        expect(goals, isNotEmpty);
        expect(goals.length, lessThanOrEqualTo(DailyGoalPlan.maxGoals));
        expect(goals.map((goal) => goal.id).toSet(), hasLength(goals.length));
      },
    );

    test('derives goals from the selected lifestyle goals', () async {
      await _seed(<String, Object>{
        PrefsKeys.lifestyleGoals: jsonEncode(<String>['fitness', 'reading']),
      });

      final goals = DailyGoalPlan.forDay(PrefsCache.instance, now: monday);

      expect(goals.take(2).map((goal) => goal.id), <String>[
        'fitness',
        'reading',
      ]);
    });

    test('never repeats a goal and never exceeds the cap', () async {
      await _seed(<String, Object>{
        PrefsKeys.lifestyleGoals: jsonEncode(<String>[
          'fitness',
          'muscle_building',
          'workout',
        ]),
      });

      final goals = DailyGoalPlan.forDay(PrefsCache.instance, now: monday);

      expect(goals.length, lessThanOrEqualTo(DailyGoalPlan.maxGoals));
      expect(goals.map((goal) => goal.id).toSet(), hasLength(goals.length));
    });

    test('handles malformed or non-string selections gracefully', () async {
      await _seed(<String, Object>{
        PrefsKeys.lifestyleGoals: '{"not":"a list"}',
      });
      expect(
        DailyGoalPlan.forDay(PrefsCache.instance, now: monday),
        isNotEmpty,
      );

      await _seed(<String, Object>{
        PrefsKeys.lifestyleGoals: jsonEncode(<Object?>[42, null, 'fitness']),
      });
      final goals = DailyGoalPlan.forDay(PrefsCache.instance, now: monday);
      expect(goals, isNotEmpty);
      expect(goals.first.id, 'fitness');
    });

    test('maps every lifestyle goal the onboarding flow can persist', () async {
      // Mirrors `kOnboardingLifestyleGoals` in onboarding_flow.dart.
      const selections = <String>[
        'wellness',
        'fitness',
        'focus',
        'sleep',
        'social',
        'selfcare',
        'mindfulness',
        'budgeting',
      ];

      await _seed(<String, Object>{
        PrefsKeys.lifestyleGoals: jsonEncode(selections),
      });

      final week = <DailyGoal>[
        for (var day = 0; day < 8; day++)
          ...DailyGoalPlan.forDay(
            PrefsCache.instance,
            now: monday.add(Duration(days: day)),
          ),
      ];

      // A selection longer than the cap is rotated, not truncated away.
      expect(
        week.map((goal) => goal.id).toSet(),
        containsAll(<String>[
          'wellness',
          'fitness',
          'focus',
          'sleep',
          'social',
          'selfcare',
          'finance',
        ]),
      );
      for (final day in <DateTime>[
        for (var offset = 0; offset < 8; offset++)
          monday.add(Duration(days: offset)),
      ]) {
        final goals = DailyGoalPlan.forDay(PrefsCache.instance, now: day);
        expect(goals, isNotEmpty);
        expect(goals.length, lessThanOrEqualTo(DailyGoalPlan.maxGoals));
        expect(goals.map((goal) => goal.id).toSet(), hasLength(goals.length));
      }
    });

    test('the rotation differs between days', () async {
      await _seed();

      final first = DailyGoalPlan.forDay(PrefsCache.instance, now: monday);
      final second = DailyGoalPlan.forDay(
        PrefsCache.instance,
        now: monday.add(const Duration(days: 1)),
      );

      expect(
        first.map((goal) => goal.id),
        isNot(second.map((goal) => goal.id)),
      );
    });
  });

  group('DailyGoalStore', () {
    final DateTime now = DateTime(2026, 10, 4, 7, 15);

    test(
      'completion state is empty when the stored day is not today',
      () async {
        await _seed(<String, Object>{
          PrefsKeys.dailyGoalsDate: '2026-10-03',
          PrefsKeys.dailyGoalsState: jsonEncode(<bool>[true, true, false]),
        });

        expect(
          DailyGoalStore.loadState(PrefsCache.instance, 3, now: now),
          <bool>[false, false, false],
        );
      },
    );

    test('completion state survives a save/load round trip', () async {
      await _seed();

      await DailyGoalStore.saveState(PrefsCache.instance, <bool>[
        true,
        false,
        true,
      ], now: now);

      expect(DailyGoalStore.loadState(PrefsCache.instance, 3, now: now), <bool>[
        true,
        false,
        true,
      ]);
      expect(
        PrefsCache.instance.getString(PrefsKeys.dailyGoalsDate),
        StreakService.isoDate(now),
      );
    });

    test('a shorter goal list does not read past the stored state', () async {
      await _seed(<String, Object>{
        PrefsKeys.dailyGoalsDate: '2026-10-04',
        PrefsKeys.dailyGoalsState: jsonEncode(<bool>[true, true, true]),
      });

      expect(DailyGoalStore.loadState(PrefsCache.instance, 2, now: now), <bool>[
        true,
        true,
      ]);
    });

    test('a corrupt state reads as nothing completed', () async {
      await _seed(<String, Object>{
        PrefsKeys.dailyGoalsDate: '2026-10-04',
        PrefsKeys.dailyGoalsState: 'not json',
      });

      expect(DailyGoalStore.loadState(PrefsCache.instance, 2, now: now), <bool>[
        false,
        false,
      ]);
    });

    test('rewarded goals are recorded once and only for today', () async {
      await _seed();
      final prefs = PrefsCache.instance;

      expect(DailyGoalStore.loadAwarded(prefs, now: now), isEmpty);

      await DailyGoalStore.markAwarded(prefs, 'fitness', now: now);
      await DailyGoalStore.markAwarded(prefs, 'fitness', now: now);

      expect(DailyGoalStore.loadAwarded(prefs, now: now), <String>{
        'fitness',
      }, reason: 'toggling a goal off and on must not pay out twice');
      expect(
        DailyGoalStore.loadAwarded(
          prefs,
          now: now.add(const Duration(days: 1)),
        ),
        isEmpty,
      );
    });
  });
}
