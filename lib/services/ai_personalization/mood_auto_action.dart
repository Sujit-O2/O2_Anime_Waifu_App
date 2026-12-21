/// Pure mood/intent -> action mapping for opt-in mood auto-actions.
///
/// Kept side-effect free so it can be unit tested without Flutter widgets,
/// permissions, or launching apps.
class MoodAutoActionDecision {
  final String key;
  final String syntheticAction;

  const MoodAutoActionDecision({required this.key, required this.syntheticAction});
}

class MoodAutoAction {
  MoodAutoAction._();

  static const maps = MoodAutoActionDecision(
    key: 'maps',
    syntheticAction: 'Action: MAPS_NAVIGATE\nPlace: my location',
  );
  static const angryMusic = MoodAutoActionDecision(
    key: 'angry-music',
    syntheticAction: 'Action: MUSIC_PLAY\nQuery: calming music for anger',
  );
  static const sadVideo = MoodAutoActionDecision(
    key: 'sad-video',
    syntheticAction: 'Action: YOUTUBE_PLAY\nQuery: funny videos to cheer up',
  );

  static MoodAutoActionDecision? decide(String userText) {
    final t = userText.toLowerCase();
    if (t.contains('i am coming') ||
        t.contains("i'm coming") ||
        t.contains('on my way') ||
        t.contains('track my location') ||
        t.contains('trace my location')) {
      return maps;
    }
    if (RegExp(r'\b(angry|furious|frustrated|annoyed|irritated)\b').hasMatch(t)) {
      return angryMusic;
    }
    if (RegExp(r'\b(sad|depressed|down|crying|bored|lonely)\b').hasMatch(t)) {
      return sadVideo;
    }
    return null;
  }

  static bool shouldAllow({
    required String key,
    required String lastKey,
    required DateTime? lastAt,
    required DateTime now,
    Duration cooldown = const Duration(minutes: 5),
  }) {
    if (lastKey != key || lastAt == null) return true;
    return now.difference(lastAt) >= cooldown;
  }
}
