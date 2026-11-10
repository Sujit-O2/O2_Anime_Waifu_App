import 'package:anime_waifu/screens/media/airing_calendar_page.dart';
import 'package:anime_waifu/services/notifications/companion_glance_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('buildGlanceText', () {
    test('greeting only', () {
      final text = buildGlanceText(greeting: 'Good morning!');
      expect(text.title, 'Your waifu says hi');
      expect(text.body, 'Good morning!');
    });

    test('greeting + reminder', () {
      final text = buildGlanceText(
        greeting: 'Good morning!',
        reminder: 'Ep 5 airs today',
      );
      expect(text.body, 'Good morning! — Ep 5 airs today');
    });

    test('blank reminder is ignored', () {
      final text = buildGlanceText(
        greeting: 'Hi',
        reminder: '  ',
      );
      expect(text.body, 'Hi');
    });
  });

  group('countdownText', () {
    test('non-positive is Aired', () {
      expect(countdownText(0), 'Aired');
      expect(countdownText(-5), 'Aired');
    });

    test('seconds / minutes / hours / days', () {
      expect(countdownText(30), 'in 30s');
      expect(countdownText(5 * 60), 'in 5m');
      expect(countdownText(2 * 3600 + 30 * 60), 'in 2h 30m');
      expect(countdownText(2 * 86400 + 3600), 'in 2d 1h');
    });
  });

  group('groupByWeekday', () {
    test('groups by local weekday and sorts by airing time', () {
      // 2026-01-05 is a Monday; 2026-01-06 a Tuesday.
      final mon = DateTime(2026, 1, 5, 12);
      final tue = DateTime(2026, 1, 6, 12);
      List<AiringEntry> entries() => [
        AiringEntry(
          id: 2,
          title: 'B',
          episode: 1,
          airingAt: tue.millisecondsSinceEpoch ~/ 1000,
          timeUntilAiring: 0,
        ),
        AiringEntry(
          id: 1,
          title: 'A',
          episode: 1,
          airingAt: mon.millisecondsSinceEpoch ~/ 1000,
          timeUntilAiring: 0,
        ),
      ];
      final grouped = groupByWeekday(entries());
      expect(grouped.keys, containsAll([0, 1]));
      expect(grouped[0]!.single.title, 'A');
      expect(grouped[1]!.single.title, 'B');
    });
  });
}
