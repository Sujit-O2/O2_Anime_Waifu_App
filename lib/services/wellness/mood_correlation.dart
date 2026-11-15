import 'dart:math' as math;

/// One day's mood summary.
class MoodDayRating {
  const MoodDayRating({required this.day, required this.rating});

  /// Any timestamp; only the calendar day matters.
  final DateTime day;

  /// Mood rating on the caller's scale (e.g. 1–5, higher = happier).
  final double rating;
}

class MoodCorrelationResult {
  const MoodCorrelationResult({
    required this.pairedDays,
    required this.avgMood,
    required this.avgSleepHours,
    required this.avgWaterGlasses,
    required this.avgFocusMinutes,
    required this.sleepCorrelation,
    required this.waterCorrelation,
    required this.focusCorrelation,
    required this.weeklySummary,
  });

  /// Days that have both a mood rating and at least one lifestyle metric.
  final int pairedDays;

  /// Mean mood across all days with a rating.
  final double? avgMood;

  /// Mean over days that have both mood and sleep data, else `null`.
  final double? avgSleepHours;

  /// Mean over days that have both mood and water data, else `null`.
  final double? avgWaterGlasses;

  /// Mean over days that have both mood and focus data, else `null`.
  final double? avgFocusMinutes;

  /// Pearson ρ of mood vs sleep, or `null` when not computable (< 2 paired
  /// days or zero variance on either side).
  final double? sleepCorrelation;

  /// Pearson ρ of mood vs water glasses, same `null` contract.
  final double? waterCorrelation;

  /// Pearson ρ of mood vs focus minutes, same `null` contract.
  final double? focusCorrelation;

  /// Human-readable weekly summary built from the numbers above.
  final String weeklySummary;
}

/// Timezone-free calendar-day key (local date only).
DateTime dayOf(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

/// Pearson correlation coefficient.
///
/// Returns `null` when the inputs cannot support it: fewer than 2 pairs,
/// mismatched lengths, or zero variance on either side (a constant metric
/// cannot correlate with anything — guard against divide-by-zero).
double? pearson(List<double> xs, List<double> ys) {
  if (xs.length != ys.length || xs.length < 2) return null;
  final n = xs.length;
  var sumX = 0.0, sumY = 0.0;
  for (var i = 0; i < n; i++) {
    sumX += xs[i];
    sumY += ys[i];
  }
  final meanX = sumX / n;
  final meanY = sumY / n;
  var cov = 0.0, varX = 0.0, varY = 0.0;
  for (var i = 0; i < n; i++) {
    final dx = xs[i] - meanX;
    final dy = ys[i] - meanY;
    cov += dx * dy;
    varX += dx * dx;
    varY += dy * dy;
  }
  if (varX <= 0 || varY <= 0) return null;
  final r = cov / (math.sqrt(varX) * math.sqrt(varY));
  return r.clamp(-1.0, 1.0);
}

double _mean(List<double> values) =>
    values.isEmpty ? 0.0 : values.reduce((a, b) => a + b) / values.length;

/// Normalises a day map (any timestamps) to date-only keys.
Map<DateTime, double> _normalised(Map<DateTime, double> map) =>
    map.map((k, v) => MapEntry(dayOf(k), v));

String _strength(double r) {
  final a = r.abs();
  if (a < 0.2) return 'negligible';
  if (a < 0.4) return 'weakly';
  if (a < 0.7) return 'moderately';
  return 'strongly';
}

String _describe(String metric, double? r) {
  if (r == null) return '$metric: not enough data';
  final dir = r > 0 ? 'higher' : (r < 0 ? 'lower' : 'unchanged');
  return '$metric ρ=${r.toStringAsFixed(2)} '
      '(${_strength(r)} $dir mood)';
}

/// Runs the full correlation analysis.
MoodCorrelationResult analyzeMoodCorrelation({
  required List<MoodDayRating> moodDays,
  Map<DateTime, double> sleepHoursByDay = const {},
  Map<DateTime, double> waterGlassesByDay = const {},
  Map<DateTime, double> focusMinutesByDay = const {},
  DateTime? now,
}) {
  // Average multiple ratings per calendar day.
  final moodByDay = <DateTime, (double sum, int count)>{};
  for (final d in moodDays) {
    final key = dayOf(d.day);
    final prev = moodByDay[key];
    moodByDay[key] = prev == null
        ? (d.rating, 1)
        : (prev.$1 + d.rating, prev.$2 + 1);
  }
  final moodAvg = moodByDay.map((k, v) => MapEntry(k, v.$1 / v.$2));
  final sleep = _normalised(sleepHoursByDay);
  final water = _normalised(waterGlassesByDay);
  final focus = _normalised(focusMinutesByDay);

  (double? avg, double? corr) pairStats(Map<DateTime, double> metric) {
    final days = moodAvg.keys.where(metric.containsKey).toList();
    if (days.isEmpty) return (null, null);
    final moods = days.map((d) => moodAvg[d] ?? 0.0).toList();
    final vals = days.map((d) => metric[d] ?? 0.0).toList();
    return (_mean(vals), pearson(moods, vals));
  }

  final (avgSleep, sleepCorr) = pairStats(sleep);
  final (avgWater, waterCorr) = pairStats(water);
  final (avgFocus, focusCorr) = pairStats(focus);

  final paired = moodAvg.keys
      .where((d) => sleep.containsKey(d) || water.containsKey(d) ||
          focus.containsKey(d))
      .length;

  // Weekly summary: last-7-days mood vs the previous 7 days.
  final ref = now == null ? DateTime.now() : dayOf(now);
  final thisWeek = <double>[];
  final lastWeek = <double>[];
  moodAvg.forEach((day, rating) {
    final diff = ref.difference(day).inDays;
    if (diff >= 0 && diff < 7) {
      thisWeek.add(rating);
    } else if (diff >= 7 && diff < 14) {
      lastWeek.add(rating);
    }
  });
  final buf = StringBuffer();
  final moodMeans = moodAvg.values.toList();
  buf.write(
    'Mood averaged ${_mean(moodMeans).toStringAsFixed(2)} over '
    '${moodAvg.length} day${moodAvg.length == 1 ? '' : 's'}',
  );
  if (thisWeek.isNotEmpty && lastWeek.isNotEmpty) {
    final delta = _mean(thisWeek) - _mean(lastWeek);
    final arrow = delta > 0.05 ? '↑' : (delta < -0.05 ? '↓' : '→');
    buf.write(
      '; last 7 days ${_mean(thisWeek).toStringAsFixed(2)} '
      'vs previous 7 days ${_mean(lastWeek).toStringAsFixed(2)} $arrow',
    );
  } else if (thisWeek.isNotEmpty) {
    buf.write('; last 7 days ${_mean(thisWeek).toStringAsFixed(2)}');
  }
  buf.writeln('.');
  buf.write(_describe('Sleep', sleepCorr));
  buf.writeln('.');
  buf.write(_describe('Water', waterCorr));
  buf.writeln('.');
  buf.write(_describe('Focus', focusCorr));
  buf.writeln('.');

  return MoodCorrelationResult(
    pairedDays: paired,
    avgMood: moodMeans.isEmpty ? null : _mean(moodMeans),
    avgSleepHours: avgSleep,
    avgWaterGlasses: avgWater,
    avgFocusMinutes: avgFocus,
    sleepCorrelation: sleepCorr,
    waterCorrelation: waterCorr,
    focusCorrelation: focusCorr,
    weeklySummary: buf.toString().trimRight(),
  );
}
