import 'package:anime_waifu/services/wellness/hydration_coach.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HydrationCoach.reminderInterval', () {
    test('base interval is 2h for mild midday conditions', () {
      expect(
        HydrationCoach.reminderInterval(now: DateTime(2026, 11, 10, 12)),
        const Duration(hours: 2),
      );
    });

    test('hot weather (>=32C) shortens to 1h', () {
      expect(
        HydrationCoach.reminderInterval(
          temperatureC: 33,
          now: DateTime(2026, 11, 10, 12),
        ),
        const Duration(hours: 1),
      );
    });

    test('warm weather (>=27C) uses 90min', () {
      expect(
        HydrationCoach.reminderInterval(
          temperatureC: 28,
          now: DateTime(2026, 11, 10, 12),
        ),
        const Duration(minutes: 90),
      );
    });

    test('evening hours lengthen to 3h', () {
      expect(
        HydrationCoach.reminderInterval(now: DateTime(2026, 11, 10, 21)),
        const Duration(hours: 3),
      );
    });

    test('heavy screen time subtracts 30min with 1h floor', () {
      expect(
        HydrationCoach.reminderInterval(
          now: DateTime(2026, 11, 10, 12),
          screenTimeHours: 8,
        ),
        const Duration(minutes: 90),
      );
      expect(
        HydrationCoach.reminderInterval(
          temperatureC: 35,
          now: DateTime(2026, 11, 10, 12),
          screenTimeHours: 10,
        ),
        const Duration(hours: 1),
      );
    });
  });

  test('countdown and format', () {
    final last = DateTime(2026, 11, 10, 10);
    final d = HydrationCoach.countdown(
      lastDrink: last,
      interval: const Duration(hours: 2),
      now: DateTime(2026, 11, 10, 10, 40),
    );
    expect(d, const Duration(hours: 1, minutes: 20));
    expect(HydrationCoach.formatCountdown(d), '1h 20m');
    final due = HydrationCoach.countdown(
      lastDrink: last,
      interval: const Duration(hours: 2),
      now: DateTime(2026, 11, 10, 13),
    );
    expect(due, Duration.zero);
    expect(HydrationCoach.formatCountdown(due), 'due now');
  });

  test('parseTemperature handles suffixed strings', () {
    expect(HydrationCoach.parseTemperature('32'), 32.0);
    expect(HydrationCoach.parseTemperature('30°C'), 30.0);
    expect(HydrationCoach.parseTemperature(null), isNull);
    expect(HydrationCoach.parseTemperature(''), isNull);
  });

  test('goalProgress clamps to 0..1', () {
    expect(HydrationCoach.goalProgress(glasses: 4, goal: 8), 0.5);
    expect(HydrationCoach.goalProgress(glasses: 12, goal: 8), 1.0);
    expect(HydrationCoach.goalProgress(glasses: 1, goal: 0), 0.0);
  });
}
