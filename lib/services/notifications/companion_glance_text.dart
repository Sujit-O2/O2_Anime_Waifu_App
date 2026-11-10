/// Pure text building for the lock-screen companion glance
/// (FEAT-OS-004). Kept dependency-free so it can be unit-tested without
/// pulling in the notification/router graph.
library;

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
