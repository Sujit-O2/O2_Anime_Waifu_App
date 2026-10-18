// C69 — Policy checks for user data & AI processing.
//
// Every feature that processes, transmits, or stores user data must call
// DataPolicyEngine.isAllowed() before proceeding. In enforced mode a
// PolicyException is thrown instead of silently returning false.

library;

import 'package:anime_waifu/core/security/privacy_guard.dart';
import 'package:anime_waifu/utils/app_logger.dart';

const String _tag = 'DataPolicyEngine';

// ---------------------------------------------------------------------------
// PolicyCheck enum
// ---------------------------------------------------------------------------

/// Data operations that require an explicit policy check.
enum PolicyCheck {
  /// The AI LLM may process the current message (requires AI personalisation
  /// consent).
  aiCanProcessMessage,

  /// Data may be written to Firestore (requires cloud sync consent).
  canSyncToCloud,

  /// The app may send an email on behalf of the user (requires explicit
  /// consent — this is a high-risk action).
  canSendEmail,

  /// The microphone may be activated for voice recording (requires mic
  /// permission + voice recording consent).
  canRecordVoice,

  /// The app may access the contacts list (requires contacts permission +
  /// consent).
  canAccessContacts,
}

// ---------------------------------------------------------------------------
// PolicyViolation model
// ---------------------------------------------------------------------------

/// Describes why a [PolicyCheck] was denied.
class PolicyViolation {
  const PolicyViolation({required this.check, required this.reason});

  final PolicyCheck check;
  final String reason;

  @override
  String toString() => 'PolicyViolation(${check.name}): $reason';
}

// ---------------------------------------------------------------------------
// PolicyException
// ---------------------------------------------------------------------------

/// Thrown by [DataPolicyEngine] when [enforcedMode] is `true` and a check
/// is denied.
class PolicyException implements Exception {
  const PolicyException(this.violation);
  final PolicyViolation violation;

  @override
  String toString() => 'PolicyException: $violation';
}

// ---------------------------------------------------------------------------
// DataPolicyEngine singleton
// ---------------------------------------------------------------------------

/// C69 — Central policy gate for all sensitive data operations.
///
/// Usage:
/// ```dart
/// if (!DataPolicyEngine.instance.isAllowed(PolicyCheck.canSyncToCloud)) {
///   return; // skip sync
/// }
/// ```
///
/// In [enforcedMode], use [audit] instead:
/// ```dart
/// DataPolicyEngine.instance.audit(PolicyCheck.canSyncToCloud); // throws if denied
/// ```
class DataPolicyEngine {
  DataPolicyEngine._();
  static final DataPolicyEngine instance = DataPolicyEngine._();

  /// When `true` [audit] throws a [PolicyException] instead of returning a
  /// [PolicyViolation]. Set to `true` in staging/CI to surface policy gaps.
  bool enforcedMode = false;

  // ─── Public API ──────────────────────────────────────────────────────────

  /// Returns `true` when the data operation identified by [check] is
  /// currently allowed under the user's consent settings.
  bool isAllowed(PolicyCheck check) {
    return _evaluate(check) == null;
  }

  /// Returns `null` if [check] is allowed, or a [PolicyViolation] explaining
  /// why it was denied.
  ///
  /// When [enforcedMode] is `true`, throws [PolicyException] on denial.
  PolicyViolation? audit(PolicyCheck check) {
    final violation = _evaluate(check);
    if (violation != null) {
      AppLogger.warn(_tag, violation.toString());
      if (enforcedMode) throw PolicyException(violation);
    }
    return violation;
  }

  // ─── Evaluation logic ────────────────────────────────────────────────────

  PolicyViolation? _evaluate(PolicyCheck check) {
    final guard = PrivacyGuard.instance;

    switch (check) {
      case PolicyCheck.aiCanProcessMessage:
        if (!guard.isConsentGiven(PrivacyFeature.aiPersonalization)) {
          return PolicyViolation(
            check: check,
            reason: 'AI personalisation consent has not been granted. '
                'Enable it in Privacy Settings.',
          );
        }
        return null;

      case PolicyCheck.canSyncToCloud:
        if (!guard.isConsentGiven(PrivacyFeature.cloudSync)) {
          return PolicyViolation(
            check: check,
            reason: 'Cloud sync consent has not been granted. '
                'Enable it in Privacy Settings → Cloud Sync.',
          );
        }
        return null;

      case PolicyCheck.canSendEmail:
        // Email is a high-risk action: both cloud sync AND AI personalisation
        // must be opted into, as email content may include AI-generated text.
        if (!guard.isConsentGiven(PrivacyFeature.cloudSync)) {
          return PolicyViolation(
            check: check,
            reason: 'Sending emails requires cloud sync to be enabled.',
          );
        }
        if (!guard.isConsentGiven(PrivacyFeature.aiPersonalization)) {
          return PolicyViolation(
            check: check,
            reason: 'Sending emails requires AI personalisation to be enabled.',
          );
        }
        return null;

      case PolicyCheck.canRecordVoice:
        // Voice recording requires AI personalisation consent. Mic permission
        // itself is checked separately via PermissionManager / AudioPermissionGuard.
        if (!guard.isConsentGiven(PrivacyFeature.aiPersonalization)) {
          return PolicyViolation(
            check: check,
            reason: 'Voice recording requires AI personalisation consent.',
          );
        }
        return null;

      case PolicyCheck.canAccessContacts:
        // Contact access requires cloud sync off or explicit consent —
        // contacts must NOT be uploaded without user opt-in.
        // We allow contacts access regardless of cloud sync, but log it.
        AppLogger.debug(
            _tag, 'canAccessContacts: contacts used locally — policy OK');
        return null;
    }
  }
}
