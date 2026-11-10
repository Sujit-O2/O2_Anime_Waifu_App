import 'package:anime_waifu/services/wellness/mood_correlation.dart';
import 'package:flutter_test/flutter_test.dart';

DateTime day(int offset) => DateTime(2026, 1, 1).add(Duration(days: offset));

void main() {
  group('pearson', () {
    test('perfect positive correlation is 1.0', () {
      expect(
        pearson([1, 2, 3, 4], [2, 4, 6, 8]),
        closeTo(1.0, 1e-9),
      );
    });

    test('perfect negative correlation is -1.0', () {
      expect(
        pearson([1, 2, 3, 4], [8, 6, 4, 2]),
        closeTo(-1.0, 1e-9),
      );
    });

    test('zero variance returns null (divide-by-zero guard)', () {
      expect(pearson([2, 2, 2], [1, 2, 3]), isNull);
      expect(pearson([1, 2, 3], [5, 5, 5]), isNull);
    });

    test('fewer than 2 points or mismatched lengths return null', () {
      expect(pearson([1], [1]), isNull);
      expect(pearson([], []), isNull);
      expect(pearson([1, 2], [1]), isNull);
    });
  });

  group('analyzeMoodCorrelation', () {
    test('aligns on overlapping days and computes averages', () {
      final result = analyzeMoodCorrelation(
        moodDays: [
          MoodDayRating(day: day(0), rating: 5),
          MoodDayRating(day: day(1), rating: 3),
          MoodDayRating(day: day(2), rating: 1),
          // No lifestyle data on day 3.
          MoodDayRating(day: day(3), rating: 4),
        ],
        sleepHoursByDay: {day(0): 8, day(1): 6, day(2): 4},
        waterGlassesByDay: {day(0): 6, day(1): 4, day(2): 2},
        now: day(3),
      );
      expect(result.pairedDays, 3);
      expect(result.avgMood, closeTo(3.25, 1e-9));
      expect(result.avgSleepHours, closeTo(6.0, 1e-9));
      expect(result.avgWaterGlasses, closeTo(4.0, 1e-9));
      expect(result.sleepCorrelation, closeTo(1.0, 1e-9));
      expect(result.focusCorrelation, isNull);
      expect(result.weeklySummary, contains('Mood averaged'));
    });

    test('empty input yields nulls and a graceful summary', () {
      final result = analyzeMoodCorrelation(moodDays: const []);
      expect(result.pairedDays, 0);
      expect(result.avgMood, isNull);
      expect(result.avgSleepHours, isNull);
      expect(result.sleepCorrelation, isNull);
      expect(result.weeklySummary, contains('not enough data'));
    });

    test('keys are normalised to calendar days', () {
      final result = analyzeMoodCorrelation(
        moodDays: [
          MoodDayRating(
            day: DateTime(2026, 3, 1, 8, 30),
            rating: 4,
          ),
          MoodDayRating(
            day: DateTime(2026, 3, 1, 21, 15),
            rating: 2,
          ),
        ],
        sleepHoursByDay: {DateTime(2026, 3, 1, 23, 59): 7},
        now: DateTime(2026, 3, 1, 12),
      );
      expect(result.pairedDays, 1);
      expect(result.avgMood, closeTo(3.0, 1e-9));
      // Only one paired day → correlation not computable.
      expect(result.sleepCorrelation, isNull);
    });
  });
}
