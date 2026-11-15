import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/liveliness_widgets.dart';

export 'chat_controller_delegate.dart';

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
  /// The original method compared a new mood label against the current one and
  /// only refreshed UI when they differed. This helper preserves that pure
  /// decision without touching the widget tree or engine singleton.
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
    return {'role': safeRole, 'content': text};
  }

  /// Decodes a JSON-encoded pending-queue string into a list.
  ///
  /// Mirrors `_ChatHomePageState._decodePendingQueue` in `lib/main.dart:3019`.
  /// Pure except for JSON parsing. Returns `const []` on any error.
  static List<dynamic> decodePendingQueue(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) return decoded;
    } catch (e, st) {
      AppLogger.warn('ChatController', 'Caught: $e', e, st);
    }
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

  static bool canStartManualMic({
    required bool isBusy,
    required bool isSpeaking,
    required bool isListening,
    required bool isManualMicSession,
  }) {
    return !isBusy && !isSpeaking && !isListening && !isManualMicSession;
  }

  static bool canShowProactiveInAppMessage({
    required bool proactiveEnabled,
    required bool isChatScreenVisible,
    required bool isAppForeground,
    required bool isBusy,
  }) {
    if (!proactiveEnabled) return false;
    if (!isAppForeground) return true;
    if (isBusy) return false;
    return !isChatScreenVisible;
  }

  static bool shouldUseLightweightResponse(String text) {
    final value = text.trim().toLowerCase();
    if (value.isEmpty) return false;
    if (value.length > 24) return false;

    final greetings = {
      'hi',
      'hello',
      'hey',
      'hii',
      'hiii',
      'yo',
      'hola',
      'hey there',
      'hello there',
      'hi there',
      'hey there!',
    };

    return greetings.contains(value) ||
        value.startsWith('hi ') ||
        value.startsWith('hello ') ||
        value.startsWith('hey ') ||
        value.startsWith('hii ') ||
        value.startsWith('yo ');
  }

  static bool canSend({
    required bool hasText,
    required bool isListening,
    required bool isBusy,
    bool isSubmitting = false,
  }) {
    return hasText && !isListening && !isBusy && !isSubmitting;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // L18 — send de-duplication
  // ═══════════════════════════════════════════════════════════════════════════

  /// Minimum gap between two accepted sends.
  ///
  /// `_isSubmittingText`/`_isBusy` already block a *concurrent* second send, but
  /// a double tap can also land in the same frame **after** the first send has
  /// already short-circuited (keyword fast-paths, slash commands and `_resetInputLock`
  /// all clear the flags within the same tap). A short wall-clock floor makes
  /// that window impossible without adding any perceptible delay to a genuine
  /// follow-up message.
  static const Duration minimumSendInterval = Duration(milliseconds: 350);

  /// Whether a send triggered at [now] should be accepted.
  ///
  /// Always true when [lastSendAt] is `null` (first send of the session).
  static bool canSendNow({
    required DateTime? lastSendAt,
    required DateTime now,
    Duration minInterval = minimumSendInterval,
  }) {
    if (lastSendAt == null) return true;
    final elapsed = now.difference(lastSendAt);
    if (elapsed.isNegative)
      return true; // clock moved back — do not lock the UI
    return elapsed >= minInterval;
  }

  /// Milliseconds the caller should wait before a rejected send is allowed
  /// through again, or `null` when the send may proceed immediately.
  static int? remainingSendCooldownMs({
    required DateTime? lastSendAt,
    required DateTime now,
    Duration minInterval = minimumSendInterval,
  }) {
    if (canSendNow(
      lastSendAt: lastSendAt,
      now: now,
      minInterval: minInterval,
    )) {
      return null;
    }
    final remaining = minInterval - now.difference(lastSendAt ?? now);
    return remaining.inMilliseconds.clamp(1, minInterval.inMilliseconds);
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // L15 — optimistic user messages
  // ═══════════════════════════════════════════════════════════════════════════

  /// Prefix that marks a user message whose send never reached the server.
  ///
  /// Reuses the convention `ChatBubbleRenderer` already renders as an error
  /// bubble (red text + `NEURAL_LINK_BROKEN` badge) instead of inventing a new
  /// failure representation.
  static const String optimisticFailurePrefix = 'CONNECTION_SYNC_ERROR: ';

  /// Body used when a send failed but carried no text to restore (an
  /// image-only send, or whitespace). [recoverFailedContent] treats it as
  /// non-retryable so retry is a no-op instead of refilling the composer with
  /// an engine message.
  static const String optimisticEmptyFailureBody = 'Message could not be sent.';

  /// Builds the content of a user message that failed to send, preserving the
  /// original text so the retry path can resend it verbatim.
  static String optimisticFailureContent(String originalText) {
    final trimmed = originalText.trim();
    return '$optimisticFailurePrefix'
        '${trimmed.isEmpty ? optimisticEmptyFailureBody : trimmed}';
  }

  /// Extracts the original text from a failed optimistic message, or `null`
  /// when [content] is not a retryable failed-send marker.
  static String? recoverFailedContent(String content) {
    if (!content.startsWith(optimisticFailurePrefix)) return null;
    final original = content.substring(optimisticFailurePrefix.length).trim();
    if (original.isEmpty || original == optimisticEmptyFailureBody) {
      return null;
    }
    return original;
  }

  /// Whether [message] is a user message still awaiting server confirmation.
  static bool isPendingOptimistic(String id) => id.startsWith(pendingIdPrefix);

  /// Marks an id as "optimistic, not yet confirmed". The page swaps it for a
  /// real uuid once the dispatch resolves.
  static const String pendingIdPrefix = 'pending_';

  /// The persisted id an optimistic message is promoted to on success.
  static String confirmedIdFor(String pendingId) =>
      pendingId.startsWith(pendingIdPrefix)
      ? pendingId.substring(pendingIdPrefix.length)
      : pendingId;
}
