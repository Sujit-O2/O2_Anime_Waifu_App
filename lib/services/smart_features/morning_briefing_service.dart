import 'dart:math';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/repositories/weather_repository.dart';
import 'package:anime_waifu/services/utilities_core/reminder_service.dart';
import 'package:anime_waifu/services/notifications/fcm_service.dart';

/// Injectable fetchers (constructor-injectable for testability).
typedef WeatherFetcher = Future<WeatherData?> Function();
typedef ReminderFetcher = Future<List<ReminderItem>> Function();
typedef UserNameFetcher = Future<String?> Function();
typedef Clock = DateTime Function();

/// Immutable result of a proactive morning briefing.
class MorningBriefing {
  final String greeting;
  final String weatherLine;
  final String umbrellaAdvice;
  final List<String> agendaLines;
  final String encouragement;
  final String spokenText;

  const MorningBriefing({
    required this.greeting,
    required this.weatherLine,
    required this.umbrellaAdvice,
    required this.agendaLines,
    required this.encouragement,
    required this.spokenText,
  });
}

/// Builds a proactive morning briefing from weather, reminders and the
/// stored user name. All external access goes through injectable typedefs
/// (defaulting to the real repositories) so unit tests can inject fakes.
class MorningBriefingService {
  MorningBriefingService({
    WeatherFetcher? weatherFetcher,
    ReminderFetcher? reminderFetcher,
    UserNameFetcher? userNameFetcher,
    Clock? clock,
  })  : _weatherFetcher = weatherFetcher ?? _defaultWeather,
        _reminderFetcher = reminderFetcher ?? _defaultReminders,
        _userNameFetcher = userNameFetcher ?? _defaultUserName,
        _clock = clock ?? DateTime.now;

  final WeatherFetcher _weatherFetcher;
  final ReminderFetcher _reminderFetcher;
  final UserNameFetcher _userNameFetcher;
  final Clock _clock;

  static Future<WeatherData?> _defaultWeather() async {
    try {
      return await WeatherRepository().fetchCurrentWeather();
    } catch (_) {
      return null;
    }
  }

  static Future<List<ReminderItem>> _defaultReminders() async {
    try {
      return await ReminderService.getAllReminders();
    } catch (_) {
      return const [];
    }
  }

  static Future<String?> _defaultUserName() async {
    try {
      for (final key in const ['user_name', 'user_first_name', 'first_name']) {
        final value = PrefsCache.getString(key)?.trim();
        if (value != null && value.isNotEmpty) return value;
      }
    } catch (_) {
      // fall through to fallback
    }
    return null;
  }

  /// Shared testable umbrella heuristic: rain-like descriptions need an umbrella.
  static bool needsUmbrella(String? description) {
    if (description == null || description.trim().isEmpty) return false;
    final d = description.toLowerCase();
    return d.contains('rain') ||
        d.contains('drizzle') ||
        d.contains('thunder') ||
        d.contains('storm');
  }

  /// Shared testable umbrella advice string.
  static String umbrellaAdviceFor(String? description) {
    return needsUmbrella(description)
        ? 'Don\'t forget your umbrella today!'
        : 'No umbrella needed today.';
  }

  static bool isMorningWindow(DateTime now) =>
      now.hour >= 5 && now.hour <= 11;

  /// Shows the morning briefing once per day from the foreground.
  ///
  /// The background (workmanager) isolate cannot show notifications — the
  /// plugin has no platform Context there — so the app shows the briefing on
  /// its first start inside the morning window instead.
  static Future<void> maybeShowMorningBriefingIfDue() async {
    try {
      final now = DateTime.now();
      if (!isMorningWindow(now)) return;

      final dayKey =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final sentKey = 'morning_briefing_sent_$dayKey';
      if (PrefsCache.getBool(sentKey) ?? false) return;

      final briefing = await MorningBriefingService().buildBriefing();
      final body = [
        briefing.weatherLine,
        if (briefing.agendaLines.isNotEmpty) briefing.agendaLines.first,
        if (briefing.encouragement.isNotEmpty) briefing.encouragement,
      ].where((line) => line.trim().isNotEmpty).join('\n');

      await NotificationService().showLocal(
        title: isMorningWindow(now)
            ? '${briefing.greeting} ☀️'
            : briefing.greeting,
        body: body,
      );
      await PrefsCache.setBool(sentKey, true);
    } catch (e) {
      // Never break startup because the briefing failed.
    }
  }

  Future<MorningBriefing> buildBriefing() async {
    final now = _clock();
    final firstName = (await _safeName()) ?? 'darling';
    final displayName =
        firstName[0].toUpperCase() + firstName.substring(1);

    // Greeting varies by part of day.
    final String timeGreeting;
    if (now.hour < 5) {
      timeGreeting = 'Good Night';
    } else if (now.hour < 12) {
      timeGreeting = 'Good Morning';
    } else if (now.hour < 17) {
      timeGreeting = 'Good Afternoon';
    } else if (now.hour < 21) {
      timeGreeting = 'Good Evening';
    } else {
      timeGreeting = 'Good Night';
    }
    final greeting = '$timeGreeting, $displayName';

    // Weather (graceful when unavailable — e.g. no API key).
    WeatherData? weather;
    try {
      weather = await _weatherFetcher();
    } catch (_) {
      weather = null;
    }
    final String weatherLine;
    final String umbrellaAdvice;
    final String spokenWeather;
    if (weather == null) {
      weatherLine = 'Weather info unavailable right now.';
      umbrellaAdvice = 'No umbrella needed today.';
      spokenWeather = 'Weather info is unavailable right now.';
    } else {
      weatherLine =
          'It\'s ${weather.temperature}°C with ${weather.description.toLowerCase()} outside.';
      umbrellaAdvice = umbrellaAdviceFor(weather.description);
      spokenWeather = weatherLine;
    }

    // Agenda: today's reminders (triggerAt on the same calendar day).
    List<ReminderItem> reminders = const [];
    try {
      reminders = await _reminderFetcher();
    } catch (_) {
      reminders = const [];
    }
    final dayStart = DateTime(now.year, now.month, now.day);
    final dayEnd = dayStart.add(const Duration(days: 1));
    final todays = reminders
        .where((r) =>
            r.triggerAt.isAfter(dayStart) && r.triggerAt.isBefore(dayEnd))
        .toList()
      ..sort((a, b) => a.triggerAt.compareTo(b.triggerAt));
    final List<String> agendaLines = todays.isEmpty
        ? const ['No reminders scheduled today. Enjoy the clear day!']
        : todays.map((r) => r.text).toList();

    // Encouragement (rotate deterministically by day of year).
    const encouragements = <String>[
      'You\'ve got this — one step at a time.',
      'Today is a fresh start, and you\'re already ahead of it.',
      'Small steps every day add up to something beautiful.',
      'Believe in yourself, darling. You\'re doing amazing.',
    ];
    final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays;
    final encouragement =
        encouragements[Random(dayOfYear).nextInt(encouragements.length)];

    // Full sentence for TTS.
    final spoken = StringBuffer(greeting)
      ..write('. ')
      ..write(spokenWeather)
      ..write(' ')
      ..write(umbrellaAdvice)
      ..write(' ');
    if (todays.isEmpty) {
      spoken.write('No reminders today.');
    } else {
      spoken.write('You have ${todays.length} reminder${todays.length == 1 ? '' : 's'} today: ');
      spoken.write(todays.map((r) => r.text).join('. '));
      spoken.write('.');
    }
    spoken.write(' ');
    spoken.write(encouragement);

    return MorningBriefing(
      greeting: greeting,
      weatherLine: weatherLine,
      umbrellaAdvice: umbrellaAdvice,
      agendaLines: agendaLines,
      encouragement: encouragement,
      spokenText: spoken.toString(),
    );
  }

  Future<String?> _safeName() async {
    try {
      final name = (await _userNameFetcher())?.trim();
      if (name == null || name.isEmpty) return null;
      return name.split(RegExp(r'\s+')).first;
    } catch (_) {
      return null;
    }
  }
}
