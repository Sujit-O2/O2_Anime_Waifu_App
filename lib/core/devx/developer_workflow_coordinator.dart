import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Clean developer environment prerequisite check (DEVX-001).
class DeveloperToolchainPrerequisites {
  final String requiredFlutterVersionPattern;
  final String requiredDartVersionPattern;
  final String minJavaVersion;
  final int minAndroidSdkApi;
  final List<String> requiredSystemTools;

  const DeveloperToolchainPrerequisites({
    required this.requiredFlutterVersionPattern,
    required this.requiredDartVersionPattern,
    required this.minJavaVersion,
    required this.minAndroidSdkApi,
    required this.requiredSystemTools,
  });

  static const DeveloperToolchainPrerequisites current = DeveloperToolchainPrerequisites(
    requiredFlutterVersionPattern: '>=3.24.0',
    requiredDartVersionPattern: '>=3.5.0',
    minJavaVersion: '17',
    minAndroidSdkApi: 34,
    requiredSystemTools: ['git', 'flutter', 'dart', 'java'],
  );
}

/// Tiered presubmit check gates (DEVX-006).
enum PresubmitGateTier {
  fastLocalGate,      // < 90 seconds: format, analyze, fast unit tests
  thoroughCiGate,     // < 10 minutes: integration tests, widget goldens, license checks
  releaseHardeningGate // < 25 minutes: release AAB build, hermeticity check, full regression
}

/// Step definition for fail-fast build scripts (DEVX-010).
class BuildPipelineStep {
  final String stepId;
  final String stepName;
  final String command;
  final PresubmitGateTier tier;
  final bool isRequired;

  const BuildPipelineStep({
    required this.stepId,
    required this.stepName,
    required this.command,
    required this.tier,
    this.isRequired = true,
  });
}

/// Formatted CI failure reporting entry (DEVX-007).
class CiFailureReport {
  final String failingJobName;
  final String command;
  final String? failingFile;
  final int? failingLine;
  final String rawErrorMessage;
  final String actionableRemedy;

  const CiFailureReport({
    required this.failingJobName,
    required this.command,
    this.failingFile,
    this.failingLine,
    required this.rawErrorMessage,
    required this.actionableRemedy,
  });

  String formatForGitHubAnnotations() {
    final filePart = failingFile != null ? 'file=$failingFile,' : '';
    final linePart = failingLine != null ? 'line=$failingLine,' : '';
    return '::error $filePart${linePart}title=CI Check Failed ($failingJobName)::$rawErrorMessage\nAction: $actionableRemedy';
  }
}

/// Specification for required environment variables with secret masking (DEVX-009).
class EnvironmentSecretSpec {
  final String key;
  final bool isSecret;
  final bool isRequired;
  final int minLength;

  const EnvironmentSecretSpec({
    required this.key,
    required this.isSecret,
    this.isRequired = true,
    this.minLength = 8,
  });
}

/// Validation result for environment variables (DEVX-009).
class EnvVarValidationResult {
  final bool isValid;
  final List<String> missingKeys;
  final List<String> invalidKeys;
  final Map<String, String> maskedAuditLog;

  const EnvVarValidationResult({
    required this.isValid,
    required this.missingKeys,
    required this.invalidKeys,
    required this.maskedAuditLog,
  });
}

/// Dependency upgrade policy classification (DEVX-012).
enum DependencyUpgradeType {
  patchBump,
  minorFeatureBump,
  majorBreakingBump,
}

class DependencyUpgradePolicy {
  final DependencyUpgradeType type;
  final String requiredApprovalRole;
  final bool requiresArchitectureSignoff;
  final bool requiresSecurityScan;

  const DependencyUpgradePolicy({
    required this.type,
    required this.requiredApprovalRole,
    required this.requiresArchitectureSignoff,
    required this.requiresSecurityScan,
  });

  static const Map<DependencyUpgradeType, DependencyUpgradePolicy> policies = {
    DependencyUpgradeType.patchBump: DependencyUpgradePolicy(
      type: DependencyUpgradeType.patchBump,
      requiredApprovalRole: 'Any Senior Engineer',
      requiresArchitectureSignoff: false,
      requiresSecurityScan: true,
    ),
    DependencyUpgradeType.minorFeatureBump: DependencyUpgradePolicy(
      type: DependencyUpgradeType.minorFeatureBump,
      requiredApprovalRole: 'Subsystem Owner / Tech Lead',
      requiresArchitectureSignoff: false,
      requiresSecurityScan: true,
    ),
    DependencyUpgradeType.majorBreakingBump: DependencyUpgradePolicy(
      type: DependencyUpgradeType.majorBreakingBump,
      requiredApprovalRole: 'Principal Architect + Tech Lead',
      requiresArchitectureSignoff: true,
      requiresSecurityScan: true,
    ),
  };
}

/// Package license audit status (DEVX-013).
enum LicenseComplianceStatus {
  compliant,
  requiresReview,
  prohibitedCopyleft,
}

/// Maintenance script record with deprecation guidance (DEVX-011).
class MaintenanceScriptRecord {
  final String scriptPath;
  final bool isDeprecated;
  final String? replacementCommand;
  final String purposeDescription;

  const MaintenanceScriptRecord({
    required this.scriptPath,
    required this.isDeprecated,
    this.replacementCommand,
    required this.purposeDescription,
  });
}

/// Deterministic test fixture environment configuration (DEVX-014).
class DeterministicFixtureEnvironment {
  final DateTime fixedUtcTimestamp;
  final int fixedRandomSeed;
  final String isolatedStorageDirectory;
  final bool disableNetworkCalls;

  const DeterministicFixtureEnvironment({
    required this.fixedUtcTimestamp,
    required this.fixedRandomSeed,
    required this.isolatedStorageDirectory,
    this.disableNetworkCalls = true,
  });
}

/// DEVX-001 through DEVX-015:
/// Developer Workflow and Build-System Coordinator.
class DeveloperWorkflowCoordinator {
  static final DeveloperWorkflowCoordinator instance = DeveloperWorkflowCoordinator();

  // Known maintenance scripts catalogue (DEVX-011)
  final Map<String, MaintenanceScriptRecord> _scripts = {};

  // Standard pipeline steps (DEVX-002, DEVX-006, DEVX-010)
  final List<BuildPipelineStep> _pipelineSteps = [];

  // Allowed license list (DEVX-013)
  final Set<String> _permissiveLicenses = {
    'MIT',
    'Apache-2.0',
    'BSD-3-Clause',
    'BSD-2-Clause',
    'ISC',
    'Unlicense',
  };

  final Set<String> _bannedCopyleftLicenses = {
    'GPL-2.0',
    'GPL-3.0',
    'AGPL-3.0',
    'LGPL-2.1',
    'LGPL-3.0',
    'SSPL',
  };

  DeveloperWorkflowCoordinator() {
    _initPipelineSteps();
    _initMaintenanceScripts();
  }

  /// DEVX-001: Returns comprehensive setup and prerequisites validation checklist.
  Map<String, dynamic> verifyDeveloperEnvironment({
    required String detectedFlutterVersion,
    required String detectedDartVersion,
    required String detectedJavaVersion,
    required int detectedAndroidSdkApi,
  }) {
    final issues = <String>[];
    if (!detectedFlutterVersion.contains('3.24') && !detectedFlutterVersion.contains('3.27')) {
      issues.add('Flutter version ($detectedFlutterVersion) does not meet recommended standard (>=3.24.0)');
    }
    if (!detectedDartVersion.startsWith('3.')) {
      issues.add('Dart SDK version ($detectedDartVersion) should be 3.x');
    }
    if (detectedAndroidSdkApi < 34) {
      issues.add('Android SDK API ($detectedAndroidSdkApi) is below minimum target of 34');
    }

    return {
      'isReady': issues.isEmpty,
      'issues': issues,
      'prerequisites': DeveloperToolchainPrerequisites.current,
      'recommendedSetupCommand': 'flutter doctor -v && flutter pub get',
    };
  }

  /// DEVX-002: Returns single unified command sequence for format, analysis, and tests.
  String getUnifiedPresubmitCommand() {
    return 'dart format --set-exit-if-changed . && flutter analyze && flutter test';
  }

  /// DEVX-003, DEVX-004: Validates generated file integrity and detects manual tampering.
  bool verifyGeneratedFileIntegrity({
    required String filePath,
    required String fileContent,
    required bool isGeneratedTarget,
  }) {
    if (!isGeneratedTarget) return true;

    // Check for standard generated header
    final hasGeneratedHeader = fileContent.contains('GENERATED CODE - DO NOT MODIFY BY HAND') ||
        fileContent.contains('// Code generated by') ||
        fileContent.contains('Generated by Flutter');

    if (!hasGeneratedHeader) {
      AppLogger.warn('DeveloperWorkflow', 'File $filePath missing generated code header');
      return false;
    }
    return true;
  }

  /// DEVX-005: Validates pinned toolchain versions between local environment and CI matrix.
  bool validateToolchainPinning({
    required String localFlutterVersion,
    required String ciPinnedFlutterVersion,
  }) {
    // Both must share major.minor version
    final localMajorMinor = localFlutterVersion.split('.').take(2).join('.');
    final ciMajorMinor = ciPinnedFlutterVersion.split('.').take(2).join('.');
    return localMajorMinor == ciMajorMinor;
  }

  /// DEVX-006: Retrieves pipeline steps filtered by tier.
  List<BuildPipelineStep> getStepsForTier(PresubmitGateTier tier) {
    return _pipelineSteps.where((s) => s.tier == tier).toList();
  }

  /// DEVX-007: Generates actionable CI failure report with GitHub Annotation syntax.
  CiFailureReport createCiFailureReport({
    required String jobName,
    required String command,
    required String rawLogOutput,
  }) {
    // Attempt parsing file and line from typical Dart error "lib/foo.dart:12:5"
    String? file;
    int? line;
    final match = RegExp(r'([a-zA-Z0-9_\-\.\/]+\.dart):(\d+):(\d+)').firstMatch(rawLogOutput);
    if (match != null) {
      file = match.group(1);
      line = int.tryParse(match.group(2) ?? '');
    }

    String remedy = 'Run "$command" locally to reproduce and fix.';
    if (command.contains('format')) {
      remedy = 'Run "dart format ." locally and commit modified files.';
    } else if (command.contains('analyze')) {
      remedy = 'Run "flutter analyze" locally to resolve linter warnings.';
    } else if (command.contains('test')) {
      remedy = 'Run "flutter test ${file ?? ''}" locally to investigate failures.';
    }

    return CiFailureReport(
      failingJobName: jobName,
      command: command,
      failingFile: file,
      failingLine: line,
      rawErrorMessage: rawLogOutput.split('\n').firstWhere((l) => l.trim().isNotEmpty, orElse: () => 'Command exited with non-zero status'),
      actionableRemedy: remedy,
    );
  }

  /// DEVX-008: Calculates deterministic dependency cache key for CI runner.
  String computeDependencyCacheKey({
    required String pubspecLockContent,
    required String osName,
    required String flutterVersion,
  }) {
    final digest = sha256.convert(utf8.encode(pubspecLockContent)).toString().substring(0, 16);
    return 'cache-$osName-$flutterVersion-$digest';
  }

  /// DEVX-009: Validates presence and format of required environment variables without printing secrets.
  EnvVarValidationResult validateEnvironmentSecrets(
    Map<String, String> actualEnv,
    List<EnvironmentSecretSpec> requiredSpecs,
  ) {
    final missing = <String>[];
    final invalid = <String>[];
    final maskedLog = <String, String>{};

    for (final spec in requiredSpecs) {
      final value = actualEnv[spec.key];
      if (value == null || value.isEmpty) {
        if (spec.isRequired) {
          missing.add(spec.key);
        }
        maskedLog[spec.key] = '[MISSING]';
      } else if (value.length < spec.minLength) {
        invalid.add(spec.key);
        maskedLog[spec.key] = '[INVALID: TOO SHORT]';
      } else {
        if (spec.isSecret) {
          maskedLog[spec.key] = '***${value.substring(value.length - 3)} (length: ${value.length})';
        } else {
          maskedLog[spec.key] = value;
        }
      }
    }

    return EnvVarValidationResult(
      isValid: missing.isEmpty && invalid.isEmpty,
      missingKeys: missing,
      invalidKeys: invalid,
      maskedAuditLog: maskedLog,
    );
  }

  /// DEVX-010: Executes or simulates a fail-fast pipeline sequence (`set -e` semantics).
  Future<Map<String, dynamic>> executeFailFastPipeline(
    List<BuildPipelineStep> steps,
    Future<bool> Function(BuildPipelineStep step) runner,
  ) async {
    final executed = <String>[];
    for (final step in steps) {
      executed.add(step.stepId);
      final success = await runner(step);
      if (!success && step.isRequired) {
        AppLogger.error('DeveloperWorkflow', 'Pipeline halted at fail-fast step: ${step.stepId} (${step.command})');
        return {
          'completed': false,
          'haltedAt': step.stepId,
          'command': step.command,
          'executedSteps': executed,
        };
      }
    }
    return {
      'completed': true,
      'haltedAt': null,
      'executedSteps': executed,
    };
  }

  /// DEVX-011: Catalogue of maintenance scripts and replacements.
  void registerScript(MaintenanceScriptRecord record) {
    _scripts[record.scriptPath] = record;
  }

  MaintenanceScriptRecord? getScriptInfo(String scriptPath) => _scripts[scriptPath];

  List<MaintenanceScriptRecord> get activeScripts =>
      _scripts.values.where((s) => !s.isDeprecated).toList();

  List<MaintenanceScriptRecord> get deprecatedScripts =>
      _scripts.values.where((s) => s.isDeprecated).toList();

  /// DEVX-012: Evaluates required approvals for package dependency upgrades.
  DependencyUpgradePolicy getUpgradePolicy(DependencyUpgradeType type) {
    return DependencyUpgradePolicy.policies[type] ??
        DependencyUpgradePolicy.policies.values.first;
  }

  /// DEVX-013: Audits SPDX package license for license compliance.
  LicenseComplianceStatus auditPackageLicense(String spdxIdentifier) {
    final clean = spdxIdentifier.trim();
    if (_permissiveLicenses.contains(clean)) {
      return LicenseComplianceStatus.compliant;
    }
    if (_bannedCopyleftLicenses.contains(clean)) {
      return LicenseComplianceStatus.prohibitedCopyleft;
    }
    return LicenseComplianceStatus.requiresReview;
  }

  /// DEVX-014: Creates a deterministic test fixture environment configuration.
  DeterministicFixtureEnvironment createDeterministicEnvironment({
    DateTime? fixedTime,
    int? fixedSeed,
    String isolatedDir = '/tmp/test_workspace_deterministic',
  }) {
    return DeterministicFixtureEnvironment(
      fixedUtcTimestamp: fixedTime ?? DateTime.utc(2026, 1, 1, 12, 0, 0),
      fixedRandomSeed: fixedSeed ?? 42,
      isolatedStorageDirectory: isolatedDir,
      disableNetworkCalls: true,
    );
  }

  /// DEVX-015: Verifies hermetic clean build state.
  Map<String, dynamic> verifyHermeticBuild({
    required List<String> untrackedBuildFiles,
    required bool hasStaleLocalCaches,
  }) {
    final issues = <String>[];
    if (untrackedBuildFiles.isNotEmpty) {
      issues.add('Detected uncommitted build artifacts in workspace: ${untrackedBuildFiles.take(3).join(', ')}');
    }
    if (hasStaleLocalCaches) {
      issues.add('Stale .dart_tool or build caches detected. Run "flutter clean" before release build.');
    }

    return {
      'isHermetic': issues.isEmpty,
      'issues': issues,
      'cleanCommand': 'flutter clean && flutter pub get',
    };
  }

  void _initPipelineSteps() {
    _pipelineSteps.addAll([
      const BuildPipelineStep(
        stepId: 'step_format',
        stepName: 'Dart Format Check',
        command: 'dart format --output=none --set-exit-if-changed .',
        tier: PresubmitGateTier.fastLocalGate,
      ),
      const BuildPipelineStep(
        stepId: 'step_analyze',
        stepName: 'Flutter Static Analysis',
        command: 'flutter analyze',
        tier: PresubmitGateTier.fastLocalGate,
      ),
      const BuildPipelineStep(
        stepId: 'step_unit_test',
        stepName: 'Unit Test Execution',
        command: 'flutter test test/core/',
        tier: PresubmitGateTier.fastLocalGate,
      ),
      const BuildPipelineStep(
        stepId: 'step_integration',
        stepName: 'Integration Tests',
        command: 'flutter test integration_test/',
        tier: PresubmitGateTier.thoroughCiGate,
      ),
      const BuildPipelineStep(
        stepId: 'step_clean_build',
        stepName: 'Hermetic Clean Build',
        command: 'flutter build appbundle --release',
        tier: PresubmitGateTier.releaseHardeningGate,
      ),
    ]);
  }

  void _initMaintenanceScripts() {
    _scripts['scripts/presubmit.sh'] = const MaintenanceScriptRecord(
      scriptPath: 'scripts/presubmit.sh',
      isDeprecated: false,
      purposeDescription: 'Unified presubmit check runner for format, analyze, and unit tests.',
    );
    _scripts['scripts/old_test_runner.sh'] = const MaintenanceScriptRecord(
      scriptPath: 'scripts/old_test_runner.sh',
      isDeprecated: true,
      replacementCommand: 'scripts/presubmit.sh',
      purposeDescription: 'Legacy partial test runner superseded by presubmit.sh.',
    );
    _scripts['scripts/cleanup_cache.sh'] = const MaintenanceScriptRecord(
      scriptPath: 'scripts/cleanup_cache.sh',
      isDeprecated: true,
      replacementCommand: 'flutter clean && flutter pub get',
      purposeDescription: 'Ad-hoc cache cleaner replaced by standard flutter commands.',
    );
  }
}
