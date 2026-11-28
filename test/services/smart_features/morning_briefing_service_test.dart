import 'package:anime_waifu/core/repositories/weather_repository.dart';
import 'package:anime_waifu/services/smart_features/morning_briefing_service.dart';
import 'package:anime_waifu/services/utilities_core/reminder_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MorningBriefingService umbrella logic', () {
    test('rain/drizzle/thunder/storm require umbrella', () {
      expect(MorningBriefingService.needsUmbrella('Light rain'), isTrue);
      expect(MorningBriefingService.needsUmbrella('Drizzle'), isTrue);
      expect(MorningBriefingService.needsUmbrella('Thunderstorm'), isTrue);
      expect(MorningBriefingService.needsUmbrella('Storm incoming'), isTrue);
      expect(MorningBriefingService.needsUmbrella('HEAVY RAIN'), isTrue);
    });

    test('clear/sunny/null/empty do not require umbrella', () {
      expect(MorningBriefingService.needsUmbrella('Clear sky'), isFalse);
      expect(MorningBriefingService.needsUmbrella('Sunny'), isFalse);
      expect(MorningBriefingService.needsUmbrella(null), isFalse);
      expect(MorningBriefingService.needsUmbrella(''), isFalse);
    });

    test('umbrella advice strings', () {
      expect(
        MorningBriefingService.umbrellaAdviceFor('Rain'),
        contains('umbrella'),
      );
      expect(
        MorningBriefingService.umbrellaAdviceFor('Clear'),
        contains('No umbrella'),
      );
    });
  });

  group('MorningBriefingService.isMorningWindow', () {
    test('accepts 5 AM through 11 AM and blocks night hours', () {
      for (final hour in [5, 8, 11]) {
        expect(
          MorningBriefingService.isMorningWindow(DateTime(2026, 11, 10, hour)),
          isTrue,
        );
      }
      for (final hour in [0, 4, 12, 23]) {
        expect(
          MorningBriefingService.isMorningWindow(DateTime(2026, 11, 10, hour)),
          isFalse,
        );
      }
    });
  });

  group('MorningBriefingService.buildBriefing', () {
    test('assembles spokenText from greeting, weather, umbrella, agenda, encouragement',
        () async {
      final service = MorningBriefingService(
        weatherFetcher: () async =>
            WeatherData(temperature: '25', description: 'Light rain'),
        reminderFetcher: () async => [
          ReminderItem(
            id: '1',
            text: 'Task reminder: buy milk',
            triggerAt: DateTime(2026, 11, 10, 10),
          ),
        ],
        userNameFetcher: () async => 'Asha',
        clock: () => DateTime(2026, 11, 10, 8, 30),
      );
      final briefing = await service.buildBriefing();
      expect(briefing.greeting, 'Good Morning, Asha');
      expect(briefing.weatherLine, contains('25'));
      expect(briefing.umbrellaAdvice, contains('umbrella'));
      expect(briefing.agendaLines, ['Task reminder: buy milk']);
      expect(briefing.encouragement, isNotEmpty);
      expect(briefing.spokenText, contains('Good Morning, Asha'));
      expect(briefing.spokenText, contains('25'));
      expect(briefing.spokenText, contains('umbrella'));
      expect(briefing.spokenText, contains('buy milk'));
      expect(briefing.spokenText, contains(briefing.encouragement));
    });

    test('handles null weather gracefully and falls back name to darling',
        () async {
      final service = MorningBriefingService(
        weatherFetcher: () async => null,
        reminderFetcher: () async => [],
        userNameFetcher: () async => null,
        clock: () => DateTime(2026, 11, 10, 8, 30),
      );
      final briefing = await service.buildBriefing();
      expect(briefing.greeting, 'Good Morning, Darling');
      expect(briefing.weatherLine, contains('unavailable'));
      expect(briefing.umbrellaAdvice, contains('No umbrella'));
      expect(briefing.agendaLines, isNotEmpty);
      expect(briefing.spokenText, contains('Darling'));
      expect(briefing.spokenText, contains('unavailable'));
    });

    test('filters reminders to today only', () async {
      final service = MorningBriefingService(
        weatherFetcher: () async => null,
        reminderFetcher: () async => [
          ReminderItem(
            id: 'today',
            text: 'Today task',
            triggerAt: DateTime(2026, 11, 10, 9),
          ),
          ReminderItem(
            id: 'tomorrow',
            text: 'Tomorrow task',
            triggerAt: DateTime(2026, 11, 11, 9),
          ),
        ],
        userNameFetcher: () async => 'Asha',
        clock: () => DateTime(2026, 11, 10, 8, 30),
      );
      final briefing = await service.buildBriefing();
      expect(briefing.agendaLines, ['Today task']);
      expect(briefing.spokenText, contains('1 reminder'));
    });

    test('midnight is night, never morning', () async {
      final service = MorningBriefingService(
        weatherFetcher: () async => null,
        reminderFetcher: () async => [],
        userNameFetcher: () async => 'Asha',
        clock: () => DateTime(2026, 11, 10, 0, 15),
      );
      final briefing = await service.buildBriefing();
      expect(briefing.greeting, 'Good Night, Asha');
      expect(briefing.spokenText, isNot(contains('Good Morning')));
    });

    test('5 AM is the start of morning greeting', () async {
      final service = MorningBriefingService(
        weatherFetcher: () async => null,
        reminderFetcher: () async => [],
        userNameFetcher: () async => 'Asha',
        clock: () => DateTime(2026, 11, 10, 5, 0),
      );
      final briefing = await service.buildBriefing();
      expect(briefing.greeting, 'Good Morning, Asha');
    });
  });
}
