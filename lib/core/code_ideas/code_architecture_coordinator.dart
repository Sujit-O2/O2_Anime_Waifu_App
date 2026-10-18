import 'feature_rollout_manager.dart';
import 'developer_diagnostics.dart';
import 'background_scheduler_controller.dart';
import 'screen_benchmark_monitor.dart';
import 'process_safety_recovery_controller.dart';
import 'architecture_review_manager.dart';

export 'feature_rollout_manager.dart';
export 'developer_diagnostics.dart';
export 'background_scheduler_controller.dart';
export 'screen_benchmark_monitor.dart';
export 'process_safety_recovery_controller.dart';
export 'architecture_review_manager.dart';

/// Consolidated system health and readiness snapshot (C118-C130).
class SystemHealthAndReadinessSnapshot {
  final ReleaseReadinessReport releaseReadiness;
  final FlagAuditReport flagAudit;
  final SchedulerHealthReport schedulerHealth;
  final DuplicationAuditReport duplicationAudit;
  final LegacyReviewReport legacyReview;
  final int pendingMutationsCount;
  final int diagnosticLogsCount;
  final bool isHealthy;

  const SystemHealthAndReadinessSnapshot({
    required this.releaseReadiness,
    required this.flagAudit,
    required this.schedulerHealth,
    required this.duplicationAudit,
    required this.legacyReview,
    required this.pendingMutationsCount,
    required this.diagnosticLogsCount,
    required this.isHealthy,
  });
}

/// Central production-grade coordinator coordinating feature toggles, telemetry,
/// background jobs, screen benchmarking, process safety, and architectural standards
/// for C118 through C130.
class CodeArchitectureCoordinator {
  static final CodeArchitectureCoordinator instance = CodeArchitectureCoordinator();

  final FeatureRolloutManager featureRollout;
  final DeveloperDiagnosticsRecorder diagnostics;
  final BackgroundSchedulerMaintainabilityController scheduler;
  final ScreenBenchmarkMonitor screenBenchmark;
  final ProcessSafetyRecoveryController processSafety;
  final ArchitectureReviewManager architectureReview;

  CodeArchitectureCoordinator({
    FeatureRolloutManager? featureRollout,
    DeveloperDiagnosticsRecorder? diagnostics,
    BackgroundSchedulerMaintainabilityController? scheduler,
    ScreenBenchmarkMonitor? screenBenchmark,
    ProcessSafetyRecoveryController? processSafety,
    ArchitectureReviewManager? architectureReview,
  })  : featureRollout = featureRollout ?? FeatureRolloutManager(),
        diagnostics = diagnostics ?? DeveloperDiagnosticsRecorder(),
        scheduler = scheduler ?? BackgroundSchedulerMaintainabilityController(),
        screenBenchmark = screenBenchmark ?? ScreenBenchmarkMonitor(),
        processSafety = processSafety ?? ProcessSafetyRecoveryController(),
        architectureReview = architectureReview ?? ArchitectureReviewManager();

  /// Runs a comprehensive system health and release readiness evaluation across all sub-controllers.
  SystemHealthAndReadinessSnapshot runConsolidatedHealthCheck({
    int currentDbVersion = 1,
    int targetDbVersion = 1,
    int minSupportedOsApi = 24,
    int targetOsApi = 35,
    List<String> requiredAssets = const [],
    List<String> presentAssets = const [],
  }) {
    // 1. Release readiness (C118)
    final releaseReport = architectureReview.evaluateReleaseReadiness(
      currentDbVersion: currentDbVersion,
      targetDbVersion: targetDbVersion,
      minSupportedOsApi: minSupportedOsApi,
      targetOsApi: targetOsApi,
      requiredAssets: requiredAssets,
      presentAssets: presentAssets,
      activeKillswitches: {
        for (final entry in featureRollout.allFlags.entries)
          entry.key: entry.value.killswitchActive,
      },
    );

    // 2. Feature flags audit (C124)
    final flagReport = featureRollout.auditFeatureFlags();

    // 3. Scheduler health (C122)
    final schedReport = scheduler.getHealthReport();

    // 4. Code duplication (C121)
    final dupReport = architectureReview.analyzeDuplication();

    // 5. Legacy modules review (C130)
    final legacyReport = architectureReview.generateLegacyReviewReport();

    final isOverallHealthy = releaseReport.canProceedToProduction &&
        schedReport.failingTasks == 0 &&
        processSafety.storageHealth == StorageHealth.healthy;

    return SystemHealthAndReadinessSnapshot(
      releaseReadiness: releaseReport,
      flagAudit: flagReport,
      schedulerHealth: schedReport,
      duplicationAudit: dupReport,
      legacyReview: legacyReport,
      pendingMutationsCount: processSafety.pendingMutationsCount,
      diagnosticLogsCount: diagnostics.count,
      isHealthy: isOverallHealthy,
    );
  }

  /// Resets all sub-controllers to initial state (useful for test isolation).
  void reset() {
    featureRollout.reset();
    diagnostics.clear();
    scheduler.reset();
    screenBenchmark.reset();
    processSafety.reset();
    architectureReview.reset();
  }
}
