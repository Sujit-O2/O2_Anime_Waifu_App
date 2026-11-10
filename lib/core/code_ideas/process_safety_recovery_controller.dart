import 'dart:convert';
import 'package:crypto/crypto.dart';

/// App lifecycle process state for restoration (C125).
enum AppLifecycleProcessStatus {
  resumed,
  inactive,
  paused,
  detached,
  terminated,
}

/// Simulated and observed network stability conditions (C127).
enum NetworkCondition {
  online,
  highLatencyUnstable,
  offline,
}

/// Storage health condition (C127).
enum StorageHealth {
  healthy,
  lowSpaceWarning,
  readOnlyFallback,
  failure,
}

/// State snapshot captured before process suspension or backgrounding (C125).
class AppStateSnapshot {
  final String snapshotId;
  final DateTime timestamp;
  final int version;
  final String activeRoute;
  final String? userId;
  final Map<String, dynamic> sessionData;
  final Map<String, String> uncommittedInputs;
  final String checksum;

  AppStateSnapshot({
    required this.snapshotId,
    required this.timestamp,
    required this.version,
    required this.activeRoute,
    this.userId,
    Map<String, dynamic>? sessionData,
    Map<String, String>? uncommittedInputs,
    String? checksum,
  })  : sessionData = sessionData ?? const <String, dynamic>{},
        uncommittedInputs = uncommittedInputs ?? const <String, String>{},
        checksum = checksum ??
            _computeChecksum(
              snapshotId,
              timestamp,
              version,
              activeRoute,
              userId,
              sessionData ?? const <String, dynamic>{},
              uncommittedInputs ?? const <String, String>{},
            );

  static String _computeChecksum(
    String id,
    DateTime time,
    int ver,
    String route,
    String? uid,
    Map<String, dynamic> session,
    Map<String, String> inputs,
  ) {
    final payload = '$id:${time.toIso8601String()}:$ver:$route:${uid ?? ""}:'
        '${jsonEncode(session)}:${jsonEncode(inputs)}';
    return sha256.convert(utf8.encode(payload)).toString();
  }

  /// Verifies data integrity and detects corruption or partial writes (C125).
  bool verifyIntegrity() {
    final computed = _computeChecksum(
      snapshotId,
      timestamp,
      version,
      activeRoute,
      userId,
      sessionData,
      uncommittedInputs,
    );
    return computed == checksum;
  }

  /// Evaluates whether this snapshot has exceeded maximum retention time (C125).
  bool isExpired(Duration maxTtl, {DateTime? currentTime}) {
    final now = currentTime ?? DateTime.now();
    return now.difference(timestamp) > maxTtl;
  }

  Map<String, dynamic> toJson() {
    return {
      'snapshotId': snapshotId,
      'timestamp': timestamp.toIso8601String(),
      'version': version,
      'activeRoute': activeRoute,
      if (userId != null) 'userId': userId,
      'sessionData': sessionData,
      'uncommittedInputs': uncommittedInputs,
      'checksum': checksum,
    };
  }
}

/// Result of rehydrating app state upon process restore (C125, C126).
class RehydrationResult {
  final bool success;
  final bool restoredFromSnapshot;
  final bool clearedStaleState;
  final bool recoveredFromCorruption;
  final AppStateSnapshot? snapshot;
  final String restoredRoute;
  final String? error;

  const RehydrationResult({
    required this.success,
    required this.restoredFromSnapshot,
    required this.clearedStaleState,
    required this.recoveredFromCorruption,
    this.snapshot,
    required this.restoredRoute,
    this.error,
  });
}

/// Queued mutation for idempotent replay during connectivity disruptions (C127).
class PendingMutation {
  final String mutationId;
  final DateTime timestamp;
  final String actionType;
  final Map<String, dynamic> payload;
  int retryCount;
  bool isReplayed;

  PendingMutation({
    required this.mutationId,
    required this.timestamp,
    required this.actionType,
    required this.payload,
    this.retryCount = 0,
    this.isReplayed = false,
  });
}

/// Controller managing process-safe rehydration, crash recovery, and offline resilience
/// (C125, C126, C127).
class ProcessSafetyRecoveryController {
  final String defaultRoute;
  AppStateSnapshot? _currentSnapshot;
  AppLifecycleProcessStatus _lifecycleStatus = AppLifecycleProcessStatus.resumed;
  NetworkCondition _networkCondition = NetworkCondition.online;
  StorageHealth _storageHealth = StorageHealth.healthy;

  final List<PendingMutation> _pendingMutations = [];
  final Map<String, dynamic> _fallbackMemoryStorage = {};
  int _snapshotVersion = 1;

  ProcessSafetyRecoveryController({this.defaultRoute = '/home'});

  AppLifecycleProcessStatus get lifecycleStatus => _lifecycleStatus;
  NetworkCondition get networkCondition => _networkCondition;
  StorageHealth get storageHealth => _storageHealth;
  AppStateSnapshot? get currentSnapshot => _currentSnapshot;

  void setLifecycleStatus(AppLifecycleProcessStatus status) {
    _lifecycleStatus = status;
  }

  void setNetworkCondition(NetworkCondition condition) {
    _networkCondition = condition;
  }

  void setStorageHealth(StorageHealth health) {
    _storageHealth = health;
  }

  /// Captures an atomic snapshot before the OS suspends or kills the app (C125).
  AppStateSnapshot captureSnapshot({
    required String activeRoute,
    String? userId,
    Map<String, dynamic>? sessionData,
    Map<String, String>? uncommittedInputs,
  }) {
    final snapshot = AppStateSnapshot(
      snapshotId: 'snap_${DateTime.now().millisecondsSinceEpoch}',
      timestamp: DateTime.now(),
      version: _snapshotVersion++,
      activeRoute: activeRoute,
      userId: userId,
      sessionData: sessionData,
      uncommittedInputs: uncommittedInputs,
    );
    _currentSnapshot = snapshot;
    return snapshot;
  }

  /// Restores state upon process launch or resume with integrity validation (C125).
  RehydrationResult rehydrate({
    Duration maxTtl = const Duration(hours: 24),
    DateTime? currentTime,
  }) {
    final snapshot = _currentSnapshot;
    if (snapshot == null) {
      return RehydrationResult(
        success: true,
        restoredFromSnapshot: false,
        clearedStaleState: false,
        recoveredFromCorruption: false,
        restoredRoute: defaultRoute,
      );
    }

    // 1. Verify integrity against disk corruption
    if (!snapshot.verifyIntegrity()) {
      _currentSnapshot = null;
      return RehydrationResult(
        success: true,
        restoredFromSnapshot: false,
        clearedStaleState: false,
        recoveredFromCorruption: true,
        restoredRoute: defaultRoute,
        error: 'Snapshot checksum mismatch. State gracefully reset to default.',
      );
    }

    // 2. Check if state expired / is stale
    if (snapshot.isExpired(maxTtl, currentTime: currentTime)) {
      _currentSnapshot = null;
      return RehydrationResult(
        success: true,
        restoredFromSnapshot: false,
        clearedStaleState: true,
        recoveredFromCorruption: false,
        restoredRoute: defaultRoute,
      );
    }

    // 3. Successfully restored
    return RehydrationResult(
      success: true,
      restoredFromSnapshot: true,
      clearedStaleState: false,
      recoveredFromCorruption: false,
      snapshot: snapshot,
      restoredRoute: snapshot.activeRoute,
    );
  }

  // ========================================================
  // Operational Test Recovery Simulators (C126)
  // ========================================================

  /// Simulates process death and re-init under recovery conditions (C126).
  RehydrationResult simulateCrashAndRestore({
    required String activeRoute,
    String? userId,
    Map<String, dynamic>? sessionData,
  }) {
    captureSnapshot(
      activeRoute: activeRoute,
      userId: userId,
      sessionData: sessionData,
    );
    // Simulate abrupt OS process kill
    _lifecycleStatus = AppLifecycleProcessStatus.terminated;

    // Simulate process restore
    _lifecycleStatus = AppLifecycleProcessStatus.resumed;
    return rehydrate();
  }

  /// Simulates disk corruption of saved state and verifies graceful recovery (C126).
  RehydrationResult simulateCorruptedStateRecovery({
    required String activeRoute,
  }) {
    // Save snapshot with intentionally corrupted checksum
    _currentSnapshot = AppStateSnapshot(
      snapshotId: 'corrupted_snap',
      timestamp: DateTime.now(),
      version: 99,
      activeRoute: activeRoute,
      checksum: 'bad_invalid_checksum_hash',
    );
    return rehydrate();
  }

  /// Simulates restoring state after a prolonged period (> TTL) (C126).
  RehydrationResult simulateStaleStateRecovery({
    required String activeRoute,
    Duration age = const Duration(days: 3),
  }) {
    final oldTime = DateTime.now().subtract(age);
    _currentSnapshot = AppStateSnapshot(
      snapshotId: 'stale_snap',
      timestamp: oldTime,
      version: 1,
      activeRoute: activeRoute,
    );
    return rehydrate(currentTime: DateTime.now());
  }

  // ========================================================
  // Network & Storage Instability Handling (C127)
  // ========================================================

  /// Buffers a user action when network is unstable or offline (C127).
  PendingMutation queuePendingMutation(String actionType, Map<String, dynamic> payload) {
    final mutation = PendingMutation(
      mutationId: 'mut_${DateTime.now().millisecondsSinceEpoch}_${_pendingMutations.length}',
      timestamp: DateTime.now(),
      actionType: actionType,
      payload: payload,
    );
    _pendingMutations.add(mutation);
    return mutation;
  }

  /// Replays queued mutations when network stability is restored (C127).
  Future<int> replayPendingMutations(Future<bool> Function(PendingMutation) executor) async {
    if (_networkCondition == NetworkCondition.offline) {
      return 0; // cannot replay while offline
    }

    int replayedCount = 0;
    final toProcess = List<PendingMutation>.from(_pendingMutations.where((m) => !m.isReplayed));

    for (final mutation in toProcess) {
      try {
        final success = await executor(mutation);
        if (success) {
          mutation.isReplayed = true;
          replayedCount++;
        } else {
          mutation.retryCount++;
        }
      } catch (e) {
        mutation.retryCount++;
      }
    }

    // Retain only un-replayed mutations
    _pendingMutations.removeWhere((m) => m.isReplayed);
    return replayedCount;
  }

  /// Resilient storage write: transparently falls back to in-memory store
  /// during disk low-space or write failure (C127).
  bool writeResilientStorage(
    String key,
    dynamic value, {
    required bool isCritical,
  }) {
    if (_storageHealth == StorageHealth.failure || _storageHealth == StorageHealth.readOnlyFallback) {
      // Fallback to volatile in-memory storage to prevent crash
      _fallbackMemoryStorage[key] = value;
      return !isCritical; // non-critical succeeds in memory; critical is flagged
    }

    if (_storageHealth == StorageHealth.lowSpaceWarning) {
      if (!isCritical) {
        // Discard non-critical telemetry/cache when low on disk
        return false;
      }
      // Critical writes proceed
      _fallbackMemoryStorage[key] = value;
      return true;
    }

    // Healthy storage
    _fallbackMemoryStorage[key] = value;
    return true;
  }

  dynamic readResilientStorage(String key) => _fallbackMemoryStorage[key];

  int get pendingMutationsCount => _pendingMutations.length;

  void clearPendingMutations() {
    _pendingMutations.clear();
  }

  void reset() {
    _currentSnapshot = null;
    _lifecycleStatus = AppLifecycleProcessStatus.resumed;
    _networkCondition = NetworkCondition.online;
    _storageHealth = StorageHealth.healthy;
    _pendingMutations.clear();
    _fallbackMemoryStorage.clear();
  }
}
