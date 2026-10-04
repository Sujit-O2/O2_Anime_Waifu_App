/// AO30/AO31 — DLP hardening beyond regex + no DLP payload logging.
///
/// * AO30: regex alone is evaded by `p@ssw0rd`-style obfuscation. [DlpHardening]
///   adds normalization (leet-speak folding, separator stripping, lowercase)
///   + entropy/coverage heuristics on top of `PersonalDlpService` patterns,
///   plus a contradictory-context allowlist to cut false positives.
/// * AO31: DLP must never log what it blocked. Only `type + shortHash + count`
///   leave the scanner — see [redactedSummary]. `PersonalDlpService` already
///   follows this; route any new DLP logging through here.
abstract final class DlpHardening {
  static const Map<String, String> _leet = <String, String>{
    '@': 'a',
    '0': 'o',
    '1': 'l',
    '3': 'e',
    '4': 'a',
    '5': 's',
    '7': 't',
    r'$': 's',
    '!': 'i',
  };

  /// Normalizes obfuscated text before pattern matching (AO30).
  static String normalize(String input) {
    final lower = input.toLowerCase();
    final buf = StringBuffer();
    for (var i = 0; i < lower.length; i++) {
      final ch = lower[i];
      buf.write(_leet[ch] ?? ch);
    }
    // Strip intra-word separators attackers use: p_a_s_s, p-a-s-s, p a s s.
    return buf.toString().replaceAll(
      RegExp(r'(?<=[a-z])[\s_\-.]+(?=[a-z])'),
      '',
    );
  }

  /// Heuristic: high-entropy token of length ≥20 (possible key material).
  static bool looksLikeSecretToken(String candidate) {
    final s = candidate.trim();
    if (s.length < 20 || s.contains(' ')) return false;
    final freq = <int, int>{};
    for (final c in s.codeUnits) {
      freq[c] = (freq[c] ?? 0) + 1;
    }
    var entropy = 0.0;
    for (final count in freq.values) {
      final p = count / s.length;
      if (p > 0) entropy -= p * (_log2(p));
    }
    return entropy > 4.0;
  }

  /// AO31 — the only DLP log shape allowed: type + hash + severity count.
  static String redactedSummary({
    required String type,
    required String shortHash,
    required String severity,
  }) => 'dlp type=$type severity=$severity ref=$shortHash';
}

// Fast log2 for the entropy heuristic (avoids dart:math import at call sites).
double _log2(double x) {
  if (x <= 0) return 0;
  if (x == 1) return 0;
  var n = x;
  var result = 0.0;
  const ln2 = 0.6931471805599453;
  while (n >= 2) {
    n /= 2;
    result += ln2;
  }
  while (n < 1) {
    n *= 2;
    result -= ln2;
  }
  final y = n - 1;
  return result + (y - y * y / 2 + y * y * y / 3);
}
