import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/services/financial/subscription_radar.dart';
import 'package:anime_waifu/services/wellness/hydration_coach.dart';

void main() {
  group('SubscriptionRadar (FEAT-LIFE-007)', () {
    final now = DateTime(2026, 11, 10, 15, 30);
    Map<String, dynamic> sub(String name, String? renewal, {bool active = true}) => {
          'name': name,
          'price': 10,
          'active': active,
          'nextRenewal': renewal,
        };

    test('flags renewals within 3 days, sorted soonest first', () {
      final subs = [
        sub('Netflix', '2026-11-12'), // in 2d
        sub('Crunchyroll', '2026-11-10'), // today
        sub('Spotify', '2026-12-01'), // far
        sub('Old', '2026-11-09', active: false), // inactive ignored
        sub('NoDate', null),
      ];
      final up = SubscriptionRadar.upcomingWithin(subs, now: now);
      expect(up.map((e) => e.name), ['Crunchyroll', 'Netflix']);
      expect(up.first.daysLeft, 0);
      expect(up.last.daysLeft, 2);
    });

    test('annualProjection sums active only', () {
      expect(
        SubscriptionRadar.annualProjection([
          sub('a', null),
          sub('b', null, active: false),
        ]),
        120,
      );
    });

    test('parseRenewal handles garbage', () {
      expect(SubscriptionRadar.parseRenewal('nope'), isNull);
      expect(SubscriptionRadar.parseRenewal(null), isNull);
      expect(SubscriptionRadar.parseRenewal('2026-11-20'), DateTime(2026, 11, 20));
    });
  });

  group('HydrationCoach (FEAT-LIFE-004)', () {
    test('base interval 2h, hot 1h, warm 90m, evening 3h', () {
      final noon = DateTime(2026, 11, 10, 12, 0);
      expect(HydrationCoach.reminderInterval(now: noon), const Duration(hours: 2));
      expect(HydrationCoach.reminderInterval(now: noon, temperatureC: 33),
          const Duration(hours: 1));
      expect(HydrationCoach.reminderInterval(now: noon, temperatureC: 28),
          const Duration(minutes: 90));
      expect(
          HydrationCoach.reminderInterval(now: DateTime(2026, 11, 10, 21, 0)),
          const Duration(hours: 3));
    });

    test('screen time >6h subtracts 30m, floor 1h', () {
      final noon = DateTime(2026, 11, 10, 12, 0);
      expect(HydrationCoach.reminderInterval(now: noon, screenTimeHours: 7),
          const Duration(minutes: 90));
    });

    test('countdown + formatting', () {
      final last = DateTime(2026, 11, 10, 10, 0);
      final now = DateTime(2026, 11, 10, 10, 40);
      expect(
        HydrationCoach.countdown(
            lastDrink: last, interval: const Duration(hours: 2), now: now),
        const Duration(hours: 1, minutes: 20),
      );
      expect(HydrationCoach.formatCountdown(const Duration(hours: 1, minutes: 20)),
          '1h 20m');
      expect(HydrationCoach.formatCountdown(Duration.zero), 'due now');
    });

    test('parseTemperature', () {
      expect(HydrationCoach.parseTemperature('32°C'), 32.0);
      expect(HydrationCoach.parseTemperature('hot'), isNull);
    });
  });
}
