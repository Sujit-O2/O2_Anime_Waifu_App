class PiiSanitizer {
  PiiSanitizer._();

  // AO6/AO7/AO8: scrub emails, phones, tokens before Crashlytics/local logs.
  static final RegExp _emailRegex = RegExp(
    r'[a-zA-Z0-9_.+-]+@[a-zA-Z0-9-]+\.[a-zA-Z0-9-.]+',
  );
  static final RegExp _phoneRegex = RegExp(
    r'\b(?:\+?\d{1,3}[-.\s]?)?\(?\d{3}\)?[-.\s]?\d{3}[-.\s]?\d{4}\b',
  );
  static final RegExp _bearerRegex = RegExp(
    r'Bearer\s+[A-Za-z0-9\-\._~\+\/]+=*',
  );
  static final RegExp _skRegex = RegExp(r'sk-(?:proj-)?[a-zA-Z0-9_\-]+');
  // AO6-AO8 extended: Brevo/AWS/JWT/generic key=value + paths.
  static final RegExp _xkeysibRegex = RegExp(r'xkeysib-[A-Za-z0-9_\-]+');
  static final RegExp _akiaRegex = RegExp(r'AKIA[0-9A-Z]{16}');
  static final RegExp _jwtRegex = RegExp(
    r'eyJ[A-Za-z0-9_\-]{5,}\.[A-Za-z0-9_\-]{5,}\.[A-Za-z0-9_\-\.]{5,}',
  );
  static final RegExp _pathRegex = RegExp(
    r'/(?:data|storage|Users|home)[^\s"'
    "'"
    r']*',
  );
  static final RegExp _kvSecretRegex = RegExp(
    r'''\b(api[_-]?key|secret|token|passwd|password)\b\s*[:=]\s*\S+''',
    caseSensitive: false,
  );

  /// Sanitizes a string by redacting emails, phone numbers, and API tokens.
  /// AO6-AO8: also redacts Brevo/AWS/JWT secrets, key=value assignments, and
  /// local file paths before Crashlytics/local log capture.
  static String sanitize(String input) {
    if (input.isEmpty) return input;

    String sanitized = input;

    // Redact Emails
    sanitized = sanitized.replaceAllMapped(
      _emailRegex,
      (match) => '[REDACTED_EMAIL]',
    );

    // Redact Phone Numbers
    sanitized = sanitized.replaceAllMapped(
      _phoneRegex,
      (match) => '[REDACTED_PHONE]',
    );

    // Redact Bearer Tokens
    sanitized = sanitized.replaceAllMapped(
      _bearerRegex,
      (match) => 'Bearer [REDACTED_TOKEN]',
    );

    // Redact specific API keys like OpenAI sk-***
    sanitized = sanitized.replaceAllMapped(
      _skRegex,
      (match) => 'sk-[REDACTED_KEY]',
    );

    // AO6-AO8 extended redactions (Crashlytics + local path/error hygiene).
    sanitized = sanitized.replaceAllMapped(
      _xkeysibRegex,
      (match) => 'xkeysib-[REDACTED_KEY]',
    );
    sanitized = sanitized.replaceAllMapped(
      _akiaRegex,
      (match) => 'AKIA[REDACTED]',
    );
    sanitized = sanitized.replaceAllMapped(
      _jwtRegex,
      (match) => 'eyJ.[REDACTED_JWT]',
    );
    sanitized = sanitized.replaceAllMapped(
      _pathRegex,
      (match) => '[REDACTED_PATH]',
    );
    sanitized = sanitized.replaceAllMapped(
      _kvSecretRegex,
      (match) => '${match.group(1)}=[REDACTED]',
    );

    return sanitized;
  }
}
