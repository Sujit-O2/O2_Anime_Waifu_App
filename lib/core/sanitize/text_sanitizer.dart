/// AL2 + AL17 — Global text sanitization for Firestore writes and LLM prompts.
///
/// Prevents stored-XSS in the web companion (AL2) and control-character /
/// prompt-injection attacks on the system prompt (AL17).
///
/// Rules:
/// * Strip HTML tags unless [allowBasicFormatting] is set (then only a small
///   allow-list of `<b> <i> <em> <strong> <code>` survives, attributes dropped).
/// * Strip C0/C1 control characters (except `\n`, `\t`) — AL17.
/// * Trim, collapse whitespace runs, enforce [maxLength].
library;

/// Global text sanitization utilities (AL2 Firestore XSS, AL17 prompt safety).
abstract final class TextSanitizer {
  /// Hard ceiling applied when callers pass no explicit limit.
  static const int defaultMaxLength = 4000;

  /// Matches any HTML/XML tag.
  static final RegExp _tagRegExp = RegExp(r'<[^>]*>', multiLine: true);

  /// C0 controls + DEL + C1 controls, except `\n` (0x0A) and `\t` (0x09).
  static final RegExp _controlCharsRegExp = RegExp(
    r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F-\x9F]',
  );

  static const _allowedTags = <String>{'b', 'i', 'em', 'strong', 'code'};

  /// Strips HTML tags while keeping inner text.
  static String stripHtml(String input) => input.replaceAll(_tagRegExp, '');

  /// Strips control characters that break Firestore indexing, JSON
  /// encoding, or LLM prompts (AL17). Preserves `\n` and `\t`.
  static String stripControlChars(String input) =>
      input.replaceAll(_controlCharsRegExp, '');

  /// Sanitizes free-form user text before a Firestore write (AL2).
  ///
  /// When [allowBasicFormatting] is true, a tiny allow-list of formatting
  /// tags is preserved (attributes are always dropped); otherwise every
  /// `<...>` sequence is removed.
  static String sanitizeForFirestore(
    String input, {
    int maxLength = defaultMaxLength,
    bool allowBasicFormatting = false,
  }) {
    var out = stripControlChars(input);
    if (allowBasicFormatting) {
      out = _keepBasicFormatting(out);
    } else {
      out = stripHtml(out);
    }
    out = _collapseWhitespace(out).trim();
    if (out.length > maxLength) out = out.substring(0, maxLength);
    return out;
  }

  /// Sanitizes user text before it is interpolated into an LLM system/user
  /// prompt (AL17): full tag strip + control strip + delimiters that could
  /// break out of prompt framing (` ``` `, `"""`).
  static String sanitizeForPrompt(
    String input, {
    int maxLength = defaultMaxLength,
  }) {
    var out = sanitizeForFirestore(input, maxLength: maxLength);
    out = out.replaceAll('```', "'''").replaceAll('"""', "'''");
    return out;
  }

  /// Sanitizes every [String] value of a map before a Firestore write.
  static Map<String, dynamic> sanitizeMapForFirestore(
    Map<String, dynamic> data, {
    int maxLength = defaultMaxLength,
  }) {
    return data.map((key, value) {
      if (value is String) {
        return MapEntry(key, sanitizeForFirestore(value, maxLength: maxLength));
      }
      if (value is Map<String, dynamic>) {
        return MapEntry(
          key,
          sanitizeMapForFirestore(value, maxLength: maxLength),
        );
      }
      return MapEntry(key, value);
    });
  }

  static String _keepBasicFormatting(String input) {
    return input.replaceAllMapped(_tagRegExp, (match) {
      final tag = match.group(0) ?? '';
      final nameMatch = RegExp(r'</?([a-zA-Z]+)').firstMatch(tag);
      final name = nameMatch?.group(1)?.toLowerCase() ?? '';
      if (!_allowedTags.contains(name)) return '';
      return tag.startsWith('</') ? '</$name>' : '<$name>';
    });
  }

  static String _collapseWhitespace(String input) => input
      .replaceAll(RegExp(r'[ \t]+\n'), '\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n');
}

/// Convenience extension: `'hi <b>x</b>'.sanitizedForFirestore`.
extension SanitizedString on String {
  /// See [TextSanitizer.sanitizeForFirestore] (AL2).
  String get sanitizedForFirestore => TextSanitizer.sanitizeForFirestore(this);

  /// See [TextSanitizer.sanitizeForPrompt] (AL17).
  String get sanitizedForPrompt => TextSanitizer.sanitizeForPrompt(this);
}
