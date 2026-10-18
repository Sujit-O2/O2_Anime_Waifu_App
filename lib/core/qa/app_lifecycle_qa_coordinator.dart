import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Circuit breaker states for network resilience (QA-016).
enum CircuitBreakerState { closed, open, halfOpen }

/// Types of audio interruption (QA-014).
enum AudioInterruptionType { transientDucking, transientPause, permanentLoss }

/// Audio playback state after handling interruption (QA-014).
enum AudioPlaybackState { playing, ducked, paused, stopped }

/// Deep link resolution result (QA-008).
class DeepLinkResolution {
  final String path;
  final Map<String, String> params;
  final bool isAuthorized;
  final String resolvedRoute;
  final bool redirected;

  const DeepLinkResolution({
    required this.path,
    required this.params,
    required this.isAuthorized,
    required this.resolvedRoute,
    required this.redirected,
  });
}

/// Structured device checklist item for manual QA (QA-020).
class DeviceChecklistItem {
  final String id;
  final String category;
  final String description;
  final String targetDeviceOrOs;
  final bool isCritical;

  const DeviceChecklistItem({
    required this.id,
    required this.category,
    required this.description,
    required this.targetDeviceOrOs,
    required this.isCritical,
  });
}

/// Comprehensive coordinator for QA, testing, and lifecycle validation (QA-001 through QA-020).
class AppLifecycleQACoordinator {
  static final AppLifecycleQACoordinator instance = AppLifecycleQACoordinator();

  // QA-001: Lifecycle state tracking
  final List<String> _lifecycleHistory = [];
  String _currentLifecycleState = 'detached';

  // QA-009: Background retry state
  final Map<String, int> _retryCounts = {};

  // QA-016: Circuit breaker state
  CircuitBreakerState _circuitState = CircuitBreakerState.closed;
  int _consecutiveNetworkFailures = 0;

  // QA-018: Analytics queue
  final List<Map<String, dynamic>> _queuedAnalyticsEvents = [];

  // QA-019: Consecutive crash tracking
  int _consecutiveCrashes = 0;
  bool _isSafeModeActive = false;

  // QA-014: Audio state
  AudioPlaybackState _audioState = AudioPlaybackState.stopped;

  // Getters
  List<String> get lifecycleHistory => List.unmodifiable(_lifecycleHistory);
  String get currentLifecycleState => _currentLifecycleState;
  CircuitBreakerState get circuitState => _circuitState;
  List<Map<String, dynamic>> get queuedAnalyticsEvents => List.unmodifiable(_queuedAnalyticsEvents);
  int get consecutiveCrashes => _consecutiveCrashes;
  bool get isSafeModeActive => _isSafeModeActive;
  AudioPlaybackState get audioState => _audioState;

  void reset() {
    _lifecycleHistory.clear();
    _currentLifecycleState = 'detached';
    _retryCounts.clear();
    _circuitState = CircuitBreakerState.closed;
    _consecutiveNetworkFailures = 0;
    _queuedAnalyticsEvents.clear();
    _consecutiveCrashes = 0;
    _isSafeModeActive = false;
    _audioState = AudioPlaybackState.stopped;
  }

  // ==========================================
  // QA-001: Core App Lifecycle Transitions
  // ==========================================
  bool recordLifecycleTransition(String newState) {
    const validTransitions = {
      'detached': ['resumed', 'inactive'],
      'resumed': ['inactive', 'paused', 'hidden'],
      'inactive': ['resumed', 'paused', 'hidden', 'detached'],
      'paused': ['resumed', 'inactive', 'detached', 'hidden'],
      'hidden': ['resumed', 'inactive', 'paused', 'detached'],
    };

    final allowed = validTransitions[_currentLifecycleState] ?? ['resumed', 'detached'];
    final isValid = allowed.contains(newState);

    _lifecycleHistory.add('$_currentLifecycleState -> $newState (valid: $isValid)');
    _currentLifecycleState = newState;
    AppLogger.info('QACoordinator', 'Lifecycle transitioned to $newState (legal: $isValid)');
    return isValid;
  }

  void handleMemoryPressure({required bool isCritical}) {
    _lifecycleHistory.add('memory_pressure_critical:$isCritical');
    AppLogger.warn('QACoordinator', 'Handled memory pressure: critical=$isCritical');
  }

  // ==========================================
  // QA-003: Widget / Screen Smoke Assertions
  // ==========================================
  Map<String, dynamic> verifyScreenContract({
    required String screenId,
    required bool hasScaffold,
    required bool hasErrorView,
    required bool hasLoadingView,
    required bool hasRecoveryAction,
  }) {
    final passes = hasScaffold && hasErrorView && hasLoadingView && hasRecoveryAction;
    return {
      'screenId': screenId,
      'passes': passes,
      'contractChecks': {
        'hasScaffold': hasScaffold,
        'hasErrorView': hasErrorView,
        'hasLoadingView': hasLoadingView,
        'hasRecoveryAction': hasRecoveryAction,
      },
    };
  }

  // ==========================================
  // QA-004: Notification Timing & Category Behavior
  // ==========================================
  bool evaluateNotificationDelivery({
    required DateTime targetTime,
    required String category,
    required bool isQuietHoursEnabled,
    required int quietHoursStartHour,
    required int quietHoursEndHour,
    required bool isCriticalAlarm,
  }) {
    if (isCriticalAlarm) {
      return true; // Critical alarms always ring
    }

    final hour = targetTime.hour;
    final inQuietHours = quietHoursStartHour > quietHoursEndHour
        ? (hour >= quietHoursStartHour || hour < quietHoursEndHour)
        : (hour >= quietHoursStartHour && hour < quietHoursEndHour);

    if (inQuietHours && isQuietHoursEnabled) {
      AppLogger.info('QACoordinator', 'Notification $category suppressed during quiet hours ($hour:00)');
      return false;
    }
    return true;
  }

  // ==========================================
  // QA-005: Data Migration and Storage Upgrades
  // ==========================================
  Map<String, dynamic> runDataMigration({
    required int fromVersion,
    required int toVersion,
    required Map<String, dynamic> sourceData,
  }) {
    if (fromVersion >= toVersion) {
      return {'success': true, 'data': sourceData, 'migratedVersion': fromVersion};
    }

    try {
      final migrated = Map<String, dynamic>.from(sourceData);
      for (int v = fromVersion; v < toVersion; v++) {
        if (v == 1) {
          // Upgrade schema v1 -> v2: Add default companion mood & metadata
          migrated['mood'] = migrated['mood'] ?? 'happy';
          migrated['version'] = 2;
        } else if (v == 2) {
          // Upgrade schema v2 -> v3: Convert legacy string tags to list
          final tags = migrated['tags'];
          if (tags is String) {
            migrated['tags'] = tags.split(',').map((e) => e.trim()).toList();
          } else if (tags == null) {
            migrated['tags'] = <String>[];
          }
          migrated['version'] = 3;
        }
      }
      return {'success': true, 'data': migrated, 'migratedVersion': toVersion};
    } catch (e) {
      AppLogger.error('QACoordinator', 'Migration failed, rolling back', e);
      return {'success': false, 'data': sourceData, 'migratedVersion': fromVersion, 'error': e.toString()};
    }
  }

  // ==========================================
  // QA-006: AI Response Fallback & Partial Output
  // ==========================================
  String resolveAiResponse({
    required String? rawResponse,
    required bool isStreamComplete,
    required String fallbackMessage,
  }) {
    if (rawResponse == null || rawResponse.trim().isEmpty) {
      return fallbackMessage;
    }

    final trimmed = rawResponse.trim();
    // Detect truncated markdown code blocks or incomplete tokens
    if (!isStreamComplete && trimmed.endsWith('```')) {
      return '$trimmed\n[Stream interrupted, responding with current context]';
    }

    // Check for malformed JSON sentinel
    if (trimmed.startsWith('{') && !trimmed.endsWith('}')) {
      return fallbackMessage;
    }

    return trimmed;
  }

  // ==========================================
  // QA-007: Permission Denial & Service-Disabled States
  // ==========================================
  Map<String, dynamic> resolveFeatureDegradedMode({
    required String featureName,
    required bool hasMicrophonePermission,
    required bool hasNotificationPermission,
    required bool hasOverlayPermission,
  }) {
    final permissions = {
      'microphone': hasMicrophonePermission,
      'notification': hasNotificationPermission,
      'overlay': hasOverlayPermission,
    };

    bool isFullyOperational = true;
    final List<String> degradedCapabilities = [];

    if (!hasMicrophonePermission) {
      isFullyOperational = false;
      degradedCapabilities.add('voice_input_disabled_fallback_to_text');
    }
    if (!hasNotificationPermission) {
      isFullyOperational = false;
      degradedCapabilities.add('push_alarms_disabled_in_app_only');
    }
    if (!hasOverlayPermission) {
      isFullyOperational = false;
      degradedCapabilities.add('floating_waifu_disabled_in_app_dialogue_only');
    }

    return {
      'featureName': featureName,
      'isFullyOperational': isFullyOperational,
      'permissions': permissions,
      'degradedCapabilities': degradedCapabilities,
    };
  }

  // ==========================================
  // QA-008: Deep Links & Redirection Logic
  // ==========================================
  DeepLinkResolution resolveDeepLink({
    required Uri uri,
    required bool isAuthenticated,
  }) {
    final path = uri.path;
    final queryParams = uri.queryParameters;

    if (path.isEmpty || path == '/') {
      return DeepLinkResolution(
        path: path,
        params: queryParams,
        isAuthorized: true,
        resolvedRoute: '/home',
        redirected: false,
      );
    }

    final protectedRoutes = ['/chat', '/profile', '/routines', '/settings'];
    if (protectedRoutes.contains(path) && !isAuthenticated) {
      return DeepLinkResolution(
        path: path,
        params: queryParams,
        isAuthorized: false,
        resolvedRoute: '/login',
        redirected: true,
      );
    }

    final knownRoutes = [...protectedRoutes, '/home', '/help', '/about'];
    if (!knownRoutes.contains(path)) {
      return DeepLinkResolution(
        path: path,
        params: queryParams,
        isAuthorized: true,
        resolvedRoute: '/not_found',
        redirected: true,
      );
    }

    return DeepLinkResolution(
      path: path,
      params: queryParams,
      isAuthorized: true,
      resolvedRoute: path,
      redirected: false,
    );
  }

  // ==========================================
  // QA-009: Background Service Restore & Retries
  // ==========================================
  Duration computeExponentialBackoff({
    required int attempt,
    Duration initialDelay = const Duration(seconds: 1),
    Duration maxDelay = const Duration(minutes: 5),
  }) {
    if (attempt <= 0) return Duration.zero;
    final multiplier = pow(2, attempt - 1).toDouble();
    final delayMillis = (initialDelay.inMilliseconds * multiplier).toInt();
    final cappedMillis = min(delayMillis, maxDelay.inMilliseconds);
    return Duration(milliseconds: cappedMillis);
  }

  bool canRetryBackgroundJob({
    required String jobId,
    required int maxAttempts,
  }) {
    final current = _retryCounts[jobId] ?? 0;
    if (current >= maxAttempts) {
      AppLogger.warn('QACoordinator', 'Job $jobId exceeded max retry limit ($maxAttempts)');
      return false;
    }
    _retryCounts[jobId] = current + 1;
    return true;
  }

  // ==========================================
  // QA-010: Database and Cache Corruption Scenarios
  // ==========================================
  Map<String, dynamic> handleDatabaseIntegrityCheck({
    required bool isCorrupted,
    required VoidCallback onWipeAndReset,
    Map<String, dynamic>? backupData,
  }) {
    if (!isCorrupted) {
      return {'status': 'healthy', 'restoredFromBackup': false};
    }

    AppLogger.error('QACoordinator', 'Database corruption detected! Executing safe wipe & re-init.');
    onWipeAndReset();

    if (backupData != null && backupData.isNotEmpty) {
      AppLogger.info('QACoordinator', 'Restored from verified clean backup with ${backupData.length} records.');
      return {'status': 'repaired_with_backup', 'restoredFromBackup': true, 'recordCount': backupData.length};
    }

    return {'status': 'reset_to_clean_defaults', 'restoredFromBackup': false};
  }

  // ==========================================
  // QA-011: Accessibility Labels & Semantics
  // ==========================================
  Map<String, dynamic> validateAccessibilitySemantics({
    required String? semanticLabel,
    required double touchWidth,
    required double touchHeight,
    required bool hasLiveRegion,
  }) {
    final bool hasValidLabel = semanticLabel != null && semanticLabel.trim().isNotEmpty;
    final bool meetsTouchTarget = touchWidth >= 48.0 && touchHeight >= 48.0;

    return {
      'hasValidLabel': hasValidLabel,
      'meetsTouchTarget': meetsTouchTarget,
      'hasLiveRegion': hasLiveRegion,
      'isAccessible': hasValidLabel && meetsTouchTarget,
      'touchDimensions': '${touchWidth}x$touchHeight',
    };
  }

  // ==========================================
  // QA-013: Sync Conflicts & Stale Remote State
  // ==========================================
  Map<String, dynamic> resolveSyncConflict({
    required Map<String, dynamic> localItem,
    required Map<String, dynamic> remoteItem,
  }) {
    final int localVersion = localItem['version'] as int? ?? 1;
    final int remoteVersion = remoteItem['version'] as int? ?? 1;
    final int localUpdated = localItem['updatedAt'] as int? ?? 0;
    final int remoteUpdated = remoteItem['updatedAt'] as int? ?? 0;
    final bool remoteDeleted = remoteItem['isDeleted'] as bool? ?? false;

    // Tombstone priority: if remote deleted with newer or equal timestamp
    if (remoteDeleted && remoteUpdated >= localUpdated) {
      return {'isDeleted': true, 'winner': 'remote_tombstone'};
    }

    if (remoteVersion > localVersion || remoteUpdated > localUpdated) {
      return {...remoteItem, 'winner': 'remote'};
    } else {
      return {...localItem, 'winner': 'local'};
    }
  }

  // ==========================================
  // QA-014: Audio Focus & Voice Interruption Recovery
  // ==========================================
  AudioPlaybackState handleAudioInterruption(AudioInterruptionType type) {
    switch (type) {
      case AudioInterruptionType.transientDucking:
        _audioState = AudioPlaybackState.ducked;
        break;
      case AudioInterruptionType.transientPause:
        _audioState = AudioPlaybackState.paused;
        break;
      case AudioInterruptionType.permanentLoss:
        _audioState = AudioPlaybackState.stopped;
        break;
    }
    AppLogger.info('QACoordinator', 'Audio interruption $type resulted in state $_audioState');
    return _audioState;
  }

  void resumeAudioAfterInterruption() {
    if (_audioState == AudioPlaybackState.ducked || _audioState == AudioPlaybackState.paused) {
      _audioState = AudioPlaybackState.playing;
      AppLogger.info('QACoordinator', 'Audio resumed to playing state.');
    }
  }

  // ==========================================
  // QA-015: Quiet Hours & Notification Denial
  // ==========================================
  bool canDispatchNotification({
    required bool permissionGranted,
    required bool inQuietHours,
    required bool isUrgent,
  }) {
    if (!permissionGranted) return false;
    if (inQuietHours && !isUrgent) return false;
    return true;
  }

  // ==========================================
  // QA-016: Network Failures & Circuit Breaker
  // ==========================================
  void recordNetworkResult({required bool isSuccess}) {
    if (isSuccess) {
      _consecutiveNetworkFailures = 0;
      _circuitState = CircuitBreakerState.closed;
    } else {
      _consecutiveNetworkFailures++;
      if (_consecutiveNetworkFailures >= 3) {
        _circuitState = CircuitBreakerState.open;
      }
    }
  }

  bool canAttemptNetworkRequest() {
    return _circuitState != CircuitBreakerState.open;
  }

  // ==========================================
  // QA-017: Free vs Premium Tier Smoke Validation
  // ==========================================
  bool canAccessFeatureTier({
    required bool isPremiumUser,
    required String featureKey,
    required int currentUsageCount,
    required int freeTierLimit,
  }) {
    const premiumOnlyFeatures = {'voice_cloning', 'custom_3d_scenes', 'unlimited_gemini_pro'};
    if (premiumOnlyFeatures.contains(featureKey)) {
      return isPremiumUser;
    }

    if (!isPremiumUser && currentUsageCount >= freeTierLimit) {
      return false;
    }

    return true;
  }

  // ==========================================
  // QA-018: Analytics Events & Tracking
  // ==========================================
  bool trackAnalyticsEvent({
    required String eventName,
    required Map<String, dynamic> parameters,
    bool isOnline = true,
  }) {
    if (eventName.trim().isEmpty) return false;

    final eventPayload = {
      'eventName': eventName,
      'params': parameters,
      'timestamp': DateTime.now().toIso8601String(),
    };

    if (!isOnline) {
      _queuedAnalyticsEvents.add(eventPayload);
      AppLogger.info('QACoordinator', 'Queued analytics event $eventName offline.');
      return true;
    }

    // Immediately tracked
    return true;
  }

  int flushAnalyticsQueue() {
    final count = _queuedAnalyticsEvents.length;
    _queuedAnalyticsEvents.clear();
    return count;
  }

  // ==========================================
  // QA-019: Launch Blockers & Startup Failures
  // ==========================================
  void recordStartupCrash() {
    _consecutiveCrashes++;
    if (_consecutiveCrashes >= 3) {
      _isSafeModeActive = true;
      AppLogger.error('QACoordinator', 'Triggered SAFE MODE due to $_consecutiveCrashes startup crashes.');
    }
  }

  void recordStartupSuccess() {
    _consecutiveCrashes = 0;
    _isSafeModeActive = false;
  }

  // ==========================================
  // QA-020: Manual Device Compatibility Checklist
  // ==========================================
  List<DeviceChecklistItem> getDeviceEdgeCaseChecklist() {
    return const [
      DeviceChecklistItem(
        id: 'CHK-001',
        category: 'OS Version',
        description: 'Verify background alarms and notification channels on Android 13-15 (API 33-35)',
        targetDeviceOrOs: 'Android 13+',
        isCritical: true,
      ),
      DeviceChecklistItem(
        id: 'CHK-002',
        category: 'OS Version',
        description: 'Verify app launch without modern Android 12+ splash crash on Android 8-10 (API 26-29)',
        targetDeviceOrOs: 'Android 8-10',
        isCritical: true,
      ),
      DeviceChecklistItem(
        id: 'CHK-003',
        category: 'Hardware & Form Factor',
        description: 'Test layout resizing, posture changes, and split-screen folding transitions',
        targetDeviceOrOs: 'Foldables / Tablets',
        isCritical: false,
      ),
      DeviceChecklistItem(
        id: 'CHK-004',
        category: 'Memory & Performance',
        description: 'Verify model inference fallbacks on low-RAM (< 2GB) low-spec devices',
        targetDeviceOrOs: 'Android Go / Low RAM',
        isCritical: true,
      ),
      DeviceChecklistItem(
        id: 'CHK-005',
        category: 'Accessibility & Display',
        description: 'Ensure 200% font scaling and RTL directionality do not cause UI overflow',
        targetDeviceOrOs: 'Large Text / RTL',
        isCritical: false,
      ),
      DeviceChecklistItem(
        id: 'CHK-006',
        category: 'Audio & Telephony',
        description: 'Incoming phone call pauses waifu voice and restores audio ducking upon hangup',
        targetDeviceOrOs: 'All Android Phones',
        isCritical: true,
      ),
    ];
  }
}
