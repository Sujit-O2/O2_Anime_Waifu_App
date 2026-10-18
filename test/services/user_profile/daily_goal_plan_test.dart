import 'dart:convert';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/services/user_profile/daily_goal_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// P19/P30: the plan still prefers the lifestyle map, then fills from the
/// wellness-state suggestions, then the interest pool, then the fixed
/// rotation — capped at 4, never empty, deterministic within a day.
Future<void> _seed([
  Map<String, Object> values = const <String, Object>{},
]) async {
  SharedPreferences.setMockInitialValues(values);
  PrefsCache.reset();
  await PrefsCache.ensureInitialized();
}

/// A quiet snapshot: everything logged & no sleep data — only the fixed pools
/// can add goals, so pool-order assertions stay readable.
const WellnessSnapshot _quiet = WellnessSnapshot(
  waterMlToday: 2500,
  moodLoggedToday: true,
);

/// Monday morning (hour 0 < 18, so no evening suggestions). DateTime's
/// constructor is NOT const, so this is a final.
final DateTime _monday = DateTime(2026, 10, 5);

List<String> _ids(List<DailyGoal> goals) => goals.map((goal) => goal.id).toList();

void main() {
  group('DailyGoalPlan pool order (lifestyle first)', () {
    test('lifestyle-mapped goals still lead the plan', () async {
      await _seed(<String, Object>{
        PrefsKeys.lifestyleGoals: jsonEncode(<String>['social']),
      });

      final goals = DailyGoalPlan.forDay(
        PrefsCache.instance,
        now: _monday,
        wellness: _quiet,
      );

      expect(_ids(goals).first, 'social');
    });

    test('the plan never exceeds the cap and never repeats an id anywhere',
        () async {
      await _seed(<String, Object>{
        PrefsKeys.lifestyleGoals: jsonEncode(
          <String>['fitness', 'focus', 'sleep', 'social', 'mindfulness'],
        ),
        PrefsKeys.userInterests: jsonEncode(
          <String>['Anime & Manga', 'Gaming', 'Music', 'Cooking'],
        ),
      });

      final goals = DailyGoalPlan.forDay(
        PrefsCache.instance,
        // The interests ARE part of the fixed pools, keep the plan deterministic
        wellness: _quiet,
      );

      expect(goals.length, DailyGoalPlan.maxGoals);
      expect(goals.map((goal) => goal.id).toSet(), hasLength(goals.length));
    });
  });

  group('DailyGoalPlan interests (P30)', () {
    test('selected interests bias the rotation pool', () async {
      await _seed(<String, Object>{
        PrefsKeys.userInterests: jsonEncode(
          <String>['Anime & Manga', 'Gaming', 'Music', 'Reading'],
        ),
      });

      final goals = DailyGoalPlan.forDay(
        PrefsCache.instance,
        now: _monday,
        wellness: _quiet,
      );

      // Each interest maps to its templates in stored order; 'Anime & Manga'
      // contributes two — and the cap keeps the list at four, so 'Music' is
      // the last template in.
      expect(_ids(goals), <String>['anime', 'manga', 'gaming', 'music']);
    });

    test('an interest without a template is skipped, never crashy', () async {
      await _seed(<String, Object>{
        PrefsKeys.userInterests: jsonEncode(
          <String>['Beatboxing', 'Music'],
        ),
      });
      final goals = DailyGoalPlan.forDay(
        PrefsCache.instance,
        now: _monday,
        wellness: _quiet,
      );
      expect(_ids(goals), contains('music'));
    });

    test('interest selection is readable for the disclosure copy', () async {
      await _seed(<String, Object>{
        PrefsKeys.userInterests: jsonEncode(<String>['Music', ' Tech ']),
      });

      expect(
        DailyGoalPlan.interestSelections(PrefsCache.instance),
        <String>{'Music', 'Tech'},
      );
    });
  });

  group('DailyGoalPlan wellness suggestions (P19)', () {
    test('no hydration logged today suggests the water goal right after '
        'lifestyle goals', () async {
      await _seed(<String, Object>{
        PrefsKeys.lifestyleGoals: jsonEncode(<String>['social']),
        PrefsKeys.userInterests: jsonEncode(<String>['Gaming']),
      });

      final goals = DailyGoalPlan.forDay(
        PrefsCache.instance,
        now: _monday,
        wellness: const WellnessSnapshot(waterMlToday: 0, moodLoggedToday: true),
      );

      // The suggestion pool runs BEFORE the interest pool, so the derived
      // water goal takes the free slot ahead of the user's interests; the
      // weekday rotation fills the last slot (Monday starts at index 1).
      expect(_ids(goals), <String>['social', 'hydration', 'gaming', 'fitness']);
    });

    test('water logged today removes the hydration suggestion', () async {
      await _seed(<String, Object>{
        PrefsKeys.lifestyleGoals: jsonEncode(<String>['social']),
        PrefsKeys.userInterests: jsonEncode(<String>['Gaming']),
      });

      final goals = DailyGoalPlan.forDay(
        PrefsCache.instance,
        now: _monday,
        wellness:
            const WellnessSnapshot(waterMlToday: 500, moodLoggedToday: true),
      );

      expect(_ids(goals), <String>['social', 'gaming', 'fitness', 'focus']);
    });

    test('nothing logged in the mood repo suggests logging the mood', () async {
      await _seed(<String, Object>{
        PrefsKeys.lifestyleGoals: jsonEncode(<String>['social']),
        PrefsKeys.userInterests: jsonEncode(<String>['Gaming']),
      });

      final goals = DailyGoalPlan.forDay(
        PrefsCache.instance,
        now: _monday,
        wellness:
            const WellnessSnapshot(waterMlToday: 500, moodLoggedToday: false),
      );

      expect(_ids(goals), <String>['social', 'log_mood', 'gaming', 'fitness']);
    });

    test('an evening plan reflects — and mentions bedtime when sleep '
        'tracking knows one', () async {
      await _seed(<String, Object>{
        PrefsKeys.lifestyleGoals: jsonEncode(<String>['social']),
        PrefsKeys.userInterests: jsonEncode(<String>['Gaming']),
      });

      final goals = DailyGoalPlan.forDay(
        PrefsCache.instance,
        now: DateTime(2026, 10, 5, 20),
        wellness: const WellnessSnapshot(
          waterMlToday: 500,
          moodLoggedToday: true,
          bedtimeHour: 23,
        ),
      );

      final ids = _ids(goals);
      expect(ids, contains('evening_reflection'));
      expect(ids, contains('bedtime'));
      final bedtime = goals.firstWhere((goal) => goal.id == 'bedtime');
      expect(
        bedtime.label,
        'Wind down toward your usual ~11 pm bedtime',
      );
      // Suggestions precede the interest pool.
      expect(ids.indexOf('bedtime'), lessThan(ids.indexOf('gaming')));
    });

    test('a morning plan never suggests bedtime or reflection', () async {
      await _seed(<String, Object>{
        PrefsKeys.lifestyleGoals: jsonEncode(<String>['social']),
        PrefsKeys.userInterests: jsonEncode(<String>['Gaming']),
      });

      final goals = DailyGoalPlan.forDay(
        PrefsCache.instance,
        now: _monday,
        wellness: const WellnessSnapshot(
          waterMlToday: 500,
          moodLoggedToday: true,
          bedtimeHour: 23,
        ),
      );

      final ids = _ids(goals);
      expect(ids, isNot(contains('bedtime')));
      expect(ids, isNot(contains('evening_reflection')));
    });

    test('no bedtime data means no bedtime goal is invented', () async {
      await _seed();

      final goals = DailyGoalPlan.forDay(
        PrefsCache.instance,
        now: DateTime(2026, 10, 5, 20),
        wellness: const WellnessSnapshot(
          waterMlToday: 500,
          moodLoggedToday: true,
        ),
      );

      expect(_ids(goals), isNot(contains('bedtime')));
    });

    test('the plan is deterministic for identical inputs', () async {
      await _seed(<String, Object>{
        PrefsKeys.lifestyleGoals: jsonEncode(<String>['social']),
        PrefsKeys.userInterests: jsonEncode(<String>['Gaming', 'Music']),
      });

      const wellness = WellnessSnapshot(waterMlToday: 0);
      expect(
        _ids(
          DailyGoalPlan.forDay(
            PrefsCache.instance,
            now: _monday,
            wellness: wellness,
          ),
        ),
        _ids(
          DailyGoalPlan.forDay(
            PrefsCache.instance,
            now: _monday,
            wellness: wellness,
          ),
        ),
      );
    });

    test('without a wellness argument the plan reads the real state', () async {
      await _seed(<String, Object>{
        PrefsKeys.lifestyleGoals: jsonEncode(<String>['social']),
        PrefsKeys.userInterests: jsonEncode(<String>['Gaming']),
        // Mood logged today; nothing else.
        'mood_entries': jsonEncode(<Object>[
          <String, Object>{
            'id': 'm1',
            'emoji': '🙂',
            'label': 'Good',
            'note': '',
            'time': DateTime(2026, 10, 5, 9).millisecondsSinceEpoch,
          },
        ]),
      });

      final goals = DailyGoalPlan.forDay(
        PrefsCache.instance,
        now: _monday,
      );

      final ids = _ids(goals);
      expect(ids, contains('hydration'),
          reason: 'nothing logged by the hydration service today');
      expect(ids, isNot(contains('log_mood')),
          reason: 'the mood repo has an entry today');
    });
  });

  group('WellnessSnapshot.fromPrefs', () {
    test('reads what the wellness services persist', () async {
      final now = DateTime(2026, 10, 5, 10);
      final yesterday = DateTime(2026, 10, 4, 11);
      await _seed(<String, Object>{
        // HydrationNutritionService._saveData shape.
        'hydration_nutrition_v1': jsonEncode(<String, Object>{
          'hydrationLogs': <Object>[
            <String, Object>{
              'timestamp': now.toIso8601String(),
              'amountMl': 500,
            },
            <String, Object>{
              'timestamp': yesterday.toIso8601String(),
              'amountMl': 999, // yesterday — never counts for today
            },
          ],
        }),
        // MoodRepository local cache shape.
        'mood_entries': jsonEncode(<Object>[
          <String, Object>{
            'id': 'm1',
            'emoji': '😐',
            'label': 'Tired',
            'note': '',
            'time': DateTime(2026, 10, 5, 9).millisecondsSinceEpoch,
          },
        ]),
        // SleepTrackingService._saveData shape — most recent session first.
        'sleep_tracking_v1': jsonEncode(<String, Object>{
          'sleepHistory': <Object>[
            <String, Object>{
              'startTime': '2026-10-04T23:05:00.000',
            },
          ],
        }),
      });

      final wellness = WellnessSnapshot.fromPrefs(
        PrefsCache.instance,
        now: now,
      );

      expect(wellness.waterMlToday, 500);
      expect(wellness.moodLoggedToday, isTrue);
      expect(wellness.bedtimeHour, 23);
    });

    test('missing or malformed blobs degrade to no-data', () async {
      await _seed(<String, Object>{
        'hydration_nutrition_v1': 'not json',
        'mood_entries': '{"nope":1}',
        'sleep_tracking_v1': jsonEncode(<String, Object>{}),
      });

      final wellness = WellnessSnapshot.fromPrefs(
        PrefsCache.instance,
        now: _monday,
      );

      expect(wellness.waterMlToday, 0);
      expect(wellness.moodLoggedToday, isFalse);
      expect(wellness.bedtimeHour, isNull);
    });
  });
}
