import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/liveliness_widgets.dart';

/// ChatController — pure business-logic helpers extracted from `lib/main.dart`
/// as the first step of the God Object split (ALL_ISSUES.md:307 / #5).
///
/// These helpers are intentionally **static** and **UI-free** so they can be
/// unit-tested without pumping widgets. They were previously private instance
/// methods on `_ChatHomePageState` (≈3500 lines) — see `lib/main.dart`.
///
/// Extraction is non-breaking: the original private methods are still present
/// in `main.dart` with a forwarding comment, but new code should call the
/// static helpers here:
///
/// ```dart
/// ChatController.containsLoveDeclaration(text)
/// ChatController.detectTopic(text)
/// ChatController.anyKw(lower, keywords)
/// ChatController.buildFastGreetingReply(text)
/// ChatController.emotionName(theme)
/// ChatController.resolveParticleEmotion(text)
/// ChatController.shouldUpdateMoodLabel(current, next)
/// ChatController.formatCheckInDuration(seconds)
/// ChatController.pendingEntryKey(entry)
/// ```
///
/// Next steps (not done here):
///   1. Migrate call sites in `main.dart` to delegate to `ChatController`.
///   2. Delete the private duplicates in `main.dart`.
///   3. Extract remaining pure helpers (keyword matchers, prompt builders, etc.)
///      and finally move `ChatHomePage` itself out of `main.dart` into
///      `lib/screens/chat/chat_home_page.dart`.
class ChatController {
  const ChatController._();

  /// Checks if [text] contains a love declaration.
  ///
  /// Mirrors `_ChatHomePageState._containsLoveDeclaration` in `lib/main.dart`.
  /// Pure, case-insensitive substring check — no IO, no BuildContext.
  static bool containsLoveDeclaration(String text) {
    if (text.isEmpty) return false;
    final lower = text.toLowerCase();
    return lower.contains('i love you') ||
        lower.contains('i luv you') ||
        lower.contains('love u') ||
        lower.contains('love you so much') ||
        lower.contains('you mean everything') ||
        lower.contains('mai tumse pyar karta') ||
        lower.contains('i adore you');
  }

  /// Lightweight topic classifier for `SelfReflectionService` behaviour tracking.
  ///
  /// Mirrors `_ChatHomePageState._detectTopic` in `lib/main.dart`.
  /// Returns one of: `music`, `anime`, `games`, `work`, `feelings`, `food`,
  /// `sleep`, `travel`, `general`.
  static String detectTopic(String text) {
    final t = text.toLowerCase();
    if (anyKw(t, ['music', 'song', 'playlist', 'spotify', 'youtube', 'sing'])) {
      return 'music';
    }
    if (anyKw(t, ['anime', 'manga', 'episode', 'watch', 'series'])) {
      return 'anime';
    }
    if (anyKw(t, ['game', 'play', 'level', 'gaming', 'match'])) return 'games';
    if (anyKw(t, ['work', 'study', 'exam', 'office', 'college', 'job'])) {
      return 'work';
    }
    if (anyKw(t, ['love', 'miss', 'feel', 'heart', 'emotion', 'crush'])) {
      return 'feelings';
    }
    if (anyKw(t, ['food', 'eat', 'cook', 'hungry', 'dinner'])) return 'food';
    if (anyKw(t, ['sleep', 'tired', 'rest', 'dream', 'night'])) return 'sleep';
    if (anyKw(t, ['travel', 'trip', 'going', 'visit', 'outside'])) {
      return 'travel';
    }
    return 'general';
  }

  /// Returns true if [t] contains any keyword in [kw].
  ///
  /// Mirrors `_ChatHomePageState._anyKw` (static) in `lib/main.dart`.
  static bool anyKw(String t, List<String> kw) => kw.any((k) => t.contains(k));

  /// Fast, deterministic reply for simple greetings.
  ///
  /// Mirrors `_ChatHomePageState._buildFastGreetingReply` in `lib/main.dart`.
  /// No API call — used as a lightweight short-circuit for "hi"/"hello" etc.
  static String buildFastGreetingReply(String text) {
    final normalized = text.trim().toLowerCase();
    if (normalized.isEmpty) return 'Hey darling~ I’m here 💕';

    final base = normalized.replaceAll(RegExp(r'[^a-z0-9\s]'), '').trim();
    if (base.startsWith('hi') ||
        base.startsWith('hello') ||
        base.startsWith('hey') ||
        base.startsWith('hii') ||
        base.startsWith('yo')) {
      return 'Hey darling~ I’m here and ready to chat 💕';
    }

    return 'Hey darling~ I’m here 💕';
  }

  /// Maps an [EmotionBubbleTheme] to the particle-engine name expected by
  /// `ParticleOverlay.trigger`.
  ///
  /// Mirrors `_ChatHomePageState._emotionName` in `lib/main.dart`.
  static String emotionName(EmotionBubbleTheme theme) {
    if (theme.emoji == '💕') return 'love';
    if (theme.emoji == '😂') return 'amused';
    if (theme.emoji == '🥹') return 'sad';
    if (theme.emoji == '😤') return 'angry';
    if (theme.emoji == '✨') return 'excited';
    return 'love';
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Batch 2 — additional pure helpers (God Object split, continuation)
  // ═══════════════════════════════════════════════════════════════════════════

  /// Pure logic of `_ChatHomePageState._triggerParticles` in `lib/main.dart`.
  ///
  /// Returns the particle-engine emotion name that should be triggered for
  /// [text], or `null` if the text is emotionally neutral (no particles).
  /// The impure side-effect (`_particleKey.currentState?.trigger(...)`)
  /// stays in `main.dart`; this method is the pure decision.
  static String? resolveParticleEmotion(String text, AppDesignTokens tokens) {
    final emotion = EmotionBubbleTheme.detect(text, tokens);
    if (emotion.glowColor.alpha == 0) return null; // neutral — no particles
    return emotionName(emotion);
  }

  /// Pure predicate extracted from `_ChatHomePageState._updateMoodLabel`.
  ///
  /// The original method did `if (label != _currentMoodLabel) setState(...)`
  /// after reading `PersonalityEngine.instance.mood.label`. The pure decision
  /// is whether an update is needed.
  static bool shouldUpdateMoodLabel(String currentLabel, String newLabel) =>
      currentLabel != newLabel;

  /// Returns the new mood label if an update is needed, otherwise `null`.
  ///
  /// Convenience wrapper around [shouldUpdateMoodLabel] — mirrors the
  /// `if (mounted && label != _currentMoodLabel)` guard in
  /// `_ChatHomePageState._updateMoodLabel` (`lib/main.dart:6138`).
  static String? resolveMoodUpdate(String currentLabel, String newLabel) =>
      shouldUpdateMoodLabel(currentLabel, newLabel) ? newLabel : null;

  /// Formats a check-in duration in seconds to a human-readable string.
  ///
  /// Mirrors `_ChatHomePageState._formatCheckInDuration` in `lib/main.dart:5048`.
  /// Pure, no IO, no BuildContext.
  static String formatCheckInDuration(int seconds) {
    if (seconds % 3600 == 0) {
      final hours = seconds ~/ 3600;
      return hours == 1 ? '1 hour' : '$hours hours';
    }
    if (seconds % 60 == 0) {
      final minutes = seconds ~/ 60;
      return minutes == 1 ? '1 min' : '$minutes mins';
    }
    return '$seconds sec';
  }

  /// Builds a stable dedup key for a pending proactive message entry.
  ///
  /// Mirrors `_ChatHomePageState._pendingEntryKey` in `lib/main.dart:3046`.
  /// Pure — concatenates `role` and `content` with a `\u0001` separator.
  static String pendingEntryKey(Map<String, String> entry) {
    return '${entry['role'] ?? 'assistant'}\u0001${entry['content'] ?? ''}';
  }

  /// Parses a raw pending-queue entry into a normalized map.
  ///
  /// Mirrors `_ChatHomePageState._parsePendingEntry` in `lib/main.dart:3029`.
  /// Pure, no IO. Returns `null` when `text` is empty.
  static Map<String, String>? parsePendingEntry(dynamic raw) {
    String role = 'assistant';
    String text = '';
    if (raw is Map) {
      role = (raw['role'] ?? 'assistant').toString().trim().toLowerCase();
      text = (raw['content'] ?? '').toString().trim();
    } else {
      text = raw.toString().trim();
    }
    if (text.isEmpty) return null;
    final safeRole = role == 'user' ? 'user' : 'assistant';
    return {
      'role': safeRole,
      'content': text,
    };
  }

  /// Decodes a JSON-encoded pending-queue string into a list.
  ///
  /// Mirrors `_ChatHomePageState._decodePendingQueue` in `lib/main.dart:3019`.
  /// Pure except for JSON parsing. Returns `const []` on any error.
  static List<dynamic> decodePendingQueue(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) return decoded;
    } catch (e, st) { AppLogger.warn('ChatController', 'Caught: $e', e, st); }
    return const [];
  }

  /// Computes remaining entries after subtracting already-drained ones.
  ///
  /// Mirrors `_ChatHomePageState._subtractDrainedEntries` in `lib/main.dart:3050`.
  /// Pure set-difference using [parsePendingEntry] and [pendingEntryKey].
  static List<Map<String, String>> subtractDrainedEntries({
    required List<dynamic> latest,
    required List<dynamic> drained,
  }) {
    final drainedCount = <String, int>{};
    for (final item in drained) {
      final parsed = parsePendingEntry(item);
      if (parsed == null) continue;
      final key = pendingEntryKey(parsed);
      drainedCount[key] = (drainedCount[key] ?? 0) + 1;
    }

    final remaining = <Map<String, String>>[];
    for (final item in latest) {
      final parsed = parsePendingEntry(item);
      if (parsed == null) continue;
      final key = pendingEntryKey(parsed);
      final take = drainedCount[key] ?? 0;
      if (take > 0) {
        drainedCount[key] = take - 1;
      } else {
        remaining.add(parsed);
      }
    }
    return remaining;
  }
}
