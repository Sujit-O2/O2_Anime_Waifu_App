import 'package:anime_waifu/utils/app_logger.dart';

// ---------------------------------------------------------------------------
// C52 — Voice/Wake-Word Performance
// VoicePipelineMonitor tracks latency at each stage of the voice pipeline and
// surfaces average latencies and slow-stage warnings.
// ---------------------------------------------------------------------------

const _kTag = 'VoicePipelineMonitor';
const _kMaxSessions = 10;
const _kSlowThreshold = Duration(seconds: 2);

/// The ordered stages of the voice pipeline.
enum PipelineStage {
  wakeDetected,
  sttStart,
  sttComplete,
  llmResponseStart,
  llmResponseComplete,
  ttsStart,
  ttsComplete,
}

/// C52 — Singleton that records per-stage latency measurements across the last
/// [_kMaxSessions] pipeline runs and surfaces aggregate reports.
class VoicePipelineMonitor {
  VoicePipelineMonitor._();
  static final VoicePipelineMonitor instance = VoicePipelineMonitor._();

  // Ring buffer of measurements per stage.
  final Map<PipelineStage, List<Duration>> _measurements = {
    for (final s in PipelineStage.values) s: [],
  };

  // ── Recording ───────────────────────────────────────────────────────────────

  /// Record the [elapsed] duration for a pipeline [stage].
  ///
  /// Automatically warns via [AppLogger] if [elapsed] exceeds the slow
  /// threshold of 2 seconds.
  void recordStage(PipelineStage stage, Duration elapsed) {
    final buffer = _measurements.putIfAbsent(stage, () => []);
    buffer.add(elapsed);
    // Keep rolling window of last [_kMaxSessions] entries.
    if (buffer.length > _kMaxSessions) {
      buffer.removeAt(0);
    }

    if (elapsed > _kSlowThreshold) {
      AppLogger.warn(
        _kTag,
        'Slow pipeline stage: ${stage.name} took ${elapsed.inMilliseconds}ms '
        '(threshold: ${_kSlowThreshold.inMilliseconds}ms)',
      );
    } else {
      AppLogger.debug(
        _kTag,
        'Stage ${stage.name}: ${elapsed.inMilliseconds}ms',
      );
    }
  }

  // ── Querying ─────────────────────────────────────────────────────────────────

  /// Returns the mean [Duration] for [stage] across the recorded sessions.
  /// Returns [Duration.zero] if no data is available.
  Duration averageLatency(PipelineStage stage) {
    final samples = _measurements[stage] ?? const <Duration>[];
    if (samples.isEmpty) return Duration.zero;
    final totalMs = samples.fold<int>(
      0,
      (sum, d) => sum + d.inMilliseconds,
    );
    return Duration(milliseconds: totalMs ~/ samples.length);
  }

  /// Returns a map of all pipeline stages to their average latency.
  Map<PipelineStage, Duration> pipelineReport() {
    final report = <PipelineStage, Duration>{};
    for (final stage in PipelineStage.values) {
      report[stage] = averageLatency(stage);
    }
    return report;
  }

  /// Resets all recorded measurements.
  void reset() {
    for (final buffer in _measurements.values) {
      buffer.clear();
    }
    AppLogger.debug(_kTag, 'Measurements reset');
  }
}
