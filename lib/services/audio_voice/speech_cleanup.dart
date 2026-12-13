/// Pure post-processor for speech-to-text transcripts (FEAT-VOX-008).
///
/// No I/O, no Flutter dependencies — safe to unit-test and to call from
/// any STT path (on-device speech_to_text, Gladia, Whisper).
///
/// Pipeline (order matters):
///  1. Trim + collapse whitespace.
///  2. Remove filler words (um, uh, hmm, like-as-filler).
///  3. Collapse immediately repeated words ("the the" → "the").
///  4. Normalize anime names (zero two → Zero Two, rem → Rem, ...).
///     "darling" is intentionally left untouched (lowercase pet name).
///  5. Insert sentence punctuation after cue phrases and ensure a
///     terminating punctuation mark; capitalize the first letter.
class SpeechCleanup {
  const SpeechCleanup._();

  /// Filler tokens removed wherever they appear as a standalone word.
  static const Set<String> _fillers = {
    'um',
    'uh',
    'umm',
    'uhm',
    'hmm',
    'hmmm',
    'erm',
    'ah',
    'eh',
  };

  /// Words that, when preceded by a pronoun/verb, are *not* fillers.
  /// Kept so "i like rem" is not mangled to "i rem".
  static const Set<String> _likeKeepPrecededBy = {
    'i',
    'you',
    'we',
    'they',
    'he',
    'she',
    'do',
    'does',
    'did',
    'would',
    'could',
    'should',
    'really',
    "don't",
    'dont',
    'very',
    'so',
  };

  /// Cue phrases that end a sentence in dictated speech.
  /// Insertion happens *before* the cue when it starts a new clause and
  /// the preceding text does not already end with punctuation.
  static const List<String> _cuePhrases = [
    'and then',
    'but then',
    'so then',
    'first',
    'second',
    'third',
    'finally',
    'next',
    'also',
    'because',
    'actually',
    'wait',
    'then',
    'so',
    'but',
  ];

  /// Canonical anime-name replacements (case-insensitive, whole words).
  /// Longer keys must come first so "zero two" wins over any single word.
  static const Map<String, String> _animeNames = {
    'zero two': 'Zero Two',
    'zero-two': 'Zero Two',
    'zerotwo': 'Zero Two',
    'rem': 'Rem',
    'mikasa': 'Mikasa',
    'celty': 'Celty',
    // 'darling' intentionally absent — it stays as-is.
  };

  /// Removes emoji and other non-text Unicode symbols so STT transcripts
  /// that accidentally contain emoji characters (e.g. from contact names or
  /// OS injection) never get read aloud or sent as chat text.
  ///
  /// Covers the full Unicode ranges used for emoji:
  ///   U+2600–U+27BF  Miscellaneous Symbols / Dingbats
  ///   U+1F300–U+1FAFF Supplementary Multilingual Plane emoji blocks
  ///   U+FE00–U+FE0F  Variation Selectors (emoji presentation modifiers)
  ///   U+200D         Zero Width Joiner (used in emoji sequences)
  static final RegExp _emojiPattern = RegExp(
    r'[\u{2600}-\u{27BF}'
    r'\u{1F300}-\u{1FAFF}'
    r'\u{FE00}-\u{FE0F}'
    r'\u{200D}]+',
    unicode: true,
  );

  /// Clean [input]; returns '' for empty/whitespace-only input.
  static String clean(String input) {
    var text = input.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (text.isEmpty) return '';

    // Strip emoji/symbols before any other processing so they cannot
    // reach the filler or punctuation steps as stray characters.
    text = text.replaceAll(_emojiPattern, '').trim();
    if (text.isEmpty) return '';

    text = _removeFillers(text);
    text = _collapseRepeats(text);
    text = _normalizeAnimeNames(text);
    text = _insertPunctuation(text);
    text = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.isEmpty) return '';

    // Capitalize first alphabetic character (only if lowercase).
    text = text.replaceFirstMapped(
      RegExp(r'^[a-z]'),
      (m) => m.group(0)?.toUpperCase() ?? '',
    );
    return text;
  }

  // ── Steps ────────────────────────────────────────────────────────────────

  static String _removeFillers(String text) {
    final tokens = text.split(' ');
    final kept = <String>[];
    String? prevLower;
    for (var i = 0; i < tokens.length; i++) {
      final raw = tokens[i];
      final lower = raw.toLowerCase().replaceAll(RegExp(r'^[^a-z]+|[^a-z]+$'), '');
      if (_fillers.contains(lower)) continue;
      if (lower == 'like') {
        // Keep "i like X" / "do you like X" (verb use); drop filler "like".
        if (prevLower != null && _likeKeepPrecededBy.contains(prevLower)) {
          kept.add(raw);
        } else if (i == 0 || kept.isEmpty) {
          continue; // sentence-initial filler
        } else {
          // Mid-sentence filler when followed by a pronoun/article or at end.
          final nextLower = i + 1 < tokens.length
              ? tokens[i + 1]
                    .toLowerCase()
                    .replaceAll(RegExp(r'^[^a-z]+|[^a-z]+$'), '')
              : '';
          if (nextLower.isEmpty ||
              {'i', 'you', 'we', 'the', 'a', 'an', 'it', 'that', 'this'}
                  .contains(nextLower)) {
            continue;
          }
          kept.add(raw);
        }
      } else {
        kept.add(raw);
      }
      prevLower = lower;
    }
    return kept.join(' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static String _collapseRepeats(String text) {
    final tokens = text.split(' ');
    if (tokens.isEmpty) return text;
    final out = <String>[tokens.first];
    for (var i = 1; i < tokens.length; i++) {
      final prev = out.last.toLowerCase().replaceAll(
            RegExp(r'[^a-z0-9]+$'),
            '',
          );
      final cur = tokens[i].toLowerCase().replaceAll(
            RegExp(r'[^a-z0-9]+$'),
            '',
          );
      if (prev.isNotEmpty && prev == cur) continue;
      out.add(tokens[i]);
    }
    return out.join(' ');
  }

  static String _normalizeAnimeNames(String text) {
    var out = text;
    // Sort by length desc so multi-word names match first.
    final keys = _animeNames.keys.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    for (final key in keys) {
      final replacement = _animeNames[key];
      if (replacement == null) continue;
      final pattern = RegExp(
        r'\b' + RegExp.escape(key).replaceAll(r'\ ', r'\s+') + r'\b',
        caseSensitive: false,
      );
      out = out.replaceAll(pattern, replacement);
    }
    return out;
  }

  static String _insertPunctuation(String text) {
    var out = text.trim();
    if (out.isEmpty) return out;

    // Single pass: when a cue phrase starts at token i and the output so
    // far does not end with punctuation, insert '.' before it and consume
    // the whole cue so shorter sub-cues ("then" in "and then") don't
    // double-split.
    final tokens = out.split(' ');
    final lowerTokens = tokens
        .map((t) => t.toLowerCase().replaceAll(RegExp(r'^[^a-z]+|[^a-z]+$'), ''))
        .toList();
    final cuesByLen = _cuePhrases.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    final cueWords = cuesByLen.map((c) => c.split(' ')).toList();

    final result = <String>[];
    var i = 0;
    while (i < tokens.length) {
      var consumed = 0;
      if (result.isNotEmpty &&
          !RegExp(r'[.!?]$').hasMatch(result.last)) {
        for (final cue in cueWords) {
          if (i + cue.length <= tokens.length &&
              lowerTokens.sublist(i, i + cue.length).join(' ') ==
                  cue.join(' ')) {
            consumed = cue.length;
            break;
          }
        }
      }
      if (consumed > 0) {
        result[result.length - 1] = '${result.last}.';
        for (var k = 0; k < consumed; k++) {
          result.add(tokens[i + k]);
        }
        i += consumed;
      } else {
        result.add(tokens[i]);
        i++;
      }
    }
    out = result.join(' ');

    // Ensure terminating punctuation.
    if (!RegExp(r'[.!?]$').hasMatch(out)) {
      out = RegExp(r'^\s*(what|why|when|where|who|how|are|is|do|does|did|can|could|would|will)\b',
                  caseSensitive: false)
              .hasMatch(out)
          ? '$out?'
          : '$out.';
    }
    out = out.replaceAll(RegExp(r'\.\s*\.'), '.');
    out = out.replaceAll(RegExp(r'\s+([.!?,])'), r'$1');
    return out.trim();
  }
}
