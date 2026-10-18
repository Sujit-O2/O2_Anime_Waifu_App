// lib/core/backend/achievement_validator.dart
// AL10 — Cloud Functions integration pattern for server-side achievement
//          validation.
//
// Achievement calculations are intentionally performed on the server to
// prevent client-side score manipulation.  This file documents the contract
// and provides the client-side call wrapper.
//
// Firebase Cloud Function endpoint (Node.js):
//   exports.validateAchievement = functions.https.onCall(async (data, ctx) => {
//     const { achievementId, evidence } = data;
//     // ... server-side validation ...
//     return { granted: true, points: 100 };
//   });

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:anime_waifu/utils/app_logger.dart';

const String _tag = 'AchievementValidator';

/// Result of a server-side achievement validation call.
class AchievementValidationResult {
  final bool granted;
  final int pointsAwarded;
  final String? reason;

  const AchievementValidationResult({
    required this.granted,
    required this.pointsAwarded,
    this.reason,
  });

  factory AchievementValidationResult.denied(String reason) =>
      AchievementValidationResult(
        granted: false,
        pointsAwarded: 0,
        reason: reason,
      );
}

/// Client-side wrapper for Cloud Functions achievement validation.
///
/// All achievement eligibility checks run server-side to prevent cheating.
/// The client submits evidence; the server makes the final decision.
class AchievementValidator {
  AchievementValidator._();
  static final AchievementValidator instance = AchievementValidator._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Submits achievement evidence to the server for validation.
  ///
  /// [achievementId] — the ID of the achievement (e.g. `'first_message'`).
  /// [evidence] — optional supporting data the server uses to verify.
  ///
  /// Returns [AchievementValidationResult.denied] if the user is not
  /// authenticated or the server rejects the request.
  Future<AchievementValidationResult> validate({
    required String achievementId,
    Map<String, dynamic>? evidence,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      AppLogger.warn(_tag, 'validate() called without authenticated user');
      return AchievementValidationResult.denied('Not authenticated');
    }

    try {
      AppLogger.info(_tag, 'Validating achievement: $achievementId');

      // Write a validation request document; the Cloud Function listens on
      // onCreate of /achievement_requests/{requestId} and processes it.
      final ref = await _firestore
          .collection('achievement_requests')
          .add({
        'uid': user.uid,
        'achievementId': achievementId,
        'evidence': evidence ?? {},
        'requestedAt': FieldValue.serverTimestamp(),
        'status': 'pending',
      });

      AppLogger.debug(_tag, 'Request created: ${ref.id}');

      // Poll for the result (Cloud Function updates the document).
      for (var i = 0; i < 10; i++) {
        await Future.delayed(const Duration(milliseconds: 500));
        final snap = await ref.get();
        final data = snap.data();
        if (data == null) continue;

        final status = data['status'] as String? ?? 'pending';
        if (status == 'granted') {
          final points = (data['pointsAwarded'] as int?) ?? 0;
          AppLogger.info(_tag, 'Achievement GRANTED: $achievementId (+$points pts)');
          return AchievementValidationResult(
            granted: true,
            pointsAwarded: points,
          );
        } else if (status == 'denied') {
          final reason = data['reason'] as String? ?? 'Server denied';
          AppLogger.warn(_tag, 'Achievement DENIED: $achievementId — $reason');
          return AchievementValidationResult.denied(reason);
        }
      }

      AppLogger.warn(_tag, 'Achievement validation timed out: $achievementId');
      return AchievementValidationResult.denied('Validation timed out');
    } catch (e, st) {
      AppLogger.error(_tag, 'validate() error for $achievementId', e, st);
      return AchievementValidationResult.denied('Server error: $e');
    }
  }
}
