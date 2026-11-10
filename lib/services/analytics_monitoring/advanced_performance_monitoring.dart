import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:anime_waifu/core/backend/backend_hardening.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Advanced Performance Monitoring — AB101–AB117 hardening.
///
/// Real-time metrics, bottleneck detection, optimisation recommendations with:
/// * AB101 strict LRU cap (1000 metrics) + AB111 method-name cap (200).
/// * AB102 isolate JSON encoding via [ComputeService], AB106 isolate
///   bottleneck grouping, AB137-style isolate loads.
/// * AB103 strict alert-timer cancellation, AB115 `isDisposed` guard.
/// * AB104 SQLite persistence (AppDB) replacing `setStringList`, AB149
///   versioned keys, AB112 safe loads.
/// * AB105 no error masking in `trackMethodExecution` (returns real result).
/// * AB107 NaN/Infinity rejection, AB114 `isNotEmpty`-before-`reduce`.
/// * AB108 critical alerts → [AppLogger], AB116 remote threshold overrides.
/// * AB109 [AsyncMutex] around saves, AB110 session continuity, AB113 cheap
///   `getMemoryInfo`, AB117 `clearAll` + memory-pressure hook.
/// * AB141 `catch (e, st)` everywhere, AB146 broadcast `hasListener` guard.
class AdvancedPerformanceMonitoring {
  static final AdvancedPerformanceMonitoring _instance =
      AdvancedPerformanceMonitoring._internal();

  factory AdvancedPerformanceMonitoring() {
    return _instance;
  }

  AdvancedPerformanceMonitoring._internal();

  // ── AB101/AB111/AB149 tuning ────────────────────────────────────────────
  static const int kMaxMetrics = 1000;
  static const int kMaxMethodNames = 200;
  static const int kMaxAlerts = 100;
  static const int kPersistBatchSize = 10;
  static const int kAlertPersistBatchSize = 10;
  static const int kMaxPersistedMetrics = 1000;
  static const int kStoreVersion = 2;

  static String get _metricsKey => versionedKey('perf_metrics', kStoreVersion);
  static String get _alertsKey => versionedKey('perf_alerts', kStoreVersion);
  static String get _metaKey => versionedKey('perf_meta', kStoreVersion);

  SharedPreferences? _prefs;
  // AB101: insertion-ordered LRU — oldest evicted first.
  final LinkedHashMap<String, PerformanceMetric> _metrics =
      LinkedHashMap<String, PerformanceMetric>();
  final List<PerformanceAlert> _alerts = <PerformanceAlert>[];
  DateTime _sessionStart = DateTime.now();
  String _sessionId = '';
  int _sessionCount = 0;
  final Map<String, int> _methodCallCounts = <String, int>{};
  // AB116: remote threshold overrides (e.g. from Remote Config cache).
  final Map<String, double> _thresholdOverrides = <String, double>{};

  List<PerformanceMetric> get metrics =>
      List<PerformanceMetric>.unmodifiable(_metrics.values);
  String get sessionId => _sessionId;
  int get sessionCount => _sessionCount;

  int _metricsSinceLastSave = 0;
  int _alertsSinceLastSave = 0;
  Timer? _alertFlushTimer;
  bool _isDisposed = false;
  bool get isDisposed => _isDisposed;
  final AsyncMutex _saveMutex = AsyncMutex();

  // AB146: broadcast alert stream — emits only with a listener attached.
  final StreamController<PerformanceAlert> _alertStream =
      StreamController<PerformanceAlert>.broadcast();
  Stream<PerformanceAlert> get alertStream => _alertStream.stream;

  Future<void> initialize() async {
    _isDisposed = false;
    try {
      _prefs = PrefsCache.instance;
    } catch (e, st) {
      AppLogger.warn(
        'Performance Monitoring',
        'PrefsCache unavailable, SQLite-only mode: $e',
        e,
        st,
      );
      _prefs = null;
    }
    // AB110 session continuity: new session id per init, but retained metrics
    // keep their original session tag so historical analysis is not skewed.
    _sessionCount++;
    _sessionId = 'sess_${DateTime.now().millisecondsSinceEpoch}_$_sessionCount';
    _sessionStart = DateTime.now();
    try {
      final meta = await AppDB.instance.getMap(_metaKey);
      final priorSessions = meta['sessionCount'];
      if (priorSessions is int && priorSessions >= _sessionCount) {
        _sessionCount = priorSessions + 1;
        _sessionId =
            'sess_${DateTime.now().millisecondsSinceEpoch}_$_sessionCount';
      }
      await AppDB.instance.setMap(_metaKey, <String, dynamic>{
        'sessionCount': _sessionCount,
        'lastSessionId': _sessionId,
      });
    } catch (e, st) {
      AppLogger.warn(
        'Performance Monitoring',
        'Session meta persist failed: $e',
        e,
        st,
      );
    }
    await _loadPersistedState();
    if (_metrics.isNotEmpty) {
      AppLogger.info(
        'Performance Monitoring',
        'Session $_sessionId started (continuity: ${_metrics.length} retained metrics from prior sessions)',
      );
    } else {
      AppLogger.debug('Performance Monitoring', 'Initialized ($_sessionId)');
    }
    MemoryPressureDispatcher.addListener(_onMemoryPressure);
    DisposableRegistry.instance.register(() async => dispose());
  }

  // ===== PERFORMANCE TRACKING =====
  Future<void> recordMetric({
    required String metricName,
    required double value,
    required String unit,
    Map<String, dynamic>? tags,
  }) async {
    if (_isDisposed) return;
    // AB107: reject non-finite values before they poison serialization/stats.
    if (value.isNaN || value.isInfinite) {
      AppLogger.warn(
        'Performance Monitoring',
        'Rejected non-finite metric $metricName=$value',
      );
      return;
    }
    final trimmedName = metricName.length > 128
        ? metricName.substring(0, 128)
        : metricName;
    final metric = PerformanceMetric(
      metricId:
          'metric_${DateTime.now().microsecondsSinceEpoch}_${_metrics.length}',
      metricName: trimmedName,
      value: value,
      unit: unit,
      timestamp: DateTime.now(),
      tags: <String, dynamic>{...?tags, 'sessionId': _sessionId},
    );

    _metrics[metric.metricId] = metric;
    // AB101: strict LRU eviction — drop oldest until under cap.
    while (_metrics.length > kMaxMetrics) {
      _metrics.remove(_metrics.keys.first);
    }
    _metricsSinceLastSave++;

    try {
      if (value > _getThreshold(trimmedName)) {
        await _createAlert(
          severity: 'warning',
          message: '$trimmedName exceeds threshold: $value$unit',
        );
      }
    } catch (e, st) {
      // AB105-adjacent: alert creation must never break metric recording.
      AppLogger.warn(
        'Performance Monitoring',
        'Threshold alert failed for $trimmedName: $e',
        e,
        st,
      );
    }

    if (_metricsSinceLastSave >= kPersistBatchSize) {
      _metricsSinceLastSave = 0;
      unawaited(_saveMetrics());
    }
  }

  /// AB105: metric logging failure must not mask the wrapped method error.
  /// Returns the wrapped method's real result; recording faults are logged
  /// and swallowed while the original exception always rethrows.
  Future<T> trackMethodExecution<T>(
    String methodName,
    Future<T> Function() method,
  ) async {
    final safeName = methodName.length > 128
        ? methodName.substring(0, 128)
        : methodName;
    final startTime = DateTime.now();
    try {
      final result = await method();
      final duration = DateTime.now().difference(startTime).inMilliseconds;
      _bumpMethodCount(safeName);
      try {
        await recordMetric(
          metricName: 'method_execution',
          value: duration.toDouble(),
          unit: 'ms',
          tags: <String, dynamic>{'method': safeName, 'status': 'success'},
        );
      } catch (e, st) {
        AppLogger.warn(
          'Performance Monitoring',
          'Metric logging failed for $safeName (success path): $e',
          e,
          st,
        );
      }
      if (duration > 1000) {
        try {
          await _createAlert(
            severity: 'warning',
            message: 'Slow method detected: $safeName took ${duration}ms',
          );
        } catch (e, st) {
          AppLogger.warn(
            'Performance Monitoring',
            'Slow-method alert failed: $e',
            e,
            st,
          );
        }
      }
      return result;
    } catch (e, st) {
      final duration = DateTime.now().difference(startTime).inMilliseconds;
      try {
        await recordMetric(
          metricName: 'method_execution',
          value: duration.toDouble(),
          unit: 'ms',
          tags: <String, dynamic>{'method': safeName, 'status': 'error'},
        );
      } catch (recordError, recordSt) {
        // Never let metric logging hide the original method error (AB105).
        AppLogger.warn(
          'Performance Monitoring',
          'Metric logging failed for $safeName (error path): $recordError',
          recordError,
          recordSt,
        );
      }
      ErrorHandlerCompat.report('trackMethodExecution:$safeName', e, st);
      rethrow;
    }
  }

  void _bumpMethodCount(String methodName) {
    // AB111: cap unique method names to bound memory.
    if (!_methodCallCounts.containsKey(methodName) &&
        _methodCallCounts.length >= kMaxMethodNames) {
      _methodCallCounts.remove(_methodCallCounts.keys.first);
    }
    _methodCallCounts[methodName] = (_methodCallCounts[methodName] ?? 0) + 1;
  }

  // ===== MEMORY MONITORING =====
  Future<MemoryInfo> getMemoryInfo() async {
    // AB113: use `.length` directly — never `values.toList()` for a count.
    final metricCount = _metrics.length;
    const bytesPerMetric = 512;
    final estimatedMemory = (metricCount * bytesPerMetric) / 1024;
    return MemoryInfo(
      estimatedMemoryUsage: estimatedMemory,
      metricsStored: metricCount,
      alertsStored: _alerts.length,
      methodCallsSince: DateTime.now().difference(_sessionStart).inSeconds,
      averageMetricSize: metricCount > 0 ? estimatedMemory / metricCount : 0.0,
    );
  }

  // ===== BOTTLENECK DETECTION =====
  Future<BottleneckAnalysis> analyzeBottlenecks() async {
    if (_methodCallCounts.isEmpty || _metrics.isEmpty) {
      return BottleneckAnalysis(
        slowestMethods: <SlowMethod>[],
        frequentErrors: 0,
        averageLatency: 0.0,
        recommendedOptimizations: <String>[],
      );
    }
    try {
      // AB106: snapshot on main, group/sort on a background isolate.
      final snapshot = _metrics.values
          .where((m) => m.tags['method'] is String)
          .map(
            (m) => <String, dynamic>{
              'method': m.tags['method'] as String,
              'value': m.value,
              'status': m.tags['status'],
            },
          )
          .toList();
      final callCounts = Map<String, int>.from(_methodCallCounts);
      final grouped = await ComputeService.run(
        () => groupBottleneckSnapshot(snapshot, callCounts),
      );
      final slowest = grouped.slowest;
      final recommendations = _generateOptimizations(
        slowest,
        grouped.errorCount,
      );
      return BottleneckAnalysis(
        slowestMethods: slowest.take(5).toList(),
        frequentErrors: grouped.errorCount,
        averageLatency: grouped.averageLatency,
        recommendedOptimizations: recommendations,
      );
    } catch (e, st) {
      AppLogger.warn(
        'Performance Monitoring',
        'analyzeBottlenecks failed: $e',
        e,
        st,
      );
      return BottleneckAnalysis(
        slowestMethods: <SlowMethod>[],
        frequentErrors: 0,
        averageLatency: 0.0,
        recommendedOptimizations: <String>[],
      );
    }
  }

  // ===== ALERTS =====
  Future<List<PerformanceAlert>> getAlerts({int limit = 50}) async {
    final safeLimit = limit.clamp(1, 200);
    return _alerts.take(safeLimit).toList();
  }

  Future<void> clearAlerts() async {
    _alerts.clear();
    _alertsSinceLastSave = 0;
    // AB103: always cancel before nulling so no stale timer fires later.
    _alertFlushTimer?.cancel();
    _alertFlushTimer = null;
    try {
      await AppDB.instance.set(_alertsKey, '[]');
    } catch (e, st) {
      AppLogger.warn(
        'Performance Monitoring',
        'clearAlerts persist failed: $e',
        e,
        st,
      );
    }
  }

  /// Flush any pending batched alerts immediately (e.g. on dispose/background).
  Future<void> flushAlerts() async {
    if (_isDisposed) return; // AB115
    if (_alertsSinceLastSave == 0) return;
    await _saveAlerts();
    _alertsSinceLastSave = 0;
    _alertFlushTimer?.cancel();
    _alertFlushTimer = null;
  }

  /// AB117: drop in-memory + persisted state on OS memory pressure.
  Future<void> clearAll() async {
    _metrics.clear();
    _alerts.clear();
    _methodCallCounts.clear();
    _metricsSinceLastSave = 0;
    _alertsSinceLastSave = 0;
    _alertFlushTimer?.cancel();
    _alertFlushTimer = null;
    try {
      await AppDB.instance.set(_metricsKey, '[]');
      await AppDB.instance.set(_alertsKey, '[]');
    } catch (e, st) {
      AppLogger.warn(
        'Performance Monitoring',
        'clearAll persist failed: $e',
        e,
        st,
      );
    }
    AppLogger.info('Performance Monitoring', 'Cleared (memory pressure)');
  }

  Future<void> _onMemoryPressure() async {
    // Trim to half instead of full wipe for the global dispatcher: keep the
    // most recent 500 metrics so post-pressure diagnostics still work.
    try {
      while (_metrics.length > kMaxMetrics ~/ 2) {
        _metrics.remove(_metrics.keys.first);
      }
      await flushAlerts();
    } catch (e, st) {
      AppLogger.warn(
        'Performance Monitoring',
        'Memory-pressure trim failed: $e',
        e,
        st,
      );
    }
  }

  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _alertFlushTimer?.cancel();
    _alertFlushTimer = null;
    MemoryPressureDispatcher.removeListener(_onMemoryPressure);
    try {
      if (!_alertStream.isClosed) {
        unawaited(_alertStream.close());
      }
    } catch (e, st) {
      AppLogger.warn(
        'Performance Monitoring',
        'Alert stream close failed: $e',
        e,
        st,
      );
    }
    unawaited(_saveAlerts());
  }

  /// AB116: apply remote threshold overrides (e.g. Remote Config snapshot).
  void updateThresholds(Map<String, double> overrides) {
    _thresholdOverrides.addAll(overrides);
  }

  /// Loads cached remote thresholds from AppDB (best-effort).
  Future<void> loadRemoteThresholds() async {
    try {
      final cached = await AppDB.instance.getMap(
        versionedKey('perf_thresholds', 1),
      );
      for (final entry in cached.entries) {
        final value = entry.value is num
            ? (entry.value as num).toDouble()
            : double.tryParse('${entry.value}');
        if (value != null && value.isFinite && value > 0) {
          _thresholdOverrides[entry.key] = value;
        }
      }
    } catch (e, st) {
      AppLogger.warn(
        'Performance Monitoring',
        'Remote threshold load failed: $e',
        e,
        st,
      );
    }
  }

  // ===== SUMMARY & REPORTING =====
  Future<PerformanceSummary> generatePerformanceSummary() async {
    try {
      final memInfo = await getMemoryInfo();
      final bottlenecks = await analyzeBottlenecks();
      final uptime = DateTime.now().difference(_sessionStart).inSeconds;
      return PerformanceSummary(
        sessionUptime: uptime,
        totalMetricsRecorded: _metrics.length,
        totalAlertsGenerated: _alerts.length,
        averageLatency: bottlenecks.averageLatency,
        slowestOperation: bottlenecks.slowestMethods.isNotEmpty
            ? bottlenecks.slowestMethods.first.methodName
            : 'none',
        memoryEstimate: memInfo.estimatedMemoryUsage,
        healthStatus: _calculateHealthStatus(bottlenecks, _alerts),
        recommendations: bottlenecks.recommendedOptimizations,
      );
    } catch (e, st) {
      AppLogger.warn(
        'Performance Monitoring',
        'generatePerformanceSummary failed: $e',
        e,
        st,
      );
      return PerformanceSummary(
        sessionUptime: 0,
        totalMetricsRecorded: _metrics.length,
        totalAlertsGenerated: _alerts.length,
        averageLatency: 0.0,
        slowestOperation: 'none',
        memoryEstimate: 0.0,
        healthStatus: 'unknown',
        recommendations: const <String>[],
      );
    }
  }

  // ===== INTERNAL HELPERS =====
  double _getThreshold(String metricName) {
    // AB116: remote overrides win over baked-in defaults.
    final remote = _thresholdOverrides[metricName];
    if (remote != null && remote.isFinite && remote > 0) return remote;
    switch (metricName) {
      case 'api_latency':
        return 500.0;
      case 'db_query_time':
        return 1000.0;
      case 'method_execution':
        return 1000.0;
      default:
        return 5000.0;
    }
  }

  Future<void> _createAlert({
    required String severity,
    required String message,
  }) async {
    final alert = PerformanceAlert(
      alertId: 'alert_${DateTime.now().microsecondsSinceEpoch}',
      severity: severity,
      message: message,
      timestamp: DateTime.now(),
    );
    _alerts.add(alert);
    if (_alerts.length > kMaxAlerts) {
      _alerts.removeAt(0);
    }
    // AB108: critical alerts go straight to the AppLogger pipeline.
    if (severity == 'critical') {
      AppLogger.error('PerformanceAlert', 'CRITICAL: $message');
    }
    // AB146: guarded broadcast emit.
    addIfListening(_alertStream, alert);
    _alertsSinceLastSave++;

    if (_alertsSinceLastSave >= kAlertPersistBatchSize) {
      await _saveAlerts();
      _alertsSinceLastSave = 0;
      // AB103: strict cancel-before-recreate on every path.
      _alertFlushTimer?.cancel();
      _alertFlushTimer = null;
    } else {
      _alertFlushTimer?.cancel();
      _alertFlushTimer = null;
      _alertFlushTimer = Timer(const Duration(seconds: 2), () async {
        // AB115: never touch disposed state from a stale timer.
        if (_isDisposed) return;
        try {
          await _saveAlerts();
          _alertsSinceLastSave = 0;
        } catch (e, st) {
          AppLogger.warn(
            'Performance Monitoring',
            'Debounced alert flush failed: $e',
            e,
            st,
          );
        }
      });
    }
  }

  Future<void> _saveAlerts() async {
    if (_isDisposed) return; // AB115
    try {
      await _saveMutex.run(() async {
        // AB102-style: encode off-thread even for the small alert list.
        final payload = _alerts.map((a) => a.toJson()).toList();
        final encoded = await ComputeService.encodeJsonList(payload);
        await AppDB.instance.set(_alertsKey, jsonEncode(encoded));
      });
    } catch (e, st) {
      AppLogger.warn(
        'Performance Monitoring',
        'Alert persist failed: $e',
        e,
        st,
      );
    }
  }

  List<String> _generateOptimizations(
    List<SlowMethod> slowMethods,
    int errorCount,
  ) {
    final recommendations = <String>[];
    if (slowMethods.isNotEmpty) {
      if (slowMethods.first.avgExecutionTime > 2000) {
        recommendations.add(
          'Optimize ${slowMethods.first.methodName} - currently taking ${slowMethods.first.avgExecutionTime.toStringAsFixed(0)}ms',
        );
      }
    }
    if (errorCount > 10) {
      recommendations.add(
        'High error rate detected ($errorCount errors) - review error logs',
      );
    }
    if (_metrics.length > 800) {
      recommendations.add(
        'Consider archiving old metrics - currently storing ${_metrics.length} metrics',
      );
    }
    recommendations.add('Use caching for frequently called methods');
    recommendations.add('Implement pagination for large data loads');
    return recommendations;
  }

  String _calculateHealthStatus(
    BottleneckAnalysis bottlenecks,
    List<PerformanceAlert> alerts,
  ) {
    if (alerts.any((a) => a.severity == 'critical')) return 'critical';
    if (bottlenecks.slowestMethods.isNotEmpty &&
        bottlenecks.slowestMethods.first.avgExecutionTime > 2000) {
      return 'warning';
    }
    if (alerts.any((a) => a.severity == 'warning')) return 'caution';
    return 'healthy';
  }

  /// AB102 + AB104 + AB109: isolate-encoded, mutex-guarded SQLite write.
  Future<void> _saveMetrics() async {
    if (_isDisposed) return; // AB115
    try {
      await _saveMutex.run(() async {
        final snapshot = _metrics.values
            .take(kMaxPersistedMetrics)
            .map((m) => m.toJson())
            .toList();
        final encoded = await ComputeService.encodeJsonList(snapshot);
        // AB104: SQLite (AppDB kv) — crash-safe, unlike prefs StringList.
        await AppDB.instance.set(_metricsKey, jsonEncode(encoded));
      });
    } catch (e, st) {
      AppLogger.warn(
        'Performance Monitoring',
        'Metrics persist failed: $e',
        e,
        st,
      );
    }
  }

  /// AB104 (SQLite first, prefs-migration fallback) + AB112 safe decode.
  Future<void> _loadPersistedState() async {
    await _loadMetrics();
    await _loadAlerts();
  }

  Future<void> _loadMetrics() async {
    try {
      var raw = await AppDB.instance.get(_metricsKey);
      // One-time migration from the legacy prefs StringList (AB104).
      final prefs = _prefs;
      if ((raw == null || raw.isEmpty) && prefs != null) {
        try {
          final legacy = prefs.getStringList('perf_metrics');
          if (legacy != null && legacy.isNotEmpty) {
            raw = jsonEncode(legacy);
            await AppDB.instance.set(_metricsKey, raw);
            await prefs.remove('perf_metrics');
            AppLogger.info(
              'Performance Monitoring',
              'Migrated ${legacy.length} legacy metrics to SQLite',
            );
          }
        } catch (e, st) {
          AppLogger.warn(
            'Performance Monitoring',
            'Legacy metrics migration failed: $e',
            e,
            st,
          );
        }
      }
      if (raw == null || raw.isEmpty) return;
      // AB112: every decode step is guarded — one corrupt entry never drops
      // the whole store.
      List<dynamic> outer;
      try {
        final decoded = jsonDecode(raw);
        if (decoded is! List) return;
        outer = decoded;
      } catch (e, st) {
        AppLogger.warn(
          'Performance Monitoring',
          'Metrics envelope corrupt, skipping load: $e',
          e,
          st,
        );
        return;
      }
      final raws = outer.map((e) => '$e').toList();
      // Large restores decode off-thread (AB137 pattern).
      final decoded = raws.length > 100
          ? await ComputeService.decodeJsonList(raws)
          : raws.map(StrictJson.safeDecodeMap).toList();
      _metrics.clear();
      for (final map in decoded) {
        if (map == null) continue;
        try {
          final metric = PerformanceMetric.fromJson(map);
          if (metric.value.isNaN || metric.value.isInfinite) continue;
          _metrics[metric.metricId] = metric;
          if (_metrics.length >= kMaxMetrics) break;
        } catch (e, st) {
          AppLogger.warn(
            'Performance Monitoring',
            'Skipping corrupt metric: $e',
            e,
            st,
          );
        }
      }
    } catch (e, st) {
      AppLogger.warn(
        'Performance Monitoring',
        'Metrics load failed: $e',
        e,
        st,
      );
    }
  }

  Future<void> _loadAlerts() async {
    try {
      var raw = await AppDB.instance.get(_alertsKey);
      final prefs = _prefs;
      if ((raw == null || raw.isEmpty) && prefs != null) {
        try {
          final legacy = prefs.getStringList('perf_alerts');
          if (legacy != null && legacy.isNotEmpty) {
            raw = jsonEncode(legacy);
            await AppDB.instance.set(_alertsKey, raw);
            await prefs.remove('perf_alerts');
          }
        } catch (e, st) {
          AppLogger.warn(
            'Performance Monitoring',
            'Legacy alerts migration failed: $e',
            e,
            st,
          );
        }
      }
      if (raw == null || raw.isEmpty) return;
      List<dynamic> outer;
      try {
        final decoded = jsonDecode(raw);
        if (decoded is! List) return;
        outer = decoded;
      } catch (e, st) {
        AppLogger.warn(
          'Performance Monitoring',
          'Alerts envelope corrupt: $e',
          e,
          st,
        );
        return;
      }
      _alerts.clear();
      for (final item in outer) {
        try {
          final dynamic rawItem = item is String ? () {
            try {
              return jsonDecode(item);
            } catch (_) {
              return null;
            }
          }() : item;
          final map = StrictJson.asStringMap(rawItem);
          if (map == null) continue;
          _alerts.add(
            PerformanceAlert(
              alertId: '${map['alertId'] ?? 'alert_unknown'}',
              severity: '${map['severity'] ?? 'info'}',
              message: '${map['message'] ?? ''}',
              timestamp:
                  StrictJson.asDateTime(map['timestamp']) ?? DateTime.now(),
            ),
          );
          if (_alerts.length >= kMaxAlerts) break;
        } catch (e, st) {
          AppLogger.warn(
            'Performance Monitoring',
            'Skipping corrupt alert: $e',
            e,
            st,
          );
        }
      }
    } catch (e, st) {
      AppLogger.warn('Performance Monitoring', 'Alerts load failed: $e', e, st);
    }
  }
}

/// Isolate-safe bottleneck grouping result (AB106).
class BottleneckGrouping {
  final List<SlowMethod> slowest;
  final int errorCount;
  final double averageLatency;
  BottleneckGrouping({
    required this.slowest,
    required this.errorCount,
    required this.averageLatency,
  });
}

/// Top-level grouping worker — runs on a background isolate via
/// [ComputeService] (AB106). All inputs are plain JSON-safe maps.
BottleneckGrouping groupBottleneckSnapshot(
  List<Map<String, dynamic>> snapshot,
  Map<String, int> callCounts,
) {
  final methodValues = <String, List<double>>{};
  var errors = 0;
  for (final row in snapshot) {
    final method = row['method'];
    final value = row['value'];
    if (method is! String || value is! num) continue;
    final finite = value.toDouble();
    if (finite.isNaN || finite.isInfinite) continue;
    methodValues.putIfAbsent(method, () => <double>[]).add(finite);
    if (row['status'] == 'error') errors++;
  }
  final slowest = <SlowMethod>[];
  for (final entry in methodValues.entries) {
    final values = entry.value;
    // AB114: guarded — empty lists can never reach `reduce`.
    if (values.isEmpty) continue;
    final sum = values.fold<double>(0.0, (a, b) => a + b);
    final avg = sum / values.length;
    var max = values.first;
    for (final v in values.skip(1)) {
      if (v > max) max = v;
    }
    slowest.add(
      SlowMethod(
        methodName: entry.key,
        avgExecutionTime: avg,
        callCount: callCounts[entry.key] ?? 0,
        maxExecutionTime: max,
      ),
    );
  }
  slowest.sort((a, b) => b.avgExecutionTime.compareTo(a.avgExecutionTime));
  double averageLatency = 0.0;
  if (methodValues.isNotEmpty) {
    double total = 0.0;
    for (final values in methodValues.values) {
      if (values.isEmpty) continue; // AB114
      total += values.fold<double>(0.0, (a, b) => a + b) / values.length;
    }
    averageLatency = total / methodValues.length;
  }
  return BottleneckGrouping(
    slowest: slowest,
    errorCount: errors,
    averageLatency: averageLatency,
  );
}

/// Minimal compat shim so this service reports errors through [AppLogger]
/// with stack traces (AB141) without importing the Firebase-coupled handler.
abstract final class ErrorHandlerCompat {
  static void report(String context, Object error, StackTrace stackTrace) {
    AppLogger.error(context, '$error', error, stackTrace);
  }
}

// ===== DATA MODELS =====

class PerformanceMetric {
  String metricId;
  String metricName;
  double value;
  String unit;
  DateTime timestamp;
  Map<String, dynamic> tags;

  PerformanceMetric({
    required this.metricId,
    required this.metricName,
    required this.value,
    required this.unit,
    required this.timestamp,
    required this.tags,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
    'metricId': metricId,
    'metricName': metricName,
    'value': value,
    'unit': unit,
    'timestamp': timestamp.toIso8601String(),
    'tags': tags,
  };

  factory PerformanceMetric.fromJson(Map<String, dynamic> json) {
    final rawValue = json['value'];
    final value = rawValue is num
        ? rawValue.toDouble()
        : double.tryParse('$rawValue') ?? 0.0;
    final tags = StrictJson.asStringMap(json['tags']) ?? <String, dynamic>{};
    return PerformanceMetric(
      metricId: '${json['metricId'] ?? 'metric_unknown'}',
      metricName: '${json['metricName'] ?? 'unknown'}',
      value: value,
      unit: '${json['unit'] ?? ''}',
      timestamp: StrictJson.asDateTime(json['timestamp']) ?? DateTime.now(),
      tags: tags,
    );
  }
}

class PerformanceAlert {
  String alertId;
  String severity;
  String message;
  DateTime timestamp;

  PerformanceAlert({
    required this.alertId,
    required this.severity,
    required this.message,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
    'alertId': alertId,
    'severity': severity,
    'message': message,
    'timestamp': timestamp.toIso8601String(),
  };
}

class MemoryInfo {
  double estimatedMemoryUsage;
  int metricsStored;
  int alertsStored;
  int methodCallsSince;
  double averageMetricSize;

  MemoryInfo({
    required this.estimatedMemoryUsage,
    required this.metricsStored,
    required this.alertsStored,
    required this.methodCallsSince,
    required this.averageMetricSize,
  });
}

class SlowMethod {
  String methodName;
  double avgExecutionTime;
  int callCount;
  double maxExecutionTime;

  SlowMethod({
    required this.methodName,
    required this.avgExecutionTime,
    required this.callCount,
    required this.maxExecutionTime,
  });
}

class BottleneckAnalysis {
  List<SlowMethod> slowestMethods;
  int frequentErrors;
  double averageLatency;
  List<String> recommendedOptimizations;

  BottleneckAnalysis({
    required this.slowestMethods,
    required this.frequentErrors,
    required this.averageLatency,
    required this.recommendedOptimizations,
  });
}

class PerformanceSummary {
  int sessionUptime;
  int totalMetricsRecorded;
  int totalAlertsGenerated;
  double averageLatency;
  String slowestOperation;
  double memoryEstimate;
  String healthStatus;
  List<String> recommendations;

  PerformanceSummary({
    required this.sessionUptime,
    required this.totalMetricsRecorded,
    required this.totalAlertsGenerated,
    required this.averageLatency,
    required this.slowestOperation,
    required this.memoryEstimate,
    required this.healthStatus,
    required this.recommendations,
  });
}
