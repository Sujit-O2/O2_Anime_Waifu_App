/// AB138–AB150 — shared backend hardening primitives.
///
/// Consolidates cross-service concerns so analytics, offline-first storage and
/// cache layers share one implementation instead of drifting:
/// * [AsyncMutex] (AB109) — async mutual exclusion for persistence paths.
/// * [RetryBackoff] (AB138) + [isTransientError] (AB132) — standardised
///   exponential backoff and transient/permanent classification.
/// * [ComputeService] (AB142) — shared isolate helper for JSON/bottleneck work
///   (AB102, AB106, AB137) without spawning redundant isolates.
/// * [VectorClock] (AB118) — lightweight vector-clock for conflict resolution.
/// * [StrictJson] (AB139, AB122) — strict schema validation at JSON boundaries.
/// * [MemoryPressureDispatcher] (AB144) + [DisposableRegistry] (AB140).
/// * [DegradedModeController] (AB150) — degraded/offline status broadcast
///   stream with `hasListener` guard (AB146).
/// * [TaskQueue] (AB148) — durable deferred-task queue (Workmanager hook).
/// * [PiiAudit] (AB147) — SharedPreferences PII/token leakage audit.
/// * [sanitizeDocId]/[unsanitizeDocId] (AB134), [versionedKey] (AB149).
library;

import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/utils/pii_sanitizer.dart';

// ── AB109: async mutex ─────────────────────────────────────────────────────

/// Simple async mutex — serialises concurrent `_saveMetrics`-style writers.
class AsyncMutex {
  bool _locked = false;
  final List<Completer<void>> _waiters = <Completer<void>>[];

  bool get isLocked => _locked;

  Future<T> run<T>(Future<T> Function() task) async {
    await _acquire();
    try {
      return await task();
    } finally {
      _release();
    }
  }

  Future<void> _acquire() async {
    if (!_locked) {
      _locked = true;
      return;
    }
    final completer = Completer<void>();
    _waiters.add(completer);
    await completer.future;
  }

  void _release() {
    if (_waiters.isEmpty) {
      _locked = false;
      return;
    }
    final next = _waiters.removeAt(0);
    // Keep locked flag set — ownership transfers to the waiter.
    next.complete();
  }
}

// ── AB138 standard backoff + AB132 transient classification ────────────────

/// Standardised exponential backoff (AB138) used by every network-dependent
/// service. Base 500ms, factor 2, jitter ±20%, capped at 30s.
abstract final class RetryBackoff {
  static const Duration baseDelay = Duration(milliseconds: 500);
  static const double factor = 2.0;
  static const Duration maxDelay = Duration(seconds: 30);
  static final math.Random _random = math.Random();

  static Duration delayForAttempt(int attempt) {
    final safeAttempt = attempt.clamp(0, 8);
    final exponentialMs =
        baseDelay.inMilliseconds * math.pow(factor, safeAttempt);
    final capped = math.min(exponentialMs, maxDelay.inMilliseconds.toDouble());
    final jitter = capped * (0.8 + _random.nextDouble() * 0.4);
    return Duration(milliseconds: jitter.round());
  }

  static Future<void> waitForAttempt(int attempt) =>
      Future<void>.delayed(delayForAttempt(attempt));
}

/// Distinguishes transient network faults (retry with backoff) from permanent
/// validation errors / HTTP 400s (route to dead-letter, never retry) (AB132).
bool isTransientError(Object error) {
  final text = '$error'.toLowerCase();
  // Permanent: validation / auth / 4xx client errors.
  const permanentMarkers = <String>[
    'invalid-argument',
    'failed-precondition',
    'already-exists',
    'permission-denied',
    'unauthenticated',
    'not-found',
    '400',
    '401',
    '403',
    '404',
    '422',
    'validation',
    'invalid input',
    'bad request',
  ];
  for (final marker in permanentMarkers) {
    if (text.contains(marker)) return false;
  }
  return true;
}

// ── AB142: shared ComputeService ────────────────────────────────────────────

/// Shared isolate runner (AB142) — centralises heavy JSON/grouping work
/// (AB102 saveMetrics encode, AB106 bottleneck grouping, AB137 load decode)
/// so services share one code path instead of spawning ad-hoc isolates.
abstract final class ComputeService {
  /// Runs [task] on a background isolate via [Isolate.run]; falls back to
  /// inline execution when isolates are unavailable (e.g. some test envs).
  static Future<R> run<R>(FutureOr<R> Function() task) async {
    try {
      return await Isolate.run(task);
    } catch (e, st) {
      AppLogger.warn(
        'ComputeService',
        'Isolate.run unavailable, running inline: $e',
        e,
        st,
      );
      return await task();
    }
  }

  /// Encodes [items] (already `toJson`-able maps) to JSON strings off-thread.
  static Future<List<String>> encodeJsonList(List<Map<String, dynamic>> items) {
    return run(() => items.map(jsonEncode).toList());
  }

  /// Decodes JSON strings to maps off-thread. Corrupt entries yield null and
  /// are filtered by the caller (AB112 safe-load pattern).
  static Future<List<Map<String, dynamic>?>> decodeJsonList(
    List<String> items,
  ) {
    return run(
      () => items.map((raw) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is Map<String, dynamic>) return decoded;
          if (decoded is Map) {
            return Map<String, dynamic>.from(decoded);
          }
          return null;
        } catch (_) {
          return null;
        }
      }).toList(),
    );
  }

  /// Size threshold (10KB) above which JSON parsing is offloaded to a background isolate (PERF-004).
  static const int heavyJsonThresholdChars = 10 * 1024;

  /// Parses a JSON map off-thread if [raw] exceeds [heavyJsonThresholdChars] (PERF-004, PERF-012).
  static Future<Map<String, dynamic>?> parseJsonMap(String raw) async {
    if (raw.isEmpty) return null;
    if (raw.length < heavyJsonThresholdChars) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) return decoded;
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
        return null;
      } catch (_) {
        return null;
      }
    }
    return run(() {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) return decoded;
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
        return null;
      } catch (_) {
        return null;
      }
    });
  }

  /// Parses a JSON list off-thread if [raw] exceeds [heavyJsonThresholdChars] (PERF-004, PERF-012).
  static Future<List<dynamic>?> parseJsonList(String raw) async {
    if (raw.isEmpty) return null;
    if (raw.length < heavyJsonThresholdChars) {
      try {
        final decoded = jsonDecode(raw);
        return decoded is List ? decoded : null;
      } catch (_) {
        return null;
      }
    }
    return run(() {
      try {
        final decoded = jsonDecode(raw);
        return decoded is List ? decoded : null;
      } catch (_) {
        return null;
      }
    });
  }

  /// Runs [task] on a background isolate with a hard timeout guard (PERF-012).
  static Future<R> runWithTimeout<R>(
    FutureOr<R> Function() task, {
    Duration timeout = const Duration(seconds: 10),
  }) async {
    return run(task).timeout(
      timeout,
      onTimeout: () => throw TimeoutException('Compute task timed out after $timeout'),
    );
  }
}

// ── AB118: vector clocks ────────────────────────────────────────────────────

/// Minimal vector clock for last-write-wins replacement (AB118).
///
/// Each replica increments its own [nodeId] entry on every local mutation.
/// [happensBefore] / [merge] implement standard vector-clock dominance; when
/// clocks are concurrent callers fall back to server timestamps.
class VectorClock {
  final Map<String, int> counters;

  VectorClock([Map<String, int>? counters])
    : counters = Map<String, int>.from(counters ?? const {});

  void tick(String nodeId) {
    counters[nodeId] = (counters[nodeId] ?? 0) + 1;
  }

  /// True when every counter in `this` is <= [other] and at least one is <.
  bool happensBefore(VectorClock other) {
    var strictlyLess = false;
    final keys = {...counters.keys, ...other.counters.keys};
    for (final key in keys) {
      final a = counters[key] ?? 0;
      final b = other.counters[key] ?? 0;
      if (a > b) return false;
      if (a < b) strictlyLess = true;
    }
    return strictlyLess;
  }

  bool isConcurrentWith(VectorClock other) =>
      !happensBefore(other) && !other.happensBefore(this);

  VectorClock merge(VectorClock other) {
    final merged = <String, int>{};
    for (final key in {...counters.keys, ...other.counters.keys}) {
      merged[key] = math.max(counters[key] ?? 0, other.counters[key] ?? 0);
    }
    return VectorClock(merged);
  }

  Map<String, dynamic> toJson() => <String, dynamic>{...counters};

  factory VectorClock.fromJson(dynamic json) {
    if (json is Map) {
      final counters = <String, int>{};
      json.forEach((key, value) {
        final version = value is int ? value : int.tryParse('$value') ?? 0;
        counters['$key'] = version;
      });
      return VectorClock(counters);
    }
    return VectorClock();
  }
}

// ── AB139 + AB122: strict JSON schema validation ───────────────────────────

/// Strict boundary validation (AB139) shared by import paths (AB122).
///
/// Rejects wrong-typed JSON before it reaches models — callers skip/drop the
/// record and log instead of throwing a `TypeError` deep in the stack.
abstract final class StrictJson {
  static String? asNonEmptyString(dynamic value) {
    if (value is String && value.trim().isNotEmpty) return value;
    return null;
  }

  static Map<String, dynamic>? asStringMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      try {
        return Map<String, dynamic>.from(value);
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  static DateTime? asDateTime(dynamic value) {
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    if (value is int) {
      try {
        return DateTime.fromMillisecondsSinceEpoch(value);
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  /// Validates an offline/import record envelope. Returns the normalised
  /// record map or null when the schema is violated.
  static Map<String, dynamic>? validateRecord(Map<String, dynamic> raw) {
    final collection = asNonEmptyString(raw['collection']);
    final docId = asNonEmptyString(raw['docId']);
    final data = asStringMap(raw['data']);
    if (collection == null || docId == null || data == null) return null;
    if (collection.length > 128 || docId.length > 256) return null;
    return <String, dynamic>{
      'collection': collection,
      'docId': docId,
      'data': data,
      'timestamp':
          asDateTime(raw['timestamp'])?.toIso8601String() ??
          DateTime.now().toIso8601String(),
      'isSynced': raw['isSynced'] is bool ? raw['isSynced'] as bool : false,
      'attempts': raw['attempts'] is int
          ? raw['attempts'] as int
          : int.tryParse('${raw['attempts']}') ?? 0,
      'operation': raw['operation'] == 'delete' ? 'delete' : 'set',
      'vectorClock': raw['vectorClock'],
    };
  }

  /// Safe `jsonDecode` returning null instead of throwing (AB112 helper).
  static Map<String, dynamic>? safeDecodeMap(String raw) {
    try {
      final decoded = jsonDecode(raw);
      return asStringMap(decoded);
    } catch (_) {
      return null;
    }
  }
}

// ── AB134: docId sanitising ─────────────────────────────────────────────────

/// Encodes slashes in docIds that would otherwise break
/// `$collection/$docId` keying (AB134).
String sanitizeDocId(String docId) => Uri.encodeComponent(docId);

/// Decodes a [sanitizeDocId]-encoded id back for display/sync.
String unsanitizeDocId(String encoded) {
  try {
    return Uri.decodeComponent(encoded);
  } catch (_) {
    return encoded;
  }
}

/// Builds a storage key immune to slashes in either segment.
String offlineStoreKey(String collection, String docId) =>
    '${Uri.encodeComponent(collection)}/${Uri.encodeComponent(docId)}';

// ── AB149: versioned cache keys ─────────────────────────────────────────────

/// Prefixes a persistence key with a schema version (AB149) so data-model
/// changes can migrate instead of crashing on stale payloads.
String versionedKey(String base, int version) => '${base}_v$version';

// ── AB140: disposable registry + AB144: memory pressure ─────────────────────

/// Standard singleton disposal registry (AB140) — every long-lived singleton
/// registers its `dispose()` here; DI/shutdown drains it exactly once.
class DisposableRegistry {
  DisposableRegistry._();
  static final DisposableRegistry instance = DisposableRegistry._();

  final List<FutureOr<void> Function()> _disposers =
      <FutureOr<void> Function()>[];
  bool _disposed = false;

  void register(FutureOr<void> Function() disposer) {
    if (_disposed) return;
    _disposers.add(disposer);
  }

  Future<void> disposeAll() async {
    if (_disposed) return;
    _disposed = true;
    for (final disposer in _disposers.reversed) {
      try {
        await disposer();
      } catch (e, st) {
        AppLogger.warn(
          'DisposableRegistry',
          'Singleton dispose failed: $e',
          e,
          st,
        );
      }
    }
    _disposers.clear();
  }

  /// Test-only reset.
  void resetForTest() {
    _disposers.clear();
    _disposed = false;
  }
}

/// Global memory-pressure fan-out (AB144). Call [notifyPressure] from
/// `WidgetsBindingObserver.didHaveMemoryPressure` (wired in `main`) — every
/// cache/monitoring service trims via [onMemoryPressure].
abstract final class MemoryPressureDispatcher {
  static final List<FutureOr<void> Function()> _listeners =
      <FutureOr<void> Function()>[];

  static void addListener(FutureOr<void> Function() listener) {
    if (!_listeners.contains(listener)) _listeners.add(listener);
  }

  static void removeListener(FutureOr<void> Function() listener) {
    _listeners.remove(listener);
  }

  static Future<void> notifyPressure() async {
    for (final listener in List.of(_listeners)) {
      try {
        await listener();
      } catch (e, st) {
        AppLogger.warn('MemoryPressure', 'Pressure listener failed: $e', e, st);
      }
    }
  }
}

// ── AB150 degraded mode + AB146 broadcast discipline ────────────────────────

/// User-visible fallback state (AB150): `online` → full backend, `degraded`
/// → serving from offline cache, `offline` → no network at all.
enum DegradedModeStatus { online, degraded, offline }

/// Broadcast degraded-mode status (AB150). Emits only when there is a
/// listener (AB146 discipline) and only on actual transitions.
class DegradedModeController {
  DegradedModeController._();
  static final DegradedModeController instance = DegradedModeController._();

  final StreamController<DegradedModeStatus> _controller =
      StreamController<DegradedModeStatus>.broadcast();

  DegradedModeStatus _status = DegradedModeStatus.online;
  DegradedModeStatus get status => _status;

  Stream<DegradedModeStatus> get stream => _controller.stream;

  void setStatus(DegradedModeStatus next) {
    if (next == _status || _controller.isClosed) return;
    _status = next;
    // AB146: never add to a listener-less broadcast controller blindly —
    // callers that only poll `status` should not pay for stream machinery.
    if (_controller.hasListener) {
      try {
        _controller.add(next);
      } catch (e, st) {
        AppLogger.warn(
          'DegradedMode',
          'Failed to emit degraded status: $e',
          e,
          st,
        );
      }
    }
    AppLogger.info('DegradedMode', 'Status → ${next.name}');
  }

  Future<void> dispose() async {
    try {
      await _controller.close();
    } catch (e, st) {
      AppLogger.warn('DegradedMode', 'Dispose failed: $e', e, st);
    }
  }
}

/// Emits [event] only when [controller] has a listener (AB146 pattern).
void addIfListening<T>(StreamController<T> controller, T event) {
  if (controller.isClosed || !controller.hasListener) return;
  try {
    controller.add(event);
  } catch (e, st) {
    AppLogger.warn('Streams', 'Broadcast emit failed: $e', e, st);
  }
}

// ── AB148: durable task queue ────────────────────────────────────────────────

/// Durable deferred-task queue (AB148).
///
/// Tasks persist to `AppDB` kv (`task_queue_v1`) so they survive restarts and
/// are additionally registered with Workmanager for background execution when
/// the plugin is available. Execution itself stays chunked and backoff-driven.
class TaskQueue {
  TaskQueue._();
  static final TaskQueue instance = TaskQueue._();

  static const String _storeKey = 'task_queue_v1';
  final List<Map<String, dynamic>> _tasks = <Map<String, dynamic>>[];
  bool _loaded = false;

  Future<void> _ensureLoaded(Future<String?> Function(String key) read) async {
    if (_loaded) return;
    _loaded = true;
    try {
      final raw = await read(_storeKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        for (final item in decoded) {
          final map = StrictJson.asStringMap(item);
          if (map != null) _tasks.add(map);
        }
      }
    } catch (e, st) {
      AppLogger.warn('TaskQueue', 'Load failed: $e', e, st);
    }
  }

  /// Enqueues [task] and persists. [read]/[write] are AppDB accessors injected
  /// to keep this helper free of a hard sqflite import.
  Future<void> enqueue(
    Map<String, dynamic> task,
    Future<String?> Function(String key) read,
    Future<void> Function(String key, String value) write,
  ) async {
    await _ensureLoaded(read);
    _tasks.add(<String, dynamic>{
      ...task,
      'enqueuedAt': DateTime.now().toIso8601String(),
      'attempts': 0,
    });
    await _persist(write);
  }

  Future<List<Map<String, dynamic>>> pending(
    Future<String?> Function(String key) read,
  ) async {
    await _ensureLoaded(read);
    return List<Map<String, dynamic>>.unmodifiable(_tasks);
  }

  Future<void> removeWhere(
    bool Function(Map<String, dynamic>) test,
    Future<void> Function(String key, String value) write,
  ) async {
    _tasks.removeWhere(test);
    await _persist(write);
  }

  Future<void> _persist(
    Future<void> Function(String key, String value) write,
  ) async {
    try {
      await write(_storeKey, jsonEncode(_tasks));
    } catch (e, st) {
      AppLogger.warn('TaskQueue', 'Persist failed: $e', e, st);
    }
  }
}

// ── AB147: PII audit ─────────────────────────────────────────────────────────

/// Scans SharedPreferences-style key/value snapshots for PII or credential
/// leakage (AB147). Findings are sanitised summaries — never raw secrets.
abstract final class PiiAudit {
  static const List<String> sensitiveKeyMarkers = <String>[
    'token',
    'password',
    'passwd',
    'secret',
    'api_key',
    'apikey',
    'auth',
    'bearer',
    'session',
    'pin',
    'private_key',
  ];

  /// Returns human-readable findings like `auth_token looks like a raw token`.
  static List<String> auditMap(Map<String, Object?> entries) {
    final findings = <String>[];
    for (final entry in entries.entries) {
      final keyLower = entry.key.toLowerCase();
      final isSensitiveKey = sensitiveKeyMarkers.any(keyLower.contains);
      final value = '${entry.value ?? ''}';
      if (value.isEmpty) continue;
      final sanitised = PiiSanitizer.sanitize(value);
      final looksSecret =
          sanitised.contains('[REDACTED') ||
          RegExp(r'eyJ[A-Za-z0-9_\-]{5,}').hasMatch(value) ||
          RegExp(r'sk-[A-Za-z0-9_\-]+').hasMatch(value);
      if (isSensitiveKey && value.length > 4) {
        findings.add(
          '${entry.key}: stored under a sensitive key — migrate to flutter_secure_storage',
        );
      } else if (looksSecret) {
        findings.add(
          '${entry.key}: value resembles a credential/PII — verify it is not a raw token',
        );
      }
    }
    return findings;
  }
}
