// ---------------------------------------------------------------------------
// C54 — AI Model Output Reliability
// ResponseValidator validates and sanitizes LLM responses before they reach
// the UI or downstream consumers.
// ---------------------------------------------------------------------------

/// The result of validating an LLM response string.
class ValidationResult {
  /// Whether the response passed all checks.
  final bool isValid;

  /// Human-readable list of issues found (empty when [isValid] is true).
  final List<String> issues;

  /// The sanitized version of the original response.
  final String sanitized;

  const ValidationResult({
    required this.isValid,
    required this.issues,
    required this.sanitized,
  });
}

/// C54 — Validates and sanitizes LLM response text before display or further
/// processing.
class ResponseValidator {
  const ResponseValidator();

  // ── Constants ──────────────────────────────────────────────────────────────

  static const int _minLength = 10;
  static const int _maxLength = 8000;

  // Patterns that suggest raw JSON leaked into the response.
  static final RegExp _rawJsonPattern = RegExp(
    r'^\s*\{.*"[a-zA-Z_]+"\s*:',
    dotAll: true,
  );

  // Common system-prompt fragment indicators.
  static final List<RegExp> _systemFragments = [
    RegExp(r'<\|system\|>', caseSensitive: false),
    RegExp(r'\[INST\]', caseSensitive: false),
    RegExp(r'\[\/INST\]', caseSensitive: false),
    RegExp(r'<\|im_start\|>system', caseSensitive: false),
    RegExp(r'<\|im_end\|>', caseSensitive: false),
    RegExp(r'You are a helpful', caseSensitive: false),
    RegExp(r'### System:', caseSensitive: false),
    RegExp(r'<<SYS>>', caseSensitive: false),
  ];

  // AI refusal signal phrases.
  static final List<RegExp> _refusalPatterns = [
    RegExp(r"I('m| am) (unable|not able) to", caseSensitive: false),
    RegExp(r"I (can't|cannot) (help|assist|provide)", caseSensitive: false),
    RegExp(r"I (don't|do not) have (the ability|access)", caseSensitive: false),
    RegExp(
      r"(sorry|apologies),? (but )?I (can|will)('t|not)",
      caseSensitive: false,
    ),
    RegExp(r'that (is|falls) (outside|beyond) (my|what)', caseSensitive: false),
    RegExp(r'I must (decline|refuse)', caseSensitive: false),
  ];

  // ── Public API ──────────────────────────────────────────────────────────────

  /// Validates [response] and returns a [ValidationResult].
  ValidationResult validate(String response) {
    final issues = <String>[];

    if (response.isEmpty) {
      issues.add('Response is empty');
      return ValidationResult(
        isValid: false,
        issues: issues,
        sanitized: '',
      );
    }

    if (response.trim().isEmpty) {
      issues.add('Response is pure whitespace');
      return ValidationResult(
        isValid: false,
        issues: issues,
        sanitized: '',
      );
    }

    if (response.trim().length < _minLength) {
      issues.add(
        'Response is too short (${response.trim().length} < $_minLength chars)',
      );
    }

    if (response.length > _maxLength) {
      issues.add('Response exceeds max length ($maxLength chars)');
    }

    if (_rawJsonPattern.hasMatch(response.trim())) {
      issues.add('Raw JSON detected in response');
    }

    for (final pattern in _systemFragments) {
      if (pattern.hasMatch(response)) {
        issues.add('System prompt fragment detected: ${pattern.pattern}');
        break;
      }
    }

    final clean = sanitize(response);

    return ValidationResult(
      isValid: issues.isEmpty,
      issues: issues,
      sanitized: clean,
    );
  }

  /// Strips markdown code fences (``` blocks) from the response and trims
  /// leading/trailing whitespace.
  String sanitize(String response) {
    var result = response;

    // Remove markdown code fences: ```lang\n...\n``` or plain ```...```.
    result = result.replaceAllMapped(
      RegExp(r'```[a-zA-Z]*\n?([\s\S]*?)```', multiLine: true),
      (m) => m.group(1)?.trim() ?? '',
    );

    // Remove inline code backticks that wrap entire response.
    if (result.startsWith('`') && result.endsWith('`')) {
      result = result.substring(1, result.length - 1);
    }

    return result.trim();
  }

  /// Returns `true` if [response] matches known AI refusal patterns.
  bool isRefusal(String response) {
    for (final pattern in _refusalPatterns) {
      if (pattern.hasMatch(response)) return true;
    }
    return false;
  }

  static int get maxLength => _maxLength;
}
