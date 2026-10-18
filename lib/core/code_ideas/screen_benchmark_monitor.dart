import 'dart:math';

/// Phase in a screen lifecycle benchmark (C123).
enum ScreenTracePhase {
  mount,
  firstFrame,
  dataLoaded,
  interactive,
  disposed,
}

/// A completed performance benchmark trace for a screen session (C123).
class ScreenBenchmarkTrace {
  final String traceId;
  final String screenName;
  final String? route;
  final DateTime startTime;
  final Duration? firstFrameDuration;
  final Duration? dataLoadDuration;
  final Duration timeToInteractive;
  final int totalFrames;
  final int slowFrames; // Frames taking > 16.6ms
  final int droppedFrames; // Frames taking > 33.3ms
  final bool isSlow;

  const ScreenBenchmarkTrace({
    required this.traceId,
    required this.screenName,
    this.route,
    required this.startTime,
    this.firstFrameDuration,
    this.dataLoadDuration,
    required this.timeToInteractive,
    this.totalFrames = 0,
    this.slowFrames = 0,
    this.droppedFrames = 0,
    required this.isSlow,
  });

  double get jankRate => totalFrames > 0 ? (slowFrames / totalFrames) : 0.0;
}

/// Aggregated performance summary and latency percentiles for a screen (C123).
class ScreenPerformanceMetrics {
  final String screenName;
  final int sampleCount;
  final double avgTimeToInteractiveMs;
  final double p50TimeToInteractiveMs;
  final double p90TimeToInteractiveMs;
  final double p99TimeToInteractiveMs;
  final double slowScreenRate;
  final double avgJankRate;

  const ScreenPerformanceMetrics({
    required this.screenName,
    required this.sampleCount,
    required this.avgTimeToInteractiveMs,
    required this.p50TimeToInteractiveMs,
    required this.p90TimeToInteractiveMs,
    required this.p99TimeToInteractiveMs,
    required this.slowScreenRate,
    required this.avgJankRate,
  });
}

class _ActiveTrace {
  final String traceId;
  final String screenName;
  final String? route;
  final DateTime startTime;
  final Stopwatch stopwatch;
  Duration? firstFrameDuration;
  Duration? dataLoadDuration;
  int totalFrames = 0;
  int slowFrames = 0;
  int droppedFrames = 0;

  _ActiveTrace({
    required this.traceId,
    required this.screenName,
    this.route,
    required this.startTime,
  }) : stopwatch = Stopwatch()..start();
}

/// Screen benchmarking & latency monitor tracking P50/P90/P99 latency and frame jank (C123).
class ScreenBenchmarkMonitor {
  final Duration slowThreshold;
  final Map<String, _ActiveTrace> _activeTraces = {};
  final Map<String, List<ScreenBenchmarkTrace>> _history = {};
  final List<void Function(ScreenBenchmarkTrace)> _slowScreenListeners = [];
  int _traceCounter = 0;

  ScreenBenchmarkMonitor({
    this.slowThreshold = const Duration(milliseconds: 500),
  });

  void addSlowScreenListener(void Function(ScreenBenchmarkTrace) listener) {
    _slowScreenListeners.add(listener);
  }

  void removeSlowScreenListener(void Function(ScreenBenchmarkTrace) listener) {
    _slowScreenListeners.remove(listener);
  }

  /// Start benchmarking a screen transition/mount (C123).
  String startTrace(String screenName, {String? route}) {
    _traceCounter++;
    final traceId = 'trace_${screenName}_${DateTime.now().millisecondsSinceEpoch}_$_traceCounter';
    _activeTraces[traceId] = _ActiveTrace(
      traceId: traceId,
      screenName: screenName,
      route: route,
      startTime: DateTime.now(),
    );
    return traceId;
  }

  void recordFirstFrame(String traceId) {
    final trace = _activeTraces[traceId];
    if (trace != null && trace.firstFrameDuration == null) {
      trace.firstFrameDuration = trace.stopwatch.elapsed;
    }
  }

  void recordDataLoaded(String traceId) {
    final trace = _activeTraces[traceId];
    if (trace != null && trace.dataLoadDuration == null) {
      trace.dataLoadDuration = trace.stopwatch.elapsed;
    }
  }

  /// Records a frame render duration to measure jank (C123).
  void recordFrame(String traceId, Duration frameDuration) {
    final trace = _activeTraces[traceId];
    if (trace != null) {
      trace.totalFrames++;
      if (frameDuration.inMilliseconds > 16) {
        trace.slowFrames++;
      }
      if (frameDuration.inMilliseconds > 33) {
        trace.droppedFrames++;
      }
    }
  }

  /// Completes the benchmark trace when the screen becomes interactive (C123).
  ScreenBenchmarkTrace? completeTrace(String traceId) {
    final active = _activeTraces.remove(traceId);
    if (active == null) return null;

    active.stopwatch.stop();
    final tti = active.stopwatch.elapsed;
    final isSlow = tti > slowThreshold || (active.totalFrames > 0 && (active.slowFrames / active.totalFrames) > 0.2);

    final completed = ScreenBenchmarkTrace(
      traceId: active.traceId,
      screenName: active.screenName,
      route: active.route,
      startTime: active.startTime,
      firstFrameDuration: active.firstFrameDuration,
      dataLoadDuration: active.dataLoadDuration,
      timeToInteractive: tti,
      totalFrames: active.totalFrames,
      slowFrames: active.slowFrames,
      droppedFrames: active.droppedFrames,
      isSlow: isSlow,
    );

    final historyList = _history.putIfAbsent(active.screenName, () => []);
    historyList.add(completed);
    if (historyList.length > 100) {
      historyList.removeAt(0); // keep recent 100 traces per screen
    }

    if (isSlow) {
      for (final listener in _slowScreenListeners) {
        listener(completed);
      }
    }

    return completed;
  }

  /// Aggregates historical traces for a screen and computes latency percentiles (C123).
  ScreenPerformanceMetrics? getMetrics(String screenName) {
    final traces = _history[screenName];
    if (traces == null || traces.isEmpty) return null;

    final latencies = traces.map((t) => t.timeToInteractive.inMilliseconds.toDouble()).toList()
      ..sort();

    final count = traces.length;
    final avgTti = latencies.reduce((a, b) => a + b) / count;
    final p50 = _percentile(latencies, 0.50);
    final p90 = _percentile(latencies, 0.90);
    final p99 = _percentile(latencies, 0.99);

    final slowCount = traces.where((t) => t.isSlow).length;
    final slowRate = slowCount / count;

    final totalJank = traces.map((t) => t.jankRate).reduce((a, b) => a + b);
    final avgJank = totalJank / count;

    return ScreenPerformanceMetrics(
      screenName: screenName,
      sampleCount: count,
      avgTimeToInteractiveMs: avgTti,
      p50TimeToInteractiveMs: p50,
      p90TimeToInteractiveMs: p90,
      p99TimeToInteractiveMs: p99,
      slowScreenRate: slowRate,
      avgJankRate: avgJank,
    );
  }

  Map<String, ScreenPerformanceMetrics> getAllMetrics() {
    final result = <String, ScreenPerformanceMetrics>{};
    for (final screenName in _history.keys) {
      final metrics = getMetrics(screenName);
      if (metrics != null) {
        result[screenName] = metrics;
      }
    }
    return result;
  }

  double _percentile(List<double> sortedValues, double percentile) {
    if (sortedValues.isEmpty) return 0.0;
    if (sortedValues.length == 1) return sortedValues.first;
    final index = (percentile * (sortedValues.length - 1)).round();
    final clamped = min(max(0, index), sortedValues.length - 1);
    return sortedValues[clamped];
  }

  void reset() {
    _activeTraces.clear();
    _history.clear();
    _slowScreenListeners.clear();
  }
}
