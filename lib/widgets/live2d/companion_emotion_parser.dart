/// Companion Emotion Parser
///
/// Parses bracketed emotion tags from LLM responses (e.g. `[happy] Good morning!`),
/// strips them so TTS speaks clean dialogue, and extracts the target emotion for
/// Live2D avatar parameter morphing.
library;

/// Emotion parse result with clean speech text and detected emotion tag.
class ParsedEmotion {
  final String emotion;
  final String cleanText;

  const ParsedEmotion({
    required this.emotion,
    required this.cleanText,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ParsedEmotion &&
          runtimeType == other.runtimeType &&
          emotion == other.emotion &&
          cleanText == other.cleanText;

  @override
  int get hashCode => Object.hash(emotion, cleanText);

  @override
  String toString() =>
      'ParsedEmotion(emotion: $emotion, cleanText: "$cleanText")';
}

/// Parses emotion tags emitted by LLM and cleans text for TTS and UI.
class CompanionEmotionParser {
  const CompanionEmotionParser._();

  static final RegExp _leadingTagRegex = RegExp(
    r'^\[(happy|blush|smug|pout|surprised|neutral|wink|love|sleepy|angry)\]\s*',
    caseSensitive: false,
  );

  static final RegExp _inlineTagRegex = RegExp(
    r'\[(happy|blush|smug|pout|surprised|neutral|wink|love|sleepy|angry)\]',
    caseSensitive: false,
  );

  /// Parse [rawText] into clean speech text and a recognized emotion key.
  static ParsedEmotion parse(String rawText) {
    final trimmed = rawText.trim();
    if (trimmed.isEmpty) {
      return const ParsedEmotion(emotion: 'neutral', cleanText: '');
    }

    // 1. Check for leading tag: [happy] Good morning!
    final leadingMatch = _leadingTagRegex.firstMatch(trimmed);
    if (leadingMatch != null) {
      final emotion = leadingMatch.group(1)!.toLowerCase();
      final cleanText = trimmed.substring(leadingMatch.end).trim();
      return ParsedEmotion(emotion: emotion, cleanText: cleanText);
    }

    // 2. Check for inline tag within first 35 chars: "Oh [blush] really?"
    final inlineMatch = _inlineTagRegex.firstMatch(trimmed);
    if (inlineMatch != null && inlineMatch.start < 35) {
      final emotion = inlineMatch.group(1)!.toLowerCase();
      final cleanText = trimmed
          .replaceAll(_inlineTagRegex, '')
          .replaceAll(RegExp(r'\s{2,}'), ' ')
          .trim();
      return ParsedEmotion(emotion: emotion, cleanText: cleanText);
    }

    // 3. Conversational heuristic fallback if model omitted explicit tags
    final lower = trimmed.toLowerCase();
    if (lower.contains('blush') ||
        lower.contains('hehe') ||
        lower.contains('darling') ||
        lower.contains('flustered') ||
        lower.contains('❤️')) {
      return ParsedEmotion(emotion: 'blush', cleanText: trimmed);
    }
    if (lower.contains('happy') ||
        lower.contains('glad') ||
        lower.contains('yay') ||
        lower.contains('great to see') ||
        lower.contains('wonderful')) {
      return ParsedEmotion(emotion: 'happy', cleanText: trimmed);
    }
    if (lower.contains('pout') ||
        lower.contains('hmph') ||
        lower.contains('b-baka') ||
        lower.contains('meanie')) {
      return ParsedEmotion(emotion: 'pout', cleanText: trimmed);
    }
    if (lower.contains('wow') ||
        lower.contains('really?!') ||
        lower.contains('what?!') ||
        lower.contains('oh my goodness')) {
      return ParsedEmotion(emotion: 'surprised', cleanText: trimmed);
    }
    if (lower.contains('fufu') ||
        lower.contains('of course') ||
        lower.contains('obviously') ||
        lower.contains('heh')) {
      return ParsedEmotion(emotion: 'smug', cleanText: trimmed);
    }
    if (lower.contains('wink') || lower.contains('~*') || lower.contains('😉')) {
      return ParsedEmotion(emotion: 'wink', cleanText: trimmed);
    }
    if (lower.contains('love you') || lower.contains('sweetheart')) {
      return ParsedEmotion(emotion: 'love', cleanText: trimmed);
    }

    return ParsedEmotion(emotion: 'neutral', cleanText: trimmed);
  }
}
