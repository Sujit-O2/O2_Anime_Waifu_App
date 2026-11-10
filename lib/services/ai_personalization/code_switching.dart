// lib/services/ai_personalization/code_switching.dart
//
// FEAT-AI-010 — Bilingual Code-Switching (JP honorific blending)
//
// Prompt-level feature, modelled on the MoodStateEngine.promptHint pattern:
// a static, deterministic hint is injected into the system prompt so the
// companion blends Japanese honorifics/particles (Darling, Baka, Senpai,
// Otsukaresama, ne, desu...) naturally when the user leans into anime terms,
// instead of forcing a full language switch.
//
// A small post-processor ([CodeSwitching.ensureHonorifics]) backstops the
// hint: when the user's message used anime terms and the model's reply
// contains no honorific at all, one is appended so the reply still lands in
// the blended register.
//
// Everything here is pure Dart (no I/O except the prefs-backed enabled flag),
// so it is fully unit-testable.

import 'package:anime_waifu/core/cache/prefs_cache.dart';

/// Bilingual code-switching helpers (FEAT-AI-010).
abstract final class CodeSwitching {
  /// Prefs key for the user-facing toggle. Stored as a bool; absent = on.
  static const String enabledKey = 'code_switching_enabled_v1';

  /// Whether code-switching is enabled. Null-safe: an uninitialised prefs
  /// cache (tests, early boot) degrades to "enabled" instead of throwing,
  /// matching the tone-directive contract in SystemPromptBuilder.
  static bool get isEnabled {
    try {
      return PrefsCache.getBool(enabledKey) ?? true;
    } catch (_) {
      return true;
    }
  }

  // ── Honorific lexicon ────────────────────────────────────────────────────

  /// Honorifics / particles the companion may blend in. Kept in one place so
  /// the prompt hint, the detector and the post-processor never disagree.
  static const List<String> honorifics = <String>[
    'Darling',
    'Baka',
    'Senpai',
    'Otsukaresama',
    'ne',
    'desu',
    'Nani',
    'Sugoi',
    'Kawaii',
    'Hmph',
  ];

  /// Words/phrases that signal the user is in an anime register. When any of
  /// these appears in the user's message, the hint (and post-processor)
  /// engage the blended style.
  static const List<String> animeTerms = <String>[
    'anime',
    'manga',
    'senpai',
    'baka',
    'kawaii',
    'sugoi',
    'nani',
    'ne ',
    'desu',
    'otsukaresama',
    'otaku',
    'waifu',
    'husbando',
    'kudasai',
    'arigatou',
    'nihongo',
    'suki',
    'yamete',
    'gomennasai',
  ];

  static final RegExp _wordBoundary = RegExp(r'[a-z0-9]+');

  /// True when [text] contains any known honorific as a whole word.
  static bool containsHonorific(String? text) {
    if (text == null || text.trim().isEmpty) return false;
    final words = _wordBoundary
        .allMatches(text.toLowerCase())
        .map((m) => m.group(0) ?? '')
        .toSet();
    return honorifics.any((h) => words.contains(h.toLowerCase()));
  }

  /// True when [text] uses anime-register terms (the code-switch trigger).
  static bool containsAnimeTerm(String? text) {
    if (text == null || text.trim().isEmpty) return false;
    final lower = text.toLowerCase();
    return animeTerms.any((term) => lower.contains(term));
  }

  /// True when the blended register should engage for this user message:
  /// the user used anime terms or already used an honorific themselves.
  static bool shouldCodeSwitch(String? userMessage) =>
      containsAnimeTerm(userMessage) || containsHonorific(userMessage);

  // ── Prompt hint (MoodStateEngine.promptHint pattern) ─────────────────────

  /// Base hint appended to the system prompt. Always safe to include: it
  /// instructs natural blending without forcing Japanese on every reply.
  static const String promptHint =
      '[Code-switching: blend Japanese honorifics and particles naturally '
      '(Darling, Baka, Senpai, Otsukaresama, ne, desu) when the user leans '
      'into anime terms. Keep the reply mostly in English; sprinkle, do not '
      'switch languages wholesale.]';

  /// Hint for a specific user message. Returns `''` when code-switching is
  /// disabled; a stronger, engage-now hint when the user used anime terms;
  /// otherwise the base [promptHint].
  static String promptHintFor(String? lastUserMessage) {
    if (!isEnabled) return '';
    if (shouldCodeSwitch(lastUserMessage)) {
      return '[Code-switching (engaged): the user is using anime terms — '
          'answer in the blended register, using at least one honorific or '
          'particle (Darling, Senpai, Baka, Otsukaresama, ne, desu). Keep '
          'it light and natural.]';
    }
    return promptHint;
  }

  /// Formats [promptHintFor] for embedding in a prompt template (trailing
  /// newline, or `''` when nothing applies).
  static String promptHintBlock(String? lastUserMessage) {
    final hint = promptHintFor(lastUserMessage);
    return hint.isEmpty ? '' : '$hint\n';
  }

  // ── Post-processor ───────────────────────────────────────────────────────

  /// Ensures the reply carries an honorific when the user used anime terms.
  ///
  /// * Disabled, empty reply, or no anime terms in [userMessage] → returned
  ///   unchanged.
  /// * Reply already contains an honorific → returned unchanged.
  /// * Otherwise a gentle honorific is appended (before trailing sentence
  ///   punctuation) so the blended register is preserved without rewriting
  ///   the model's sentence.
  static String ensureHonorifics(String reply, {String? userMessage}) {
    if (!isEnabled) return reply;
    if (reply.trim().isEmpty) return reply;
    if (!shouldCodeSwitch(userMessage)) return reply;
    if (containsHonorific(reply)) return reply;
    final honorific = _pickHonorific(userMessage);
    return _appendHonorific(reply.trim(), honorific);
  }

  static String _pickHonorific(String? userMessage) {
    final lower = (userMessage ?? '').toLowerCase();
    if (lower.contains('senpai')) return 'Senpai';
    if (lower.contains('baka')) return 'Baka';
    if (lower.contains('otsukaresama')) return 'Otsukaresama';
    return 'Darling';
  }

  static String _appendHonorific(String reply, String honorific) {
    // Keep sentence punctuation last: "You did it." -> "You did it, Darling."
    final trailing = RegExp(r'[.!?~…]+$').firstMatch(reply);
    final mark = trailing?.group(0);
    if (trailing != null && mark != null) {
      final core = reply.substring(0, trailing.start);
      return '$core, $honorific$mark';
    }
    return '$reply, $honorific~';
  }
}
