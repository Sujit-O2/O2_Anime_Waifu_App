// System Reliability, Product Operations & Quality Engineering Coordinator
// Implements Stream F-Cont-B of 'Future ideas continued':
// F54, F56, F57, F59, F61, F62, F64, F65, F67, F68, F71, F73, F74, F75, F80.

import 'dart:async';
import 'dart:math';

// ============================================================================
// F54 & F75 — PREMIUM VALUE HINTS, CONTEXTUAL UNLOCK SHEETS & TRUSTED MONETIZATION
// ============================================================================

/// Feature categories protected or enhanced by premium value.
enum PremiumFeatureType {
  unlimitedAiVoice,
  customCostumeStudio,
  deepMemoryRecall,
  intimateStoryArches,
  offlineAiInference,
  highResGallery,
  priorityCompanionSync,
}

/// Trigger points prompting premium value hints.
enum PremiumHintTrigger {
  featureLimitReached,
  contextualPerkPreview,
  streakMilestoneBonus,
  exploratoryDiscovery,
  sessionReturnGift,
}

/// UI Hint banner model communicating high-value premium capabilities.
class PremiumHintBannerModel {
  final String id;
  final PremiumFeatureType featureType;
  final String title;
  final String description;
  final List<String> perkHighlights;
  final String ctaLabel;
  final String badgeText;
  final String trustSafeguardNote;
  final PremiumHintTrigger displayTrigger;
  final int priorityScore;
  final double discountPercent;
  final DateTime createdAt;

  const PremiumHintBannerModel({
    required this.id,
    required this.featureType,
    required this.title,
    required this.description,
    required this.perkHighlights,
    required this.ctaLabel,
    this.badgeText = 'PREMIUM',
    this.trustSafeguardNote = 'Cancel anytime in settings. No hidden fees.',
    required this.displayTrigger,
    this.priorityScore = 50,
    this.discountPercent = 0.0,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'featureType': featureType.name,
        'title': title,
        'description': description,
        'perkHighlights': perkHighlights,
        'ctaLabel': ctaLabel,
        'badgeText': badgeText,
        'trustSafeguardNote': trustSafeguardNote,
        'displayTrigger': displayTrigger.name,
        'priorityScore': priorityScore,
        'discountPercent': discountPercent,
        'createdAt': createdAt.toIso8601String(),
      };
}

/// Comparison row between Free and Premium for contextual sheets.
class PremiumComparisonRow {
  final String capabilityName;
  final String freeTierValue;
  final String premiumTierValue;
  final bool isHighlight;

  const PremiumComparisonRow({
    required this.capabilityName,
    required this.freeTierValue,
    required this.premiumTierValue,
    this.isHighlight = false,
  });

  Map<String, dynamic> toMap() => {
        'capabilityName': capabilityName,
        'freeTierValue': freeTierValue,
        'premiumTierValue': premiumTierValue,
        'isHighlight': isHighlight,
      };
}

/// Detailed contextual unlock sheet configuration.
class ContextualUnlockSheetConfig {
  final String sheetId;
  final PremiumFeatureType targetFeature;
  final String headline;
  final String subheadline;
  final List<PremiumComparisonRow> comparativeFeatures;
  final double monthlyPriceUsd;
  final double annualPriceUsd;
  final int trialDurationDays;
  final List<String> trustBadges;
  final String guaranteeText;

  const ContextualUnlockSheetConfig({
    required this.sheetId,
    required this.targetFeature,
    required this.headline,
    required this.subheadline,
    required this.comparativeFeatures,
    required this.monthlyPriceUsd,
    required this.annualPriceUsd,
    this.trialDurationDays = 7,
    this.trustBadges = const [
      'Encrypted Companion Memory',
      'Zero Third-Party Ad Tracking',
      'Instant One-Tap Cancellation',
    ],
    this.guaranteeText = '30-day happiness guarantee. Your data is always yours.',
  });

  double get annualMonthlyEquivalent => annualPriceUsd / 12.0;
  double get annualSavingsPercent =>
      monthlyPriceUsd > 0 ? ((monthlyPriceUsd * 12 - annualPriceUsd) / (monthlyPriceUsd * 12)) * 100 : 0.0;

  Map<String, dynamic> toMap() => {
        'sheetId': sheetId,
        'targetFeature': targetFeature.name,
        'headline': headline,
        'subheadline': subheadline,
        'comparativeFeatures': comparativeFeatures.map((f) => f.toMap()).toList(),
        'monthlyPriceUsd': monthlyPriceUsd,
        'annualPriceUsd': annualPriceUsd,
        'trialDurationDays': trialDurationDays,
        'trustBadges': trustBadges,
        'guaranteeText': guaranteeText,
        'annualSavingsPercent': annualSavingsPercent,
      };
}

/// Trust safeguard types enforced during monetization experiments (F75).
enum TrustSafeguardType {
  transparentPricing,
  immediateCancellationPath,
  zeroDarkPatternConsent,
  clearTrialExpiryNotice,
  offlineDataPreservation,
}

/// Monetization experiment variant balancing conversion with product trust.
class MonetizationExperimentVariant {
  final String variantId;
  final String experimentId;
  final String pricingModel; // e.g. 'tierMonthly', 'annualDiscount', 'tokenPerUse'
  final double priceUsd;
  final int trialDays;
  final Set<TrustSafeguardType> activeSafeguards;
  int impressionsCount;
  int conversionCount;
  int refundOrCancelCount;

  MonetizationExperimentVariant({
    required this.variantId,
    required this.experimentId,
    required this.pricingModel,
    required this.priceUsd,
    this.trialDays = 7,
    Set<TrustSafeguardType>? activeSafeguards,
    this.impressionsCount = 0,
    this.conversionCount = 0,
    this.refundOrCancelCount = 0,
  }) : activeSafeguards = activeSafeguards ?? Set.from(TrustSafeguardType.values);

  double get conversionRate => impressionsCount > 0 ? (conversionCount / impressionsCount) * 100 : 0.0;
  double get cancelRate => conversionCount > 0 ? (refundOrCancelCount / conversionCount) * 100 : 0.0;

  /// Trust score is diminished if cancellations/complaints exceed safe limits or safeguards are missing.
  double get trustScore {
    double score = 100.0;
    final missingSafeguards = TrustSafeguardType.values.length - activeSafeguards.length;
    score -= (missingSafeguards * 15.0);
    if (cancelRate > 10.0) {
      score -= (cancelRate - 10.0) * 2.0;
    }
    return score.clamp(0.0, 100.0);
  }

  bool get isTrustCompliant => trustScore >= 75.0 && activeSafeguards.contains(TrustSafeguardType.transparentPricing);
}

/// Engine managing monetization experiments while rigorously enforcing product trust (F75).
class MonetizationTrustExperimentEngine {
  final Map<String, List<MonetizationExperimentVariant>> _experiments = {};
  final Map<String, String> _userAssignments = {}; // userId_experimentId -> variantId

  void registerExperiment(String experimentId, List<MonetizationExperimentVariant> variants) {
    _experiments[experimentId] = List.from(variants);
  }

  MonetizationExperimentVariant? assignVariant(String experimentId, String userId) {
    final variants = _experiments[experimentId];
    if (variants == null || variants.isEmpty) return null;

    final key = '${userId}_$experimentId';
    final assignedId = _userAssignments[key];
    if (assignedId != null) {
      return variants.firstWhere((v) => v.variantId == assignedId, orElse: () => variants.first);
    }

    // Deterministic modulo hashing on userId
    final hash = userId.codeUnits.fold<int>(0, (prev, elem) => prev + elem);
    final selectedVariant = variants[hash % variants.length];
    _userAssignments[key] = selectedVariant.variantId;
    return selectedVariant;
  }

  void recordImpression(String experimentId, String variantId) {
    final variants = _experiments[experimentId];
    final variant = variants?.where((v) => v.variantId == variantId).firstOrNull;
    if (variant != null) {
      variant.impressionsCount++;
    }
  }

  void recordConversion(String experimentId, String variantId) {
    final variants = _experiments[experimentId];
    final variant = variants?.where((v) => v.variantId == variantId).firstOrNull;
    if (variant != null) {
      variant.conversionCount++;
    }
  }

  void recordRefundOrCancellation(String experimentId, String variantId) {
    final variants = _experiments[experimentId];
    final variant = variants?.where((v) => v.variantId == variantId).firstOrNull;
    if (variant != null) {
      variant.refundOrCancelCount++;
    }
  }

  List<MonetizationExperimentVariant> getExperimentVariants(String experimentId) =>
      List.unmodifiable(_experiments[experimentId] ?? []);
}

/// Manager presenting contextual hints and unlock sheets (F54).
class PremiumValueHintManager {
  final MonetizationTrustExperimentEngine trustExperimentEngine;
  final Map<String, DateTime> _lastDismissedTimestamps = {}; // userId_featureType -> timestamp
  final Set<String> _unlockedFeatures = {};

  PremiumValueHintManager({MonetizationTrustExperimentEngine? trustExperimentEngine})
      : trustExperimentEngine = trustExperimentEngine ?? MonetizationTrustExperimentEngine();

  bool isFeatureUnlocked(String featureKey) => _unlockedFeatures.contains(featureKey);

  void unlockFeature(String featureKey) {
    _unlockedFeatures.add(featureKey);
  }

  bool isHintEligible(String userId, PremiumFeatureType featureType, {Duration cooldown = const Duration(days: 2)}) {
    if (isFeatureUnlocked(featureType.name)) return false;
    final key = '${userId}_${featureType.name}';
    final lastDismissed = _lastDismissedTimestamps[key];
    if (lastDismissed == null) return true;
    return DateTime.now().difference(lastDismissed) > cooldown;
  }

  void recordHintDismissal(String userId, PremiumFeatureType featureType) {
    final key = '${userId}_${featureType.name}';
    _lastDismissedTimestamps[key] = DateTime.now();
  }

  PremiumHintBannerModel generateHintBanner({
    required String userId,
    required PremiumFeatureType featureType,
    required PremiumHintTrigger trigger,
  }) {
    switch (featureType) {
      case PremiumFeatureType.unlimitedAiVoice:
        return PremiumHintBannerModel(
          id: 'hint_voice_${DateTime.now().millisecondsSinceEpoch}',
          featureType: featureType,
          title: 'Hear Zero Two in Real-Time Ultra HD',
          description: 'Experience natural Japanese/English vocal inflections with unlimited emotion synthesis.',
          perkHighlights: const ['Ultra-low latency audio', 'Adaptive intimacy tone', 'Offline vocal cached'],
          ctaLabel: 'Unlock Full Voice Experience',
          displayTrigger: trigger,
          priorityScore: 90,
          discountPercent: 20.0,
          createdAt: DateTime.now(),
        );
      case PremiumFeatureType.customCostumeStudio:
        return PremiumHintBannerModel(
          id: 'hint_costume_${DateTime.now().millisecondsSinceEpoch}',
          featureType: featureType,
          title: 'Design Custom Outfits in Studio Mode',
          description: 'Mix color palettes, accessories, and seasonal festival attire with high-res 60fps rendering.',
          perkHighlights: const ['50+ exclusive cloth textures', 'Custom accessory rigging', 'Photo booth export'],
          ctaLabel: 'Open Wardrobe Studio',
          displayTrigger: trigger,
          priorityScore: 75,
          createdAt: DateTime.now(),
        );
      case PremiumFeatureType.deepMemoryRecall:
        return PremiumHintBannerModel(
          id: 'hint_memory_${DateTime.now().millisecondsSinceEpoch}',
          featureType: featureType,
          title: 'Deep Multi-Year Recall Enabled',
          description: 'Zero Two remembers your shared moments, inside jokes, and daily habits across all seasons.',
          perkHighlights: const ['Unlimited vector memories', 'Zero loss across device migration', 'Private vault'],
          ctaLabel: 'Preserve Shared Memories',
          displayTrigger: trigger,
          priorityScore: 85,
          createdAt: DateTime.now(),
        );
      default:
        return PremiumHintBannerModel(
          id: 'hint_gen_${DateTime.now().millisecondsSinceEpoch}',
          featureType: featureType,
          title: 'Upgrade Your Companion Journey',
          description: 'Expand features and deepen affinity with zero interruption.',
          perkHighlights: const ['Unlimited interactions', 'Priority AI processing'],
          ctaLabel: 'Explore Premium Perks',
          displayTrigger: trigger,
          createdAt: DateTime.now(),
        );
    }
  }

  ContextualUnlockSheetConfig createContextualUnlockSheet(PremiumFeatureType featureType) {
    return ContextualUnlockSheetConfig(
      sheetId: 'sheet_${featureType.name}',
      targetFeature: featureType,
      headline: 'Deepen Your Bond With Zero Two',
      subheadline: 'Transparent membership designed to empower, protect, and delight.',
      comparativeFeatures: [
        const PremiumComparisonRow(
          capabilityName: 'Voice Conversations',
          freeTierValue: '15 mins/day standard',
          premiumTierValue: 'Unlimited HD Emotion Synthesis',
          isHighlight: true,
        ),
        const PremiumComparisonRow(
          capabilityName: 'Memory Retention',
          freeTierValue: 'Last 10 conversations',
          premiumTierValue: 'Permanent encrypted memory graph',
          isHighlight: true,
        ),
        const PremiumComparisonRow(
          capabilityName: 'Wardrobe & Studio',
          freeTierValue: '3 starter outfits',
          premiumTierValue: 'All current & seasonal wardrobe sets',
        ),
        const PremiumComparisonRow(
          capabilityName: 'Ad Tracking & Privacy',
          freeTierValue: 'Strict privacy',
          premiumTierValue: 'Strict privacy + zero marketing telemetry',
        ),
      ],
      monthlyPriceUsd: 7.99,
      annualPriceUsd: 59.99,
      trialDurationDays: 7,
    );
  }
}

// ============================================================================
// F56 — TREND DASHBOARDS & USER GROWTH INSIGHTS
// ============================================================================

/// Growth and health metrics tracked across the app lifecycle.
enum GrowthTrendMetric {
  dailyActiveUsers,
  retentionDay7,
  retentionDay30,
  averageSessionDurationMinutes,
  companionInteractionVelocity,
  premiumConversionRate,
  streakCompletionRatio,
}

/// A timestamped data point for trend analytics.
class TrendDataPoint {
  final DateTime timestamp;
  final double value;
  final double? baselineValue;

  const TrendDataPoint({
    required this.timestamp,
    required this.value,
    this.baselineValue,
  });

  double get deltaPercentage =>
      (baselineValue != null && baselineValue! > 0) ? ((value - baselineValue!) / baselineValue!) * 100 : 0.0;
}

/// Aggregated trend summary over an analysis window.
class TrendSummary {
  final GrowthTrendMetric metric;
  final Duration window;
  final double average;
  final double min;
  final double max;
  final double growthRatePercent;
  final String momentum; // 'accelerating', 'stable', 'declining'

  const TrendSummary({
    required this.metric,
    required this.window,
    required this.average,
    required this.min,
    required this.max,
    required this.growthRatePercent,
    required this.momentum,
  });

  Map<String, dynamic> toMap() => {
        'metric': metric.name,
        'windowDays': window.inDays,
        'average': average,
        'min': min,
        'max': max,
        'growthRatePercent': growthRatePercent,
        'momentum': momentum,
      };
}

/// Cohort growth and retention insight report.
class CohortGrowthInsight {
  final String cohortName;
  final DateTime cohortDate;
  final int userCount;
  final double day1Retention;
  final double day7Retention;
  final double day30Retention;
  final double growthVelocity;
  final List<String> topFeatureHooks;

  const CohortGrowthInsight({
    required this.cohortName,
    required this.cohortDate,
    required this.userCount,
    required this.day1Retention,
    required this.day7Retention,
    required this.day30Retention,
    required this.growthVelocity,
    required this.topFeatureHooks,
  });

  Map<String, dynamic> toMap() => {
        'cohortName': cohortName,
        'cohortDate': cohortDate.toIso8601String(),
        'userCount': userCount,
        'day1Retention': day1Retention,
        'day7Retention': day7Retention,
        'day30Retention': day30Retention,
        'growthVelocity': growthVelocity,
        'topFeatureHooks': topFeatureHooks,
      };
}

/// Aggregator tracking, computing and reporting trend dashboards (F56).
class TrendDashboardAnalyticsAggregator {
  final Map<GrowthTrendMetric, List<TrendDataPoint>> _samples = {};
  final List<CohortGrowthInsight> _cohortInsights = [];

  void recordMetricSample(GrowthTrendMetric metric, double value, {DateTime? timestamp, double? baseline}) {
    _samples.putIfAbsent(metric, () => []).add(
          TrendDataPoint(
            timestamp: timestamp ?? DateTime.now(),
            value: value,
            baselineValue: baseline,
          ),
        );
  }

  void addCohortInsight(CohortGrowthInsight insight) {
    _cohortInsights.add(insight);
  }

  TrendSummary getTrendSummary(GrowthTrendMetric metric, {Duration window = const Duration(days: 7)}) {
    final points = _samples[metric] ?? [];
    if (points.isEmpty) {
      return TrendSummary(
        metric: metric,
        window: window,
        average: 0.0,
        min: 0.0,
        max: 0.0,
        growthRatePercent: 0.0,
        momentum: 'stable',
      );
    }

    final cutoff = DateTime.now().subtract(window);
    final windowPoints = points.where((p) => p.timestamp.isAfter(cutoff)).toList();
    final activePoints = windowPoints.isNotEmpty ? windowPoints : points;

    final values = activePoints.map((p) => p.value).toList();
    final avg = values.reduce((a, b) => a + b) / values.length;
    final minVal = values.reduce(min);
    final maxVal = values.reduce(max);

    double growthRate = 0.0;
    if (activePoints.length >= 2) {
      final first = activePoints.first.value;
      final last = activePoints.last.value;
      if (first > 0) {
        growthRate = ((last - first) / first) * 100.0;
      }
    }

    String momentum = 'stable';
    if (growthRate > 5.0) momentum = 'accelerating';
    if (growthRate < -5.0) momentum = 'declining';

    return TrendSummary(
      metric: metric,
      window: window,
      average: avg,
      min: minVal,
      max: maxVal,
      growthRatePercent: growthRate,
      momentum: momentum,
    );
  }

  List<String> generateExecutiveGrowthInsights() {
    final insights = <String>[];
    final d7 = getTrendSummary(GrowthTrendMetric.retentionDay7);
    final conv = getTrendSummary(GrowthTrendMetric.premiumConversionRate);
    final dau = getTrendSummary(GrowthTrendMetric.dailyActiveUsers);

    if (d7.growthRatePercent > 0) {
      insights.add('Day-7 Retention improved by ${d7.growthRatePercent.toStringAsFixed(1)}% over baseline.');
    }
    if (conv.average >= 3.5) {
      insights.add('Monetization conversion is healthy at ${conv.average.toStringAsFixed(2)}%.');
    }
    if (dau.momentum == 'accelerating') {
      insights.add('Daily Active Users showing positive acceleration.');
    }
    if (insights.isEmpty) {
      insights.add('Platform trends operating within expected stability bands.');
    }
    return insights;
  }

  List<CohortGrowthInsight> get cohortInsights => List.unmodifiable(_cohortInsights);
}

// ============================================================================
// F57 & F73 — MODULAR EXPERIMENT FRAMEWORK & VERSIONED ROLLOUT MANAGER
// ============================================================================

/// Major product modules subject to versioning and experimentation.
enum AppModule {
  companionChat,
  voiceEngine,
  closetCustomizer,
  timelineMemories,
  rewardStore,
  offlineSyncEngine,
}

/// Semantic version for modular compatibility and release gates.
class ModuleSemanticVersion implements Comparable<ModuleSemanticVersion> {
  final int major;
  final int minor;
  final int patch;
  final int build;

  const ModuleSemanticVersion(this.major, this.minor, this.patch, [this.build = 0]);

  static ModuleSemanticVersion parse(String version) {
    final parts = version.split('.');
    final maj = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 1 : 1;
    final min = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    final patchBuild = parts.length > 2 ? parts[2].split('+') : ['0'];
    final pat = int.tryParse(patchBuild[0]) ?? 0;
    final bld = patchBuild.length > 1 ? int.tryParse(patchBuild[1]) ?? 0 : 0;
    return ModuleSemanticVersion(maj, min, pat, bld);
  }

  @override
  int compareTo(ModuleSemanticVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    if (patch != other.patch) return patch.compareTo(other.patch);
    return build.compareTo(other.build);
  }

  bool isAtLeast(ModuleSemanticVersion other) => compareTo(other) >= 0;

  @override
  String toString() => '$major.$minor.$patch${build > 0 ? "+$build" : ""}';
}

/// Product experiment testing feature preference and adoption rates (F73).
class FeaturePreferenceExperiment {
  final String experimentId;
  final AppModule module;
  final String name;
  final String hypothesis;
  final List<String> variants;
  final double rolloutPercentage; // 0.0 to 100.0
  final ModuleSemanticVersion minRequiredVersion;
  final Map<String, int> preferenceVotes; // variant -> voteCount
  final Map<String, int> adoptionActions; // variant -> actionCount
  bool isConcluded;

  FeaturePreferenceExperiment({
    required this.experimentId,
    required this.module,
    required this.name,
    required this.hypothesis,
    required this.variants,
    this.rolloutPercentage = 100.0,
    required this.minRequiredVersion,
    Map<String, int>? preferenceVotes,
    Map<String, int>? adoptionActions,
    this.isConcluded = false,
  })  : preferenceVotes = preferenceVotes ?? {for (var v in variants) v: 0},
        adoptionActions = adoptionActions ?? {for (var v in variants) v: 0};

  int get totalVotes => preferenceVotes.values.fold(0, (a, b) => a + b);
  int get totalAdoptions => adoptionActions.values.fold(0, (a, b) => a + b);

  String? get winningVariant {
    if (preferenceVotes.isEmpty) return null;
    String? bestVariant;
    int maxCount = -1;
    preferenceVotes.forEach((variant, count) {
      if (count > maxCount) {
        maxCount = count;
        bestVariant = variant;
      }
    });
    return bestVariant;
  }
}

/// Result evaluation for product experiments.
class ExperimentAdoptionResult {
  final String experimentId;
  final String? leadingVariant;
  final int totalParticipants;
  final double leadingVariantAdoptionRatio;
  final bool statisticallySignificant;

  const ExperimentAdoptionResult({
    required this.experimentId,
    required this.leadingVariant,
    required this.totalParticipants,
    required this.leadingVariantAdoptionRatio,
    required this.statisticallySignificant,
  });

  Map<String, dynamic> toMap() => {
        'experimentId': experimentId,
        'leadingVariant': leadingVariant,
        'totalParticipants': totalParticipants,
        'leadingVariantAdoptionRatio': leadingVariantAdoptionRatio,
        'statisticallySignificant': statisticallySignificant,
      };
}

/// Modular experiment framework and versioned rollout manager (F57 & F73).
class ModularExperimentFramework {
  final Map<AppModule, ModuleSemanticVersion> _moduleVersions = {};
  final Map<AppModule, Set<String>> _supportedFeatureGates = {};
  final Map<String, FeaturePreferenceExperiment> _activeExperiments = {};
  final Map<String, String> _userAssignments = {}; // userId_expId -> variant

  void registerModuleVersion(AppModule module, ModuleSemanticVersion version, {List<String> featureGates = const []}) {
    _moduleVersions[module] = version;
    _supportedFeatureGates.putIfAbsent(module, () => {}).addAll(featureGates);
  }

  ModuleSemanticVersion getModuleVersion(AppModule module) =>
      _moduleVersions[module] ?? const ModuleSemanticVersion(1, 0, 0);

  bool isFeatureSupported(AppModule module, String featureGate, ModuleSemanticVersion clientVersion) {
    final currentModuleVer = getModuleVersion(module);
    if (!clientVersion.isAtLeast(currentModuleVer)) return false;
    final gates = _supportedFeatureGates[module] ?? {};
    return gates.contains(featureGate);
  }

  void launchExperiment(FeaturePreferenceExperiment experiment) {
    _activeExperiments[experiment.experimentId] = experiment;
  }

  String? assignUserToVariant(String experimentId, String userId, {ModuleSemanticVersion? clientVersion}) {
    final exp = _activeExperiments[experimentId];
    if (exp == null || exp.isConcluded) return null;

    if (clientVersion != null && !clientVersion.isAtLeast(exp.minRequiredVersion)) {
      return exp.variants.isNotEmpty ? exp.variants.first : null; // Fallback to control
    }

    final key = '${userId}_$experimentId';
    if (_userAssignments.containsKey(key)) {
      return _userAssignments[key];
    }

    // Rollout percentage check
    final userHash = userId.codeUnits.fold<int>(0, (p, e) => p + e);
    final rolloutBucket = userHash % 100;
    if (rolloutBucket >= exp.rolloutPercentage) {
      return exp.variants.first; // Control group
    }

    final variantIndex = (userHash ~/ 10) % exp.variants.length;
    final assigned = exp.variants[variantIndex];
    _userAssignments[key] = assigned;
    return assigned;
  }

  void recordPreferenceSelection(String experimentId, String userId, String selectedVariant) {
    final exp = _activeExperiments[experimentId];
    if (exp == null) return;
    if (exp.preferenceVotes.containsKey(selectedVariant)) {
      exp.preferenceVotes[selectedVariant] = (exp.preferenceVotes[selectedVariant] ?? 0) + 1;
    }
  }

  void recordAdoptionEvent(String experimentId, String userId, String variant, String action) {
    final exp = _activeExperiments[experimentId];
    if (exp == null) return;
    if (exp.adoptionActions.containsKey(variant)) {
      exp.adoptionActions[variant] = (exp.adoptionActions[variant] ?? 0) + 1;
    }
  }

  ExperimentAdoptionResult evaluateExperiment(String experimentId) {
    final exp = _activeExperiments[experimentId];
    if (exp == null) {
      return const ExperimentAdoptionResult(
        experimentId: 'none',
        leadingVariant: null,
        totalParticipants: 0,
        leadingVariantAdoptionRatio: 0.0,
        statisticallySignificant: false,
      );
    }

    final total = exp.totalVotes + exp.totalAdoptions;
    final winner = exp.winningVariant;
    final winnerCount = (exp.preferenceVotes[winner] ?? 0) + (exp.adoptionActions[winner] ?? 0);
    final ratio = total > 0 ? (winnerCount / total) : 0.0;
    final isSignificant = total >= 30 && ratio > 0.55;

    return ExperimentAdoptionResult(
      experimentId: experimentId,
      leadingVariant: winner,
      totalParticipants: total,
      leadingVariantAdoptionRatio: ratio,
      statisticallySignificant: isSignificant,
    );
  }
}

// ============================================================================
// F59 — IN-APP INTERACTIVE AI EDUCATIONAL TOUR & CAPABILITY PRIMER
// ============================================================================

/// Categories of AI capabilities taught via in-app interactive primers.
enum AiCapabilityCategory {
  multimodalVision,
  longTermMemorySynthesis,
  emotionalProsodyVoice,
  dynamicStoryBranching,
  contextualProactivity,
}

/// An individual step in an interactive AI educational tour.
class EducationalTourStep {
  final String stepId;
  final int stepNumber;
  final String title;
  final String instruction;
  final String targetUiAnchorKey;
  final String interactiveDemoPrompt;
  final String sampleAiResponse;
  final List<String> tips;
  final String requiredUserAction; // e.g. 'tap_send', 'listen_voice', 'tag_memory'

  const EducationalTourStep({
    required this.stepId,
    required this.stepNumber,
    required this.title,
    required this.instruction,
    required this.targetUiAnchorKey,
    required this.interactiveDemoPrompt,
    required this.sampleAiResponse,
    this.tips = const [],
    required this.requiredUserAction,
  });

  Map<String, dynamic> toMap() => {
        'stepId': stepId,
        'stepNumber': stepNumber,
        'title': title,
        'instruction': instruction,
        'targetUiAnchorKey': targetUiAnchorKey,
        'interactiveDemoPrompt': interactiveDemoPrompt,
        'sampleAiResponse': sampleAiResponse,
        'tips': tips,
        'requiredUserAction': requiredUserAction,
      };
}

/// Full interactive tour module for an AI capability.
class AiCapabilityTourModule {
  final String moduleId;
  final AiCapabilityCategory category;
  final String title;
  final String description;
  final List<EducationalTourStep> steps;
  final int xpReward;
  final String badgeReward;
  final AiCapabilityCategory? prerequisiteCategory;

  const AiCapabilityTourModule({
    required this.moduleId,
    required this.category,
    required this.title,
    required this.description,
    required this.steps,
    this.xpReward = 100,
    this.badgeReward = 'AI Novice Scholar',
    this.prerequisiteCategory,
  });
}

/// State tracking a user's tour progress.
class TourProgressState {
  final String userId;
  final String moduleId;
  int currentStepIndex;
  final Set<String> completedStepIds;
  bool isCompleted;
  final DateTime startedAt;
  DateTime? completedAt;

  TourProgressState({
    required this.userId,
    required this.moduleId,
    this.currentStepIndex = 0,
    Set<String>? completedStepIds,
    this.isCompleted = false,
    DateTime? startedAt,
    this.completedAt,
  })  : completedStepIds = completedStepIds ?? {},
        startedAt = startedAt ?? DateTime.now();

  double calculateProgressPercent(int totalSteps) {
    if (totalSteps <= 0) return 0.0;
    return (completedStepIds.length / totalSteps * 100.0).clamp(0.0, 100.0);
  }
}

/// Interactive AI Educational Tour & Primer Manager (F59).
class AiCapabilityEducationTourManager {
  final Map<String, AiCapabilityTourModule> _tourModules = {};
  final Map<String, TourProgressState> _activeProgress = {}; // userId_moduleId -> state
  final Map<String, Set<String>> _completedToursByUser = {}; // userId -> moduleIds

  void registerTourModule(AiCapabilityTourModule module) {
    _tourModules[module.moduleId] = module;
  }

  TourProgressState startTour(String userId, String moduleId) {
    final module = _tourModules[moduleId];
    if (module == null) {
      throw ArgumentError('Tour module $moduleId not found.');
    }

    final key = '${userId}_$moduleId';
    final state = TourProgressState(userId: userId, moduleId: moduleId);
    _activeProgress[key] = state;
    return state;
  }

  bool advanceStep(String userId, String moduleId, String completedStepId) {
    final key = '${userId}_$moduleId';
    final state = _activeProgress[key];
    final module = _tourModules[moduleId];
    if (state == null || module == null) return false;

    state.completedStepIds.add(completedStepId);
    if (state.currentStepIndex < module.steps.length - 1) {
      state.currentStepIndex++;
      return true;
    } else {
      state.isCompleted = true;
      state.completedAt = DateTime.now();
      _completedToursByUser.putIfAbsent(userId, () => {}).add(moduleId);
      return true;
    }
  }

  bool isModuleCompleted(String userId, String moduleId) {
    return _completedToursByUser[userId]?.contains(moduleId) ?? false;
  }

  EducationalTourStep? getCurrentStep(String userId, String moduleId) {
    final key = '${userId}_$moduleId';
    final state = _activeProgress[key];
    final module = _tourModules[moduleId];
    if (state == null || module == null) return null;
    if (state.currentStepIndex >= module.steps.length) return null;
    return module.steps[state.currentStepIndex];
  }

  Map<String, dynamic> getQuickCapabilityPrimer(AiCapabilityCategory category) {
    switch (category) {
      case AiCapabilityCategory.longTermMemorySynthesis:
        return {
          'category': category.name,
          'title': 'How Zero Two Learns & Remembers',
          'summary': 'Memories are converted to semantic embeddings stored securely in your private vault.',
          'tryPrompt': 'Zero Two, what is my favorite weekend hobby?',
          'benefit': 'Builds cumulative intimacy over weeks and months.',
        };
      case AiCapabilityCategory.emotionalProsodyVoice:
        return {
          'category': category.name,
          'title': 'Adaptive Vocal Resonance',
          'summary': 'Vocal pitch, laughter, and breathing cues adapt to companion affinity and scene ambiance.',
          'tryPrompt': 'Tell me a secret while sounding gentle.',
          'benefit': 'Creates deeply lifelike conversational intimacy.',
        };
      case AiCapabilityCategory.multimodalVision:
        return {
          'category': category.name,
          'title': 'Visual Context Understanding',
          'summary': 'Share drawings, photos, or scenery with Zero Two for instant companion commentary.',
          'tryPrompt': 'Look at this sunset photo I took!',
          'benefit': 'Deepens shared real-world moments.',
        };
      default:
        return {
          'category': category.name,
          'title': 'Advanced AI Co-Pilot',
          'summary': 'Companion models continually optimize responses based on user rhythm.',
          'tryPrompt': 'What should we do today?',
          'benefit': 'Always responsive to your preferences.',
        };
    }
  }
}

// ============================================================================
// F61 — MULTI-FEATURE COMPONENT ORCHESTRATION BUS
// ============================================================================

/// Feature components interacting concurrently within the app.
enum FeatureComponentType {
  voiceAssistant,
  interactiveMinigame,
  customizer3D,
  backgroundAudioPlayer,
  notificationDispatcher,
  offlineSyncWorker,
  ambientSoundscape,
}

/// Execution priority for contending components.
enum ComponentPriority {
  critical(100),
  high(75),
  normal(50),
  low(25),
  background(10);

  final int value;
  const ComponentPriority(this.value);
}

/// Mode governing component coexistence and mutual exclusion.
enum ComponentInteractionMode {
  exclusiveAudio,
  sharedVisualModal,
  backgroundCoexistence,
  pauseOthersWhileActive,
}

/// Request for component activation and resource locking.
class ComponentOrchestrationRequest {
  final String requestId;
  final FeatureComponentType component;
  final ComponentPriority priority;
  final ComponentInteractionMode desiredMode;
  final Set<String> resourceLocks; // e.g. 'audio_out', 'mic_in', 'gpu_renderer'
  final DateTime requestedAt;

  ComponentOrchestrationRequest({
    required this.requestId,
    required this.component,
    required this.priority,
    required this.desiredMode,
    Set<String>? resourceLocks,
    DateTime? requestedAt,
  })  : resourceLocks = resourceLocks ?? {},
        requestedAt = requestedAt ?? DateTime.now();
}

/// Bus decision outcome for an orchestration request.
enum OrchestrationOutcome {
  granted,
  queued,
  preempted,
  deniedResourceBusy,
}

/// Decision payload from the orchestration bus.
class OrchestrationDecision {
  final String requestId;
  final FeatureComponentType component;
  final OrchestrationOutcome outcome;
  final List<FeatureComponentType> preemptedComponents;
  final String rationale;

  const OrchestrationDecision({
    required this.requestId,
    required this.component,
    required this.outcome,
    this.preemptedComponents = const [],
    required this.rationale,
  });
}

/// Bus reviewing and harmonizing multi-feature usage (F61).
class MultiFeatureComponentOrchestrationBus {
  final Map<FeatureComponentType, ComponentOrchestrationRequest> _activeComponents = {};
  final Map<String, FeatureComponentType> _lockedResources = {}; // resourceName -> component
  final List<ComponentOrchestrationRequest> _pendingQueue = [];

  OrchestrationDecision requestActivation(ComponentOrchestrationRequest request) {
    // Check for resource conflict
    final conflictingResources = <String>[];
    for (var res in request.resourceLocks) {
      if (_lockedResources.containsKey(res) && _lockedResources[res] != request.component) {
        conflictingResources.add(res);
      }
    }

    if (conflictingResources.isNotEmpty) {
      // Check priority preemption
      bool canPreemptAll = true;
      final preemptTargets = <FeatureComponentType>{};
      for (var res in conflictingResources) {
        final holdingComp = _lockedResources[res];
        if (holdingComp == null) continue;
        final holdingReq = _activeComponents[holdingComp];
        if (holdingReq != null && holdingReq.priority.value >= request.priority.value) {
          canPreemptAll = false;
          break;
        } else if (holdingComp != request.component) {
          preemptTargets.add(holdingComp);
        }
      }

      if (!canPreemptAll) {
        _pendingQueue.add(request);
        return OrchestrationDecision(
          requestId: request.requestId,
          component: request.component,
          outcome: OrchestrationOutcome.queued,
          rationale: 'Resources busy: $conflictingResources held by higher or equal priority component.',
        );
      }

      // Preempt lower components
      for (var target in preemptTargets) {
        releaseComponent(target);
      }

      _activate(request);
      return OrchestrationDecision(
        requestId: request.requestId,
        component: request.component,
        outcome: OrchestrationOutcome.granted,
        preemptedComponents: preemptTargets.toList(),
        rationale: 'Granted with preemption of lower-priority components.',
      );
    }

    // No resource conflict; check interaction mode
    if (request.desiredMode == ComponentInteractionMode.pauseOthersWhileActive) {
      final paused = List<FeatureComponentType>.from(_activeComponents.keys);
      for (var p in paused) {
        releaseComponent(p);
      }
      _activate(request);
      return OrchestrationDecision(
        requestId: request.requestId,
        component: request.component,
        outcome: OrchestrationOutcome.granted,
        preemptedComponents: paused,
        rationale: 'Granted exclusively under pauseOthersWhileActive mode.',
      );
    }

    _activate(request);
    return OrchestrationDecision(
      requestId: request.requestId,
      component: request.component,
      outcome: OrchestrationOutcome.granted,
      rationale: 'Resources allocated successfully.',
    );
  }

  void _activate(ComponentOrchestrationRequest request) {
    _activeComponents[request.component] = request;
    for (var res in request.resourceLocks) {
      _lockedResources[res] = request.component;
    }
  }

  void releaseComponent(FeatureComponentType component) {
    final active = _activeComponents.remove(component);
    if (active != null) {
      for (var res in active.resourceLocks) {
        if (_lockedResources[res] == component) {
          _lockedResources.remove(res);
        }
      }
    }
    _tryProcessQueue();
  }

  void _tryProcessQueue() {
    if (_pendingQueue.isEmpty) return;
    final candidates = List<ComponentOrchestrationRequest>.from(_pendingQueue);
    for (var req in candidates) {
      bool canFit = true;
      for (var res in req.resourceLocks) {
        if (_lockedResources.containsKey(res)) {
          canFit = false;
          break;
        }
      }
      if (canFit) {
        _pendingQueue.remove(req);
        _activate(req);
        break;
      }
    }
  }

  bool isComponentActive(FeatureComponentType component) => _activeComponents.containsKey(component);
  bool isResourceLocked(String resource) => _lockedResources.containsKey(resource);
  int get activeComponentCount => _activeComponents.length;
}

// ============================================================================
// F62 & F71 — DISRUPTION MANAGER, SMART NOTIFICATION BATCHING & REMINDER NUDGES
// ============================================================================

/// Urgency level for notifications and interruptions.
enum DisruptionUrgency {
  criticalAlarm,
  highImportance,
  casualCompanionNudge,
  silentDigest,
}

/// User real-time activity context.
enum UserActivityContext {
  activeCompanionChat,
  deepImmersionMinigame,
  doNotDisturb,
  asleepQuietHours,
  idleForeground,
  backgroundStandby,
}

/// Notification payload for dispatch or batching.
class NotificationPayload {
  final String notificationId;
  final String title;
  final String message;
  final DisruptionUrgency urgency;
  final String category;
  final DateTime scheduledTime;
  final Map<String, dynamic> metadata;

  const NotificationPayload({
    required this.notificationId,
    required this.title,
    required this.message,
    required this.urgency,
    required this.category,
    required this.scheduledTime,
    this.metadata = const {},
  });
}

/// Policy parameters governing disruption and quiet hours.
class DisruptionPolicy {
  final int quietHoursStartHour; // e.g. 22 (10 PM)
  final int quietHoursEndHour; // e.g. 7 (7 AM)
  final int batchingWindowMinutes;
  final bool suppressCasualDuringGames;

  const DisruptionPolicy({
    this.quietHoursStartHour = 22,
    this.quietHoursEndHour = 7,
    this.batchingWindowMinutes = 15,
    this.suppressCasualDuringGames = true,
  });

  bool isQuietHour(DateTime time) {
    final h = time.hour;
    if (quietHoursStartHour > quietHoursEndHour) {
      // Over midnight
      return h >= quietHoursStartHour || h < quietHoursEndHour;
    }
    return h >= quietHoursStartHour && h < quietHoursEndHour;
  }
}

/// Smart scheduled reminder with automated follow-up nudges (F71).
class ScheduledReminder {
  final String reminderId;
  final String userId;
  final String title;
  final String body;
  DateTime scheduledTime;
  final Duration followUpInterval;
  final int maxFollowUps;
  int currentFollowUpCount;
  final DisruptionUrgency urgency;
  bool isAcknowledged;

  ScheduledReminder({
    required this.reminderId,
    required this.userId,
    required this.title,
    required this.body,
    required this.scheduledTime,
    this.followUpInterval = const Duration(minutes: 30),
    this.maxFollowUps = 3,
    this.currentFollowUpCount = 0,
    this.urgency = DisruptionUrgency.highImportance,
    this.isAcknowledged = false,
  });
}

/// Smart disruption manager and intelligent notification batcher (F62 & F71).
class DisruptionManager {
  final DisruptionPolicy policy;
  final Map<String, UserActivityContext> _userContexts = {};
  final Map<String, List<NotificationPayload>> _batchedDigests = {}; // userId -> payloads
  final Map<String, ScheduledReminder> _scheduledReminders = {};

  DisruptionManager({this.policy = const DisruptionPolicy()});

  void setUserContext(String userId, UserActivityContext context) {
    _userContexts[userId] = context;
  }

  UserActivityContext getUserContext(String userId) =>
      _userContexts[userId] ?? UserActivityContext.backgroundStandby;

  bool canInterruptNow(String userId, DisruptionUrgency urgency) {
    if (urgency == DisruptionUrgency.criticalAlarm) return true;
    final context = getUserContext(userId);
    final now = DateTime.now();

    if (policy.isQuietHour(now) || context == UserActivityContext.asleepQuietHours) {
      return false;
    }
    if (context == UserActivityContext.doNotDisturb) {
      return false;
    }
    if (policy.suppressCasualDuringGames &&
        context == UserActivityContext.deepImmersionMinigame &&
        urgency == DisruptionUrgency.casualCompanionNudge) {
      return false;
    }
    return true;
  }

  bool dispatchOrBatchNotification(String userId, NotificationPayload payload) {
    if (canInterruptNow(userId, payload.urgency)) {
      // Dispatched immediately to OS
      return true;
    } else {
      // Batch into digest
      _batchedDigests.putIfAbsent(userId, () => []).add(payload);
      return false;
    }
  }

  List<NotificationPayload> flushDigestQueue(String userId) {
    final queued = _batchedDigests.remove(userId) ?? [];
    return queued;
  }

  // --- F71 Automated Reminder Nudge Logic ---

  void registerReminder(ScheduledReminder reminder) {
    _scheduledReminders[reminder.reminderId] = reminder;
  }

  void acknowledgeReminder(String reminderId) {
    final rem = _scheduledReminders[reminderId];
    if (rem != null) {
      rem.isAcknowledged = true;
    }
  }

  List<NotificationPayload> evaluateFollowUpNudges(DateTime currentTime) {
    final generatedNudges = <NotificationPayload>[];

    for (var reminder in _scheduledReminders.values) {
      if (reminder.isAcknowledged) continue;

      if (currentTime.isAfter(reminder.scheduledTime) && reminder.currentFollowUpCount < reminder.maxFollowUps) {
        reminder.currentFollowUpCount++;
        reminder.scheduledTime = reminder.scheduledTime.add(reminder.followUpInterval);

        final payload = NotificationPayload(
          notificationId: 'nudge_${reminder.reminderId}_${reminder.currentFollowUpCount}',
          title: 'Gentle follow-up: ${reminder.title}',
          message: reminder.body,
          urgency: reminder.urgency,
          category: 'automated_reminder_followup',
          scheduledTime: currentTime,
          metadata: {
            'reminderId': reminder.reminderId,
            'followUpIndex': reminder.currentFollowUpCount,
          },
        );

        generatedNudges.add(payload);
      }
    }

    return generatedNudges;
  }

  int getPendingBatchCount(String userId) => _batchedDigests[userId]?.length ?? 0;
}

// ============================================================================
// F64 — STATE RESTORATION VAULT & CRASH REHYDRATION ENGINE
// ============================================================================

/// Snapshot representing serializable UI and companion context.
class RestorationSnapshot {
  final String snapshotId;
  final DateTime timestamp;
  final String routeName;
  final Map<String, dynamic> routeArguments;
  final String activeCompanionMood;
  final String draftChatMessage;
  final Map<String, double> scrollOffsets;
  final String integrityChecksum;

  RestorationSnapshot({
    required this.snapshotId,
    required this.timestamp,
    required this.routeName,
    this.routeArguments = const {},
    this.activeCompanionMood = 'content',
    this.draftChatMessage = '',
    this.scrollOffsets = const {},
    required this.integrityChecksum,
  });

  static String generateChecksum(String route, String mood, String draft) {
    return 'chk_${route.hashCode ^ mood.hashCode ^ draft.hashCode}';
  }

  Map<String, dynamic> toMap() => {
        'snapshotId': snapshotId,
        'timestamp': timestamp.toIso8601String(),
        'routeName': routeName,
        'routeArguments': routeArguments,
        'activeCompanionMood': activeCompanionMood,
        'draftChatMessage': draftChatMessage,
        'scrollOffsets': scrollOffsets,
        'integrityChecksum': integrityChecksum,
      };

  factory RestorationSnapshot.fromMap(Map<String, dynamic> map) {
    return RestorationSnapshot(
      snapshotId: map['snapshotId'] as String,
      timestamp: DateTime.parse(map['timestamp'] as String),
      routeName: map['routeName'] as String,
      routeArguments: Map<String, dynamic>.from(map['routeArguments'] as Map? ?? {}),
      activeCompanionMood: map['activeCompanionMood'] as String? ?? 'content',
      draftChatMessage: map['draftChatMessage'] as String? ?? '',
      scrollOffsets: (map['scrollOffsets'] as Map? ?? {}).map((k, v) => MapEntry(k.toString(), (v as num).toDouble())),
      integrityChecksum: map['integrityChecksum'] as String? ?? '',
    );
  }
}

/// Result of rehydration attempt following abnormal restart.
class RehydrationResult {
  final bool didRecover;
  final RestorationSnapshot? recoveredSnapshot;
  final bool isIntegrityVerified;
  final String message;

  const RehydrationResult({
    required this.didRecover,
    this.recoveredSnapshot,
    required this.isIntegrityVerified,
    required this.message,
  });
}

/// State restoration vault and crash rehydration engine (F64).
class StateRestorationVault {
  final List<RestorationSnapshot> _snapshots = [];
  bool _cleanExitFlag = true;

  void markSessionActive() {
    _cleanExitFlag = false;
  }

  void markSessionCleanExit() {
    _cleanExitFlag = true;
  }

  bool get wasAbnormalTermination => !_cleanExitFlag;

  void persistCheckpoint(RestorationSnapshot snapshot) {
    _snapshots.add(snapshot);
    if (_snapshots.length > 5) {
      _snapshots.removeAt(0); // Keep last 5 snapshots
    }
  }

  RestorationSnapshot? getLatestCheckpoint() {
    return _snapshots.isNotEmpty ? _snapshots.last : null;
  }

  RehydrationResult attemptCrashRehydration() {
    if (!wasAbnormalTermination) {
      return const RehydrationResult(
        didRecover: false,
        isIntegrityVerified: true,
        message: 'Normal startup: previous session cleanly finalized.',
      );
    }

    final latest = getLatestCheckpoint();
    if (latest == null) {
      return const RehydrationResult(
        didRecover: false,
        isIntegrityVerified: false,
        message: 'No restoration snapshot found.',
      );
    }

    final expectedChecksum = RestorationSnapshot.generateChecksum(
      latest.routeName,
      latest.activeCompanionMood,
      latest.draftChatMessage,
    );

    final verified = latest.integrityChecksum == expectedChecksum;

    return RehydrationResult(
      didRecover: true,
      recoveredSnapshot: latest,
      isIntegrityVerified: verified,
      message: verified ? 'App state rehydrated safely with verified checksum.' : 'Rehydrated with checksum warning.',
    );
  }
}

// ============================================================================
// F65 — LOW-ENGAGEMENT RETENTION WIN-BACK ENGINE
// ============================================================================

/// User classification tier based on engagement depth and inactivity.
enum EngagementTier {
  highlyEngaged,
  regularWeekly,
  slippingRisk,
  dormantInactive,
  lostChurned,
}

/// Telemetry metrics evaluated for win-back opportunities.
class UserEngagementTelemetry {
  final String userId;
  final int daysSinceLastActive;
  final int lifetimeSessions;
  final int companionAffinityLevel;
  final int brokenStreakDays;

  const UserEngagementTelemetry({
    required this.userId,
    required this.daysSinceLastActive,
    required this.lifetimeSessions,
    required this.companionAffinityLevel,
    required this.brokenStreakDays,
  });
}

/// Win-back offer or incentive presented to re-engage slipping users.
class WinbackOffer {
  final String offerId;
  final String title;
  final String companionPersonalNote;
  final int bonusGems;
  final String exclusiveCostumeGift;
  final Duration validityDuration;

  const WinbackOffer({
    required this.offerId,
    required this.title,
    required this.companionPersonalNote,
    this.bonusGems = 100,
    required this.exclusiveCostumeGift,
    this.validityDuration = const Duration(days: 3),
  });
}

/// Win-back campaign strategy engine (F65).
class LowEngagementRetentionWinbackEngine {
  final Map<String, WinbackOffer> _activeOffers = {};
  final Map<String, int> _strategyConversions = {};

  EngagementTier classifyUserEngagement(UserEngagementTelemetry telemetry) {
    if (telemetry.daysSinceLastActive <= 2) return EngagementTier.highlyEngaged;
    if (telemetry.daysSinceLastActive <= 7) return EngagementTier.regularWeekly;
    if (telemetry.daysSinceLastActive <= 14) return EngagementTier.slippingRisk;
    if (telemetry.daysSinceLastActive <= 30) return EngagementTier.dormantInactive;
    return EngagementTier.lostChurned;
  }

  WinbackOffer? evaluateWinbackOpportunity(UserEngagementTelemetry telemetry) {
    final tier = classifyUserEngagement(telemetry);
    WinbackOffer? offer;

    switch (tier) {
      case EngagementTier.slippingRisk:
        offer = WinbackOffer(
          offerId: 'winback_gentle_${telemetry.userId}',
          title: 'Zero Two Misses You!',
          companionPersonalNote: 'Darling, I saved your favorite honey pastry. Come visit me today!',
          bonusGems: 150,
          exclusiveCostumeGift: 'Pastel Morning Robe (48h trial)',
          validityDuration: const Duration(days: 2),
        );
        break;
      case EngagementTier.dormantInactive:
        offer = WinbackOffer(
          offerId: 'winback_dormant_${telemetry.userId}',
          title: 'A Special Welcome Back Reunion Gift',
          companionPersonalNote: 'It has been so quiet without you... I unlocked a special memory scrapbook for us.',
          bonusGems: 300,
          exclusiveCostumeGift: 'Starlight Kimono (Permanent Unlock)',
          validityDuration: const Duration(days: 5),
        );
        break;
      case EngagementTier.lostChurned:
        offer = WinbackOffer(
          offerId: 'winback_reunion_${telemetry.userId}',
          title: 'Rediscover Zero Two 2.0',
          companionPersonalNote: 'New voice models and intimate memories await your return.',
          bonusGems: 500,
          exclusiveCostumeGift: 'Anniversary Cyberpunk Gown',
          validityDuration: const Duration(days: 7),
        );
        break;
      default:
        offer = null;
    }

    if (offer != null) {
      _activeOffers[telemetry.userId] = offer;
    }
    return offer;
  }

  WinbackOffer? getActiveOffer(String userId) => _activeOffers[userId];

  void recordWinbackOfferClaimed(String offerId, String strategyKey) {
    _strategyConversions[strategyKey] = (_strategyConversions[strategyKey] ?? 0) + 1;
  }

  int getStrategyConversionCount(String strategyKey) => _strategyConversions[strategyKey] ?? 0;
}

// ============================================================================
// F67 — SEGMENTED ROADMAP PLANNING & RELEASE TRAIN SCHEDULER
// ============================================================================

/// Release train lifecycle phases.
enum ReleaseTrainStatus {
  planning,
  featureFreeze,
  codeHardening,
  stagingRollout,
  generalAvailability,
  concluded,
}

/// User segment distribution tracks.
enum UserSegmentTrack {
  alphaTesters,
  betaEnthusiasts,
  generalPublic,
  vipEnterprise,
}

/// Feature item placed onto the release train.
class RoadmapFeatureItem {
  final String featureId;
  final String title;
  final AppModule module;
  final String targetTrainVersion;
  final Set<UserSegmentTrack> targetTracks;
  final List<String> dependencies;
  final double progressPercent;

  const RoadmapFeatureItem({
    required this.featureId,
    required this.title,
    required this.module,
    required this.targetTrainVersion,
    required this.targetTracks,
    this.dependencies = const [],
    this.progressPercent = 0.0,
  });

  bool get isReadyForFreeze => progressPercent >= 100.0;
}

/// Release train coordinating multi-feature version deployments.
class ReleaseTrain {
  final String trainVersion; // e.g. 'v2.4.0'
  final DateTime scheduledFreezeDate;
  final DateTime scheduledReleaseDate;
  ReleaseTrainStatus status;
  final Set<String> includedFeatureIds;
  int stabilizationBugsResolved;

  ReleaseTrain({
    required this.trainVersion,
    required this.scheduledFreezeDate,
    required this.scheduledReleaseDate,
    this.status = ReleaseTrainStatus.planning,
    Set<String>? includedFeatureIds,
    this.stabilizationBugsResolved = 0,
  }) : includedFeatureIds = includedFeatureIds ?? {};
}

/// Segmented roadmap planner and release train coordinator (F67).
class SegmentedRoadmapReleaseTrainScheduler {
  final Map<String, ReleaseTrain> _releaseTrains = {};
  final Map<String, RoadmapFeatureItem> _roadmapFeatures = {};

  void createReleaseTrain(ReleaseTrain train) {
    _releaseTrains[train.trainVersion] = train;
  }

  void registerFeatureItem(RoadmapFeatureItem feature) {
    _roadmapFeatures[feature.featureId] = feature;
    final train = _releaseTrains[feature.targetTrainVersion];
    if (train != null) {
      train.includedFeatureIds.add(feature.featureId);
    }
  }

  bool advanceTrainStatus(String trainVersion, ReleaseTrainStatus newStatus) {
    final train = _releaseTrains[trainVersion];
    if (train == null) return false;

    // Guard: featureFreeze requires all features at 100% progress
    if (newStatus == ReleaseTrainStatus.featureFreeze) {
      for (var fId in train.includedFeatureIds) {
        final f = _roadmapFeatures[fId];
        if (f != null && !f.isReadyForFreeze) {
          return false; // Blocker
        }
      }
    }

    train.status = newStatus;
    return true;
  }

  List<RoadmapFeatureItem> getFeaturesForTrack(UserSegmentTrack track) {
    return _roadmapFeatures.values.where((f) => f.targetTracks.contains(track)).toList();
  }

  ReleaseTrain? getTrain(String version) => _releaseTrains[version];
}

// ============================================================================
// F68 — DESIGN CONSISTENCY QUALITY LINTER & TOKEN VALIDATOR
// ============================================================================

/// UI surface types scrutinized by the design linter.
enum DesignSurfaceType {
  modalDialog,
  featureCard,
  primaryButton,
  companionAvatarFrame,
  bottomNavigationSheet,
  settingsItemTile,
}

/// Severity classification for design inconsistencies.
enum DesignLintSeverity {
  blocker,
  warning,
  advisory,
}

/// UI target measured against design token specifications.
class UiSurfaceAuditTarget {
  final String surfaceId;
  final DesignSurfaceType surfaceType;
  final double appliedCornerRadius;
  final double appliedPadding;
  final double appliedElevation;
  final String appliedFontScale;
  final String primaryColorHex;

  const UiSurfaceAuditTarget({
    required this.surfaceId,
    required this.surfaceType,
    required this.appliedCornerRadius,
    required this.appliedPadding,
    required this.appliedElevation,
    required this.appliedFontScale,
    required this.primaryColorHex,
  });
}

/// Detected lint discrepancy against design tokens.
class DesignLintViolation {
  final String surfaceId;
  final String property;
  final String invalidValue;
  final String expectedStandardToken;
  final DesignLintSeverity severity;
  final String guidance;

  const DesignLintViolation({
    required this.surfaceId,
    required this.property,
    required this.invalidValue,
    required this.expectedStandardToken,
    required this.severity,
    required this.guidance,
  });

  Map<String, dynamic> toMap() => {
        'surfaceId': surfaceId,
        'property': property,
        'invalidValue': invalidValue,
        'expectedStandardToken': expectedStandardToken,
        'severity': severity.name,
        'guidance': guidance,
      };
}

/// Standard Design Tokens for the anime waifu app design system.
class DesignSystemTokens {
  static final Set<double> standardRadii = {0.0, 8.0, 16.0, 24.0, 32.0, 999.0}; // 999.0 for pill
  static final Set<double> standardPaddings = {4.0, 8.0, 12.0, 16.0, 20.0, 24.0, 32.0};
  static final Set<double> standardElevations = {0.0, 2.0, 4.0, 8.0, 16.0};
  static const Set<String> standardFontScales = {'caption', 'bodyMedium', 'titleMedium', 'headlineSmall', 'displaySmall'};
}

/// Design consistency quality linter and token validator (F68).
class DesignConsistencyLinter {
  final Set<double> allowedRadii;
  final Set<double> allowedPaddings;
  final Set<double> allowedElevations;

  DesignConsistencyLinter({
    Set<double>? allowedRadii,
    Set<double>? allowedPaddings,
    Set<double>? allowedElevations,
  })  : allowedRadii = allowedRadii ?? DesignSystemTokens.standardRadii,
        allowedPaddings = allowedPaddings ?? DesignSystemTokens.standardPaddings,
        allowedElevations = allowedElevations ?? DesignSystemTokens.standardElevations;

  List<DesignLintViolation> auditSurface(UiSurfaceAuditTarget target) {
    final violations = <DesignLintViolation>[];

    if (!allowedRadii.contains(target.appliedCornerRadius)) {
      violations.add(DesignLintViolation(
        surfaceId: target.surfaceId,
        property: 'cornerRadius',
        invalidValue: '${target.appliedCornerRadius}dp',
        expectedStandardToken: 'One of $allowedRadii',
        severity: DesignLintSeverity.warning,
        guidance: 'Align corner radius to design system curvature standards.',
      ));
    }

    if (!allowedPaddings.contains(target.appliedPadding)) {
      violations.add(DesignLintViolation(
        surfaceId: target.surfaceId,
        property: 'padding',
        invalidValue: '${target.appliedPadding}dp',
        expectedStandardToken: 'One of $allowedPaddings',
        severity: DesignLintSeverity.warning,
        guidance: 'Use standard 4/8dp baseline grid spacing.',
      ));
    }

    if (!allowedElevations.contains(target.appliedElevation)) {
      violations.add(DesignLintViolation(
        surfaceId: target.surfaceId,
        property: 'elevation',
        invalidValue: '${target.appliedElevation}dp',
        expectedStandardToken: 'One of $allowedElevations',
        severity: DesignLintSeverity.advisory,
        guidance: 'Ensure shadow elevation matches hierarchical depth layers.',
      ));
    }

    if (!DesignSystemTokens.standardFontScales.contains(target.appliedFontScale)) {
      violations.add(DesignLintViolation(
        surfaceId: target.surfaceId,
        property: 'fontScale',
        invalidValue: target.appliedFontScale,
        expectedStandardToken: 'One of ${DesignSystemTokens.standardFontScales}',
        severity: DesignLintSeverity.blocker,
        guidance: 'Unapproved typographic scale violates readability & WCAG scaling.',
      ));
    }

    return violations;
  }

  double calculateConsistencyScore(List<UiSurfaceAuditTarget> surfaces) {
    if (surfaces.isEmpty) return 100.0;
    int totalChecks = surfaces.length * 4;
    int totalViolations = 0;
    for (var s in surfaces) {
      totalViolations += auditSurface(s).length;
    }
    final score = ((totalChecks - totalViolations) / totalChecks) * 100.0;
    return score.clamp(0.0, 100.0);
  }
}

// ============================================================================
// F74 — LONG-RUNNING SESSION STABILITY MONITOR & MEMORY LEAK GUARD
// ============================================================================

/// Health evaluation for long-running companion sessions.
enum SessionHealthStatus {
  optimal,
  warningElevatedMemory,
  criticalCompactionRequired,
}

/// Telemetry metrics for long-running app sessions.
class SessionStabilityMetrics {
  final String sessionId;
  final Duration activeDuration;
  final double memoryUsageMb;
  final int activeTimerCount;
  final int openStreamCount;
  final int renderTextureCount;
  final double frameDropRatio;

  const SessionStabilityMetrics({
    required this.sessionId,
    required this.activeDuration,
    required this.memoryUsageMb,
    required this.activeTimerCount,
    required this.openStreamCount,
    required this.renderTextureCount,
    required this.frameDropRatio,
  });
}

/// Resource allocation descriptor tracked for leak detection.
class TrackedResource {
  final String resourceId;
  final String resourceType;
  final DateTime allocatedAt;

  const TrackedResource({
    required this.resourceId,
    required this.resourceType,
    required this.allocatedAt,
  });
}

/// Memory leak guard and stability guardian (F74).
class MemoryLeakGuard {
  final Map<String, TrackedResource> _activeResources = {};

  void trackAllocation(String resourceId, String resourceType) {
    _activeResources[resourceId] = TrackedResource(
      resourceId: resourceId,
      resourceType: resourceType,
      allocatedAt: DateTime.now(),
    );
  }

  void releaseAllocation(String resourceId) {
    _activeResources.remove(resourceId);
  }

  List<TrackedResource> detectLeakedResources({Duration threshold = const Duration(hours: 2)}) {
    final now = DateTime.now();
    return _activeResources.values.where((r) => now.difference(r.allocatedAt) > threshold).toList();
  }

  int get trackedResourceCount => _activeResources.length;
}

/// Long-running session stability monitor (F74).
class SessionStabilityMonitor {
  final MemoryLeakGuard memoryGuard;
  final double maxAllowedMemoryMb;
  final int maxActiveTimers;

  SessionStabilityMonitor({
    MemoryLeakGuard? memoryGuard,
    this.maxAllowedMemoryMb = 350.0,
    this.maxActiveTimers = 30,
  }) : memoryGuard = memoryGuard ?? MemoryLeakGuard();

  SessionHealthStatus evaluateSessionHealth(SessionStabilityMetrics metrics) {
    if (metrics.memoryUsageMb > maxAllowedMemoryMb || metrics.activeTimerCount > maxActiveTimers) {
      return SessionHealthStatus.criticalCompactionRequired;
    }
    if (metrics.memoryUsageMb > (maxAllowedMemoryMb * 0.75) || metrics.frameDropRatio > 0.05) {
      return SessionHealthStatus.warningElevatedMemory;
    }
    return SessionHealthStatus.optimal;
  }

  Map<String, dynamic> performProactiveCompaction(String sessionId) {
    // Proactive memory compaction simulation
    return {
      'sessionId': sessionId,
      'ephemeralImageCacheFlushed': true,
      'audioBufferTrimmed': true,
      'unreferencedEventHandlersCleared': true,
      'compactedAt': DateTime.now().toIso8601String(),
    };
  }
}

// ============================================================================
// F80 — OFFLINE-FIRST SYNCHRONIZATION QUEUE WITH CONFLICT RESOLVER
// ============================================================================

/// Mutation operations supported in offline queue.
enum SyncOperationType {
  create,
  update,
  delete,
}

/// Conflict resolution strategy applied during reconnection.
enum ConflictResolutionStrategy {
  serverWins,
  clientWins,
  lastTimestampWins,
  mergeFields,
}

/// Queued sync mutation holding offline changes.
class QueuedSyncEntity {
  final String mutationId;
  final String collection;
  final String documentId;
  final SyncOperationType operation;
  final Map<String, dynamic> payload;
  final DateTime localTimestamp;
  int retryAttempts;
  bool isReconciled;

  QueuedSyncEntity({
    required this.mutationId,
    required this.collection,
    required this.documentId,
    required this.operation,
    required this.payload,
    required this.localTimestamp,
    this.retryAttempts = 0,
    this.isReconciled = false,
  });

  Map<String, dynamic> toMap() => {
        'mutationId': mutationId,
        'collection': collection,
        'documentId': documentId,
        'operation': operation.name,
        'payload': payload,
        'localTimestamp': localTimestamp.toIso8601String(),
        'retryAttempts': retryAttempts,
        'isReconciled': isReconciled,
      };
}

/// Conflict resolver resolving divergent client and server states.
class ConflictResolver {
  Map<String, dynamic> resolveConflict({
    required QueuedSyncEntity localMutation,
    required Map<String, dynamic> serverEntity,
    required DateTime serverTimestamp,
    required ConflictResolutionStrategy strategy,
  }) {
    switch (strategy) {
      case ConflictResolutionStrategy.serverWins:
        return Map<String, dynamic>.from(serverEntity);
      case ConflictResolutionStrategy.clientWins:
        return Map<String, dynamic>.from(localMutation.payload);
      case ConflictResolutionStrategy.lastTimestampWins:
        if (localMutation.localTimestamp.isAfter(serverTimestamp)) {
          return Map<String, dynamic>.from(localMutation.payload);
        } else {
          return Map<String, dynamic>.from(serverEntity);
        }
      case ConflictResolutionStrategy.mergeFields:
        final merged = Map<String, dynamic>.from(serverEntity);
        localMutation.payload.forEach((k, v) {
          merged[k] = v; // Overlay non-conflicting client edits
        });
        return merged;
    }
  }
}

/// Offline-first synchronization queue (F80).
class OfflineFirstSyncQueue {
  final ConflictResolver conflictResolver;
  final List<QueuedSyncEntity> _queue = [];
  bool isOnline = true;

  OfflineFirstSyncQueue({ConflictResolver? conflictResolver})
      : conflictResolver = conflictResolver ?? ConflictResolver();

  void enqueueMutation(QueuedSyncEntity mutation) {
    _queue.add(mutation);
  }

  List<QueuedSyncEntity> get pendingMutations =>
      List.unmodifiable(_queue.where((m) => !m.isReconciled));

  int get pendingCount => pendingMutations.length;

  Future<int> synchronizeWithRemote({
    required Future<bool> Function(QueuedSyncEntity) remoteSyncHandler,
  }) async {
    if (!isOnline) return 0;

    int syncedCount = 0;
    final pending = List<QueuedSyncEntity>.from(pendingMutations);

    for (var mutation in pending) {
      final success = await remoteSyncHandler(mutation);
      if (success) {
        mutation.isReconciled = true;
        syncedCount++;
      } else {
        mutation.retryAttempts++;
      }
    }

    _queue.removeWhere((m) => m.isReconciled);
    return syncedCount;
  }
}

// ============================================================================
// SYSTEM RELIABILITY & PRODUCT OPS COORDINATOR (MASTER COORDINATOR)
// ============================================================================

/// Master coordinator tying together reliability, operations, monetization,
/// experimentation, and offline-first stability.
class SystemReliabilityProductOpsCoordinator {
  static final SystemReliabilityProductOpsCoordinator instance =
      SystemReliabilityProductOpsCoordinator._internal();

  final PremiumValueHintManager premiumHints; // F54, F75
  final MonetizationTrustExperimentEngine trustExperiments; // F75
  final TrendDashboardAnalyticsAggregator trendAnalytics; // F56
  final ModularExperimentFramework modularExperiments; // F57, F73
  final AiCapabilityEducationTourManager aiEducationTour; // F59
  final MultiFeatureComponentOrchestrationBus componentOrchestrator; // F61
  final DisruptionManager disruptionManager; // F62, F71
  final StateRestorationVault stateVault; // F64
  final LowEngagementRetentionWinbackEngine retentionWinback; // F65
  final SegmentedRoadmapReleaseTrainScheduler releaseTrainScheduler; // F67
  final DesignConsistencyLinter designLinter; // F68
  final SessionStabilityMonitor sessionStability; // F74
  final MemoryLeakGuard memoryGuard; // F74
  final OfflineFirstSyncQueue offlineSyncQueue; // F80

  SystemReliabilityProductOpsCoordinator._internal()
      : trustExperiments = MonetizationTrustExperimentEngine(),
        premiumHints = PremiumValueHintManager(),
        trendAnalytics = TrendDashboardAnalyticsAggregator(),
        modularExperiments = ModularExperimentFramework(),
        aiEducationTour = AiCapabilityEducationTourManager(),
        componentOrchestrator = MultiFeatureComponentOrchestrationBus(),
        disruptionManager = DisruptionManager(),
        stateVault = StateRestorationVault(),
        retentionWinback = LowEngagementRetentionWinbackEngine(),
        releaseTrainScheduler = SegmentedRoadmapReleaseTrainScheduler(),
        designLinter = DesignConsistencyLinter(),
        memoryGuard = MemoryLeakGuard(),
        sessionStability = SessionStabilityMonitor(),
        offlineSyncQueue = OfflineFirstSyncQueue();

  factory SystemReliabilityProductOpsCoordinator() => instance;

  /// High-level 360-degree system health and reliability audit.
  Map<String, dynamic> generateSystemReliabilityReport({
    required String sessionId,
    required SessionStabilityMetrics sessionMetrics,
  }) {
    final sessionHealth = sessionStability.evaluateSessionHealth(sessionMetrics);
    final isAbnormal = stateVault.wasAbnormalTermination;
    final activeComponents = componentOrchestrator.activeComponentCount;
    final offlinePending = offlineSyncQueue.pendingCount;

    return {
      'sessionId': sessionId,
      'sessionHealth': sessionHealth.name,
      'wasAbnormalTermination': isAbnormal,
      'activeComponentsCount': activeComponents,
      'offlinePendingMutationsCount': offlinePending,
      'trackedResourcesCount': memoryGuard.trackedResourceCount,
      'isOfflineSyncOnline': offlineSyncQueue.isOnline,
    };
  }

  /// High-level product operations & growth audit.
  Map<String, dynamic> generateProductOpsAudit() {
    final executiveInsights = trendAnalytics.generateExecutiveGrowthInsights();
    final d7Trend = trendAnalytics.getTrendSummary(GrowthTrendMetric.retentionDay7);
    final convTrend = trendAnalytics.getTrendSummary(GrowthTrendMetric.premiumConversionRate);

    return {
      'executiveGrowthInsights': executiveInsights,
      'retentionDay7Summary': d7Trend.toMap(),
      'premiumConversionSummary': convTrend.toMap(),
    };
  }
}
