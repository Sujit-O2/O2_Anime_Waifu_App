// ---------------------------------------------------------------------------
// C54 / AI-012 — ResponseGate: wire the previously-orphaned ResponseValidator
// into one thin, documented service that classifies a raw LLM completion and
// produces honest fallbacks.
//
// `emptyContent`   — HTTP 200 but the provider returned no text (or only
//                    whitespace). The API layer still returns its sentinel
//                    string for call-site compatibility; the gate makes that
//                    path *recorded and named* instead of silent.
// `tooShort`       — text present but suspiciously short (or too long).
// `promptLeak`     — system-prompt fragments or raw JSON leaked into the body.
// `refusal`        — known AI refusal phrasing (the model declined).
// `ok`             — none of the above.
// ---------------------------------------------------------------------------

import 'package:anime_waifu/services/ai/response_validator.dart';

enum ResponseGateKind { emptyContent, tooShort, promptLeak, refusal, ok }

/// Verdict produced by [ResponseGate.classify].
class ResponseGateVerdict {
  const ResponseGateVerdict({
    required this.kind,
    required this.issues,
    required this.sanitized,
  });

  final ResponseGateKind kind;

  /// Validation issues from the underlying [ResponseValidator] (empty for ok).
  final List<String> issues;

  /// Sanitized text (code fences stripped), as produced by the validator.
  final String sanitized;

  bool get isOk => kind == ResponseGateKind.ok;
}

/// Thin classification wrapper around [ResponseValidator].
class ResponseGate {
  const ResponseGate();

  /// Sentinel returned by the API layer when the model produced no text.
  /// It is an *absence of a model answer*, never a real reply — callers
  /// should treat it as an error state, not display it as one.
  static const String emptyResponseSentinel = 'No response';

  static const ResponseValidator _validator = ResponseValidator();

  /// Classify [response] into a [ResponseGateVerdict].
  ///
  /// Classification is deterministic: a pure function of the input string.
  ResponseGateVerdict classify(String response) {
    if (response.isEmpty || response.trim().isEmpty) {
      return const ResponseGateVerdict(
        kind: ResponseGateKind.emptyContent,
        issues: <String>['Response is empty or whitespace'],
        sanitized: '',
      );
    }

    final result = _validator.validate(response);

    final leaks = result.issues.any(
      (i) => i.contains('System prompt fragment') || i.contains('Raw JSON'),
    );
    if (leaks) {
      return ResponseGateVerdict(
        kind: ResponseGateKind.promptLeak,
        issues: List.unmodifiable(result.issues),
        sanitized: result.sanitized,
      );
    }

    if (_validator.isRefusal(response)) {
      return ResponseGateVerdict(
        kind: ResponseGateKind.refusal,
        issues: List.unmodifiable(result.issues),
        sanitized: result.sanitized,
      );
    }

    if (result.issues.isNotEmpty) {
      // The remaining validator issues are length problems (too short /
      // too long) — surfaced under the coarse `tooShort` bucket.
      return ResponseGateVerdict(
        kind: ResponseGateKind.tooShort,
        issues: List.unmodifiable(result.issues),
        sanitized: result.sanitized,
      );
    }

    return ResponseGateVerdict(
      kind: ResponseGateKind.ok,
      issues: const <String>[],
      sanitized: result.sanitized,
    );
  }

  /// Honest fallback text for a failed/held-back completion. Returns a
  /// message that does not pretend the model said anything; [hint] carries
  /// the machine-readable cause so callers can log it alongside.
  String honestFallback(String hint) {
    const usableHint = 'the completion was unusable';
    final resolved = hint.trim().isEmpty ? usableHint : hint.trim();
    return 'The model did not return a usable reply ($resolved). '
        'Nothing was fabricated in its place — say that honestly.';
  }
}
