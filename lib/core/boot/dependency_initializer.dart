import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/core/boot/startup_dependency_graph.dart';
import 'package:anime_waifu/core/boot/environment_config_validator.dart';
import 'package:anime_waifu/core/boot/config_compatibility_detector.dart';

/// BOOT-001, BOOT-003, BOOT-004, BOOT-010: Top-level dependency initializer
/// managing structured, staged startup execution through the [StartupDependencyGraph].
class DependencyInitializer {
  const DependencyInitializer._();

  static final StartupDependencyGraph graph = StartupDependencyGraph();

  /// Initializes core dependencies through the staged graph.
  static Future<void> initDependencies({
    bool isTestMode = false,
    Map<String, String>? envConfig,
  }) async {
    AppLogger.info('DependencyInitializer', 'Starting dependency initialization sequence...');

    // 1. Environment validation (void; throws on release violations)
    EnvironmentConfigValidator.validate(
      config: envConfig ?? const {},
      isRelease: kReleaseMode && !isTestMode,
    );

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

    // 3. Execute startup graph (Stage A critical)
    await graph.executeStage(StartupStage.stageA_Critical);

    AppLogger.info(
      'DependencyInitializer',
      'Startup sequence finished. Initialized: ${graph.nodes.values.where((n) => n.isInitialized).length}, '
      'Failed: ${graph.nodes.values.where((n) => n.error != null).length}',
    );
  }
}

/// Top-level helper function for initializing dependencies.
Future<void> initDependencies({bool isTestMode = false}) async {
  await DependencyInitializer.initDependencies(isTestMode: isTestMode);
}
