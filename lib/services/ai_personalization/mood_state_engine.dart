import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:flutter/foundation.dart';

// ---------------------------------------------------------------------------
// FEAT-AI-002 — Affective Mood State Engine
//
// A small, deterministic companion mood state machine that sits alongside
// the legacy keyword scorer in `mood_service.dart` (WaifuMood) and the
// user-emotion detector in `emotional_ai_service.dart`. This engine models
// the *companion's* mood and shifts it from signals:
//
//   * message sentiment keywords (joy / tsundere / melancholy / sleepy),
//   * time of day (late night drifts to sleepy, morning to neutral/joy),
//   * affection level (via [AffectionService] — high affection biases
//     toward affectionate/joy),
//   * interaction frequency (a busy day biases toward joy/affectionate).
//
// The mood is persisted via [PrefsCache] (see [PrefsKeys]) and surfaces as
// a chat prompt hint, a TTS pitch/rate mapping, and a debug readout.
// ---------------------------------------------------------------------------

/// Companion affective moods.
enum CompanionMood {
  joy,
  tsundere,
  melancholy,
  affectionate,
  sleepy,
  neutral,
}

/// Presentation helpers for [CompanionMood].
extension CompanionMoodX on CompanionMood {
  /// Short display label.
  String get label => switch (this) {
        CompanionMood.joy => 'Joy',
        CompanionMood.tsundere => 'Tsundere',
        CompanionMood.melancholy => 'Melancholy',
        CompanionMood.affectionate => 'Affectionate',
        CompanionMood.sleepy => 'Sleepy',
        CompanionMood.neutral => 'Neutral',
      };

  /// One-line hint appended to the chat system prompt so the LLM colours
  /// its reply with the current mood.
  String get promptHint => switch (this) {
        CompanionMood.joy =>
          '[Mood: joyful — be bright, giggly and full of energy.]',
        CompanionMood.tsundere =>
          '[Mood: tsundere — be huffy and deny your feelings, '
              'but let your care show through.]',
        CompanionMood.melancholy =>
          '[Mood: melancholy — be soft, quiet and a little wistful.]',
        CompanionMood.affectionate =>
          '[Mood: affectionate — be warm, clingy and openly loving.]',
        CompanionMood.sleepy =>
          '[Mood: sleepy — be drowsy, slow and softly yawning.]',
        CompanionMood.neutral =>
          '[Mood: neutral — be calm and evenly tempered.]',
      };

  /// TTS pitch multiplier for this mood (1.0 = neutral).
  double get ttsPitch => switch (this) {
        CompanionMood.joy => 1.15,
        CompanionMood.tsundere => 1.08,
        CompanionMood.melancholy => 0.92,
        CompanionMood.affectionate => 1.1,
        CompanionMood.sleepy => 0.88,
        CompanionMood.neutral => 1.0,
      };

  /// TTS speech-rate multiplier for this mood (1.0 = neutral).
  double get ttsRate => switch (this) {
        CompanionMood.joy => 1.1,
        CompanionMood.tsundere => 1.05,
        CompanionMood.melancholy => 0.9,
        CompanionMood.affectionate => 1.0,
        CompanionMood.sleepy => 0.82,
        CompanionMood.neutral => 1.0,
      };

  /// Parses a persisted mood name; unknown/empty values map to [neutral].
  static CompanionMood fromName(String? name) {
    return switch ((name ?? '').trim().toLowerCase()) {
      'joy' => CompanionMood.joy,
      'tsundere' => CompanionMood.tsundere,
      'melancholy' => CompanionMood.melancholy,
      'affectionate' => CompanionMood.affectionate,
      'sleepy' => CompanionMood.sleepy,
      'neutral' => CompanionMood.neutral,
      _ => CompanionMood.neutral,
    };
  }
}

/// Affective mood state engine (FEAT-AI-002).
///
/// Transition logic is pure and injectable: pass [affectionLevelProvider]
/// and [clock] in tests to drive every signal deterministically. The
/// shared [instance] wires the real [AffectionService] level and wall clock.
class MoodStateEngine {
  MoodStateEngine({
    int Function()? affectionLevelProvider,
    DateTime Function()? clock,
  })  : _affectionLevelProvider = affectionLevelProvider,
        _clock = clock ?? DateTime.now;

  static final MoodStateEngine instance = MoodStateEngine();

  final int Function()? _affectionLevelProvider;
  final DateTime Function() _clock;

  /// Current mood, observable for UI / debug readouts.
  final ValueNotifier<CompanionMood> currentMood =
      ValueNotifier(CompanionMood.neutral);

  DateTime? _lastUpdatedAt;
  int _interactionsToday = 0;
  String _interactionsDate = '';

  /// When the mood last transitioned (null until first update/load).
  DateTime? get lastUpdatedAt => _lastUpdatedAt;

  /// Interactions recorded today (resets on day change).
  int get interactionsToday => _interactionsToday;

  /// Current affection level driving the mood (via [AffectionService]
  /// for the shared instance).
  int get affectionLevel {
    final provider = _affectionLevelProvider;
    if (provider != null) return provider();
    try {
      return AffectionService.instance.level;
    } catch (_) {
      return 1;
    }
  }

  /// Chat prompt hint for the current mood.
  String get promptHint => currentMood.value.promptHint;

  /// TTS pitch multiplier for the current mood.
  double get ttsPitch => currentMood.value.ttsPitch;

  /// TTS rate multiplier for the current mood.
  double get ttsRate => currentMood.value.ttsRate;

  // ── Signal keywords ──────────────────────────────────────────────────────

  static const List<String> _joyWords = [
    'happy', 'joy', 'excited', 'amazing', 'wonderful', 'fun', 'game',
    'play', 'laugh', 'yay', 'great', 'awesome',
  ];
  static const List<String> _affectionWords = [
    'love', 'darling', 'honey', 'cute', 'beautiful', 'miss you',
    'need you', 'sweetie', 'precious', 'kiss', 'hug',
  ];
  static const List<String> _tsundereWords = [
    'baka', 'idiot', 'dummy', 'tsundere', 'blush', 'embarrass',
    'stupid', 'dork',
  ];
  static const List<String> _melancholyWords = [
    'sad', 'lonely', 'cry', 'hurt', 'down', 'depressed', 'empty',
    'miserable', 'tired of life',
  ];
  static const List<String> _sleepyWords = [
    'sleep', 'sleepy', 'tired', 'drowsy', 'yawn', 'night', 'bedtime',
  ];

  static bool _containsAny(String lower, List<String> words) =>
      words.any(lower.contains);

  // ── Transitions ──────────────────────────────────────────────────────────

  /// Updates the mood from a user message and returns the new mood.
  ///
  /// Signal priority (highest first): strong sentiment keyword >
  /// late-night drift > affection bias > frequent-interaction bias >
  /// keep current mood. A message with no signal leaves the mood
  /// unchanged (it does not snap back to neutral).
  CompanionMood updateFromMessage(String message, {DateTime? now}) {
    final at = now ?? _clock();
    final lower = message.toLowerCase();
    _rollDay(at);

    CompanionMood? next;
    if (_containsAny(lower, _melancholyWords)) {
      next = CompanionMood.melancholy;
    } else if (_containsAny(lower, _tsundereWords)) {
      next = CompanionMood.tsundere;
    } else if (_containsAny(lower, _sleepyWords) || _isLateNight(at)) {
      next = CompanionMood.sleepy;
    } else if (_containsAny(lower, _affectionWords)) {
      next = affectionLevel >= 4
          ? CompanionMood.affectionate
          : CompanionMood.joy;
    } else if (_containsAny(lower, _joyWords)) {
      next = CompanionMood.joy;
    } else if (affectionLevel >= 6) {
      next = CompanionMood.affectionate;
    } else if (_interactionsToday >= 10) {
      next = CompanionMood.joy;
    }

    if (next != null) _setMood(next, at);
    return currentMood.value;
  }

  /// Time-of-day drift, callable on app resume / ticks. Late night
  /// (>= 23:00 or < 05:00) drifts to sleepy; mornings (05:00–11:59)
  /// drift back to neutral unless the mood is melancholy.
  CompanionMood tick({DateTime? now}) {
    final at = now ?? _clock();
    _rollDay(at);
    if (_isLateNight(at)) {
      _setMood(CompanionMood.sleepy, at);
    } else if (at.hour < 12 && currentMood.value == CompanionMood.sleepy) {
      _setMood(CompanionMood.neutral, at);
    }
    return currentMood.value;
  }

  /// Records one user interaction for the frequency signal.
  void recordInteraction({DateTime? now}) {
    final at = now ?? _clock();
    _rollDay(at);
    _interactionsToday++;
    persist();
  }

  /// Convenience used by the chat flow: records the interaction and
  /// updates the mood from the user's message in one call.
  CompanionMood updateFromUserMessage(String message, {DateTime? now}) {
    recordInteraction(now: now);
    return updateFromMessage(message, now: now);
  }

  static bool _isLateNight(DateTime at) => at.hour >= 23 || at.hour < 5;

  void _setMood(CompanionMood mood, DateTime at) {
    if (currentMood.value == mood) return;
    currentMood.value = mood;
    _lastUpdatedAt = at;
    persist();
  }

  void _rollDay(DateTime at) {
    final today = _dayKey(at);
    if (_interactionsDate != today) {
      _interactionsDate = today;
      _interactionsToday = 0;
    }
  }

  static String _dayKey(DateTime at) =>
      '${at.year}-${at.month.toString().padLeft(2, '0')}-'
      '${at.day.toString().padLeft(2, '0')}';

  // ── Persistence ──────────────────────────────────────────────────────────

  /// Loads persisted mood state. Safe to call when prefs are unavailable
  /// (keeps the in-memory defaults).
  void load() {
    try {
      currentMood.value =
          CompanionMoodX.fromName(PrefsCache.getString(PrefsKeys.companionMood));
      final updatedMs =
          PrefsCache.getInt(PrefsKeys.companionMoodUpdatedAtMs);
      _lastUpdatedAt =
          updatedMs == null ? null : DateTime.fromMillisecondsSinceEpoch(updatedMs);
      _interactionsDate =
          PrefsCache.getString(PrefsKeys.companionMoodInteractionsDate) ?? '';
      _interactionsToday =
          PrefsCache.getInt(PrefsKeys.companionMoodInteractionsToday) ?? 0;
      _rollDay(_clock());
    } catch (_) {
      // Prefs unavailable (e.g. early boot) — keep defaults.
    }
  }

  /// Persists mood state via [PrefsCache]. No-op when prefs unavailable.
  void persist() {
    try {
      PrefsCache.setString(PrefsKeys.companionMood, currentMood.value.name);
      final updated = _lastUpdatedAt;
      if (updated != null) {
        PrefsCache.setInt(
          PrefsKeys.companionMoodUpdatedAtMs,
          updated.millisecondsSinceEpoch,
        );
      }
      PrefsCache.setString(
        PrefsKeys.companionMoodInteractionsDate,
        _interactionsDate,
      );
      PrefsCache.setInt(
        PrefsKeys.companionMoodInteractionsToday,
        _interactionsToday,
      );
    } catch (_) {
      // Prefs unavailable — in-memory state still authoritative.
    }
  }

  // ── Debug / settings readout ─────────────────────────────────────────────

  /// One-line settings/debug readout, e.g. for a debug console.
  String debugReadout() =>
      'mood=${currentMood.value.name} label=${currentMood.value.label} '
      'affectionLevel=$affectionLevel interactionsToday=$interactionsToday '
      'ttsPitch=$ttsPitch ttsRate=$ttsRate '
      'updatedAt=${_lastUpdatedAt?.toIso8601String() ?? 'never'} '
      'hint="${currentMood.value.promptHint}"';
}
