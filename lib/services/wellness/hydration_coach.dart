/// Smart Hydration Coach — pure, testable reminder-interval logic.
///
/// Rules (FEAT-LIFE-004):
/// - Base interval: 2h
/// - Hot weather (>= 32°C): 1h; warm (>= 27°C): 90min
/// - Evening (>= 20:00 or < 06:00): 3h (don't wake you to drink)
/// - Heavy screen time (> 6h/day): subtract 30min, floor 1h
library;

/// Computes the recommended interval between hydration reminders.
abstract final class HydrationCoach {
  static const Duration baseInterval = Duration(hours: 2);
  static const Duration hotInterval = Duration(hours: 1);
  static const Duration warmInterval = Duration(minutes: 90);
  static const Duration eveningInterval = Duration(hours: 3);
  static const Duration minInterval = Duration(hours: 1);

  /// Parse a temperature string like "32" / "32°C" — null if unparseable.
  static double? parseTemperature(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final m = RegExp(r'-?\d+(?:\.\d+)?').firstMatch(raw);
    final matchStr = m?.group(0);
    return matchStr == null ? null : double.tryParse(matchStr);
  }

  /// Recommended interval given optional weather temp, time of day and
  /// screen-time hours. Pure function — no I/O.
  static Duration reminderInterval({
    double? temperatureC,
    DateTime? now,
    double? screenTimeHours,
  }) {
    final t = now ?? DateTime.now();
    final evening = t.hour >= 20 || t.hour < 6;
    var interval = baseInterval;
    if (temperatureC != null) {
      if (temperatureC >= 32) {
        interval = hotInterval;
      } else if (temperatureC >= 27) {
        interval = warmInterval;
      }
    }
    if (evening) interval = eveningInterval;
    if (screenTimeHours != null && screenTimeHours > 6) {
      interval -= const Duration(minutes: 30);
      if (interval < minInterval) interval = minInterval;
    }
    return interval;
  }

  /// Next reminder time given the last drink timestamp.
  static DateTime nextReminder(DateTime lastDrink, Duration interval) =>
      lastDrink.add(interval);

  /// Countdown until next reminder (zero if already due).
  static Duration countdown({
    required DateTime lastDrink,
    required Duration interval,
    DateTime? now,
  }) {
    final remaining = nextReminder(lastDrink, interval).difference(now ?? DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  /// Human-readable countdown like "1h 20m" / "45m" / "due now".
  static String formatCountdown(Duration d) {
    if (d == Duration.zero) return 'due now';
    if (d.inHours >= 1) return '${d.inHours}h ${d.inMinutes % 60}m';
    return '${d.inMinutes}m';
  }

  /// Fraction of daily goal reached (0..1).
  static double goalProgress({required int glasses, required int goal}) {
    if (goal <= 0) return 0;
    return (glasses / goal).clamp(0.0, 1.0);
  }
}
