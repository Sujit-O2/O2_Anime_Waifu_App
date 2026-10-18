import 'package:anime_waifu/utils/pii_sanitizer.dart';

/// AO9 — Insecure local log display + AO10 — never log keys.
///
/// Single choke-point for log redaction. [redact] strips PII/secrets before
/// anything reaches `AppLog`, Crashlytics, or the in-app log viewer, so
/// shoulder-surfing the viewer never exposes keys. Also collapses
/// `key=...` / `api_key...` assignments that [PiiSanitizer] patterns miss.
abstract final class SecureLog {
  static const Set<String> _sensitiveFieldMarkers = <String>{
    'address',
    'apikey',
    'authorization',
    'accesskey',
    'body',
    'content',
    'email',
    'input',
    'location',
    'message',
    'password',
    'phone',
    'preview',
    'prompt',
    'question',
    'query',
    'response',
    'secret',
    'stack',
    'text',
    'token',
    'transcript',
    'utterance',
    'uid',
    'userid',
  };

  static final RegExp _genericKeyValue = RegExp(
    r'''(api[_-]?key|apikey|secret|token|bearer|passwd|password|xkeysib|sk-proj|authorization)\s*[:=]\s*\S+''',
    caseSensitive: false,
  );

  /// Redact PII + secret assignments. Safe to call twice (idempotent).
  static String redact(String input) {
    if (input.isEmpty) return input;
    var out = PiiSanitizer.sanitize(input);
    out = out.replaceAllMapped(
      _genericKeyValue,
      (m) => '${m.group(1)}=[REDACTED]',
    );
    return out;
  }

  /// Removes fields that commonly carry user content or identity, then
  /// redacts and bounds every remaining value before it enters diagnostics.
  static Map<String, Object?> redactFields(Map<String, Object?> fields) {
    final safe = <String, Object?>{};
    for (final entry in fields.entries) {
      final key = entry.key;
      final normalizedKey = key.toLowerCase().replaceAll(
        RegExp(r'[^a-z0-9]'),
        '',
      );
      if (_sensitiveFieldMarkers.any(normalizedKey.contains)) continue;
      safe[_bounded(redact(key), 80)] = _redactValue(entry.value, 0);
      if (safe.length >= 32) break;
    }
    return Map<String, Object?>.unmodifiable(safe);
  }

  static Object? _redactValue(Object? value, int depth) {
    if (value == null || value is bool || value is num) return value;
    if (depth >= 3) return '[TRUNCATED]';
    if (value is String) return _bounded(redact(value), 512);
    if (value is Map) {
      final nested = <String, Object?>{};
      for (final entry in value.entries.take(32)) {
        if (entry.key is String) {
          nested[entry.key as String] = _redactValue(entry.value, depth + 1);
        }
      }
      return redactFields(nested);
    }
    if (value is Iterable) {
      return value
          .take(20)
          .map((item) => _redactValue(item, depth + 1))
          .toList(growable: false);
    }
    return _bounded(redact(value.toString()), 512);
  }

  static String _bounded(String value, int limit) => value.length <= limit
      ? value
      : '${value.substring(0, limit)}[TRUNCATED]';

  /// Presence-only check for the "key missing" path (AO10): log whether a
  /// key is set without ever printing its value.
  static String presence(String? value) =>
      (value == null || value.isEmpty) ? 'missing' : 'set(len=${value.length})';
}
