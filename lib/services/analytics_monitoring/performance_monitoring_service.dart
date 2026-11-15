import 'dart:io' show Platform;
import 'package:injectable/injectable.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/core/security/privacy_guard.dart';
import 'package:anime_waifu/services/security/secure_log.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kDebugMode;

/// Performance monitoring service: Analytics, crash reporting, performance tracking
@lazySingleton
class PerformanceMonitoringService {
  static final PerformanceMonitoringService _instance =
      PerformanceMonitoringService._internal();
  factory PerformanceMonitoringService() => _instance;
  PerformanceMonitoringService._internal();

  static bool get _analyticsAllowed => PrivacyGuard.instance.isConsentGiven(
    PrivacyFeature.analytics,
  );

  static bool get _crashReportingAllowed =>
      PrivacyGuard.instance.isConsentGiven(PrivacyFeature.crashReporting);

  static String _pseudonymousUserId(String uid) =>
      PrivacyGuard.instance.hashValue(uid);

  static String _safeEndpoint(String endpoint) {
    final parsed = Uri.tryParse(endpoint);
    return SecureLog.redact(parsed?.path ?? endpoint.split('?').first);
  }

  // ── Firebase Analytics Events ────────────────────────────────────────────

  /// Log app launch event
  static Future<void> logAppLaunch() async {
    if (!_analyticsAllowed) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance.collection('analytics_events').add({
        'event': 'app_launch',
        'timestamp': FieldValue.serverTimestamp(),
        'platform': Platform.operatingSystem,
        'userIdHash': _pseudonymousUserId(uid),
      });
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Error logging app launch: $e', e, st);
    }
  }

  /// Log chat message sent
  static Future<void> logChatSent({
    required String? characterId,
    required int messageLength,
  }) async {
    if (!_analyticsAllowed) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance.collection('analytics_events').add({
        'event': 'chat_sent',
        'characterId': characterId,
        'messageLength': messageLength,
        'timestamp': FieldValue.serverTimestamp(),
        'userIdHash': _pseudonymousUserId(uid),
      });
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Error logging chat sent: $e', e, st);
    }
  }

  /// Log feature accessed
  static Future<void> logFeatureAccessed({
    required String featureName,
    required String screen,
  }) async {
    if (!_analyticsAllowed) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance.collection('analytics_events').add({
        'event': 'feature_accessed',
        'featureName': SecureLog.redact(featureName),
        'screen': SecureLog.redact(screen),
        'timestamp': FieldValue.serverTimestamp(),
        'userIdHash': _pseudonymousUserId(uid),
      });
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Error logging feature accessed: $e', e, st);
    }
  }

  /// Log error occurred
  static Future<void> logErrorOccurred({
    required String errorType,
    required String errorMessage,
    String? stackTrace,
  }) async {
    if (!_analyticsAllowed) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance.collection('analytics_events').add({
        'event': 'error_occurred',
        'errorType': SecureLog.redact(errorType),
        'timestamp': FieldValue.serverTimestamp(),
        'userIdHash': _pseudonymousUserId(uid),
        'platform': Platform.operatingSystem,
      });
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Error logging error event: $e', e, st);
    }
  }

  /// Log custom event
  static Future<void> logCustomEvent({
    required String eventName,
    Map<String, dynamic>? metadata,
  }) async {
    if (!_analyticsAllowed) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance.collection('analytics_events').add({
        'event': eventName,
        'metadata': SecureLog.redactFields(
          Map<String, Object?>.from(metadata ?? const <String, dynamic>{}),
        ),
        'timestamp': FieldValue.serverTimestamp(),
        'userIdHash': _pseudonymousUserId(uid),
      });
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Error logging custom event: $e', e, st);
    }
  }

  // ── Crash Reporting ──────────────────────────────────────────────────────

  /// Log caught exception
  static Future<void> logException({
    required String exceptionType,
    required String message,
    required String stackTrace,
    String? context,
  }) async {
    if (!_crashReportingAllowed) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance.collection('crash_reports').add({
        'exceptionType': SecureLog.redact(exceptionType),
        'timestamp': FieldValue.serverTimestamp(),
        'userIdHash': _pseudonymousUserId(uid),
        'platform': Platform.operatingSystem,
        'severity': 'HIGH',
      });

      // Also log to analytics for quick access
      await logErrorOccurred(
        errorType: exceptionType,
        errorMessage: message,
        stackTrace: stackTrace,
      );
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Error logging exception: $e', e, st);
    }
  }

  /// Get recent crashes
  static Future<List<Map<String, dynamic>>> getRecentCrashes({
    int limit = 20,
  }) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('crash_reports')
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs.map((doc) => doc.data()).toList();
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Error fetching crash reports: $e', e, st);
      return [];
    }
  }

  /// Get crash statistics
  static Future<Map<String, dynamic>> getCrashStatistics(String uid) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('crash_reports')
          .where('userIdHash', isEqualTo: _pseudonymousUserId(uid))
          .get();

      final crashes = snapshot.docs;
      if (crashes.isEmpty) {
        return {'totalCrashes': 0, 'topError': 'none'};
      }

      // Count by error type
      final errorCounts = <String, int>{};
      for (var crash in crashes) {
        final errorType = crash.get('exceptionType') as String? ?? 'Unknown';
        errorCounts[errorType] = (errorCounts[errorType] ?? 0) + 1;
      }

      if (errorCounts.isEmpty) {
        return {'totalCrashes': crashes.length, 'topError': 'none'};
      }

      // #165: guarded above — reduce is safe only when map non-empty.
      final topError = errorCounts.entries
          .reduce((a, b) => a.value > b.value ? a : b)
          .key;

      return {
        'totalCrashes': crashes.length,
        'topError': topError,
        'errorDistribution': errorCounts,
      };
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Error getting crash statistics: $e', e, st);
      return {'totalCrashes': 0, 'topError': 'none'};
    }
  }

  // ── Performance Tracking ─────────────────────────────────────────────────

  /// Measure and log API response time
  static Future<void> logApiPerformance({
    required String endpoint,
    required int responseTimeMs,
    required int statusCode,
    String? error,
  }) async {
    if (!_analyticsAllowed) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance.collection('performance_metrics').add({
        'endpoint': _safeEndpoint(endpoint),
        'responseTimeMs': responseTimeMs,
        'statusCode': statusCode,
        'timestamp': FieldValue.serverTimestamp(),
        'userIdHash': _pseudonymousUserId(uid),
      });

      // Alert if response time is slow (> 5 seconds)
      if (responseTimeMs > 5000) {
        await _logPerformanceAlert(
          metric: 'slow_api_response',
          value: responseTimeMs,
          endpoint: _safeEndpoint(endpoint),
        );
      }
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Error logging API performance: $e', e, st);
    }
  }

  /// Measure UI frame rate
  static Future<void> logFrameRate({
    required double fps,
    required String screen,
  }) async {
    if (!_analyticsAllowed) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      // Only log if FPS is below 50 (performance issue)
      if (fps < 50) {
        await FirebaseFirestore.instance.collection('performance_metrics').add({
          'metric': 'frame_rate',
          'value': fps,
          'screen': SecureLog.redact(screen),
          'timestamp': FieldValue.serverTimestamp(),
          'userIdHash': _pseudonymousUserId(uid),
        });
      }
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Error logging frame rate: $e', e, st);
    }
  }

  /// Measure memory usage
  static Future<void> logMemoryUsage({
    required int usedMemoryMb,
    required int totalMemoryMb,
  }) async {
    if (!_analyticsAllowed) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      if (totalMemoryMb <= 0) return;
      final percentage = (usedMemoryMb / totalMemoryMb * 100).toInt();

      // Only log if memory usage is high (> 60%)
      if (percentage > 60) {
        await FirebaseFirestore.instance.collection('performance_metrics').add({
          'metric': 'memory_usage',
          'usedMb': usedMemoryMb,
          'totalMb': totalMemoryMb,
          'percentage': percentage,
          'timestamp': FieldValue.serverTimestamp(),
          'userIdHash': _pseudonymousUserId(uid),
        });

        if (percentage > 80) {
          await _logPerformanceAlert(
            metric: 'high_memory_usage',
            value: percentage,
          );
        }
      }
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Error logging memory usage: $e', e, st);
    }
  }

  /// Log battery drain
  static Future<void> logBatteryUsage({
    required int batteryPercentage,
    required int drainedPercent,
  }) async {
    if (!_analyticsAllowed) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      if (drainedPercent > 10) {
        // Only log significant drain
        await FirebaseFirestore.instance.collection('performance_metrics').add({
          'metric': 'battery_usage',
          'currentBattery': batteryPercentage,
          'drainedRecently': drainedPercent,
          'timestamp': FieldValue.serverTimestamp(),
          'userIdHash': _pseudonymousUserId(uid),
        });
      }
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Error logging battery usage: $e', e, st);
    }
  }

  /// Get performance summary for user
  static Future<Map<String, dynamic>> getPerformanceSummary(String uid) async {
    if (!_analyticsAllowed) return {};
    try {
      final metricsSnapshot = await FirebaseFirestore.instance
          .collection('performance_metrics')
        .where('userIdHash', isEqualTo: _pseudonymousUserId(uid))
          .orderBy('timestamp', descending: true)
          .limit(100)
          .get();

      if (metricsSnapshot.docs.isEmpty) {
        return {'avgResponseTime': 0, 'slowApiCalls': 0, 'averageFps': 60};
      }

      // Calculate averages
      int totalResponseTime = 0;
      int responseCount = 0;
      int slowApiCount = 0;

      for (var doc in metricsSnapshot.docs) {
        if (doc.get('metric') == 'api_response_time') {
          totalResponseTime += (doc.get('responseTimeMs') as int? ?? 0);
          responseCount++;
          if ((doc.get('responseTimeMs') as int? ?? 0) > 2000) {
            slowApiCount++;
          }
        }
      }

      return {
        'avgResponseTime': responseCount > 0
            ? totalResponseTime ~/ responseCount
            : 0,
        'slowApiCalls': slowApiCount,
        'totalMeasurements': metricsSnapshot.docs.length,
      };
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Error getting performance summary: $e', e, st);
      return {};
    }
  }

  // ── Performance Alerts ───────────────────────────────────────────────────

  /// Log performance alert
  static Future<void> _logPerformanceAlert({
    required String metric,
    required dynamic value,
    String? endpoint,
  }) async {
    if (!_analyticsAllowed) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance.collection('performance_alerts').add({
        'metric': metric,
        'value': value,
        'endpoint': endpoint == null ? null : _safeEndpoint(endpoint),
        'timestamp': FieldValue.serverTimestamp(),
        'userIdHash': _pseudonymousUserId(uid),
        'severity': 'MEDIUM',
      });
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Error logging performance alert: $e', e, st);
    }
  }

  // ── User Session Tracking ────────────────────────────────────────────────

  /// Log user session start
  static Future<void> logSessionStart() async {
    if (!_analyticsAllowed) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance.collection('user_sessions').add({
        'event': 'session_start',
        'userIdHash': _pseudonymousUserId(uid),
        'startTime': FieldValue.serverTimestamp(),
        'platform': Platform.operatingSystem,
      });
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Error logging session start: $e', e, st);
    }
  }

  /// Log user session end
  static Future<void> logSessionEnd({int? sessionDurationSeconds}) async {
    if (!_analyticsAllowed) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance.collection('user_sessions').add({
        'event': 'session_end',
        'userIdHash': _pseudonymousUserId(uid),
        'endTime': FieldValue.serverTimestamp(),
        'sessionDurationSeconds': sessionDurationSeconds,
      });
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Error logging session end: $e', e, st);
    }
  }

  /// Get session statistics
  static Future<Map<String, dynamic>> getSessionStatistics(String uid) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('user_sessions')
          .where('userIdHash', isEqualTo: _pseudonymousUserId(uid))
          .orderBy('startTime', descending: true)
          .limit(30)
          .get();

      if (snapshot.docs.isEmpty) {
        return {'totalSessions': 0, 'avgSessionLength': 0};
      }

      int totalDuration = 0;
      int sessionCount = 0;

      for (var doc in snapshot.docs) {
        if (doc.get('event') == 'session_end') {
          final duration = doc.get('sessionDurationSeconds') as int? ?? 0;
          totalDuration += duration;
          sessionCount++;
        }
      }

      return {
        'totalSessions': sessionCount,
        'avgSessionLength': sessionCount > 0
            ? totalDuration ~/ sessionCount
            : 0,
        'totalSessionTime': totalDuration,
      };
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Error getting session statistics: $e', e, st);
      return {};
    }
  }
}
