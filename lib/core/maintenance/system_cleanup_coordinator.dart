import 'package:anime_waifu/utils/app_logger.dart';

/// Module ownership boundary definition (MAINT-015).
class ModuleOwnership {
  final String moduleName;
  final String ownerTeam;
  final List<String> exportedInterfaces;
  final List<String> allowedDependencies;

  const ModuleOwnership({
    required this.moduleName,
    required this.ownerTeam,
    required this.exportedInterfaces,
    required this.allowedDependencies,
  });
}

/// Technical debt ledger entry (MAINT-016).
class TechnicalDebtItem {
  final String id;
  final String title;
  final String module;
  final int debtPoints; // 1 to 10
  final String priority; // 'low', 'medium', 'high', 'critical'
  final bool isResolved;

  const TechnicalDebtItem({
    required this.id,
    required this.title,
    required this.module,
    required this.debtPoints,
    required this.priority,
    this.isResolved = false,
  });

  TechnicalDebtItem copyWith({bool? isResolved}) {
    return TechnicalDebtItem(
      id: id,
      title: title,
      module: module,
      debtPoints: debtPoints,
      priority: priority,
      isResolved: isResolved ?? this.isResolved,
    );
  }
}

/// Comprehensive coordinator for maintenance, tech debt tracking, and codebase hygiene (MAINT-001 through MAINT-020).
class SystemCleanupCoordinator {
  static final SystemCleanupCoordinator instance = SystemCleanupCoordinator();

  // MAINT-001: Dead code graveyard
  final List<String> _removedCodePaths = [];

  // MAINT-015: Module boundaries
  final Map<String, ModuleOwnership> _moduleRegistry = {};

  // MAINT-016: Technical debt register
  final Map<String, TechnicalDebtItem> _techDebtRegister = {};

  // MAINT-019: Workaround/hack tracking
  final List<Map<String, String>> _recordedWorkarounds = [];

  // Getters
  List<String> get removedCodePaths => List.unmodifiable(_removedCodePaths);
  Map<String, ModuleOwnership> get moduleRegistry => Map.unmodifiable(_moduleRegistry);
  Map<String, TechnicalDebtItem> get techDebtRegister => Map.unmodifiable(_techDebtRegister);
  List<Map<String, String>> get recordedWorkarounds => List.unmodifiable(_recordedWorkarounds);

  int get totalUnresolvedDebtPoints => _techDebtRegister.values
      .where((item) => !item.isResolved)
      .fold<int>(0, (sum, item) => sum + item.debtPoints);

  void reset() {
    _removedCodePaths.clear();
    _moduleRegistry.clear();
    _techDebtRegister.clear();
    _recordedWorkarounds.clear();
  }

  // ==========================================
  // MAINT-001: Dead Code Removal & Stale Branches
  // ==========================================
  void registerDeadCodeRemoval(String codePath, {required String justification}) {
    _removedCodePaths.add('$codePath: $justification');
    AppLogger.info('SystemCleanup', 'Catalogued removal of dead code: $codePath ($justification)');
  }

  // ==========================================
  // MAINT-002: Unused Utilities & Helper Scanner
  // ==========================================
  List<String> identifyUnusedHelpers({
    required List<String> declaredHelperMethods,
    required Set<String> activeCallSites,
  }) {
    return declaredHelperMethods.where((method) => !activeCallSites.contains(method)).toList();
  }

  // ==========================================
  // MAINT-003: Obsolete Feature Flag Retirement
  // ==========================================
  Map<String, dynamic> evaluateFeatureFlagRetirement({
    required String flagName,
    required int rolloutPercent,
    required int daysSinceFullRollout,
  }) {
    final bool isEligibleForRetirement = rolloutPercent == 100 && daysSinceFullRollout >= 30;
    return {
      'flagName': flagName,
      'isEligibleForRetirement': isEligibleForRetirement,
      'rolloutPercent': rolloutPercent,
      'daysSinceFullRollout': daysSinceFullRollout,
    };
  }

  // ==========================================
  // MAINT-004: Repo Naming Conventions
  // ==========================================
  bool validateFileNaming(String fileName) {
    // Must be snake_case ending with .dart
    final snakeCaseDart = RegExp(r'^[a-z0-9_]+\.dart$');
    return snakeCaseDart.hasMatch(fileName);
  }

  bool validateClassNaming(String className) {
    // Must be UpperCamelCase / PascalCase
    final pascalCase = RegExp(r'^[A-Z][a-zA-Z0-9]+$');
    return pascalCase.hasMatch(className);
  }

  // ==========================================
  // MAINT-005: Screen & Module Cleanup Pass
  // ==========================================
  bool auditScreenDeprecation({
    required String screenRoute,
    required bool hasActiveNavigationEntry,
    required int daysSinceLastUserVisit,
  }) {
    if (!hasActiveNavigationEntry && daysSinceLastUserVisit > 60) {
      return true; // Candidate for deletion
    }
    return false;
  }

  // ==========================================
  // MAINT-006: Redundant Wrappers & Duplicate Services
  // ==========================================
  bool detectRedundantWrapper({
    required String wrapperName,
    required int totalDelegatedMethods,
    required int uniqueValueAddMethods,
  }) {
    // If a class only forwards calls with 0 unique logic, it's redundant
    return uniqueValueAddMethods == 0 && totalDelegatedMethods > 0;
  }

  // ==========================================
  // MAINT-007: Outdated Docs & Migration Guidance
  // ==========================================
  Map<String, dynamic> auditDocumentationFreshness({
    required String docPath,
    required int docArchitectureVersion,
    required int currentSystemVersion,
  }) {
    final isOutdated = docArchitectureVersion < currentSystemVersion;
    return {
      'docPath': docPath,
      'isOutdated': isOutdated,
      'versionLag': currentSystemVersion - docArchitectureVersion,
    };
  }

  // ==========================================
  // MAINT-008: Telemetry Noise & Log Hygiene
  // ==========================================
  bool shouldSuppressLogNoise({
    required String logLevel,
    required String message,
    required int repeatedCountInLastMinute,
  }) {
    if (repeatedCountInLastMinute > 10) return true; // Rate limit repetitive spam
    if (logLevel == 'debug' && message.contains('rebuild')) return true; // Filter noisy widget rebuilds
    return false;
  }

  // ==========================================
  // MAINT-009: Tooling & Script Health Check
  // ==========================================
  Map<String, dynamic> verifyDeveloperTool({
    required String scriptName,
    required bool isExecutable,
    required bool passesCiCheck,
  }) {
    final isHealthy = isExecutable && passesCiCheck;
    return {
      'scriptName': scriptName,
      'isHealthy': isHealthy,
      'isExecutable': isExecutable,
      'passesCiCheck': passesCiCheck,
    };
  }

  // ==========================================
  // MAINT-010: Stale Data Models & Compatibility Shims
  // ==========================================
  bool isCompatibilityShimObsolete({
    required int shimDeprecatedSinceVersion,
    required int minSupportedClientVersion,
  }) {
    return minSupportedClientVersion > shimDeprecatedSinceVersion;
  }

  // ==========================================
  // MAINT-011: Dead Prototype Removal
  // ==========================================
  bool auditPrototypeCleanup({
    required String prototypeName,
    required bool isMergedToMainFeature,
    required int daysInactive,
  }) {
    return isMergedToMainFeature || daysInactive >= 90;
  }

  // ==========================================
  // MAINT-012: Service Documentation Standardization
  // ==========================================
  double computeDocstringCoverage({
    required int publicMembersCount,
    required int documentedPublicMembersCount,
  }) {
    if (publicMembersCount <= 0) return 1.0;
    return (documentedPublicMembersCount / publicMembersCount).clamp(0.0, 1.0);
  }

  // ==========================================
  // MAINT-013: Brittle Test Detection
  // ==========================================
  Map<String, dynamic> auditTestHygiene({
    required String testName,
    required int failureCountInLast10Runs,
    required Duration executionTime,
  }) {
    final isFlaky = failureCountInLast10Runs > 0 && failureCountInLast10Runs < 10;
    final isSlow = executionTime > const Duration(seconds: 5);

    return {
      'testName': testName,
      'isFlaky': isFlaky,
      'isSlow': isSlow,
      'needsRefactor': isFlaky || isSlow,
    };
  }

  // ==========================================
  // MAINT-014: Repo Hygiene (Config & Build)
  // ==========================================
  bool auditRepoHygiene({
    required bool hasGitIgnoreForBuildArtifacts,
    required bool hasNoCommittedSecretFiles,
    required bool lockFileConsistent,
  }) {
    return hasGitIgnoreForBuildArtifacts && hasNoCommittedSecretFiles && lockFileConsistent;
  }

  // ==========================================
  // MAINT-015: Module Ownership Boundaries
  // ==========================================
  void registerModuleOwnership(ModuleOwnership ownership) {
    _moduleRegistry[ownership.moduleName] = ownership;
    AppLogger.info('SystemCleanup', 'Registered boundary for module: ${ownership.moduleName}');
  }

  bool canModuleDependOn({
    required String sourceModule,
    required String targetModule,
  }) {
    final source = _moduleRegistry[sourceModule];
    if (source == null) return true; // Unenforced
    return source.allowedDependencies.contains(targetModule);
  }

  // ==========================================
  // MAINT-016: Technical Debt Tracking Ledger
  // ==========================================
  void recordTechnicalDebt(TechnicalDebtItem item) {
    _techDebtRegister[item.id] = item;
    AppLogger.warn('SystemCleanup', 'Recorded tech debt: [${item.id}] ${item.title} (${item.debtPoints} pts)');
  }

  void resolveTechnicalDebt(String id) {
    final existing = _techDebtRegister[id];
    if (existing != null) {
      _techDebtRegister[id] = existing.copyWith(isResolved: true);
      AppLogger.info('SystemCleanup', 'Resolved tech debt: [$id] ${existing.title}');
    }
  }

  // ==========================================
  // MAINT-017: Generated Artifacts Verification
  // ==========================================
  bool verifyGeneratedCodeFreshness({
    required DateTime sourceLastModified,
    required DateTime generatedLastModified,
  }) {
    return generatedLastModified.isAfter(sourceLastModified) ||
        generatedLastModified.isAtSameMomentAs(sourceLastModified);
  }

  // ==========================================
  // MAINT-018: Cross-Module Maintainability & Cycles
  // ==========================================
  bool detectCyclicDependency({
    required String fromModule,
    required String toModule,
    required Map<String, List<String>> dependencyGraph,
  }) {
    // Quick DFS to check if toModule reaches fromModule
    final visited = <String>{};
    bool search(String current) {
      if (current == fromModule) return true;
      visited.add(current);
      final neighbors = dependencyGraph[current] ?? [];
      for (final next in neighbors) {
        if (!visited.contains(next)) {
          if (search(next)) return true;
        }
      }
      return false;
    }

    return search(toModule);
  }

  // ==========================================
  // MAINT-019: Workaround & Hack Pattern Audit
  // ==========================================
  void recordWorkaround({
    required String file,
    required String pattern,
    required String linkedTicket,
  }) {
    _recordedWorkarounds.add({
      'file': file,
      'pattern': pattern,
      'ticket': linkedTicket,
      'recordedAt': DateTime.now().toIso8601String(),
    });
    AppLogger.warn('SystemCleanup', 'Recorded workaround in $file: $pattern ($linkedTicket)');
  }

  // ==========================================
  // MAINT-020: Roadmap Architecture Alignment
  // ==========================================
  bool auditArchitectureAlignment({
    required String featureProposal,
    required bool followsCleanArchitecture,
    required bool reusesExistingCoreServices,
  }) {
    return followsCleanArchitecture && reusesExistingCoreServices;
  }
}
