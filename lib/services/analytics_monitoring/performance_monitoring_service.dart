import 'dart:io' show Platform;

import 'package:anime_waifu/core/security/privacy_guard.dart';
import 'package:anime_waifu/services/security/secure_log.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:injectable/injectable.dart';

/// Consent-gated telemetry stored per user. Rules allow bounded client creates
/// only; all client reads stay disabled, including reads by the owner.
@lazySingleton
class PerformanceMonitoringService {
  static final PerformanceMonitoringService _instance =
      PerformanceMonitoringService._internal();
  factory PerformanceMonitoringService() => _instance;
  PerformanceMonitoringService._internal();

  static bool get _analyticsAllowed =>
      PrivacyGuard.instance.isConsentGiven(PrivacyFeature.analytics);
  static bool get _crashReportingAllowed =>
      PrivacyGuard.instance.isConsentGiven(PrivacyFeature.crashReporting);

  static String? get _uid => FirebaseAuth.instance.currentUser?.uid;
  static String _platform() => Platform.operatingSystem;
  static String _clip(String value, int max) =>
      value.substring(0, value.length > max ? max : value.length);

  static Future<void> _write(
    String uid,
    String collection,
    Map<String, Object?> data,
  ) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection(collection)
        .add({...data, 'timestamp': FieldValue.serverTimestamp()});
  }

  static void _debug(String message, Object error, StackTrace stack) {
    if (kDebugMode) AppLogger.debug('Auto', '$message: $error', error, stack);
  }

  static Future<void> logAppLaunch() async {
    final uid = _uid;
    if (!_analyticsAllowed || uid == null) return;
    try {
      await _write(uid, 'analytics_events', {
        'event': 'app_launch',
        'platform': _platform(),
      });
    } catch (e, st) {
      _debug('Error logging app launch', e, st);
    }
  }

  static Future<void> logChatSent({
    required String? characterId,
    required int messageLength,
  }) async {
    final uid = _uid;
    if (!_analyticsAllowed || uid == null) return;
    try {
      await _write(uid, 'analytics_events', {
        'event': 'chat_sent',
        if (characterId != null) 'characterId': _clip(characterId, 100),
        'messageLength': messageLength.clamp(0, 20000),
      });
    } catch (e, st) {
      _debug('Error logging chat sent', e, st);
    }
  }

  static Future<void> logFeatureAccessed({
    required String featureName,
    required String screen,
  }) async {
    final uid = _uid;
    if (!_analyticsAllowed || uid == null) return;
    try {
      await _write(uid, 'analytics_events', {
        'event': 'feature_accessed',
        'featureName': _clip(SecureLog.redact(featureName), 100),
        'screen': _clip(SecureLog.redact(screen), 100),
      });
    } catch (e, st) {
      _debug('Error logging feature accessed', e, st);
    }
  }

  static Future<void> logErrorOccurred({
    required String errorType,
    required String errorMessage,
    String? stackTrace,
  }) async {
    final uid = _uid;
    if (!_analyticsAllowed || uid == null) return;
    try {
      final safeType = SecureLog.redact(errorType);
      await _write(uid, 'analytics_events', {
        'event': 'error_occurred',
        'errorType': _clip(safeType, 200),
        'platform': _platform(),
      });
    } catch (e, st) {
      _debug('Error logging error event', e, st);
    }
  }

  static Future<void> logCustomEvent({
    required String eventName,
    Map<String, dynamic>? metadata,
  }) async {
    final uid = _uid;
    if (!_analyticsAllowed || uid == null) return;
    try {
      final safeName = SecureLog.redact(eventName);
      await _write(uid, 'analytics_events', {'event': _clip(safeName, 100)});
    } catch (e, st) {
      _debug('Error logging custom event', e, st);
    }
  }

  static Future<void> logException({
    required String exceptionType,
    required String message,
    required String stackTrace,
    String? context,
  }) async {
    final uid = _uid;
    if (!_crashReportingAllowed || uid == null) return;
    try {
      final safeType = SecureLog.redact(exceptionType);
      await _write(uid, 'crash_reports', {
        'exceptionType': _clip(safeType, 200),
        'platform': _platform(),
        'severity': 'HIGH',
      });
      await logErrorOccurred(
        errorType: exceptionType,
        errorMessage: message,
        stackTrace: stackTrace,
      );
    } catch (e, st) {
      _debug('Error logging exception', e, st);
    }
  }

  // Telemetry collections are deliberately unreadable from all clients.
  static Future<List<Map<String, dynamic>>> getRecentCrashes({
    int limit = 20,
  }) async => [];
  static Future<Map<String, dynamic>> getCrashStatistics(String uid) async => {
    'totalCrashes': 0,
    'topError': 'unavailable',
  };

  static Future<void> logApiPerformance({
    required String endpoint,
    required int responseTimeMs,
    required int statusCode,
    String? error,
  }) async {
    final uid = _uid;
    if (!_analyticsAllowed || uid == null) return;
    try {
      final safeEndpoint = SecureLog.redact(
        Uri.tryParse(endpoint)?.path ?? endpoint.split('?').first,
      );
      await _write(uid, 'performance_metrics', {
        'endpoint': _clip(safeEndpoint, 500),
        'responseTimeMs': responseTimeMs.clamp(0, 3600000),
        'statusCode': statusCode.clamp(0, 599),
      });
      if (responseTimeMs > 5000) {
        await _write(uid, 'performance_alerts', {
          'metric': 'slow_api_response',
          'value': responseTimeMs.clamp(0, 1000000),
          'endpoint': _clip(safeEndpoint, 500),
          'severity': 'MEDIUM',
        });
      }
    } catch (e, st) {
      _debug('Error logging API performance', e, st);
    }
  }

  static Future<void> logFrameRate({
    required double fps,
    required String screen,
  }) async {
    final uid = _uid;
    if (!_analyticsAllowed || uid == null || fps >= 50) return;
    try {
      final safeScreen = SecureLog.redact(screen);
      await _write(uid, 'performance_metrics', {
        'metric': 'frame_rate',
        'value': fps.clamp(0, 1000000),
        'screen': _clip(safeScreen, 100),
      });
    } catch (e, st) {
      _debug('Error logging frame rate', e, st);
    }
  }

  static Future<void> logMemoryUsage({
    required int usedMemoryMb,
    required int totalMemoryMb,
  }) async {
    final uid = _uid;
    if (!_analyticsAllowed || uid == null || totalMemoryMb <= 0) return;
    final percentage = (usedMemoryMb / totalMemoryMb * 100).toInt();
    if (percentage <= 60) return;
    try {
      await _write(uid, 'performance_metrics', {
        'metric': 'memory_usage',
        'usedMb': usedMemoryMb.clamp(0, 1000000),
        'totalMb': totalMemoryMb.clamp(0, 1000000),
        'percentage': percentage.clamp(0, 100),
      });
      if (percentage > 80) {
        await _write(uid, 'performance_alerts', {
          'metric': 'high_memory_usage',
          'value': percentage.clamp(0, 1000000),
          'severity': 'MEDIUM',
        });
      }
    } catch (e, st) {
      _debug('Error logging memory usage', e, st);
    }
  }

  static Future<void> logBatteryUsage({
    required int batteryPercentage,
    required int drainedPercent,
  }) async {
    final uid = _uid;
    if (!_analyticsAllowed || uid == null || drainedPercent <= 10) return;
    try {
      await _write(uid, 'performance_metrics', {
        'metric': 'battery_usage',
        'currentBattery': batteryPercentage.clamp(0, 100),
        'drainedRecently': drainedPercent.clamp(0, 100),
      });
    } catch (e, st) {
      _debug('Error logging battery usage', e, st);
    }
  }

  static Future<Map<String, dynamic>> getPerformanceSummary(String uid) async =>
      {};

  static Future<void> logSessionStart() async {
    final uid = _uid;
    if (!_analyticsAllowed || uid == null) return;
    try {
      await _write(uid, 'user_sessions', {
        'event': 'session_start',
        'platform': _platform(),
      });
    } catch (e, st) {
      _debug('Error logging session start', e, st);
    }
  }

  static Future<void> logSessionEnd({int? sessionDurationSeconds}) async {
    final uid = _uid;
    if (!_analyticsAllowed || uid == null) return;
    try {
      await _write(uid, 'user_sessions', {
        'event': 'session_end',
        if (sessionDurationSeconds != null)
          'sessionDurationSeconds': sessionDurationSeconds.clamp(0, 604800),
      });
    } catch (e, st) {
      _debug('Error logging session end', e, st);
    }
  }

  static Future<Map<String, dynamic>> getSessionStatistics(String uid) async =>
      {'totalSessions': 0, 'avgSessionLength': 0};
}
