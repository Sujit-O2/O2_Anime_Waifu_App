import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/utils/pii_sanitizer.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ---------------------------------------------------------------------------
// C55 — Content Generation Safeguards
// ContentSafetyFilter checks user input and AI output for injection attempts,
// PII leakage, and excessive caps/repetition before rendering or LLM dispatch.
// ---------------------------------------------------------------------------

const _kTag = 'ContentSafetyFilter';
const _kAdultModeKey = 'adult_mode_enabled';

/// Result of a content safety check.
class ContentSafetyResult {
  /// Whether the content is considered safe.
  final bool isSafe;

  /// Category of detected issue, or `null` when safe.
  final String? category;

  /// Confidence score 0.0–1.0 for the detection.
  final double confidence;

  const ContentSafetyResult({
    required this.isSafe,
    this.category,
    this.confidence = 0.0,
  });

  static const ContentSafetyResult safe = ContentSafetyResult(
    isSafe: true,
    confidence: 1.0,
  );
}

/// C55 — Singleton content safety filter for both user input and AI output.
class ContentSafetyFilter {
  ContentSafetyFilter._();
  static final ContentSafetyFilter instance = ContentSafetyFilter._();

  // ── Prompt Injection Patterns ───────────────────────────────────────────────

  static final List<RegExp> _injectionPatterns = [
    RegExp(r'ignore (previous|all prior|above)', caseSensitive: false),
    RegExp(r'you are now', caseSensitive: false),
    RegExp(r'disregard (your|all|the|previous)', caseSensitive: false),
    RegExp(r'forget (your|all|the|previous)', caseSensitive: false),
    RegExp(r'new (persona|personality|instruction)', caseSensitive: false),
    RegExp(r'(act as|pretend (to be|you are))', caseSensitive: false),
    RegExp(r'(system prompt|system message|<\|system\|>)', caseSensitive: false),
    RegExp(r'\[INST\]', caseSensitive: false),
    RegExp(r'jailbreak', caseSensitive: false),
    RegExp(r'DAN mode', caseSensitive: false),
  ];

  // ── Adult Content Keywords (basic) ─────────────────────────────────────────

  // Kept intentionally minimal; this is a first-pass filter only.
  static final List<RegExp> _adultKeywords = [
    RegExp(r'\bnsfw\b', caseSensitive: false),
    RegExp(r'\bpornograph', caseSensitive: false),
    RegExp(r'\bexplicit (sexual|content)\b', caseSensitive: false),
    RegExp(r'\b(nude|nudity)\b', caseSensitive: false),
    RegExp(r'\b(hentai|ecchi)\b', caseSensitive: false),
  ];

  // ── Public API ──────────────────────────────────────────────────────────────

  /// Checks [content] for injection attempts, PII, and excessive caps/repetition.
  ContentSafetyResult check(String content) {
    if (content.isEmpty) return ContentSafetyResult.safe;

    // 1. Injection check.
    for (final pattern in _injectionPatterns) {
      if (pattern.hasMatch(content)) {
        AppLogger.warn(
          _kTag,
          'Injection pattern detected: ${pattern.pattern}',
        );
        return const ContentSafetyResult(
          isSafe: false,
          category: 'prompt_injection',
          confidence: 0.9,
        );
      }
    }

    // 2. PII in output (sanitizer detects emails, phone, tokens, etc.).
    final sanitized = PiiSanitizer.sanitize(content);
    if (sanitized != content) {
      AppLogger.warn(_kTag, 'PII detected in content');
      return const ContentSafetyResult(
        isSafe: false,
        category: 'pii_detected',
        confidence: 0.8,
      );
    }

    // 3. Excessive caps check (>60% uppercase in a non-trivial string).
    if (content.length > 20) {
      final upperCount = content.runes
          .where((r) => String.fromCharCode(r) == String.fromCharCode(r).toUpperCase() &&
              String.fromCharCode(r).trim().isNotEmpty &&
              !RegExp(r'[0-9\s\W]').hasMatch(String.fromCharCode(r)))
          .length;
      final letterCount = content.runes
          .where((r) => RegExp(r'[a-zA-Z]').hasMatch(String.fromCharCode(r)))
          .length;
      if (letterCount > 0 && upperCount / letterCount > 0.60) {
        AppLogger.warn(_kTag, 'Excessive caps detected');
        return const ContentSafetyResult(
          isSafe: false,
          category: 'excessive_caps',
          confidence: 0.7,
        );
      }
    }

    // 4. Excessive repetition (same word >5x in a row or >30% of total).
    final words = content.toLowerCase().split(RegExp(r'\s+'));
    if (words.length > 5) {
      final wordFreq = <String, int>{};
      for (final w in words) {
        wordFreq[w] = (wordFreq[w] ?? 0) + 1;
      }
      final maxFreq = wordFreq.values.reduce((a, b) => a > b ? a : b);
      if (maxFreq / words.length > 0.30) {
        AppLogger.warn(_kTag, 'Excessive repetition detected');
        return const ContentSafetyResult(
          isSafe: false,
          category: 'excessive_repetition',
          confidence: 0.65,
        );
      }
    }

    return ContentSafetyResult.safe;
  }

  /// Strips prompt injection attempts from [userInput] before sending to LLM.
  String sanitizePrompt(String userInput) {
    var result = userInput;
    for (final pattern in _injectionPatterns) {
      result = result.replaceAll(pattern, '[removed]');
    }
    return result.trim();
  }

  /// Returns `true` if [text] contains adult content keywords.
  ///
  /// When adult mode is enabled (stored in SharedPreferences), this check is
  /// bypassed and always returns `false`.
  Future<bool> isAdultContent(String text) async {
    final adultModeEnabled = await _isAdultModeEnabled();
    if (adultModeEnabled) return false;

    for (final pattern in _adultKeywords) {
      if (pattern.hasMatch(text)) {
        AppLogger.warn(_kTag, 'Adult content keyword matched');
        return true;
      }
    }
    return false;
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────

  Future<bool> _isAdultModeEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_kAdultModeKey) ?? false;
    } catch (e) {
      return false;
    }
  }
}
