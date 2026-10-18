import 'package:anime_waifu/utils/app_logger.dart';

/// Strategic pillar categories for product focus (RISK-007, RISK-013).
enum StrategicPillar {
  waifuCompanion,
  dailyRoutines,
  gamifiedMotivation,
  voiceAndChat,
  unrelatedSprawl,
}

/// Rollout phase recommendation for risky features (RISK-008).
enum RolloutPhase {
  internalDogfood,
  optInBeta,
  canary10Percent,
  broadRelease50Percent,
  generalAvailability,
}

/// Result of an assumption risk assessment (RISK-001).
class AssumptionRiskAssessment {
  final String assumption;
  final double confidenceScore; // 0.0 to 1.0
  final double impactScore; // 1.0 to 10.0
  final double riskScore; // impact * (1.0 - confidence)
  final bool requiresPreValidation;

  const AssumptionRiskAssessment({
    required this.assumption,
    required this.confidenceScore,
    required this.impactScore,
    required this.riskScore,
    required this.requiresPreValidation,
  });
}

/// Evaluator for product risks, feasibility, feature creep, and monetization balance (RISK-001 through RISK-020).
class ProductRiskEvaluator {
  static final ProductRiskEvaluator instance = ProductRiskEvaluator();

  final Map<String, StrategicPillar> _featurePillars = {};
  final List<AssumptionRiskAssessment> _assumptions = [];

  // Getters
  List<AssumptionRiskAssessment> get evaluatedAssumptions => List.unmodifiable(_assumptions);

  void reset() {
    _featurePillars.clear();
    _assumptions.clear();
  }

  // ==========================================
  // RISK-001: Product Assumption Review
  // ==========================================
  AssumptionRiskAssessment evaluateAssumptionRisk({
    required String assumption,
    required double confidenceScore, // 0.0 (untested) to 1.0 (proven)
    required double impactScore, // 1.0 to 10.0
  }) {
    final clampedConfidence = confidenceScore.clamp(0.0, 1.0);
    final clampedImpact = impactScore.clamp(1.0, 10.0);
    final riskScore = clampedImpact * (1.0 - clampedConfidence);
    final requiresValidation = riskScore >= 4.0;

    final assessment = AssumptionRiskAssessment(
      assumption: assumption,
      confidenceScore: clampedConfidence,
      impactScore: clampedImpact,
      riskScore: riskScore,
      requiresPreValidation: requiresValidation,
    );
    _assumptions.add(assessment);
    AppLogger.info('ProductRisk', 'Assessed assumption "$assumption": riskScore=$riskScore (pre-val: $requiresValidation)');
    return assessment;
  }

  // ==========================================
  // RISK-002: Target User Demand Validation
  // ==========================================
  bool validateTargetDemand({
    required String featureName,
    required int userDemandSignals,
    required int minRequiredThreshold,
  }) {
    final hasSufficientDemand = userDemandSignals >= minRequiredThreshold;
    AppLogger.info('ProductRisk', 'Feature "$featureName" demand check: signals=$userDemandSignals vs threshold=$minRequiredThreshold -> $hasSufficientDemand');
    return hasSufficientDemand;
  }

  // ==========================================
  // RISK-003: Scope Reduction & MVP Slicing
  // ==========================================
  Map<String, dynamic> sliceMvpScope({
    required String featureName,
    required List<String> allProposedCapabilities,
    required int maxMvpCapabilities,
  }) {
    final mvpSlice = allProposedCapabilities.take(maxMvpCapabilities).toList();
    final deferredSlice = allProposedCapabilities.skip(maxMvpCapabilities).toList();

    return {
      'featureName': featureName,
      'isScopeReduced': deferredSlice.isNotEmpty,
      'mvpCapabilities': mvpSlice,
      'deferredCapabilities': deferredSlice,
    };
  }

  // ==========================================
  // RISK-004: Maintenance & Reliability Allocation
  // ==========================================
  bool evaluateEngineeringCapacityAllocation({
    required double maintenancePercentage,
    required double newFeaturePercentage,
  }) {
    // Requires at least 20% maintenance & reliability allocation
    final isHealthy = maintenancePercentage >= 20.0 && (maintenancePercentage + newFeaturePercentage <= 100.0);
    return isHealthy;
  }

  // ==========================================
  // RISK-005: Monetization Balance & User Trust
  // ==========================================
  Map<String, dynamic> evaluateMonetizationTrustBalance({
    required int interstitialAdsPerSession,
    required bool locksCoreCompanionChat,
    required bool hasClearPriceDisplay,
  }) {
    int trustScore = 100;
    if (interstitialAdsPerSession > 2) {
      trustScore -= (interstitialAdsPerSession - 2) * 25;
    }
    if (locksCoreCompanionChat) {
      trustScore -= 50; // Core emotional value must remain accessible
    }
    if (!hasClearPriceDisplay) {
      trustScore -= 30;
    }

    final isBalanced = trustScore >= 70;
    return {
      'trustScore': trustScore.clamp(0, 100),
      'isBalanced': isBalanced,
      'locksCoreCompanionChat': locksCoreCompanionChat,
    };
  }

  // ==========================================
  // RISK-006: Feature Dependencies & Delivery Risk
  // ==========================================
  Map<String, dynamic> scoreDependencyRisk({
    required int externalApiCount,
    required int thirdPartySdkCount,
    required bool hasSinglePointOfFailure,
  }) {
    int riskScore = (externalApiCount * 15) + (thirdPartySdkCount * 10);
    if (hasSinglePointOfFailure) {
      riskScore += 40;
    }

    final isHighRisk = riskScore >= 50;
    return {
      'riskScore': riskScore,
      'isHighRisk': isHighRisk,
      'hasSinglePointOfFailure': hasSinglePointOfFailure,
    };
  }

  // ==========================================
  // RISK-007: Complexity Audit & Creep Reduction
  // ==========================================
  bool auditCoreValueAlignment({
    required String featureName,
    required StrategicPillar pillar,
  }) {
    _featurePillars[featureName] = pillar;
    final isAligned = pillar != StrategicPillar.unrelatedSprawl;
    AppLogger.info('ProductRisk', 'Feature "$featureName" alignment to ${pillar.name}: $isAligned');
    return isAligned;
  }

  // ==========================================
  // RISK-008: Rollout Strategy for Experimental Features
  // ==========================================
  RolloutPhase recommendRolloutStrategy({
    required bool isExperimental,
    required bool affectsCoreData,
  }) {
    if (isExperimental && affectsCoreData) {
      return RolloutPhase.internalDogfood;
    } else if (isExperimental) {
      return RolloutPhase.optInBeta;
    } else if (affectsCoreData) {
      return RolloutPhase.canary10Percent;
    } else {
      return RolloutPhase.broadRelease50Percent;
    }
  }

  // ==========================================
  // RISK-009: Module Future Maintenance Cost
  // ==========================================
  Map<String, dynamic> estimateMaintenanceBurden({
    required int linesOfCode,
    required int externalIntegrations,
    required bool hasBackgroundWorker,
  }) {
    // Estimate weekly maintenance hours
    double weeklyHours = (linesOfCode / 500.0) + (externalIntegrations * 1.5);
    if (hasBackgroundWorker) {
      weeklyHours += 2.0; // Background jobs on Android have high OS churn
    }

    final isAcceptableCost = weeklyHours <= 8.0;
    return {
      'estimatedWeeklyHours': weeklyHours,
      'isAcceptableCost': isAcceptableCost,
      'hasBackgroundWorker': hasBackgroundWorker,
    };
  }

  // ==========================================
  // RISK-010: Retention & Engagement Goal Mapping
  // ==========================================
  bool mapsToRetentionGoal({
    required String featureName,
    required String targetRetentionDriver, // 'D1_welcome', 'D7_routine_habit', 'D30_waifu_bond'
  }) {
    const validDrivers = {'D1_welcome', 'D7_routine_habit', 'D30_waifu_bond'};
    return validDrivers.contains(targetRetentionDriver);
  }

  // ==========================================
  // RISK-011: Operational Burden & AI Cost Review
  // ==========================================
  Map<String, dynamic> evaluateOperationalBurden({
    required double estimatedMonthlyTokenCostPerUser,
    required int fallbackRoutesCount,
    required bool hasAutomatedAlerts,
  }) {
    // Max acceptable AI cost per free user: $0.20/month
    final costSustainable = estimatedMonthlyTokenCostPerUser <= 0.20;
    final hasRedundancy = fallbackRoutesCount >= 1;
    final isManageable = costSustainable && hasRedundancy && hasAutomatedAlerts;

    return {
      'isManageable': isManageable,
      'costSustainable': costSustainable,
      'hasRedundancy': hasRedundancy,
      'hasAutomatedAlerts': hasAutomatedAlerts,
    };
  }

  // ==========================================
  // RISK-012: Measurable Value Indicator (KPI)
  // ==========================================
  bool hasMeasurableValueIndicator({
    required String featureName,
    required String primaryKpi,
    required double baselineValue,
    required double targetValue,
  }) {
    if (featureName.isEmpty || primaryKpi.isEmpty) return false;
    return targetValue > baselineValue;
  }

  // ==========================================
  // RISK-013: Domain Boundary Check (Sprawl Avoidance)
  // ==========================================
  bool isWithinProductBoundary(String featureCategory) {
    const allowedCategories = {
      'character_companion',
      'chat_and_voice',
      'daily_routines',
      'alarms_and_reminders',
      'gamified_habits',
      'customization',
    };
    return allowedCategories.contains(featureCategory.toLowerCase());
  }

  // ==========================================
  // RISK-014: Emotional Value & User Trust Audit
  // ==========================================
  bool auditEmotionalSafetyAndTrust({
    required bool respectsPrivacySettings,
    required bool avoidsManipulativeGuiltPatterns,
    required bool providesToneCustomization,
  }) {
    return respectsPrivacySettings && avoidsManipulativeGuiltPatterns && providesToneCustomization;
  }

  // ==========================================
  // RISK-015: Support Ticket Overhead Forecast
  // ==========================================
  int forecastSupportTicketImpact({
    required int complexityLevel, // 1 to 5
    required bool modifiesAuthentication,
    required bool modifiesPaymentFlow,
  }) {
    int expectedTicketsPer1kUsers = complexityLevel * 3;
    if (modifiesAuthentication) expectedTicketsPer1kUsers += 15;
    if (modifiesPaymentFlow) expectedTicketsPer1kUsers += 25;
    return expectedTicketsPer1kUsers;
  }

  // ==========================================
  // RISK-016: Data-Driven Roadmap Prioritization
  // ==========================================
  double computeDataDrivenPriority({
    required int dailyActiveInteractions,
    required double userSatisfactionPercent,
    required int engineeringEffortWeeks,
  }) {
    if (engineeringEffortWeeks <= 0) return 0.0;
    // Value / Effort ratio
    final valueScore = (dailyActiveInteractions / 100.0) * (userSatisfactionPercent / 100.0);
    return valueScore / engineeringEffortWeeks;
  }

  // ==========================================
  // RISK-017: User Outcome & Problem Alignment
  // ==========================================
  bool validateUserOutcomeAlignment({
    required String featureName,
    required String userProblemSolved,
    required String verifiableOutcome,
  }) {
    return featureName.isNotEmpty &&
        userProblemSolved.trim().length >= 10 &&
        verifiableOutcome.trim().length >= 10;
  }

  // ==========================================
  // RISK-018: Interaction Friction Audit
  // ==========================================
  Map<String, dynamic> evaluateInteractionFriction({
    required String taskName,
    required int requiredStepsCount,
    required bool requiresMandatoryLogin,
    required bool requiresOverlayPermission,
  }) {
    // Tasks should require <= 3 steps for regular usage
    final isLowFriction = requiredStepsCount <= 3 && !requiresMandatoryLogin;
    return {
      'taskName': taskName,
      'isLowFriction': isLowFriction,
      'requiredStepsCount': requiredStepsCount,
      'requiresOverlayPermission': requiresOverlayPermission,
    };
  }

  // ==========================================
  // RISK-019: Free vs Premium Fairness Audit
  // ==========================================
  Map<String, dynamic> auditTierFairness({
    required bool freeTierAllowsCoreCompanionExperience,
    required bool paywallExplainsTermsClearly,
    required bool restorePurchasesAvailableInOneClick,
  }) {
    final isFair = freeTierAllowsCoreCompanionExperience &&
        paywallExplainsTermsClearly &&
        restorePurchasesAvailableInOneClick;

    return {
      'isFair': isFair,
      'freeTierProtected': freeTierAllowsCoreCompanionExperience,
      'transparentTerms': paywallExplainsTermsClearly,
      'easyRestore': restorePurchasesAvailableInOneClick,
    };
  }

  // ==========================================
  // RISK-020: Experimentation Validation Gate
  // ==========================================
  bool canGraduateExperiment({
    required int totalSampleSize,
    required double pValue, // < 0.05 is statistically significant
    required double primaryMetricLiftPercent,
  }) {
    final hasEnoughData = totalSampleSize >= 500;
    final isStatisticallySignificant = pValue < 0.05;
    final hasPositiveLift = primaryMetricLiftPercent > 2.0;

    return hasEnoughData && isStatisticallySignificant && hasPositiveLift;
  }
}
