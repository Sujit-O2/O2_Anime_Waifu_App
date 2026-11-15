/// Pure text building for the lock-screen companion glance
/// (FEAT-OS-004). Kept dependency-free so it can be unit-tested without
/// pulling in the notification/router graph.
library;

class AiringEntry {
  const AiringEntry({
    required this.id,
    required this.title,
    required this.episode,
    required this.airingAt,
    required this.timeUntilAiring,
  });

  final int id;
  final String title;
  final int episode;
  final int airingAt;
  final int timeUntilAiring;
}

String countdownText(int secondsRemaining) {
  if (secondsRemaining <= 0) return 'Aired';

  final totalSeconds = secondsRemaining;
  final days = totalSeconds ~/ 86400;
  final hours = (totalSeconds % 86400) ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final secs = totalSeconds % 60;

  if (days > 0) {
    return hours > 0 ? 'in ${days}d ${hours}h' : 'in ${days}d';
  }
  if (hours > 0) {
    return minutes > 0 ? 'in ${hours}h ${minutes}m' : 'in ${hours}h';
  }
  if (minutes > 0) {
    return 'in ${minutes}m';
  }
  if (secs > 0) {
    return 'in ${secs}s';
  }
  return 'Aired';
}

Map<int, List<AiringEntry>> groupByWeekday(List<AiringEntry> entries) {
  final grouped = <int, List<AiringEntry>>{};
  for (final entry in entries.toList()
      ..sort((a, b) => a.airingAt.compareTo(b.airingAt))) {
    final day = DateTime.fromMillisecondsSinceEpoch(entry.airingAt * 1000).weekday - 1;
    grouped.putIfAbsent(day, () => <AiringEntry>[]).add(entry);
  }
  return grouped;
}

/// Builds the glance title/body from a greeting and optional reminder.
/// Pure — unit-testable.
({String title, String body}) buildGlanceText({
  required String greeting,
  String? reminder,
}) {
  final cleanGreeting = greeting.trim();
  final cleanReminder = reminder?.trim();
  final body = (cleanReminder == null || cleanReminder.isEmpty)
      ? cleanGreeting
      : '$cleanGreeting — $cleanReminder';
  return (title: 'Your waifu says hi', body: body);
}
