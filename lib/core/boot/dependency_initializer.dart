import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/core/boot/startup_dependency_graph.dart';
import 'package:anime_waifu/core/boot/startup_guard.dart';
import 'package:anime_waifu/core/boot/startup_recovery.dart';
import 'package:anime_waifu/core/boot/environment_config_validator.dart';
import 'package:anime_waifu/core/boot/config_compatibility_detector.dart';

/// BOOT-001, BOOT-003, BOOT-004, BOOT-010: Top-level dependency initializer
/// managing structured, staged startup execution through the [StartupDependencyGraph]
/// and guarded by [StartupGuard].
class DependencyInitializer {
  const DependencyInitializer._();

  static final StartupDependencyGraph graph = StartupDependencyGraph();
  static final StartupGuard guard = StartupGuard();
  static final StartupRecoveryCoordinator recovery = StartupRecoveryCoordinator();

  /// Initializes core dependencies through the staged graph.
  static Future<StartupExecutionSummary> initDependencies({
    bool isTestMode = false,
    Map<String, String>? envConfig,
  }) async {
    return guard.runGuarded(() async {
      AppLogger.info('DependencyInitializer', 'Starting dependency initialization sequence...');

      // 1. Environment validation
      final envResult = EnvironmentConfigValidator.validate(
        env: envConfig ?? const {},
        isRelease: kReleaseMode && !isTestMode,
      );
      if (!envResult.isValid) {
        AppLogger.error('DependencyInitializer', 'Environment validation failed:\n${envResult.summary}');
        if (kReleaseMode && !isTestMode) {
          throw StateError('Release environment configuration is invalid: ${envResult.issues.first.message}');
        }
      }

      // 2. Compatibility check on defaults
      final compatResult = ConfigCompatibilityDetector.evaluate(
        activeConfig: {
          for (final flag in FeatureFlagRegistry.allFlags)
            flag.key: flag.defaultValue,
        },
      );
      if (!compatResult.isValid) {
        AppLogger.warn('DependencyInitializer', 'Default configuration required adjustments.');
      }

      // 3. Execute startup graph
      final summary = await graph.execute(
        onCriticalFailure: (error) {
          recovery.recordFailure(error);
        },
      );

      AppLogger.info(
        'DependencyInitializer',
        'Startup sequence finished. Initialized: ${summary.initializedCount}, '
        'Failed: ${summary.failedCount}, Deferred: ${summary.deferredCount}, '
        'Elapsed: ${summary.totalElapsed.inMilliseconds}ms',
      );

      return summary;
    });
  }

  /// Resets state for tests.
  @visibleForTesting
  static void resetForTesting() {
    guard.reset();
    recovery.reset();
  }
}

/// Top-level helper function for initializing dependencies.
Future<StartupExecutionSummary> initDependencies({bool isTestMode = false}) async {
  return DependencyInitializer.initDependencies(isTestMode: isTestMode);
}
