import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kDebugMode;

/// Service for comprehensive audit logging (Security & Compliance)
/// Tracks sensitive operations for security monitoring and GDPR compliance
class AuditLoggingService {
  static final AuditLoggingService _instance = AuditLoggingService._internal();
  factory AuditLoggingService() => _instance;
  AuditLoggingService._internal();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Event types (for standardization)
  static const String eventUserLogin = 'user_login';
  static const String eventUserLogout = 'user_logout';
  static const String eventPinSet = 'pin_set';
  static const String eventPinVerified = 'pin_verified';
  static const String eventPinFailed = 'pin_verification_failed';
  static const String eventVaultAccessed = 'vault_accessed';
  static const String eventSecretNoteCreated = 'secret_note_created';
  static const String eventSecretNoteDeleted = 'secret_note_deleted';
  static const String eventSecretNotesCleared = 'secret_notes_cleared';
  static const String eventDataExported = 'data_exported';
  static const String eventDataDeleted = 'data_deleted';
  static const String eventAccountDeleted = 'account_deleted';
  static const String eventPrivacyPolicyAccepted = 'privacy_policy_accepted';
  static const String eventDataSharingToggled = 'data_sharing_toggled';
  static const String eventSensitiveDataAccessed = 'sensitive_data_accessed';

  // Severity levels
  static const String severityLow = 'low';
  static const String severityMedium = 'medium';
  static const String severityHigh = 'high';
  static const String severityCritical = 'critical';

  /// Log an audit event with full context
  Future<void> logEvent({
    required String event,
    String? description,
    String severity = severityMedium,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;

      final log = {
        'uid': uid,
        'event': event,
        'description': description ?? '',
        'severity': severity,
        'ipAddress': 'mobile_app',
        'userAgent': 'flutter_android',
        'timestamp': FieldValue.serverTimestamp(),
        'unixTimestamp': DateTime.now().millisecondsSinceEpoch,
        'metadata': ?metadata,
      };

      await _db.collection('audit_logs').add(log);
      if (kDebugMode)
        AppLogger.debug('Auto', '[AuditLog] $event (severity: $severity)');
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[AuditLog] Error logging event: $e');
    }
  }

  /// Log sensitive data access
  Future<void> logDataAccess({
    required String dataType, // 'vault', 'notes', 'profile', etc
    required String action, // 'read', 'write', 'delete'
    String? reason,
  }) async {
    await logEvent(
      event: eventSensitiveDataAccessed,
      description: 'Accessed $dataType ($action)',
      severity: severityMedium,
      metadata: {
        'data_type': dataType,
        'action': action,
        'reason': reason ?? 'user_action',
      },
    );
  }

  /// Log authentication events
  Future<void> logAuthEvent({
    required String event,
    required bool success,
    String? reason,
  }) async {
    final severity = success ? severityLow : severityHigh;
    await logEvent(
      event: event,
      description: success ? 'Successful' : 'Failed',
      severity: severity,
      metadata: {'success': success, 'reason': reason},
    );
  }

  /// Query audit logs for a user (for compliance review)
  Future<List<Map<String, dynamic>>> getUserAuditLogs(
    String uid, {
    DateTime? from,
    DateTime? to,
    String? eventType,
    int limit = 100,
  }) async {
    try {
      Query query = _db.collection('audit_logs').where('uid', isEqualTo: uid);

      if (from != null) {
        query = query.where('timestamp', isGreaterThanOrEqualTo: from);
      }
      if (to != null) {
        query = query.where('timestamp', isLessThanOrEqualTo: to);
      }
      if (eventType != null) {
        query = query.where('event', isEqualTo: eventType);
      }

      final snapshot = await query
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return data is Map
            ? Map<String, dynamic>.from(data)
            : <String, dynamic>{};
      }).toList();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[AuditLog] Error querying logs: $e');
      return [];
    }
  }

  /// Get summary statistics for audit logs
  Future<Map<String, dynamic>> getAuditSummary(String uid) async {
    try {
      final logs = await getUserAuditLogs(uid, limit: 1000);
      final eventsByType = <String, int>{};
      final eventsBySeverity = <String, int>{};
      int highSeverityCount = 0;
      int criticalCount = 0;

      for (final log in logs) {
        final eventType = log['event']?.toString();
        final severity = log['severity']?.toString();

        if (eventType != null) {
          eventsByType[eventType] = (eventsByType[eventType] ?? 0) + 1;
        }
        if (severity != null) {
          eventsBySeverity[severity] = (eventsBySeverity[severity] ?? 0) + 1;
        }
        if (severity == severityHigh) {
          highSeverityCount++;
        }
        if (severity == severityCritical) {
          criticalCount++;
        }
      }

      return {
        'total_events': logs.length,
        'events_by_type': eventsByType,
        'events_by_severity': eventsBySeverity,
        'last_event': logs.isNotEmpty ? logs.first['timestamp'] : null,
        'high_severity_count': highSeverityCount,
        'critical_count': criticalCount,
      };
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[AuditLog] Error generating summary: $e');
      return {};
    }
  }

  /// Purge old audit logs (data retention policy)
  /// Kept for 90 days by default (GDPR compliant)
  Future<int> purgeOldLogs({int daysToKeep = 90}) async {
    try {
      final cutoffDate = DateTime.now().subtract(Duration(days: daysToKeep));
      final query = _db
          .collection('audit_logs')
          .where('timestamp', isLessThan: cutoffDate)
          .limit(500); // Batch delete to avoid timeouts

      final snapshot = await query.get();
      int deleted = 0;

      for (final doc in snapshot.docs) {
        await doc.reference.delete();
        deleted++;
      }

      if (kDebugMode)
        AppLogger.debug('Auto', '[AuditLog] Purged $deleted old logs');
      return deleted;
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[AuditLog] Error purging logs: $e');
      return 0;
    }
  }

  /// Export audit logs for a user (GDPR data portability)
  Future<String> exportAuditLogs(String uid) async {
    try {
      final logs = await getUserAuditLogs(uid, limit: 10000);

      final export = {
        'exported_at': DateTime.now().toIso8601String(),
        'exported_for_uid': uid,
        'total_events': logs.length,
        'events': logs,
      };

      return export.toString(); // In production, use jsonEncode
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[AuditLog] Error exporting logs: $e');
      return '{}';
    }
  }

  /// Flag suspicious activity
  Future<void> flagSuspiciousActivity({
    required String uid,
    required String reason,
    Map<String, dynamic>? details,
  }) async {
    try {
      if (FirebaseAuth.instance.currentUser?.uid != uid) return;
      final safeDetails = <String, Object?>{};
      for (final entry in (details ?? const <String, dynamic>{}).entries.take(
        10,
      )) {
        final key = entry.key.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');
        final value = entry.value;
        if (value is String) {
          safeDetails[key.substring(0, key.length.clamp(0, 40))] = value
              .substring(0, value.length.clamp(0, 300));
        } else if (value is num || value is bool) {
          safeDetails[key.substring(0, key.length.clamp(0, 40))] = value;
        }
      }
      final safeReason = reason.length > 200
          ? reason.substring(0, 200)
          : reason;
      await _db
          .collection('security_alerts')
          .doc(uid)
          .collection('events')
          .add({
            'reason': safeReason,
            'details': safeDetails,
            'reportedAt': FieldValue.serverTimestamp(),
            'source': 'client_reported',
          });

      if (kDebugMode)
        AppLogger.debug(
          'Auto',
          '[Security] Flagged suspicious activity: $reason',
        );
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[AuditLog] Error flagging activity: $e');
    }
  }
}
