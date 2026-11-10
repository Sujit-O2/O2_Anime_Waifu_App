import 'dart:convert';

import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A user-owned seven-day path for daily rituals, wellness, or leisure.
///
/// The journey is intentionally independent of the daily-goal reward ledger:
/// checking in records progress only and never grants affection or changes a
/// streak. Users can edit their title and all seven steps at any time.
class DailyJourney {
  const DailyJourney({
    required this.title,
    required this.theme,
    required this.steps,
    required this.startedOn,
    this.completedDays = const <String>{},
  });

  static const int length = 7;

  final String title;
  final String theme;
  final List<String> steps;
  final String startedOn;
  final Set<String> completedDays;

  int dayNumber([DateTime? now]) {
    final start = _parseDay(startedOn);
    final today = _dateOnly(now ?? DateTime.now());
    if (start == null) return 1;
    final days = today.difference(start).inDays + 1;
    return days.clamp(1, length);
  }

  String stepFor([DateTime? now]) => steps[dayNumber(now) - 1];

  bool isComplete([DateTime? now]) =>
      completedDays.contains(_formatDay(_dateOnly(now ?? DateTime.now())));

  bool isFinished([DateTime? now]) {
    final start = _parseDay(startedOn);
    if (start == null) return false;
    return completedDays.contains(
      _formatDay(start.add(const Duration(days: 6))),
    );
  }

  DailyJourney completeToday([DateTime? now]) => DailyJourney(
    title: title,
    theme: theme,
    steps: steps,
    startedOn: startedOn,
    completedDays: <String>{
      ...completedDays,
      _formatDay(_dateOnly(now ?? DateTime.now())),
    },
  );

  Map<String, Object> toJson() => <String, Object>{
    'title': title,
    'theme': theme,
    'steps': steps,
    'startedOn': startedOn,
    'completedDays': completedDays.toList()..sort(),
  };

  static DailyJourney? fromJson(Object? value) {
    if (value is! Map) return null;
    final title = value['title'];
    final theme = value['theme'];
    final startedOn = value['startedOn'];
    final rawSteps = value['steps'];
    final rawCompleted = value['completedDays'];
    if (title is! String ||
        theme is! String ||
        startedOn is! String ||
        rawSteps is! List ||
        rawSteps.length != length) {
      return null;
    }
    final steps = rawSteps
        .whereType<String>()
        .map(_clean)
        .where((step) => step.isNotEmpty)
        .toList(growable: false);
    final parsedStartedOn = _parseDay(startedOn);
    if (steps.length != length ||
        _clean(title).isEmpty ||
        parsedStartedOn == null) {
      return null;
    }
    final completed = rawCompleted is List
        ? rawCompleted
              .whereType<String>()
              .where((day) => _parseDay(day) != null)
              .toSet()
        : <String>{};
    return DailyJourney(
      title: _clean(title),
      theme: _clean(theme),
      steps: steps,
      startedOn: _formatDay(parsedStartedOn),
      completedDays: completed,
    );
  }

  static String _clean(String value) {
    final cleaned = value
        .trim()
        .replaceAll(RegExp(r'[\r\n\t]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ');
    return cleaned.length > 120
        ? cleaned.substring(0, 120).trimRight()
        : cleaned;
  }

  static DateTime _dateOnly(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day);

  static String _formatDay(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  static DateTime? _parseDay(String value) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
    if (match == null) return null;
    final y = int.tryParse(match[1] ?? '');
    final m = int.tryParse(match[2] ?? '');
    final d = int.tryParse(match[3] ?? '');
    if (y == null || m == null || d == null) return null;
    final date = DateTime.utc(y, m, d);
    if (_formatDay(date) != value) return null;
    return date;
  }
}

abstract final class DailyJourneyStore {
  static DailyJourney? load(SharedPreferences prefs) {
    final raw = prefs.getString(PrefsKeys.dailyJourney);
    if (raw == null || raw.isEmpty) return null;
    try {
      return DailyJourney.fromJson(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  static Future<void> save(SharedPreferences prefs, DailyJourney journey) =>
      prefs.setString(PrefsKeys.dailyJourney, jsonEncode(journey.toJson()));

  static Future<void> clear(SharedPreferences prefs) =>
      prefs.remove(PrefsKeys.dailyJourney);
}

/// Starter paths users can edit before saving as their own journey.
abstract final class DailyJourneyTemplates {
  static const Map<String, List<String>> steps = <String, List<String>>{
    'Daily ritual': <String>[
      'Choose one small intention for today',
      'Take a quiet five-minute pause',
      'Write down one thing worth remembering',
      'Make a little room for something you enjoy',
      'Check in with someone you care about',
      'Notice one thing you handled well',
      'Pick a kind intention for the week ahead',
    ],
    'Wellness': <String>[
      'Take a short walk or stretch',
      'Drink a glass of water and pause',
      'Step outside for a few minutes',
      'Try five slow, comfortable breaths',
      'Make time for a nourishing meal',
      'Wind down without rushing yourself',
      'Choose one small act of care to repeat',
    ],
    'Leisure': <String>[
      'Spend ten minutes with a favorite story',
      'Listen to a song you love',
      'Make or sketch something for fun',
      'Watch or read one thing you enjoy',
      'Try a small game or playful activity',
      'Share a favorite thing with someone',
      'Choose what you would like to enjoy next',
    ],
  };
}
