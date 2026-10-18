import 'dart:convert';

import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/services/user_profile/daily_journey_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('DailyJourneyStore', () {
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      prefs = await SharedPreferences.getInstance();
    });

    test('persists an editable seven-step path and dated check-ins', () async {
      final journey = DailyJourney(
        title: 'A calmer week',
        theme: 'Wellness',
        steps: DailyJourneyTemplates.steps['Wellness']!,
        startedOn: '2026-10-01',
      );
      final checkedIn = journey.completeToday(DateTime(2026, 10, 1, 23));

      await DailyJourneyStore.save(prefs, checkedIn);

      final loaded = DailyJourneyStore.load(prefs)!;
      expect(loaded.title, 'A calmer week');
      expect(loaded.steps, hasLength(DailyJourney.length));
      expect(loaded.dayNumber(DateTime(2026, 10, 4)), 4);
      expect(loaded.isComplete(DateTime(2026, 10, 1, 8)), isTrue);
      expect(loaded.isComplete(DateTime(2026, 10, 2)), isFalse);
    });

    test('the seventh-day check-in finishes the journey', () {
      final journey = DailyJourney(
        title: 'A week of play',
        theme: 'Leisure',
        steps: DailyJourneyTemplates.steps['Leisure']!,
        startedOn: '2026-10-01',
      );

      expect(journey.dayNumber(DateTime(2026, 10, 10)), 7);
      expect(journey.completeToday(DateTime(2026, 10, 7)).isFinished(), isTrue);
    });

    test('rejects malformed saved data without throwing', () async {
      await prefs.setString(PrefsKeys.dailyJourney, '{not json');
      expect(DailyJourneyStore.load(prefs), isNull);

      await prefs.setString(
        PrefsKeys.dailyJourney,
        jsonEncode(<String, Object>{'title': 'Missing steps'}),
      );
      expect(DailyJourneyStore.load(prefs), isNull);
    });

    test('clear removes the user journey', () async {
      await DailyJourneyStore.save(
        prefs,
        DailyJourney(
          title: 'A week',
          theme: 'Daily ritual',
          steps: DailyJourneyTemplates.steps['Daily ritual']!,
          startedOn: '2026-10-01',
        ),
      );

      await DailyJourneyStore.clear(prefs);

      expect(DailyJourneyStore.load(prefs), isNull);
    });
  });
}
