/// Preflight check for release readiness (C118).
class PreflightCheckItem {
  final String name;
  final String description;
  final bool isBlocking;
  final bool passed;
  final String details;

  const PreflightCheckItem({
    required this.name,
    required this.description,
    required this.isBlocking,
    required this.passed,
    required this.details,
  });
}

/// Release readiness evaluation report (C118).
class ReleaseReadinessReport {
  final String overallStatus; // 'approved', 'warning', 'blocked'
  final bool canProceedToProduction;
  final List<PreflightCheckItem> checks;
  final String summary;

  const ReleaseReadinessReport({
    required this.overallStatus,
    required this.canProceedToProduction,
    required this.checks,
    required this.summary,
  });
}

/// Pattern category for duplication analysis (C121).
enum PatternCategory {
  uiErrorHandling,
  uiLoadingIndicator,
  uiEmptyState,
  serviceRepository,
  serviceHttpClient,
}

/// A canonical pattern registered to prevent code duplication (C121).
class PatternCatalogEntry {
  final String patternName;
  final PatternCategory category;
  final String canonicalImplementation;
  final String approvedFile;
  final List<String> knownDuplicates;

  const PatternCatalogEntry({
    required this.patternName,
    required this.category,
    required this.canonicalImplementation,
    required this.approvedFile,
    this.knownDuplicates = const <String>[],
  });
}

/// Report summarizing UI and service layer duplication (C121).
class DuplicationAuditReport {
  final int canonicalPatternsCount;
  final int totalDuplicateInstances;
  final double duplicationScore; // 0.0 (no duplication) to 100.0 (high duplication)
  final List<String> recommendations;

  const DuplicationAuditReport({
    required this.canonicalPatternsCount,
    required this.totalDuplicateInstances,
    required this.duplicationScore,
    required this.recommendations,
  });
}

/// AI service coupling contract defining integration with app state (C128).
class AiServiceContract {
  final String serviceName;
  final List<String> targetStateComponents;
  final bool mediatedThroughBridge; // must be true
  final bool allowsDirectUiMutation; // must be false
  final bool requiresAudioSessionLock;
  final String documentationUri;

  const AiServiceContract({
    required this.serviceName,
    required this.targetStateComponents,
    this.mediatedThroughBridge = true,
    this.allowsDirectUiMutation = false,
    this.requiresAudioSessionLock = false,
    required this.documentationUri,
  });
}

/// AI coupling violation detected during architectural audit (C128).
class CouplingViolation {
  final String serviceName;
  final String violationType;
  final String description;
  final String severity; // 'critical', 'major', 'minor'

  const CouplingViolation({
    required this.serviceName,
    required this.violationType,
    required this.description,
    this.severity = 'critical',
  });
}

/// Architectural layer hierarchy (C129).
enum ArchitectureLayer {
  presentation,
  domain,
  data,
  core,
  features,
}

/// Maintenance tier indicating team ownership priority (C129).
enum MaintenanceTier {
  tier1Critical,
  tier2Feature,
  tier3Experimental,
}

/// Ownership and architectural definition for a module or directory (C129).
class ModuleOwnership {
  final String moduleName;
  final ArchitectureLayer layer;
  final String ownerTeam;
  final MaintenanceTier tier;
  final List<String> expectedSuffixes;
  final List<ArchitectureLayer> allowedImports;

  const ModuleOwnership({
    required this.moduleName,
    required this.layer,
    required this.ownerTeam,
    required this.tier,
    required this.expectedSuffixes,
    required this.allowedImports,
  });
}

/// Migration status for legacy code (C130).
enum LegacyMigrationStatus {
  assessment,
  inProgress,
  verifying,
  deprecated,
  sunsetReady,
}

/// Record tracking technical debt and deprecation roadmap for a legacy module (C130).
class LegacyModuleRecord {
  final String moduleId;
  final String moduleName;
  final int techDebtScore; // 1 to 100
  final String targetDeprecationVersion;
  final String replacementModule;
  final LegacyMigrationStatus status;
  final Duration reviewInterval;
  final DateTime lastReviewedDate;
  final List<String> actionItems;

  const LegacyModuleRecord({
    required this.moduleId,
    required this.moduleName,
    required this.techDebtScore,
    required this.targetDeprecationVersion,
    required this.replacementModule,
    required this.status,
    this.reviewInterval = const Duration(days: 30),
    required this.lastReviewedDate,
    this.actionItems = const <String>[],
  });

  bool isReviewOverdue({DateTime? referenceDate}) {
    final now = referenceDate ?? DateTime.now();
    return now.difference(lastReviewedDate) > reviewInterval;
  }
}

/// Summary report for legacy module review and maintenance (C130).
class LegacyReviewReport {
  final int totalLegacyModules;
  final int highDebtCount; // debt > 70
  final int readyForSunsetCount;
  final int overdueReviewsCount;
  final List<LegacyModuleRecord> records;
  final List<String> priorityActions;

  const LegacyReviewReport({
    required this.totalLegacyModules,
    required this.highDebtCount,
    required this.readyForSunsetCount,
    required this.overdueReviewsCount,
    required this.records,
    required this.priorityActions,
  });
}

/// Comprehensive manager for release readiness, duplication audits,
/// AI state coupling contracts, architectural conventions, and legacy reviews
/// (C118, C121, C128, C129, C130).
class ArchitectureReviewManager {
  final Map<String, PatternCatalogEntry> _patterns = {};
  final Map<String, List<String>> _patternUsages = {};
  final Map<String, ModuleOwnership> _moduleRegistry = {};
  final Map<String, LegacyModuleRecord> _legacyRegistry = {};
  final List<AiServiceContract> _aiContracts = [];

  ArchitectureReviewManager() {
    _initializeDefaultRules();
  }

  void _initializeDefaultRules() {
    // Canonical patterns (C121)
    registerPattern(const PatternCatalogEntry(
      patternName: 'UnifiedErrorCard',
      category: PatternCategory.uiErrorHandling,
      canonicalImplementation: 'UnifiedErrorCard',
      approvedFile: 'lib/widgets/unified_error_card.dart',
    ));
    registerPattern(const PatternCatalogEntry(
      patternName: 'UnifiedLoadingOverlay',
      category: PatternCategory.uiLoadingIndicator,
      canonicalImplementation: 'UnifiedLoadingOverlay',
      approvedFile: 'lib/widgets/unified_loading_overlay.dart',
    ));

    // Default AI contracts (C128)
    _aiContracts.addAll([
      const AiServiceContract(
        serviceName: 'TtsService',
        targetStateComponents: ['AudioSessionState', 'PlaybackState'],
        mediatedThroughBridge: true,
        allowsDirectUiMutation: false,
        requiresAudioSessionLock: true,
        documentationUri: 'docs/architecture/ai_state_contracts.md#tts',
      ),
      const AiServiceContract(
        serviceName: 'SttService',
        targetStateComponents: ['MicrophoneState', 'SpeechTranscriptState'],
        mediatedThroughBridge: true,
        allowsDirectUiMutation: false,
        requiresAudioSessionLock: true,
        documentationUri: 'docs/architecture/ai_state_contracts.md#stt',
      ),
      const AiServiceContract(
        serviceName: 'CompanionMemoryCoordinator',
        targetStateComponents: ['ConversationMemory', 'PersonaProfile'],
        mediatedThroughBridge: true,
        allowsDirectUiMutation: false,
        requiresAudioSessionLock: false,
        documentationUri: 'docs/architecture/ai_state_contracts.md#memory',
      ),
    ]);

    // Architectural Layer definitions (C129)
    registerModule(const ModuleOwnership(
      moduleName: 'presentation',
      layer: ArchitectureLayer.presentation,
      ownerTeam: 'ui_platform_team',
      tier: MaintenanceTier.tier2Feature,
      expectedSuffixes: ['Page', 'Screen', 'View', 'Widget', 'Sheet'],
      allowedImports: [
        ArchitectureLayer.domain,
        ArchitectureLayer.core,
      ],
    ));
    registerModule(const ModuleOwnership(
      moduleName: 'domain',
      layer: ArchitectureLayer.domain,
      ownerTeam: 'core_product_team',
      tier: MaintenanceTier.tier1Critical,
      expectedSuffixes: ['Model', 'Entity', 'UseCase'],
      allowedImports: [
        ArchitectureLayer.core,
      ],
    ));
    registerModule(const ModuleOwnership(
      moduleName: 'data',
      layer: ArchitectureLayer.data,
      ownerTeam: 'backend_sync_team',
      tier: MaintenanceTier.tier1Critical,
      expectedSuffixes: ['Repository', 'DataSource', 'Dto', 'Service'],
      allowedImports: [
        ArchitectureLayer.domain,
        ArchitectureLayer.core,
      ],
    ));
  }

  // ========================================================
  // C118: Release Readiness & Upgrade Validation
  // ========================================================

  ReleaseReadinessReport evaluateReleaseReadiness({
    required int currentDbVersion,
    required int targetDbVersion,
    required int minSupportedOsApi,
    required int targetOsApi,
    required List<String> requiredAssets,
    required List<String> presentAssets,
    required Map<String, bool> activeKillswitches,
  }) {
    final checks = <PreflightCheckItem>[];

    // 1. Database schema migration safety
    final bool migrationValid = targetDbVersion >= currentDbVersion;
    checks.add(PreflightCheckItem(
      name: 'Database Migration Integrity',
      description: 'Verifies database schema does not downgrade and is upgradeable',
      isBlocking: true,
      passed: migrationValid,
      details: migrationValid
          ? 'DB Version migration $currentDbVersion -> $targetDbVersion is valid.'
          : 'Downgrade detected: DB version $currentDbVersion > target $targetDbVersion.',
    ));

    // 2. Minimum Supported OS API check
    final bool osApiSupported = minSupportedOsApi >= 24 && targetOsApi <= 36;
    checks.add(PreflightCheckItem(
      name: 'Android OS Compatibility',
      description: 'Verifies OS API levels meet compatibility matrix (API 24 to 36)',
      isBlocking: true,
      passed: osApiSupported,
      details: osApiSupported
          ? 'API Level range $minSupportedOsApi-$targetOsApi is within supported range.'
          : 'Unsupported API level: min=$minSupportedOsApi, target=$targetOsApi.',
    ));

    // 3. Asset integrity
    final missingAssets = requiredAssets.where((asset) => !presentAssets.contains(asset)).toList();
    final bool assetsValid = missingAssets.isEmpty;
    checks.add(PreflightCheckItem(
      name: 'Critical Asset Manifest',
      description: 'Ensures all essential assets and onnx models exist',
      isBlocking: true,
      passed: assetsValid,
      details: assetsValid
          ? 'All ${requiredAssets.length} critical assets verified.'
          : 'Missing critical assets: ${missingAssets.join(", ")}.',
    ));

    // 4. Critical killswitch check (warn if critical services are globally disabled)
    final criticalKills = activeKillswitches.entries
        .where((e) => e.value && (e.key.contains('login') || e.key.contains('chat')))
        .map((e) => e.key)
        .toList();
    final bool killswitchSafe = criticalKills.isEmpty;
    checks.add(PreflightCheckItem(
      name: 'Production Killswitch Sanity',
      description: 'Ensures core features are not accidentally disabled in release',
      isBlocking: false,
      passed: killswitchSafe,
      details: killswitchSafe
          ? 'No core feature killswitches active.'
          : 'Warning: Active killswitches detected on critical paths: ${criticalKills.join(", ")}.',
    ));

    final hasBlockingFailure = checks.any((c) => c.isBlocking && !c.passed);
    final hasWarning = checks.any((c) => !c.passed && !c.isBlocking);

    final status = hasBlockingFailure
        ? 'blocked'
        : (hasWarning ? 'warning' : 'approved');

    return ReleaseReadinessReport(
      overallStatus: status,
      canProceedToProduction: !hasBlockingFailure,
      checks: checks,
      summary: hasBlockingFailure
          ? 'Release blocked due to critical preflight validation failures.'
          : (hasWarning
              ? 'Release approved with non-blocking warnings.'
              : 'All release readiness preflight checks passed successfully.'),
    );
  }

  // ========================================================
  // C121: UI and Service Code Duplication Analysis
  // ========================================================

  void registerPattern(PatternCatalogEntry entry) {
    _patterns[entry.patternName] = entry;
  }

  void recordPatternUsage(String patternName, String filePath, {bool isCanonical = false}) {
    final usages = _patternUsages.putIfAbsent(patternName, () => []);
    usages.add(filePath);
  }

  DuplicationAuditReport analyzeDuplication() {
    int totalDuplicates = 0;
    final recommendations = <String>[];

    for (final pattern in _patterns.values) {
      final usages = _patternUsages[pattern.patternName] ?? [];
      final knownDuplicates = pattern.knownDuplicates.length;
      final extraUsages = usages.length > 1 ? usages.length - 1 : 0;
      final duplicateCount = knownDuplicates + extraUsages;

      totalDuplicates += duplicateCount;
      if (duplicateCount > 0) {
        recommendations.add(
          'Pattern "${pattern.patternName}" has $duplicateCount redundant usages. '
          'Standardize onto canonical "${pattern.canonicalImplementation}" at ${pattern.approvedFile}.',
        );
      }
    }

    final score = (_patterns.isEmpty)
        ? 0.0
        : ((totalDuplicates * 15.0).clamp(0.0, 100.0));

    return DuplicationAuditReport(
      canonicalPatternsCount: _patterns.length,
      totalDuplicateInstances: totalDuplicates,
      duplicationScore: score,
      recommendations: recommendations,
    );
  }

  // ========================================================
  // C128: AI Coupling Contracts & Documentation
  // ========================================================

  void registerAiContract(AiServiceContract contract) {
    _aiContracts.add(contract);
  }

  List<CouplingViolation> validateAiCoupling(List<AiServiceContract> contracts) {
    final violations = <CouplingViolation>[];

    for (final contract in contracts) {
      if (contract.allowsDirectUiMutation) {
        violations.add(CouplingViolation(
          serviceName: contract.serviceName,
          violationType: 'DirectUiMutation',
          description: '${contract.serviceName} illegally attempts direct UI state mutation. '
              'Must route mutations through state coordinator or events.',
          severity: 'critical',
        ));
      }

      if (!contract.mediatedThroughBridge) {
        violations.add(CouplingViolation(
          serviceName: contract.serviceName,
          violationType: 'UnmediatedCoupling',
          description: '${contract.serviceName} is not mediated through AiStateBridge. '
              'Direct dependencies violate architecture boundaries.',
          severity: 'critical',
        ));
      }

      if (contract.documentationUri.isEmpty) {
        violations.add(CouplingViolation(
          serviceName: contract.serviceName,
          violationType: 'MissingCouplingDocumentation',
          description: '${contract.serviceName} lacks architectural coupling documentation URI.',
          severity: 'minor',
        ));
      }
    }

    return violations;
  }

  List<AiServiceContract> get defaultAiContracts => List.unmodifiable(_aiContracts);

  // ========================================================
  // C129: Architecture Naming, Structure & Ownership
  // ========================================================

  void registerModule(ModuleOwnership module) {
    _moduleRegistry[module.moduleName] = module;
  }

  List<String> validateCompliance(
    String filePath, {
    required String moduleName,
    required String className,
  }) {
    final module = _moduleRegistry[moduleName];
    if (module == null) return [];

    final violations = <String>[];

    // Suffix verification
    final hasValidSuffix = module.expectedSuffixes.any((suffix) => className.endsWith(suffix));
    if (!hasValidSuffix) {
      violations.add(
        'Class "$className" in module "$moduleName" does not match expected suffixes: '
        '${module.expectedSuffixes.join(", ")}.',
      );
    }

    return violations;
  }

  // ========================================================
  // C130: Legacy Module Review & Maintenance Workflow
  // ========================================================

  void registerLegacyModule(LegacyModuleRecord record) {
    _legacyRegistry[record.moduleId] = record;
  }

  void updateLegacyStatus(String moduleId, LegacyMigrationStatus newStatus) {
    final existing = _legacyRegistry[moduleId];
    if (existing != null) {
      _legacyRegistry[moduleId] = LegacyModuleRecord(
        moduleId: existing.moduleId,
        moduleName: existing.moduleName,
        techDebtScore: existing.techDebtScore,
        targetDeprecationVersion: existing.targetDeprecationVersion,
        replacementModule: existing.replacementModule,
        status: newStatus,
        reviewInterval: existing.reviewInterval,
        lastReviewedDate: DateTime.now(),
        actionItems: existing.actionItems,
      );
    }
  }

  LegacyReviewReport generateLegacyReviewReport({DateTime? referenceDate}) {
    final now = referenceDate ?? DateTime.now();
    int highDebt = 0;
    int readyForSunset = 0;
    int overdue = 0;
    final actions = <String>[];

    for (final module in _legacyRegistry.values) {
      if (module.techDebtScore >= 70) {
        highDebt++;
      }
      if (module.status == LegacyMigrationStatus.sunsetReady) {
        readyForSunset++;
        actions.add('Module "${module.moduleName}" is sunset ready. Schedule immediate deletion.');
      }
      if (module.isReviewOverdue(referenceDate: now)) {
        overdue++;
        actions.add('Review overdue for "${module.moduleName}". Last reviewed: ${module.lastReviewedDate.toIso8601String()}.');
      }
    }

    return LegacyReviewReport(
      totalLegacyModules: _legacyRegistry.length,
      highDebtCount: highDebt,
      readyForSunsetCount: readyForSunset,
      overdueReviewsCount: overdue,
      records: _legacyRegistry.values.toList(),
      priorityActions: actions,
    );
  }

  void reset() {
    _patterns.clear();
    _patternUsages.clear();
    _moduleRegistry.clear();
    _legacyRegistry.clear();
    _aiContracts.clear();
    _initializeDefaultRules();
  }
}
