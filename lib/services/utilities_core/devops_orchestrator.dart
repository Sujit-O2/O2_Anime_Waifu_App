import 'package:anime_waifu/services/analytics_monitoring/advanced_performance_monitoring.dart';
import 'package:anime_waifu/services/utilities_core/crash_reporting_service.dart';

import 'orchestrator_service_status.dart';

/// Domain orchestrator for DevOps & monitoring (Tier 4 of the mega facade).
///
/// Owns [CrashReportingService] and [AdvancedPerformanceMonitoring], plus the
/// tracking/logging slices of `processMegaInteraction` and the `performance`
/// slice of `generateMegaDashboard`.
class DevOpsOrchestrator {
  late CrashReportingService _crashReporting;
  late AdvancedPerformanceMonitoring _performanceMonitoring;

  final Map<String, ServiceStatus> _status = {};

  Map<String, ServiceStatus> get serviceStatuses => _status;

  CrashReportingService get crashReporting => _crashReporting;
  AdvancedPerformanceMonitoring get performanceMonitoring =>
      _performanceMonitoring;

  Future<void> initializeAll() async {
    _crashReporting = CrashReportingService();
    _performanceMonitoring = AdvancedPerformanceMonitoring();

    await Future.wait([
      _crashReporting.initialize(),
      _performanceMonitoring.initialize(),
    ]);

    _track('Crash Reporting', 'DevOps', 'Error Tracking & Analysis');
    _track('Performance Monitor', 'DevOps', 'Bottleneck Detection');
  }

  /// Performance-tracking step of `processMegaInteraction`.
  Future<void> recordInteractionMetric({
    required String interactionType,
    Map<String, dynamic>? metadata,
  }) async {
    await _performanceMonitoring.recordMetric(
      metricName: interactionType,
      value: (metadata?['duration'] as int? ?? 0).toDouble(),
      unit: 'ms',
    );
  }

  /// Session-logging step of `processMegaInteraction`.
  Future<void> recordInteractionEvent({
    required String interactionType,
    required String userId,
    required String content,
  }) async {
    await _crashReporting.recordSessionEvent(
      'USER_$interactionType',
      data: {'userId': userId, 'content': content},
    );
  }

  /// Error path of `processMegaInteraction`.
  Future<void> logOrchestrationError(Object error) async {
    await _crashReporting.logError(
      message: 'Error in mega interaction: $error',
      category: 'orchestration',
    );
  }

  /// `performance` slice of `generateMegaDashboard`.
  Future<Map<String, dynamic>> buildPerformanceSection() async {
    return {
      'health': await _performanceMonitoring.generatePerformanceSummary(),
      'bottlenecks': await _performanceMonitoring.analyzeBottlenecks(),
    };
  }

  void _track(String name, String category, String description) {
    _status[name] = ServiceStatus(
      name: name,
      category: category,
      initialized: true,
      initTime: DateTime.now(),
      description: description,
    );
  }
}
