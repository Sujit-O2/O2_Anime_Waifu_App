import 'dart:collection';
import 'dart:convert';

/// Severity level for diagnostics logs (C120).
enum DiagnosticSeverity {
  debug,
  info,
  warning,
  error,
  critical,
}

/// Core subsystem producing the telemetry (C120).
enum DiagnosticSubsystem {
  startup,
  network,
  storage,
  scheduler,
  screen,
  ai,
  lifecycle,
  security,
  general,
}

/// A structured telemetry log entry (C120).
class DiagnosticLogEntry {
  final String id;
  final DateTime timestamp;
  final DiagnosticSeverity severity;
  final DiagnosticSubsystem subsystem;
  final String tag;
  final String message;
  final String? correlationId;
  final Map<String, dynamic> metadata;
  final String? stackTrace;

  DiagnosticLogEntry({
    required this.id,
    required this.timestamp,
    required this.severity,
    required this.subsystem,
    required this.tag,
    required this.message,
    this.correlationId,
    Map<String, dynamic>? metadata,
    this.stackTrace,
  }) : metadata = _sanitizeMetadata(metadata ?? const <String, dynamic>{});

  /// Automatically redacts sensitive fields like passwords, tokens, and keys.
  static Map<String, dynamic> _sanitizeMetadata(Map<String, dynamic> source) {
    final sanitized = <String, dynamic>{};
    final sensitivePatterns = [
      'password',
      'token',
      'secret',
      'key',
      'auth',
      'bearer',
      'credential',
      'pin',
      'credit_card',
    ];

    for (final entry in source.entries) {
      final lowerKey = entry.key.toLowerCase();
      final isSensitive = sensitivePatterns.any((pattern) => lowerKey.contains(pattern));
      if (isSensitive) {
        sanitized[entry.key] = '***REDACTED***';
      } else if (entry.value is Map<String, dynamic>) {
        sanitized[entry.key] = _sanitizeMetadata(entry.value as Map<String, dynamic>);
      } else {
        sanitized[entry.key] = entry.value;
      }
    }
    return sanitized;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'severity': severity.name,
      'subsystem': subsystem.name,
      'tag': tag,
      'message': message,
      if (correlationId != null) 'correlationId': correlationId,
      'metadata': metadata,
      if (stackTrace != null) 'stackTrace': stackTrace,
    };
  }
}

/// Exportable developer diagnostic bundle containing system snapshots and logs (C120).
class DiagnosticBundle {
  final String bundleId;
  final DateTime createdAt;
  final String appVersion;
  final String platform;
  final double? memoryPressureMb;
  final Map<String, bool> activeFlags;
  final List<DiagnosticLogEntry> recentLogs;
  final Map<String, dynamic> systemMetrics;

  const DiagnosticBundle({
    required this.bundleId,
    required this.createdAt,
    required this.appVersion,
    required this.platform,
    this.memoryPressureMb,
    required this.activeFlags,
    required this.recentLogs,
    required this.systemMetrics,
  });

  Map<String, dynamic> toJson() {
    return {
      'bundleId': bundleId,
      'createdAt': createdAt.toIso8601String(),
      'appVersion': appVersion,
      'platform': platform,
      if (memoryPressureMb != null) 'memoryPressureMb': memoryPressureMb,
      'activeFlags': activeFlags,
      'recentLogs': recentLogs.map((e) => e.toJson()).toList(),
      'systemMetrics': systemMetrics,
    };
  }

  String exportJsonString({bool pretty = false}) {
    final encoder = pretty ? const JsonEncoder.withIndent('  ') : const JsonEncoder();
    return encoder.convert(toJson());
  }
}

/// In-memory ring buffer developer diagnostics recorder (C120).
class DeveloperDiagnosticsRecorder {
  final int maxEntries;
  final Queue<DiagnosticLogEntry> _ringBuffer = Queue<DiagnosticLogEntry>();
  int _counter = 0;

  DeveloperDiagnosticsRecorder({this.maxEntries = 250});

  /// Records a structured diagnostic log entry with ring-buffer eviction (C120).
  void record(DiagnosticLogEntry entry) {
    if (_ringBuffer.length >= maxEntries) {
      _ringBuffer.removeFirst();
    }
    _ringBuffer.addLast(entry);
  }

  /// Convenience log helper
  void log({
    required DiagnosticSeverity severity,
    required DiagnosticSubsystem subsystem,
    required String tag,
    required String message,
    String? correlationId,
    Map<String, dynamic>? metadata,
    String? stackTrace,
  }) {
    _counter++;
    final entry = DiagnosticLogEntry(
      id: 'diag_${DateTime.now().millisecondsSinceEpoch}_$_counter',
      timestamp: DateTime.now(),
      severity: severity,
      subsystem: subsystem,
      tag: tag,
      message: message,
      correlationId: correlationId,
      metadata: metadata,
      stackTrace: stackTrace,
    );
    record(entry);
  }

  void debug(String tag, String message, {String? correlationId, Map<String, dynamic>? metadata}) {
    log(
      severity: DiagnosticSeverity.debug,
      subsystem: DiagnosticSubsystem.general,
      tag: tag,
      message: message,
      correlationId: correlationId,
      metadata: metadata,
    );
  }

  void info(String tag, String message, {String? correlationId, Map<String, dynamic>? metadata}) {
    log(
      severity: DiagnosticSeverity.info,
      subsystem: DiagnosticSubsystem.general,
      tag: tag,
      message: message,
      correlationId: correlationId,
      metadata: metadata,
    );
  }

  void warn(String tag, String message, {String? correlationId, Map<String, dynamic>? metadata}) {
    log(
      severity: DiagnosticSeverity.warning,
      subsystem: DiagnosticSubsystem.general,
      tag: tag,
      message: message,
      correlationId: correlationId,
      metadata: metadata,
    );
  }

  void error(
    String tag,
    String message, {
    String? correlationId,
    Map<String, dynamic>? metadata,
    String? stackTrace,
  }) {
    log(
      severity: DiagnosticSeverity.error,
      subsystem: DiagnosticSubsystem.general,
      tag: tag,
      message: message,
      correlationId: correlationId,
      metadata: metadata,
      stackTrace: stackTrace,
    );
  }

  /// Filter diagnostic entries by severity, subsystem, correlationId, or keyword search.
  List<DiagnosticLogEntry> query({
    DiagnosticSeverity? minSeverity,
    DiagnosticSubsystem? subsystem,
    String? correlationId,
    String? searchQuery,
    int? limit,
  }) {
    var filtered = _ringBuffer.toList();

    if (minSeverity != null) {
      filtered = filtered
          .where((entry) => entry.severity.index >= minSeverity.index)
          .toList();
    }

    if (subsystem != null) {
      filtered = filtered.where((entry) => entry.subsystem == subsystem).toList();
    }

    if (correlationId != null) {
      filtered = filtered.where((entry) => entry.correlationId == correlationId).toList();
    }

    if (searchQuery != null && searchQuery.isNotEmpty) {
      final queryLower = searchQuery.toLowerCase();
      filtered = filtered.where((entry) {
        return entry.message.toLowerCase().contains(queryLower) ||
            entry.tag.toLowerCase().contains(queryLower);
      }).toList();
    }

    if (limit != null && filtered.length > limit) {
      filtered = filtered.sublist(filtered.length - limit);
    }

    return filtered;
  }

  /// Creates a complete diagnostic bundle for issue reporting and debugging (C120).
  DiagnosticBundle createBundle({
    required String appVersion,
    required String platform,
    double? memoryPressureMb,
    Map<String, bool>? activeFlags,
    Map<String, dynamic>? systemMetrics,
  }) {
    return DiagnosticBundle(
      bundleId: 'bundle_${DateTime.now().millisecondsSinceEpoch}',
      createdAt: DateTime.now(),
      appVersion: appVersion,
      platform: platform,
      memoryPressureMb: memoryPressureMb,
      activeFlags: activeFlags ?? const <String, bool>{},
      recentLogs: List.unmodifiable(_ringBuffer),
      systemMetrics: systemMetrics ?? const <String, dynamic>{},
    );
  }

  int get count => _ringBuffer.length;

  void clear() {
    _ringBuffer.clear();
  }
}
