import 'package:anime_waifu/utils/app_logger.dart';

/// Startup mode for latency measurement (REL-002).
enum StartupType { coldLaunch, hotRestart, appResume }

/// Device tier determined by OS level and RAM (REL-001, REL-012).
enum DevicePerformanceTier { lowEnd, midRange, highEnd }

/// Dependency security risk level (REL-004).
enum DependencyRiskLevel { low, medium, high, critical }

/// Report for a third-party dependency (REL-004).
class DependencyRiskReport {
  final String packageName;
  final String currentVersion;
  final DependencyRiskLevel risk;
  final bool hasKnownVulnerability;
  final bool isDiscontinued;

  const DependencyRiskReport({
    required this.packageName,
    required this.currentVersion,
    required this.risk,
    required this.hasKnownVulnerability,
    required this.isDiscontinued,
  });
}

/// Comprehensive coordinator for release readiness, compatibility, and production stability (REL-001 through REL-020).
class ReleaseReadinessCoordinator {
  static final ReleaseReadinessCoordinator instance = ReleaseReadinessCoordinator();

  // REL-008 & REL-018: Emergency kill switches
  final Map<String, bool> _emergencyKillSwitches = {};

  // REL-020: Edge-case production bug tracking
  final Map<String, bool> _resolvedEdgeCaseBugs = {};

  // Getters
  Map<String, bool> get emergencyKillSwitches => Map.unmodifiable(_emergencyKillSwitches);
  Map<String, bool> get resolvedEdgeCaseBugs => Map.unmodifiable(_resolvedEdgeCaseBugs);

  void reset() {
    _emergencyKillSwitches.clear();
    _resolvedEdgeCaseBugs.clear();
  }

  // ==========================================
  // REL-001: Android Compatibility Matrix
  // ==========================================
  Map<String, dynamic> evaluateAndroidCompatibility({
    required int apiLevel,
    required int ramMb,
    required bool isTabletOrFoldable,
  }) {
    final bool isSupportedApi = apiLevel >= 24 && apiLevel <= 35;
    DevicePerformanceTier tier;
    if (ramMb < 2500 || apiLevel < 28) {
      tier = DevicePerformanceTier.lowEnd;
    } else if (ramMb < 5000 || apiLevel < 31) {
      tier = DevicePerformanceTier.midRange;
    } else {
      tier = DevicePerformanceTier.highEnd;
    }

    return {
      'apiLevel': apiLevel,
      'isSupported': isSupportedApi,
      'tier': tier,
      'supportsMultiWindow': isTabletOrFoldable || apiLevel >= 24,
      'minSdkMet': apiLevel >= 24,
      'targetSdkParity': apiLevel >= 34,
    };
  }

  // ==========================================
  // REL-002: Startup Latency Verification
  // ==========================================
  bool evaluateStartupTiming({
    required StartupType type,
    required Duration latency,
  }) {
    const limits = {
      StartupType.coldLaunch: Duration(milliseconds: 2500),
      StartupType.hotRestart: Duration(milliseconds: 800),
      StartupType.appResume: Duration(milliseconds: 300),
    };

    final allowedLimit = limits[type] ?? const Duration(milliseconds: 2500);
    final withinBudget = latency <= allowedLimit;
    AppLogger.info('ReleaseCoordinator', 'Startup ${type.name}: ${latency.inMilliseconds}ms (limit: ${allowedLimit.inMilliseconds}ms, pass: $withinBudget)');
    return withinBudget;
  }

  // ==========================================
  // REL-003: Debug vs Release Parity
  // ==========================================
  Map<String, dynamic> validateReleaseBuildHealth({
    required bool isReleaseMode,
    required bool assertsDisabled,
    required bool debugBannerDisabled,
    required bool codeObfuscated,
  }) {
    if (!isReleaseMode) {
      return {'isHealthy': true, 'environment': 'debug'};
    }

    final bool isProductionReady = assertsDisabled && debugBannerDisabled && codeObfuscated;
    return {
      'isHealthy': isProductionReady,
      'environment': 'release',
      'assertsDisabled': assertsDisabled,
      'debugBannerDisabled': debugBannerDisabled,
      'codeObfuscated': codeObfuscated,
    };
  }

  // ==========================================
  // REL-004: Dependency Security & Risk Audit
  // ==========================================
  Map<String, dynamic> auditDependencies(List<DependencyRiskReport> reports) {
    int criticalCount = 0;
    int vulnerableCount = 0;
    int discontinuedCount = 0;

    for (final dep in reports) {
      if (dep.risk == DependencyRiskLevel.critical) criticalCount++;
      if (dep.hasKnownVulnerability) vulnerableCount++;
      if (dep.isDiscontinued) discontinuedCount++;
    }

    final bool releaseBlocked = criticalCount > 0 || vulnerableCount > 0;
    return {
      'totalAudited': reports.length,
      'criticalCount': criticalCount,
      'vulnerableCount': vulnerableCount,
      'discontinuedCount': discontinuedCount,
      'releaseBlocked': releaseBlocked,
    };
  }

  // ==========================================
  // REL-005: Build Pipeline Quality Gates
  // ==========================================
  bool evaluateCiPipelineGate({
    required int analyzerIssueCount,
    required bool formattingClean,
    required double testPassRate,
  }) {
    final passed = analyzerIssueCount == 0 && formattingClean && testPassRate >= 1.0;
    AppLogger.info('ReleaseCoordinator', 'CI Pipeline Check: issues=$analyzerIssueCount, format=$formattingClean, tests=$testPassRate -> $passed');
    return passed;
  }

  // ==========================================
  // REL-006: Config Parity (Staging vs Production)
  // ==========================================
  Map<String, dynamic> validateConfigParity({
    required String environment,
    required Map<String, String> configs,
  }) {
    const requiredKeys = ['apiBaseUrl', 'authDomain', 'storageBucket', 'telemetryEndpoint'];
    final missingKeys = <String>[];
    for (final key in requiredKeys) {
      final val = configs[key];
      if (val == null || val.trim().isEmpty) {
        missingKeys.add(key);
      }
    }

    final isProduction = environment.toLowerCase() == 'production';
    final hasDevUrlInProd = isProduction &&
        configs.values.any((val) => val.contains('localhost') || val.contains('10.0.2.2') || val.contains('staging'));

    return {
      'environment': environment,
      'isValid': missingKeys.isEmpty && !hasDevUrlInProd,
      'missingKeys': missingKeys,
      'hasDevUrlInProd': hasDevUrlInProd,
    };
  }

  // ==========================================
  // REL-007: Pre-Rollout Health Checks
  // ==========================================
  bool runPreRolloutHealthCheck({
    required bool isStorageWritable,
    required bool isNetworkReachable,
    required bool areAssetsPresent,
    required double freeDiskSpaceMb,
  }) {
    final isStorageSufficient = freeDiskSpaceMb >= 100.0;
    return isStorageWritable && isNetworkReachable && areAssetsPresent && isStorageSufficient;
  }

  // ==========================================
  // REL-008: Release Candidate Rollback Strategy
  // ==========================================
  bool shouldTriggerRollback({
    required double sampleCrashRate,
    required double baselineCrashRate,
    required int sampleUsers,
  }) {
    if (sampleUsers < 100) return false; // Need sufficient sample size
    // Trigger rollback if crash rate exceeds double the baseline or > 1.5% absolute
    return sampleCrashRate >= 0.015 || (sampleCrashRate > baselineCrashRate * 2.0);
  }

  // ==========================================
  // REL-009: Packaging & Asset Delivery Integrity
  // ==========================================
  Map<String, dynamic> validateAssetPackagingIntegrity({
    required int totalSizeBytes,
    required int maxBudgetBytes,
    required List<String> requiredAssetPaths,
    required List<String> packagedAssetPaths,
  }) {
    final withinBudget = totalSizeBytes <= maxBudgetBytes;
    final missingAssets = requiredAssetPaths.where((path) => !packagedAssetPaths.contains(path)).toList();

    return {
      'withinBudget': withinBudget,
      'totalSizeBytes': totalSizeBytes,
      'maxBudgetBytes': maxBudgetBytes,
      'missingAssets': missingAssets,
      'isIntegrityVerified': withinBudget && missingAssets.isEmpty,
    };
  }

  // ==========================================
  // REL-010: Secret Management Hygiene
  // ==========================================
  Map<String, dynamic> auditSecretHygiene({
    required Map<String, String> environmentVars,
    required bool isProduction,
  }) {
    final leakedHardcodedKeys = <String>[];
    for (final entry in environmentVars.entries) {
      final val = entry.value.toLowerCase();
      if (isProduction && (val.contains('mock') || val.contains('test_key') || val.contains('dummy'))) {
        leakedHardcodedKeys.add(entry.key);
      }
    }

    return {
      'isHygieneSafe': leakedHardcodedKeys.isEmpty,
      'flaggedKeys': leakedHardcodedKeys,
    };
  }

  // ==========================================
  // REL-011: Release Notes & Changelog Validation
  // ==========================================
  bool validateReleaseNotes({
    required String semver,
    required String releaseNotes,
  }) {
    final semverRegex = RegExp(r'^\d+\.\d+\.\d+(\+[0-9a-zA-Z.-]+)?$');
    if (!semverRegex.hasMatch(semver)) return false;
    if (releaseNotes.trim().length < 20) return false;
    return true;
  }

  // ==========================================
  // REL-012: Older Device & OS Feature Gates
  // ==========================================
  Map<String, bool> resolveDeviceFeatureGates({
    required int apiLevel,
    required int ramMb,
  }) {
    final isLowEnd = apiLevel < 29 || ramMb < 3000;
    return {
      'enableLive2d60Fps': !isLowEnd,
      'enableBlurShaders': !isLowEnd,
      'enableOnDeviceTts': ramMb >= 4000,
      'enableLocalLlmFallback': ramMb >= 6000,
    };
  }

  // ==========================================
  // REL-013: Signing Certificate Integrity
  // ==========================================
  bool verifySigningCertificate({
    required String sha256Fingerprint,
    required String expectedReleaseFingerprint,
  }) {
    if (sha256Fingerprint.isEmpty || expectedReleaseFingerprint.isEmpty) return false;
    return sha256Fingerprint.toUpperCase() == expectedReleaseFingerprint.toUpperCase();
  }

  // ==========================================
  // REL-014: Staging Canary Validation
  // ==========================================
  bool validateStagingCanary({
    required int completedTestScenarios,
    required int totalRequiredScenarios,
    required bool smokeTestClean,
  }) {
    return smokeTestClean && completedTestScenarios == totalRequiredScenarios;
  }

  // ==========================================
  // REL-015: Feature Flags & Percentage Rollout
  // ==========================================
  bool isFeatureEnabledForUser({
    required String featureFlagKey,
    required String userId,
    required int rolloutPercentage, // 0 to 100
  }) {
    if (isEmergencyKilled(featureFlagKey)) {
      return false;
    }
    if (rolloutPercentage <= 0) return false;
    if (rolloutPercentage >= 100) return true;

    final hash = (featureFlagKey + userId).hashCode.abs();
    final bucket = hash % 100;
    return bucket < rolloutPercentage;
  }

  // ==========================================
  // REL-016: Premium Feature Quality Gate
  // ==========================================
  bool evaluatePremiumFeatureQualityGate({
    required double crashFreeSessionRate,
    required double userSatisfactionRating,
    required Duration p95Latency,
  }) {
    final meetsStability = crashFreeSessionRate >= 0.995;
    final meetsSatisfaction = userSatisfactionRating >= 4.2;
    final meetsPerformance = p95Latency <= const Duration(milliseconds: 1500);

    return meetsStability && meetsSatisfaction && meetsPerformance;
  }

  // ==========================================
  // REL-017: Health Telemetry Spike Alarm
  // ==========================================
  bool detectTelemetryAnomaly({
    required int activeErrorsLastHour,
    required int baselineErrorsPerHour,
  }) {
    if (baselineErrorsPerHour <= 0) {
      return activeErrorsLastHour > 50;
    }
    return activeErrorsLastHour > (baselineErrorsPerHour * 2.5);
  }

  // ==========================================
  // REL-018: Rollback & Emergency Kill Switches
  // ==========================================
  void setEmergencyKillSwitch(String featureKey, bool isKilled) {
    _emergencyKillSwitches[featureKey] = isKilled;
    AppLogger.warn('ReleaseCoordinator', 'Kill switch for $featureKey set to: $isKilled');
  }

  bool isEmergencyKilled(String featureKey) {
    return _emergencyKillSwitches[featureKey] ?? false;
  }

  // ==========================================
  // REL-019: AI & Platform Integration Readiness
  // ==========================================
  Map<String, dynamic> checkAiIntegrationReadiness({
    required Duration geminiP95Latency,
    required int remainingDailyQuota,
    required bool promptTemplatesValid,
  }) {
    final latencyOk = geminiP95Latency <= const Duration(milliseconds: 3000);
    final quotaOk = remainingDailyQuota > 100;
    final isReady = latencyOk && quotaOk && promptTemplatesValid;

    return {
      'isReady': isReady,
      'latencyOk': latencyOk,
      'quotaOk': quotaOk,
      'promptTemplatesValid': promptTemplatesValid,
    };
  }

  // ==========================================
  // REL-020: Production Bug Fix Registry
  // ==========================================
  void registerEdgeCaseBugFix(String bugId, {required bool isVerified}) {
    _resolvedEdgeCaseBugs[bugId] = isVerified;
    AppLogger.info('ReleaseCoordinator', 'Registered bug fix $bugId (verified: $isVerified)');
  }

  bool isEdgeCaseBugResolved(String bugId) {
    return _resolvedEdgeCaseBugs[bugId] ?? false;
  }
}
