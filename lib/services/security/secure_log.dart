import 'package:anime_waifu/utils/pii_sanitizer.dart';

/// AO9 — Insecure local log display + AO10 — never log keys.
///
/// Single choke-point for log redaction. [redact] strips PII/secrets before
/// anything reaches `AppLog`, Crashlytics, or the in-app log viewer, so
/// shoulder-surfing the viewer never exposes keys. Also collapses
/// `key=...` / `api_key...` assignments that [PiiSanitizer] patterns miss.
abstract final class SecureLog {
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

  /// Presence-only check for the "key missing" path (AO10): log whether a
  /// key is set without ever printing its value.
  static String presence(String? value) =>
      (value == null || value.isEmpty) ? 'missing' : 'set(len=${value.length})';
}
