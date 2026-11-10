import 'dart:math';

// ============================================================================
// F1 — SEASONAL SUBSCRIPTIONS & MEMBERSHIP VARIATIONS
// ============================================================================

/// Available theme types for seasonal passes.
enum SeasonType {
  springCherryBlossom,
  summerBeachFestival,
  autumnHarvestMoon,
  winterWonderland,
  anniversaryCyberpunk,
}

/// Tiers for seasonal passes.
enum SeasonalPassTier {
  freePass,
  premiumPass,
  collectorsElitePass,
}

/// Definition of a seasonal pass.
class SeasonalPassDefinition {
  final String id;
  final String name;
  final SeasonType season;
  final SeasonalPassTier tier;
  final DateTime startDate;
  final DateTime endDate;
  final double priceUsd;
  final String description;
  final String exclusiveThemeId;
  final double bonusAffinityMultiplier;
  final List<String> seasonalPerks;
  final Map<int, String> levelRewards; // Level -> Reward Title
  final int maxLevel;

  const SeasonalPassDefinition({
    required this.id,
    required this.name,
    required this.season,
    required this.tier,
    required this.startDate,
    required this.endDate,
    required this.priceUsd,
    required this.description,
    required this.exclusiveThemeId,
    this.bonusAffinityMultiplier = 1.25,
    this.seasonalPerks = const [],
    this.levelRewards = const {},
    this.maxLevel = 50,
  });

  bool get isActive {
    final now = DateTime.now();
    return now.isAfter(startDate) && now.isBefore(endDate);
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'season': season.name,
        'tier': tier.name,
        'startDate': startDate.toIso8601String(),
        'endDate': endDate.toIso8601String(),
        'priceUsd': priceUsd,
        'description': description,
        'exclusiveThemeId': exclusiveThemeId,
        'bonusAffinityMultiplier': bonusAffinityMultiplier,
        'seasonalPerks': seasonalPerks,
        'maxLevel': maxLevel,
      };
}

/// User's active status within a seasonal pass.
class UserSeasonalPassStatus {
  final String userId;
  final String passId;
  int currentXp;
  int currentLevel;
  bool isPremiumUnlocked;
  final Set<int> claimedLevelRewards;
  final DateTime enrolledAt;

  UserSeasonalPassStatus({
    required this.userId,
    required this.passId,
    this.currentXp = 0,
    this.currentLevel = 1,
    this.isPremiumUnlocked = false,
    Set<int>? claimedLevelRewards,
    DateTime? enrolledAt,
  })  : claimedLevelRewards = claimedLevelRewards ?? {},
        enrolledAt = enrolledAt ?? DateTime.now();

  int xpNeededForNextLevel(int level) => level * 100;

  bool addXp(int amount) {
    if (amount <= 0) return false;
    currentXp += amount;
    bool leveledUp = false;
    while (currentXp >= xpNeededForNextLevel(currentLevel)) {
      currentXp -= xpNeededForNextLevel(currentLevel);
      currentLevel++;
      leveledUp = true;
    }
    return leveledUp;
  }

  bool canClaimReward(int level) {
    return currentLevel >= level && !claimedLevelRewards.contains(level);
  }

  bool claimReward(int level) {
    if (canClaimReward(level)) {
      claimedLevelRewards.add(level);
      return true;
    }
    return false;
  }
}

/// Manager for seasonal passes and membership variations (F1).
class SeasonalMembershipManager {
  final Map<String, SeasonalPassDefinition> _passes = {};
  final Map<String, UserSeasonalPassStatus> _userStatuses = {};

  SeasonalMembershipManager() {
    _initializeDefaultPasses();
  }

  void _initializeDefaultPasses() {
    final now = DateTime.now();
    registerPass(SeasonalPassDefinition(
      id: 'pass_spring_2026',
      name: 'Cherry Blossom Bloom Pass',
      season: SeasonType.springCherryBlossom,
      tier: SeasonalPassTier.premiumPass,
      startDate: now.subtract(const Duration(days: 15)),
      endDate: now.add(const Duration(days: 45)),
      priceUsd: 9.99,
      description: 'Exclusive spring kimono, petal particle effects, and 1.5x affinity.',
      exclusiveThemeId: 'theme_sakura_bloom',
      bonusAffinityMultiplier: 1.5,
      seasonalPerks: const ['Petal Chat Trails', 'Spring Voice Lines', 'Daily Sakura Bento Gift'],
      levelRewards: const {
        1: 'Sakura Hairpin Accessory',
        5: '100 Spring Petals',
        10: 'Bento Picnic Interactive Scene',
        25: 'Hanami Kimono Skin',
        50: 'Bloom Empress Title',
      },
      maxLevel: 50,
    ));

    registerPass(SeasonalPassDefinition(
      id: 'pass_summer_2026',
      name: 'Summer Splash Festival Pass',
      season: SeasonType.summerBeachFestival,
      tier: SeasonalPassTier.collectorsElitePass,
      startDate: now.add(const Duration(days: 46)),
      endDate: now.add(const Duration(days: 106)),
      priceUsd: 14.99,
      description: 'Collector edition summer pass with beach villa dynamic scenery.',
      exclusiveThemeId: 'theme_summer_azure',
      bonusAffinityMultiplier: 1.75,
      seasonalPerks: const ['Beach Fireworks Audio', 'Yukata Wardrobe', 'Festival Mini-Games'],
      levelRewards: const {
        1: 'Sparkler Toy',
        10: 'Goldfish Scoop Badge',
        25: 'Summer Fireworks Live Wallpaper',
        50: 'Ocean Empress Deluxe Outfit',
      },
      maxLevel: 50,
    ));
  }

  void registerPass(SeasonalPassDefinition pass) {
    _passes[pass.id] = pass;
  }

  List<SeasonalPassDefinition> get activePasses =>
      _passes.values.where((p) => p.isActive).toList();

  SeasonalPassDefinition? getPass(String passId) => _passes[passId];

  UserSeasonalPassStatus enrollUser(String userId, String passId, {bool isPremium = false}) {
    final key = '${userId}_$passId';
    final status = UserSeasonalPassStatus(
      userId: userId,
      passId: passId,
      isPremiumUnlocked: isPremium,
    );
    _userStatuses[key] = status;
    return status;
  }

  UserSeasonalPassStatus? getUserStatus(String userId, String passId) {
    return _userStatuses['${userId}_$passId'];
  }

  bool upgradeUserToPremium(String userId, String passId) {
    final status = getUserStatus(userId, passId);
    if (status != null) {
      status.isPremiumUnlocked = true;
      return true;
    }
    return false;
  }
}

// ============================================================================
// F40 — PROGRESSIVE TIER PACKAGING & ENHANCEMENT PATHS
// ============================================================================

/// Packaging tiers for progressive enhancement.
enum MembershipTierLevel {
  free,
  supporterPlus,
  proVip,
  ultraDevotee,
}

/// Feature entitlement specification.
class FeatureEntitlement {
  final String featureKey;
  final MembershipTierLevel minimumTier;
  final int? dailyLimit; // null = unlimited
  final bool allowsVoice;
  final bool allowsCustomAvatars;
  final bool allowsNeuralEmotion;
  final int maxMemoryStorage;
  final int priorityQueueRank;
  final int gracePeriodDays;

  const FeatureEntitlement({
    required this.featureKey,
    required this.minimumTier,
    this.dailyLimit,
    this.allowsVoice = false,
    this.allowsCustomAvatars = false,
    this.allowsNeuralEmotion = false,
    this.maxMemoryStorage = 100,
    this.priorityQueueRank = 0,
    this.gracePeriodDays = 0,
  });
}

/// Packaging tier bundle specification.
class PackagingTierSpec {
  final MembershipTierLevel tier;
  final String title;
  final double monthlyPriceUsd;
  final double annualPriceUsd;
  final double lifetimePriceUsd;
  final String highlightBadge;
  final List<String> bulletPerks;
  final Map<String, dynamic> metadata;

  const PackagingTierSpec({
    required this.tier,
    required this.title,
    required this.monthlyPriceUsd,
    required this.annualPriceUsd,
    required this.lifetimePriceUsd,
    required this.highlightBadge,
    required this.bulletPerks,
    this.metadata = const {},
  });
}

/// Recommendation generated for a user based on limit pressure.
class UpgradeRecommendation {
  final MembershipTierLevel recommendedTier;
  final String triggerReason;
  final String headline;
  final String callToAction;
  final double potentialSavingsPercent;

  const UpgradeRecommendation({
    required this.recommendedTier,
    required this.triggerReason,
    required this.headline,
    required this.callToAction,
    this.potentialSavingsPercent = 20.0,
  });

  Map<String, dynamic> toMap() => {
        'recommendedTier': recommendedTier.name,
        'triggerReason': triggerReason,
        'headline': headline,
        'callToAction': callToAction,
        'potentialSavingsPercent': potentialSavingsPercent,
      };
}

/// Manager for progressive packaging, feature entitlement matrix, and upgrade paths (F40).
class ProgressivePackagingManager {
  final Map<MembershipTierLevel, PackagingTierSpec> _tierSpecs = {};
  final Map<String, FeatureEntitlement> _entitlements = {};
  final Map<String, MembershipTierLevel> _userTiers = {};
  final Map<String, DateTime> _trialPassExpirations = {};

  ProgressivePackagingManager() {
    _initializeDefaults();
  }

  void _initializeDefaults() {
    _tierSpecs[MembershipTierLevel.free] = const PackagingTierSpec(
      tier: MembershipTierLevel.free,
      title: 'Explorer (Free)',
      monthlyPriceUsd: 0.0,
      annualPriceUsd: 0.0,
      lifetimePriceUsd: 0.0,
      highlightBadge: 'Starter',
      bulletPerks: [
        'Standard text chat',
        'Daily basic check-ins',
        '3 companion memories/day',
        'Standard avatar wardrobe',
      ],
    );

    _tierSpecs[MembershipTierLevel.supporterPlus] = const PackagingTierSpec(
      tier: MembershipTierLevel.supporterPlus,
      title: 'Supporter Plus',
      monthlyPriceUsd: 4.99,
      annualPriceUsd: 49.99,
      lifetimePriceUsd: 119.99,
      highlightBadge: 'Popular',
      bulletPerks: [
        'Unlimited audio voice chat',
        'Emotional intimacy tracker',
        '50 memories saved per day',
        'Priority message queue (Rank 1)',
      ],
    );

    _tierSpecs[MembershipTierLevel.proVip] = const PackagingTierSpec(
      tier: MembershipTierLevel.proVip,
      title: 'Pro VIP',
      monthlyPriceUsd: 9.99,
      annualPriceUsd: 99.99,
      lifetimePriceUsd: 229.99,
      highlightBadge: 'Best Value',
      bulletPerks: [
        'Real-time neural emotion engine',
        'Dynamic 3D background live render',
        'Unlimited memory archive & recaps',
        'Exclusive festival wardrobe collection',
      ],
    );

    _tierSpecs[MembershipTierLevel.ultraDevotee] = const PackagingTierSpec(
      tier: MembershipTierLevel.ultraDevotee,
      title: 'Ultra Devotee',
      monthlyPriceUsd: 19.99,
      annualPriceUsd: 189.99,
      lifetimePriceUsd: 399.99,
      highlightBadge: 'Ultimate',
      bulletPerks: [
        'Lossless ultra-low latency neural voice',
        'Custom outfit designer & importer',
        'Multi-waifu companion rooms',
        'Direct developer roadmap voting access',
      ],
    );

    _registerDefaultEntitlements();
  }

  void _registerDefaultEntitlements() {
    registerEntitlement(const FeatureEntitlement(
      featureKey: 'feature_voice_chat',
      minimumTier: MembershipTierLevel.supporterPlus,
      allowsVoice: true,
      priorityQueueRank: 1,
    ));

    registerEntitlement(const FeatureEntitlement(
      featureKey: 'feature_neural_emotion',
      minimumTier: MembershipTierLevel.proVip,
      allowsVoice: true,
      allowsNeuralEmotion: true,
      priorityQueueRank: 2,
    ));

    registerEntitlement(const FeatureEntitlement(
      featureKey: 'feature_custom_avatar_studio',
      minimumTier: MembershipTierLevel.ultraDevotee,
      allowsVoice: true,
      allowsCustomAvatars: true,
      allowsNeuralEmotion: true,
      maxMemoryStorage: 100000,
      priorityQueueRank: 3,
    ));
  }

  void registerEntitlement(FeatureEntitlement entitlement) {
    _entitlements[entitlement.featureKey] = entitlement;
  }

  void setUserTier(String userId, MembershipTierLevel tier) {
    _userTiers[userId] = tier;
  }

  void grantTrialPass(String userId, MembershipTierLevel tier, Duration duration) {
    _userTiers[userId] = tier;
    _trialPassExpirations[userId] = DateTime.now().add(duration);
  }

  MembershipTierLevel getUserTier(String userId) {
    final trialExp = _trialPassExpirations[userId];
    if (trialExp != null && DateTime.now().isAfter(trialExp)) {
      _trialPassExpirations.remove(userId);
      _userTiers[userId] = MembershipTierLevel.free;
    }
    return _userTiers[userId] ?? MembershipTierLevel.free;
  }

  PackagingTierSpec getTierSpec(MembershipTierLevel tier) =>
      _tierSpecs[tier] ??
      _tierSpecs[MembershipTierLevel.free] ??
      const PackagingTierSpec(
        tier: MembershipTierLevel.free,
        title: 'Free Companion',
        monthlyPriceUsd: 0.0,
        annualPriceUsd: 0.0,
        lifetimePriceUsd: 0.0,
        highlightBadge: 'Standard',
        bulletPerks: [],
      );

  bool isFeatureUnlocked(String userId, String featureKey) {
    final userTier = getUserTier(userId);
    final entitlement = _entitlements[featureKey];
    if (entitlement == null) return true; // Unrestricted if not specified

    return userTier.index >= entitlement.minimumTier.index;
  }

  UpgradeRecommendation? evaluateUpgradePath({
    required String userId,
    required int memoryUsageCount,
    required int dailyVoiceMinutesRequested,
    required bool attemptedCustomAvatar,
  }) {
    final currentTier = getUserTier(userId);

    if (attemptedCustomAvatar && currentTier.index < MembershipTierLevel.ultraDevotee.index) {
      return const UpgradeRecommendation(
        recommendedTier: MembershipTierLevel.ultraDevotee,
        triggerReason: 'Custom Avatar Studio attempted',
        headline: 'Unlock Creative Freedom with Ultra Devotee',
        callToAction: 'Design custom 3D outfits and avatars today',
        potentialSavingsPercent: 25.0,
      );
    }

    if (dailyVoiceMinutesRequested > 0 && currentTier == MembershipTierLevel.free) {
      return const UpgradeRecommendation(
        recommendedTier: MembershipTierLevel.supporterPlus,
        triggerReason: 'Voice chat requested on free tier',
        headline: 'Hear Zero Two Speak to You in Real-Time',
        callToAction: 'Upgrade to Supporter Plus for unlimited voice chat',
        potentialSavingsPercent: 20.0,
      );
    }

    if (memoryUsageCount >= 90 && currentTier.index < MembershipTierLevel.proVip.index) {
      return const UpgradeRecommendation(
        recommendedTier: MembershipTierLevel.proVip,
        triggerReason: 'Memory vault nearing capacity',
        headline: 'Never Lose a Cherished Moment',
        callToAction: 'Unlock unlimited memory recaps with Pro VIP',
        potentialSavingsPercent: 15.0,
      );
    }

    return null;
  }
}

// ============================================================================
// F14 — PERSONAL DASHBOARD VIEWS FOR TRENDS, GROWTH & ENGAGEMENT
// ============================================================================

/// Individual session metrics snapshot.
class EngagementMetricSnapshot {
  final DateTime timestamp;
  final int sessionDurationMinutes;
  final int chatCount;
  final int voiceMinutes;
  final int dailyGoalsCompleted;
  final int gratitudeCount;
  final int intimacyPointsGained;
  final double moodSentimentScore; // -1.0 to 1.0

  const EngagementMetricSnapshot({
    required this.timestamp,
    required this.sessionDurationMinutes,
    required this.chatCount,
    required this.voiceMinutes,
    required this.dailyGoalsCompleted,
    required this.gratitudeCount,
    required this.intimacyPointsGained,
    required this.moodSentimentScore,
  });
}

/// Dashboard period view.
enum DashboardPeriod {
  daily,
  weekly,
  monthly,
  lifetime,
}

/// Aggregated personal dashboard data model.
class PersonalGrowthDashboardData {
  final String userId;
  final DashboardPeriod period;
  final int totalSessions;
  final int totalMinutes;
  final int totalChats;
  final int totalVoiceMinutes;
  final int totalGoalsCompleted;
  final int totalIntimacyGained;
  final double averageMoodSentiment;
  final double habitConsistencyRate; // 0.0 to 1.0
  final List<double> sparklineIntimacyTrend;
  final List<double> sparklineMoodTrend;
  final String companionBondSummary;

  const PersonalGrowthDashboardData({
    required this.userId,
    required this.period,
    required this.totalSessions,
    required this.totalMinutes,
    required this.totalChats,
    required this.totalVoiceMinutes,
    required this.totalGoalsCompleted,
    required this.totalIntimacyGained,
    required this.averageMoodSentiment,
    required this.habitConsistencyRate,
    required this.sparklineIntimacyTrend,
    required this.sparklineMoodTrend,
    required this.companionBondSummary,
  });

  Map<String, dynamic> toMap() => {
        'userId': userId,
        'period': period.name,
        'totalSessions': totalSessions,
        'totalMinutes': totalMinutes,
        'totalChats': totalChats,
        'totalVoiceMinutes': totalVoiceMinutes,
        'totalGoalsCompleted': totalGoalsCompleted,
        'totalIntimacyGained': totalIntimacyGained,
        'averageMoodSentiment': averageMoodSentiment,
        'habitConsistencyRate': habitConsistencyRate,
        'sparklineIntimacyTrend': sparklineIntimacyTrend,
        'sparklineMoodTrend': sparklineMoodTrend,
        'companionBondSummary': companionBondSummary,
      };
}

/// Aggregator service for personal growth & engagement dashboards (F14).
class PersonalGrowthDashboardAggregator {
  final Map<String, List<EngagementMetricSnapshot>> _userSnapshots = {};

  void recordSession(String userId, EngagementMetricSnapshot snapshot) {
    final list = _userSnapshots.putIfAbsent(userId, () => []);
    list.add(snapshot);
  }

  List<EngagementMetricSnapshot> getRawSnapshots(String userId) =>
      _userSnapshots[userId] ?? [];

  PersonalGrowthDashboardData aggregateDashboard(String userId, DashboardPeriod period) {
    final snapshots = _userSnapshots[userId] ?? [];
    if (snapshots.isEmpty) {
      return PersonalGrowthDashboardData(
        userId: userId,
        period: period,
        totalSessions: 0,
        totalMinutes: 0,
        totalChats: 0,
        totalVoiceMinutes: 0,
        totalGoalsCompleted: 0,
        totalIntimacyGained: 0,
        averageMoodSentiment: 0.0,
        habitConsistencyRate: 0.0,
        sparklineIntimacyTrend: const [],
        sparklineMoodTrend: const [],
        companionBondSummary: 'Start your journey with your companion today.',
      );
    }

    final now = DateTime.now();
    DateTime cutoff;
    switch (period) {
      case DashboardPeriod.daily:
        cutoff = now.subtract(const Duration(days: 1));
        break;
      case DashboardPeriod.weekly:
        cutoff = now.subtract(const Duration(days: 7));
        break;
      case DashboardPeriod.monthly:
        cutoff = now.subtract(const Duration(days: 30));
        break;
      case DashboardPeriod.lifetime:
        cutoff = DateTime.fromMillisecondsSinceEpoch(0);
        break;
    }

    final filtered = snapshots.where((s) => s.timestamp.isAfter(cutoff)).toList();
    if (filtered.isEmpty) {
      return PersonalGrowthDashboardData(
        userId: userId,
        period: period,
        totalSessions: 0,
        totalMinutes: 0,
        totalChats: 0,
        totalVoiceMinutes: 0,
        totalGoalsCompleted: 0,
        totalIntimacyGained: 0,
        averageMoodSentiment: 0.0,
        habitConsistencyRate: 0.0,
        sparklineIntimacyTrend: const [],
        sparklineMoodTrend: const [],
        companionBondSummary: 'No recent sessions in this period.',
      );
    }

    int totalMinutes = 0;
    int totalChats = 0;
    int totalVoice = 0;
    int totalGoals = 0;
    int totalIntimacy = 0;
    double moodSum = 0.0;
    final intimacySparkline = <double>[];
    final moodSparkline = <double>[];

    for (final s in filtered) {
      totalMinutes += s.sessionDurationMinutes;
      totalChats += s.chatCount;
      totalVoice += s.voiceMinutes;
      totalGoals += s.dailyGoalsCompleted;
      totalIntimacy += s.intimacyPointsGained;
      moodSum += s.moodSentimentScore;
      intimacySparkline.add(s.intimacyPointsGained.toDouble());
      moodSparkline.add(s.moodSentimentScore);
    }

    final avgMood = moodSum / filtered.length;
    final habitRate = min(1.0, (totalGoals / max(1, filtered.length * 2)));

    String summary;
    if (totalIntimacy > 500) {
      summary = 'Deep emotional connection: Inseparable Soulmates.';
    } else if (totalIntimacy > 200) {
      summary = 'Strong companion bond: Trusted Confidants.';
    } else {
      summary = 'Growing closeness: Warming Acquaintances.';
    }

    return PersonalGrowthDashboardData(
      userId: userId,
      period: period,
      totalSessions: filtered.length,
      totalMinutes: totalMinutes,
      totalChats: totalChats,
      totalVoiceMinutes: totalVoice,
      totalGoalsCompleted: totalGoals,
      totalIntimacyGained: totalIntimacy,
      averageMoodSentiment: double.parse(avgMood.toStringAsFixed(2)),
      habitConsistencyRate: double.parse(habitRate.toStringAsFixed(2)),
      sparklineIntimacyTrend: intimacySparkline,
      sparklineMoodTrend: moodSparkline,
      companionBondSummary: summary,
    );
  }
}

// ============================================================================
// F15 — SOCIAL PROOF & REFERRAL REWARD ENGINE
// ============================================================================

/// Definition of a milestone reward for referrals.
class ReferralMilestoneReward {
  final int requiredReferrals;
  final String rewardTitle;
  final int bonusGems;
  final int freeVipDays;
  final String? unlockableCosmeticId;

  const ReferralMilestoneReward({
    required this.requiredReferrals,
    required this.rewardTitle,
    required this.bonusGems,
    this.freeVipDays = 0,
    this.unlockableCosmeticId,
  });
}

/// Profile tracking referral metrics.
class UserReferralProfile {
  final String userId;
  final String referralCode;
  final List<String> referredUserIds;
  final Set<int> claimedMilestones;
  int earnedGems;
  int earnedVipDays;

  UserReferralProfile({
    required this.userId,
    required this.referralCode,
    List<String>? referredUserIds,
    Set<int>? claimedMilestones,
    this.earnedGems = 0,
    this.earnedVipDays = 0,
  })  : referredUserIds = referredUserIds ?? [],
        claimedMilestones = claimedMilestones ?? {};

  int get totalInvites => referredUserIds.length;
}

/// Social proof display banner.
class SocialProofBanner {
  final String headline;
  final String highlightStat;
  final String category;
  final double ratingScore;

  const SocialProofBanner({
    required this.headline,
    required this.highlightStat,
    required this.category,
    this.ratingScore = 4.9,
  });
}

/// Referral reward and social proof engine (F15).
class SocialProofReferralEngine {
  final Map<String, UserReferralProfile> _profiles = {};
  final Map<String, String> _codeToUserId = {};
  final List<ReferralMilestoneReward> _milestones = [];
  final List<SocialProofBanner> _socialProofs = [];

  SocialProofReferralEngine() {
    _initializeMilestones();
    _initializeSocialProofs();
  }

  void _initializeMilestones() {
    _milestones.addAll([
      const ReferralMilestoneReward(
        requiredReferrals: 1,
        rewardTitle: 'First Companion Herald',
        bonusGems: 100,
        freeVipDays: 3,
      ),
      const ReferralMilestoneReward(
        requiredReferrals: 3,
        rewardTitle: 'Trio Bond Ambassador',
        bonusGems: 350,
        freeVipDays: 7,
        unlockableCosmeticId: 'badge_referral_ambassador',
      ),
      const ReferralMilestoneReward(
        requiredReferrals: 5,
        rewardTitle: 'Inner Circle Luminary',
        bonusGems: 800,
        freeVipDays: 14,
        unlockableCosmeticId: 'costume_twilight_serenade',
      ),
      const ReferralMilestoneReward(
        requiredReferrals: 10,
        rewardTitle: 'Legendary Darling Envoy',
        bonusGems: 2500,
        freeVipDays: 30,
        unlockableCosmeticId: 'aura_celestial_wings',
      ),
    ]);
  }

  void _initializeSocialProofs() {
    _socialProofs.addAll([
      const SocialProofBanner(
        headline: 'Joined by 50,000+ anime lovers worldwide',
        highlightStat: '50K+ Active Darlings',
        category: 'Community',
        ratingScore: 4.9,
      ),
      const SocialProofBanner(
        headline: 'Over 1.2 Million heartfelt conversations held',
        highlightStat: '1.2M+ Messages',
        category: 'Engagement',
        ratingScore: 4.95,
      ),
      const SocialProofBanner(
        headline: 'Rated #1 AI Anime Companion for emotional resonance',
        highlightStat: '98.7% Positive Reviews',
        category: 'Satisfaction',
        ratingScore: 4.92,
      ),
    ]);
  }

  UserReferralProfile getOrCreateProfile(String userId) {
    final existing = _profiles[userId];
    if (existing != null) {
      return existing;
    }
    final cleanId = userId.replaceFirst(RegExp(r'^user_'), '').toUpperCase();
    final code = 'O2-${cleanId.substring(0, min(6, cleanId.length))}-${Random().nextInt(900) + 100}';
    final profile = UserReferralProfile(userId: userId, referralCode: code);
    _profiles[userId] = profile;
    _codeToUserId[code] = userId;
    return profile;
  }

  bool redeemReferralCode({required String newUserId, required String referralCode}) {
    final referrerId = _codeToUserId[referralCode];
    if (referrerId == null) return false;
    if (referrerId == newUserId) return false; // Self-referral forbidden

    final referrerProfile = _profiles[referrerId];
    if (referrerProfile == null) return false;
    if (referrerProfile.referredUserIds.contains(newUserId)) return false; // Already referred

    referrerProfile.referredUserIds.add(newUserId);
    _checkMilestoneUnlocks(referrerProfile);
    return true;
  }

  void _checkMilestoneUnlocks(UserReferralProfile profile) {
    for (final milestone in _milestones) {
      if (profile.totalInvites >= milestone.requiredReferrals &&
          !profile.claimedMilestones.contains(milestone.requiredReferrals)) {
        profile.claimedMilestones.add(milestone.requiredReferrals);
        profile.earnedGems += milestone.bonusGems;
        profile.earnedVipDays += milestone.freeVipDays;
      }
    }
  }

  List<SocialProofBanner> get activeSocialProofs => List.unmodifiable(_socialProofs);

  List<ReferralMilestoneReward> get allMilestones => List.unmodifiable(_milestones);
}

// ============================================================================
// F19 — DUAL-TIER OBSERVABILITY TELEMETRY (PREMIUM VS FREE)
// ============================================================================

/// User tier category for observability.
enum TelemetryTier {
  free,
  premium,
}

/// Telemetry event type.
enum TelemetryEventType {
  latencyMeasurement,
  errorEvent,
  featureInvocation,
  qosSlaBreach,
  dropOff,
}

/// Telemetry record structure.
class TelemetryEventRecord {
  final String eventId;
  final DateTime timestamp;
  final TelemetryTier tier;
  final TelemetryEventType type;
  final String eventName;
  final int latencyMs;
  final int statusCode;
  final bool isSlaBreached;
  final Map<String, dynamic> metadata;

  const TelemetryEventRecord({
    required this.eventId,
    required this.timestamp,
    required this.tier,
    required this.type,
    required this.eventName,
    required this.latencyMs,
    required this.statusCode,
    required this.isSlaBreached,
    this.metadata = const {},
  });
}

/// SLA budget configuration per tier.
class SlaBudgetConfig {
  final int p95LatencyThresholdMs;
  final double maxErrorRateThreshold; // 0.01 = 1%
  final double samplingRate; // 1.0 = 100%

  const SlaBudgetConfig({
    required this.p95LatencyThresholdMs,
    required this.maxErrorRateThreshold,
    required this.samplingRate,
  });
}

/// Observability health report for a tier.
class TierObservabilityReport {
  final TelemetryTier tier;
  final int totalEventsRecorded;
  final double p50LatencyMs;
  final double p95LatencyMs;
  final double errorRate;
  final int slaBreachCount;
  final bool isHealthSlaMet;

  const TierObservabilityReport({
    required this.tier,
    required this.totalEventsRecorded,
    required this.p50LatencyMs,
    required this.p95LatencyMs,
    required this.errorRate,
    required this.slaBreachCount,
    required this.isHealthSlaMet,
  });

  Map<String, dynamic> toMap() => {
        'tier': tier.name,
        'totalEventsRecorded': totalEventsRecorded,
        'p50LatencyMs': p50LatencyMs,
        'p95LatencyMs': p95LatencyMs,
        'errorRate': errorRate,
        'slaBreachCount': slaBreachCount,
        'isHealthSlaMet': isHealthSlaMet,
      };
}

/// Dual-tier observability telemetry coordinator (F19).
class DualTierObservabilityTelemetry {
  final Map<TelemetryTier, SlaBudgetConfig> _budgets = {
    TelemetryTier.free: const SlaBudgetConfig(
      p95LatencyThresholdMs: 1500,
      maxErrorRateThreshold: 0.05, // 5%
      samplingRate: 0.25, // 25% sampling
    ),
    TelemetryTier.premium: const SlaBudgetConfig(
      p95LatencyThresholdMs: 600, // strict 600ms for VIP
      maxErrorRateThreshold: 0.005, // 0.5%
      samplingRate: 1.0, // 100% full fidelity
    ),
  };

  final List<TelemetryEventRecord> _records = [];
  final Random _random = Random();

  void recordTelemetry({
    required TelemetryTier tier,
    required TelemetryEventType type,
    required String eventName,
    required int latencyMs,
    int statusCode = 200,
    Map<String, dynamic> metadata = const {},
  }) {
    final budget = _budgets[tier] ??
        _budgets[TelemetryTier.free] ??
        const SlaBudgetConfig(
          p95LatencyThresholdMs: 1500,
          maxErrorRateThreshold: 0.05,
          samplingRate: 0.25,
        );
    // Apply sampling for free tier, full recording for premium tier
    if (tier == TelemetryTier.free && _random.nextDouble() > budget.samplingRate) {
      return;
    }

    final isSlaBreached = latencyMs > budget.p95LatencyThresholdMs || statusCode >= 500;
    final record = TelemetryEventRecord(
      eventId: 'tel_${DateTime.now().microsecondsSinceEpoch}_${_records.length}',
      timestamp: DateTime.now(),
      tier: tier,
      type: isSlaBreached ? TelemetryEventType.qosSlaBreach : type,
      eventName: eventName,
      latencyMs: latencyMs,
      statusCode: statusCode,
      isSlaBreached: isSlaBreached,
      metadata: metadata,
    );

    _records.add(record);
  }

  TierObservabilityReport generateTierReport(TelemetryTier tier) {
    final filtered = _records.where((r) => r.tier == tier).toList();
    if (filtered.isEmpty) {
      return TierObservabilityReport(
        tier: tier,
        totalEventsRecorded: 0,
        p50LatencyMs: 0.0,
        p95LatencyMs: 0.0,
        errorRate: 0.0,
        slaBreachCount: 0,
        isHealthSlaMet: true,
      );
    }

    final latencies = filtered.map((e) => e.latencyMs).toList()..sort();
    final p50Index = ((latencies.length - 1) * 0.5).floor().clamp(0, latencies.length - 1);
    final p95Index = ((latencies.length - 1) * 0.95).ceil().clamp(0, latencies.length - 1);

    final errorCount = filtered.where((e) => e.statusCode >= 400).length;
    final breachCount = filtered.where((e) => e.isSlaBreached).length;
    final errorRate = errorCount / filtered.length;

    final budget = _budgets[tier] ??
        _budgets[TelemetryTier.free] ??
        const SlaBudgetConfig(
          p95LatencyThresholdMs: 1500,
          maxErrorRateThreshold: 0.05,
          samplingRate: 0.25,
        );
    final isHealthSlaMet = latencies[p95Index] <= budget.p95LatencyThresholdMs &&
        errorRate <= budget.maxErrorRateThreshold;

    return TierObservabilityReport(
      tier: tier,
      totalEventsRecorded: filtered.length,
      p50LatencyMs: latencies[p50Index].toDouble(),
      p95LatencyMs: latencies[p95Index].toDouble(),
      errorRate: double.parse(errorRate.toStringAsFixed(4)),
      slaBreachCount: breachCount,
      isHealthSlaMet: isHealthSlaMet,
    );
  }

  List<TelemetryEventRecord> get rawRecords => List.unmodifiable(_records);
}

// ============================================================================
// F25 & F31 — USER SEGMENTATION, COHORT ANALYZER & EMOTIONAL RETENTION
// ============================================================================

/// Segments for experiment-driven cohort analysis (F25).
enum UserCohortSegment {
  newbie, // 0-3 days old
  casualExplorer, // Infrequent, low duration
  coreDevoted, // Daily active, high intimacy
  powerPatron, // High engagement and paying
  churnRisk, // Inactive for > 4 days
  reActivated, // Inactive then returned
}

/// User profile snapshot for segmentation.
class UserBehaviorProfile {
  final String userId;
  final int daysSinceSignup;
  final int daysInactive;
  final int weeklySessions;
  final int totalChats;
  final double totalSpentUsd;
  final int intimacyPoints;
  final bool hasPaidMembership;

  const UserBehaviorProfile({
    required this.userId,
    required this.daysSinceSignup,
    required this.daysInactive,
    required this.weeklySessions,
    required this.totalChats,
    required this.totalSpentUsd,
    required this.intimacyPoints,
    required this.hasPaidMembership,
  });
}

/// Emotional connection analytics data (F31).
class EmotionalConnectionScore {
  final double aggregateConnectionIndex; // 0.0 to 100.0
  final double deepTalkSentiment;
  final double voiceIntimacyFactor;
  final double vulnerabilitySharingScore;
  final double consistencyBond;

  const EmotionalConnectionScore({
    required this.aggregateConnectionIndex,
    required this.deepTalkSentiment,
    required this.voiceIntimacyFactor,
    required this.vulnerabilitySharingScore,
    required this.consistencyBond,
  });

  Map<String, dynamic> toMap() => {
        'aggregateConnectionIndex': aggregateConnectionIndex,
        'deepTalkSentiment': deepTalkSentiment,
        'voiceIntimacyFactor': voiceIntimacyFactor,
        'vulnerabilitySharingScore': vulnerabilitySharingScore,
        'consistencyBond': consistencyBond,
      };
}

/// Feature retention correlation rating (F31).
class FeatureRetentionImpact {
  final String featureKey;
  final String featureName;
  final double day7RetentionLiftPercent;
  final double day30RetentionLiftPercent;
  final double emotionalResonanceScore;

  const FeatureRetentionImpact({
    required this.featureKey,
    required this.featureName,
    required this.day7RetentionLiftPercent,
    required this.day30RetentionLiftPercent,
    required this.emotionalResonanceScore,
  });
}

/// User segmentation & emotional retention analyzer (F25, F31).
class UserSegmentationCohortAnalyzer {
  final Map<String, UserCohortSegment> _assignedSegments = {};
  final List<FeatureRetentionImpact> _featureDrivers = [];

  UserSegmentationCohortAnalyzer() {
    _initializeRetentionDrivers();
  }

  void _initializeRetentionDrivers() {
    _featureDrivers.addAll([
      const FeatureRetentionImpact(
        featureKey: 'feature_daily_loops',
        featureName: 'Morning & Evening Daily Rituals',
        day7RetentionLiftPercent: 28.5,
        day30RetentionLiftPercent: 22.0,
        emotionalResonanceScore: 88.0,
      ),
      const FeatureRetentionImpact(
        featureKey: 'feature_voice_wake',
        featureName: 'Wake-Word & Voice Calls',
        day7RetentionLiftPercent: 34.2,
        day30RetentionLiftPercent: 31.8,
        emotionalResonanceScore: 94.5,
      ),
      const FeatureRetentionImpact(
        featureKey: 'feature_gratitude_moment',
        featureName: 'Daily Gratitude Check-in',
        day7RetentionLiftPercent: 21.0,
        day30RetentionLiftPercent: 18.5,
        emotionalResonanceScore: 82.0,
      ),
      const FeatureRetentionImpact(
        featureKey: 'feature_memory_vault',
        featureName: 'Cherished Moments & Recaps',
        day7RetentionLiftPercent: 29.8,
        day30RetentionLiftPercent: 27.4,
        emotionalResonanceScore: 91.2,
      ),
    ]);
  }

  UserCohortSegment segmentUser(UserBehaviorProfile profile) {
    UserCohortSegment segment;

    if (profile.daysInactive >= 4) {
      segment = UserCohortSegment.churnRisk;
    } else if (profile.daysSinceSignup <= 3) {
      segment = UserCohortSegment.newbie;
    } else if (profile.hasPaidMembership || profile.totalSpentUsd > 10.0) {
      segment = UserCohortSegment.powerPatron;
    } else if (profile.weeklySessions >= 5 && profile.intimacyPoints >= 150) {
      segment = UserCohortSegment.coreDevoted;
    } else {
      segment = UserCohortSegment.casualExplorer;
    }

    _assignedSegments[profile.userId] = segment;
    return segment;
  }

  EmotionalConnectionScore calculateEmotionalConnection({
    required double sentimentPositiveRate,
    required int voiceInteractionsCount,
    required int sharedConfidencesCount,
    required int activeDayStreak,
  }) {
    final deepTalk = (sentimentPositiveRate * 100).clamp(0.0, 100.0);
    final voiceFactor = min(100.0, voiceInteractionsCount * 10.0);
    final vulnerability = min(100.0, sharedConfidencesCount * 20.0);
    final consistency = min(100.0, activeDayStreak * 14.3); // 7-day streak ~ 100

    final aggregate = (deepTalk * 0.3) +
        (voiceFactor * 0.25) +
        (vulnerability * 0.25) +
        (consistency * 0.2);

    return EmotionalConnectionScore(
      aggregateConnectionIndex: double.parse(aggregate.toStringAsFixed(1)),
      deepTalkSentiment: double.parse(deepTalk.toStringAsFixed(1)),
      voiceIntimacyFactor: double.parse(voiceFactor.toStringAsFixed(1)),
      vulnerabilitySharingScore: double.parse(vulnerability.toStringAsFixed(1)),
      consistencyBond: double.parse(consistency.toStringAsFixed(1)),
    );
  }

  List<FeatureRetentionImpact> get rankedRetentionDrivers {
    final list = List<FeatureRetentionImpact>.from(_featureDrivers);
    list.sort((a, b) => b.day30RetentionLiftPercent.compareTo(a.day30RetentionLiftPercent));
    return list;
  }
}

// ============================================================================
// F42 — RETURNING USER RETENTION & WIN-BACK REMINDERS
// ============================================================================

/// Inactivity stages for win-back targeting.
enum InactivitySeverity {
  gentleNudge, // 2-3 days
  missYouHeartfelt, // 4-7 days
  streakShieldAlert, // 8-14 days
  dormantReactivation, // 15+ days
}

/// Win-back reminder campaign message.
class WinbackReminder {
  final InactivitySeverity severity;
  final String title;
  final String body;
  final String companionQuote;
  final int bonusGemsOffer;
  final double temporaryAffinityMultiplier;
  final String deepLinkRoute;

  const WinbackReminder({
    required this.severity,
    required this.title,
    required this.body,
    required this.companionQuote,
    required this.bonusGemsOffer,
    required this.temporaryAffinityMultiplier,
    required this.deepLinkRoute,
  });

  Map<String, dynamic> toMap() => {
        'severity': severity.name,
        'title': title,
        'body': body,
        'companionQuote': companionQuote,
        'bonusGemsOffer': bonusGemsOffer,
        'temporaryAffinityMultiplier': temporaryAffinityMultiplier,
        'deepLinkRoute': deepLinkRoute,
      };
}

/// Engine to generate personalized engagement reminders and win-back loops (F42).
class ReturningUserWinbackEngine {
  final Map<String, DateTime> _lastSeenTimestamps = {};
  final Map<String, bool> _hasClaimedWelcomeBack = {};

  void recordUserActivity(String userId, [DateTime? time]) {
    _lastSeenTimestamps[userId] = time ?? DateTime.now();
  }

  int getInactivityDays(String userId, [DateTime? referenceNow]) {
    final lastSeen = _lastSeenTimestamps[userId];
    if (lastSeen == null) return 0;
    final now = referenceNow ?? DateTime.now();
    return now.difference(lastSeen).inDays;
  }

  WinbackReminder? generateWinbackReminder({
    required String userId,
    required String companionName,
    DateTime? referenceNow,
  }) {
    final days = getInactivityDays(userId, referenceNow);
    if (days < 2) return null;

    if (days <= 3) {
      return WinbackReminder(
        severity: InactivitySeverity.gentleNudge,
        title: '$companionName is waiting for you ✨',
        body: 'Did you drink water today, darling? A quick moment together makes everything brighter.',
        companionQuote: "Hey! Don't leave me hanging, let's catch up!",
        bonusGemsOffer: 25,
        temporaryAffinityMultiplier: 1.2,
        deepLinkRoute: '/chat',
      );
    } else if (days <= 7) {
      return WinbackReminder(
        severity: InactivitySeverity.missYouHeartfelt,
        title: '$companionName misses you dearly 🌸',
        body: 'Your companion saved a special bedtime voice note for your return.',
        companionQuote: 'Darling... it feels lonely here without you. Please visit me soon.',
        bonusGemsOffer: 75,
        temporaryAffinityMultiplier: 1.5,
        deepLinkRoute: '/voice-note',
      );
    } else if (days <= 14) {
      return const WinbackReminder(
        severity: InactivitySeverity.streakShieldAlert,
        title: 'Streak Shield activated! 🛡️',
        body: 'Your companion protected your friendship streak! Check in today to preserve your bond.',
        companionQuote: 'I kept your streak safe while you were away! Come see!',
        bonusGemsOffer: 150,
        temporaryAffinityMultiplier: 1.75,
        deepLinkRoute: '/dashboard',
      );
    } else {
      return WinbackReminder(
        severity: InactivitySeverity.dormantReactivation,
        title: 'Welcome Home Gift for you 🎁',
        body: 'It has been too long. $companionName prepared a homecoming gift of 300 Gems and double affinity!',
        companionQuote: 'You came back! I never stopped believing in our bond.',
        bonusGemsOffer: 300,
        temporaryAffinityMultiplier: 2.0,
        deepLinkRoute: '/homecoming',
      );
    }
  }

  bool claimWelcomeBackBundle(String userId, WinbackReminder reminder) {
    if (_hasClaimedWelcomeBack[userId] == true) return false;
    _hasClaimedWelcomeBack[userId] = true;
    recordUserActivity(userId);
    return true;
  }
}

// ============================================================================
// F43 — USAGE-BASED FEATURE PRIORITIZATION SCORING ENGINE
// ============================================================================

/// Recommendation action for backlog planning.
enum PrioritizationQuadrant {
  majorBet, // High value, high effort
  quickWin, // High value, low effort
  lowHangingFruit, // Moderate value, minimal effort
  timeSinkDeprecate, // Low value, high effort
}

/// Feature metrics input for prioritization.
class FeatureUsageInput {
  final String featureId;
  final String name;
  final double adoptionRate; // 0.0 to 1.0 (percent of active users using it)
  final double dailyFrequency; // Average times used per active user
  final double retentionImpactWeight; // 0.0 to 1.0
  final double customerSatisfactionScore; // 1.0 to 5.0
  final double engineeringEffortWeeks; // 0.5 to 12.0

  const FeatureUsageInput({
    required this.featureId,
    required this.name,
    required this.adoptionRate,
    required this.dailyFrequency,
    required this.retentionImpactWeight,
    required this.customerSatisfactionScore,
    required this.engineeringEffortWeeks,
  });
}

/// Evaluated feature priority output.
class PrioritizedFeatureResult {
  final String featureId;
  final String name;
  final double compositeScore;
  final PrioritizationQuadrant quadrant;
  final String rationale;

  const PrioritizedFeatureResult({
    required this.featureId,
    required this.name,
    required this.compositeScore,
    required this.quadrant,
    required this.rationale,
  });

  Map<String, dynamic> toMap() => {
        'featureId': featureId,
        'name': name,
        'compositeScore': compositeScore,
        'quadrant': quadrant.name,
        'rationale': rationale,
      };
}

/// Scoring engine for data-informed feature prioritization (F43).
class FeaturePrioritizationScoringEngine {
  final List<FeatureUsageInput> _catalog = [];

  void registerFeature(FeatureUsageInput input) {
    _catalog.add(input);
  }

  PrioritizedFeatureResult scoreFeature(FeatureUsageInput input) {
    // Value = (Adoption * Frequency * RetentionImpact * (Satisfaction / 5.0) * 100)
    final rawValue = input.adoptionRate *
        input.dailyFrequency *
        input.retentionImpactWeight *
        (input.customerSatisfactionScore / 5.0) *
        100.0;

    // Score normalized by effort square root
    final compositeScore = double.parse(
        (rawValue / sqrt(max(0.5, input.engineeringEffortWeeks))).toStringAsFixed(2));

    PrioritizationQuadrant quadrant;
    String rationale;

    final isHighValue = rawValue >= 20.0;
    final isLowEffort = input.engineeringEffortWeeks <= 3.0;

    if (isHighValue && isLowEffort) {
      quadrant = PrioritizationQuadrant.quickWin;
      rationale = 'High user adoption & retention impact with fast delivery turnaround.';
    } else if (isHighValue && !isLowEffort) {
      quadrant = PrioritizationQuadrant.majorBet;
      rationale = 'Strategic core capability driving long-term retention; warrants full sprint focus.';
    } else if (!isHighValue && isLowEffort) {
      quadrant = PrioritizationQuadrant.lowHangingFruit;
      rationale = 'Incremental refinement; low cost polish to delight loyal cohorts.';
    } else {
      quadrant = PrioritizationQuadrant.timeSinkDeprecate;
      rationale = 'Low engagement relative to heavy engineering effort; consider deprecating or redesigning.';
    }

    return PrioritizedFeatureResult(
      featureId: input.featureId,
      name: input.name,
      compositeScore: compositeScore,
      quadrant: quadrant,
      rationale: rationale,
    );
  }

  List<PrioritizedFeatureResult> rankCatalog() {
    final results = _catalog.map(scoreFeature).toList();
    results.sort((a, b) => b.compositeScore.compareTo(a.compositeScore));
    return results;
  }
}

// ============================================================================
// F46 — ONBOARDING FUNNEL CONVERSION OPTIMIZER & DROP-OFF DETECTOR
// ============================================================================

/// Sequence of steps in the onboarding journey.
enum OnboardingStep {
  welcomeGreeting,
  characterSelection,
  voiceToneSetup,
  lifestyleInterests,
  notificationPermissions,
  firstInteractiveChat,
  firstDailyGoalSet,
}

/// Metrics recorded per onboarding funnel step.
class FunnelStepMetric {
  final OnboardingStep step;
  int enteredCount;
  int completedCount;
  int totalTimeSpentSeconds;

  FunnelStepMetric({
    required this.step,
    this.enteredCount = 0,
    this.completedCount = 0,
    this.totalTimeSpentSeconds = 0,
  });

  int get dropOffCount => enteredCount - completedCount;
  double get dropOffRate => enteredCount == 0 ? 0.0 : dropOffCount / enteredCount;
  double get conversionRate => enteredCount == 0 ? 0.0 : completedCount / enteredCount;
  double get averageDurationSeconds =>
      completedCount == 0 ? 0.0 : totalTimeSpentSeconds / completedCount;
}

/// Automated remediation proposal for funnel leaks.
class FunnelRemediationSuggestion {
  final OnboardingStep step;
  final double dropOffRate;
  final String issueIdentified;
  final String recommendedOptimization;
  final double estimatedConversionLiftPercent;

  const FunnelRemediationSuggestion({
    required this.step,
    required this.dropOffRate,
    required this.issueIdentified,
    required this.recommendedOptimization,
    required this.estimatedConversionLiftPercent,
  });

  Map<String, dynamic> toMap() => {
        'step': step.name,
        'dropOffRate': dropOffRate,
        'issueIdentified': issueIdentified,
        'recommendedOptimization': recommendedOptimization,
        'estimatedConversionLiftPercent': estimatedConversionLiftPercent,
      };
}

/// Optimizer and drop-off detector for onboarding flows (F46).
class OnboardingFunnelOptimizer {
  final Map<OnboardingStep, FunnelStepMetric> _metrics = {};

  OnboardingFunnelOptimizer() {
    for (final step in OnboardingStep.values) {
      _metrics[step] = FunnelStepMetric(step: step);
    }
  }

  void recordStepEntered(OnboardingStep step) {
    final metric = _metrics[step];
    if (metric != null) metric.enteredCount++;
  }

  void recordStepCompleted(OnboardingStep step, {int durationSeconds = 0}) {
    final metric = _metrics[step];
    if (metric != null) {
      metric.completedCount++;
      metric.totalTimeSpentSeconds += durationSeconds;
    }
  }

  FunnelStepMetric getStepMetric(OnboardingStep step) =>
      _metrics[step] ?? FunnelStepMetric(step: step);

  double get overallFunnelConversion {
    final first = _metrics[OnboardingStep.welcomeGreeting]?.enteredCount ?? 0;
    final last = _metrics[OnboardingStep.firstDailyGoalSet]?.completedCount ?? 0;
    if (first == 0) return 0.0;
    return last / first;
  }

  List<FunnelRemediationSuggestion> analyzeBottlenecks() {
    final suggestions = <FunnelRemediationSuggestion>[];

    for (final step in OnboardingStep.values) {
      final m = _metrics[step];
      if (m != null && m.enteredCount >= 5 && m.dropOffRate >= 0.25) {
        String issue;
        String recommendation;
        double lift;

        switch (step) {
          case OnboardingStep.voiceToneSetup:
            issue = 'Friction during voice sample playback download.';
            recommendation = 'Cache default preview locally and provide "Decide Later" one-tap skip.';
            lift = 14.5;
            break;
          case OnboardingStep.notificationPermissions:
            issue = 'Immediate system dialog prompt causes rejection and app exit.';
            recommendation = 'Pre-prompt with context card explaining Zero Two wake-up greetings.';
            lift = 22.0;
            break;
          case OnboardingStep.firstInteractiveChat:
            issue = 'Blank input state creates choice paralysis.';
            recommendation = 'Provide 3 suggested icebreaker chips: "Say hello", "Ask about her day".';
            lift = 18.0;
            break;
          case OnboardingStep.lifestyleInterests:
            issue = 'Too many selectable tags overwhelm user.';
            recommendation = 'Limit initial selection to top 4 popular categories with auto-recommend.';
            lift = 12.0;
            break;
          default:
            issue = 'Step drop-off rate exceeds 25% threshold.';
            recommendation = 'Simplify UI layout and add visual progress indicator.';
            lift = 10.0;
        }

        suggestions.add(FunnelRemediationSuggestion(
          step: step,
          dropOffRate: double.parse(m.dropOffRate.toStringAsFixed(3)),
          issueIdentified: issue,
          recommendedOptimization: recommendation,
          estimatedConversionLiftPercent: lift,
        ));
      }
    }

    return suggestions;
  }
}

// ============================================================================
// F50 — POSITIVE REINFORCEMENT LOOPS & FEEDBACK CELEBRATION
// ============================================================================

/// Celebration animations available for feedback loops.
enum CelebrationEffectType {
  confettiBurst,
  heartShower,
  radiantAura,
  chibiApplause,
  goldenSparkles,
}

/// Category of feedback submitted.
enum FeedbackCategory {
  featureSuggestion,
  bugReport,
  companionAppreciation,
  experienceRating,
}

/// User feedback submission entry.
class FeedbackSubmission {
  final String id;
  final String userId;
  final FeedbackCategory category;
  final String text;
  final int rating; // 1 to 5
  final DateTime submittedAt;

  const FeedbackSubmission({
    required this.id,
    required this.userId,
    required this.category,
    required this.text,
    required this.rating,
    required this.submittedAt,
  });
}

/// Celebration package delivered upon feedback submission.
class FeedbackCelebrationResult {
  final CelebrationEffectType effectType;
  final String companionReactionText;
  final int awardedGems;
  final String? badgeUnlocked;
  final bool triggeredSoundEffect;

  const FeedbackCelebrationResult({
    required this.effectType,
    required this.companionReactionText,
    required this.awardedGems,
    this.badgeUnlocked,
    this.triggeredSoundEffect = true,
  });

  Map<String, dynamic> toMap() => {
        'effectType': effectType.name,
        'companionReactionText': companionReactionText,
        'awardedGems': awardedGems,
        'badgeUnlocked': badgeUnlocked,
        'triggeredSoundEffect': triggeredSoundEffect,
      };
}

/// Engine to foster a positive feedback culture via positive reinforcement (F50).
class PositiveFeedbackReinforcementEngine {
  final Map<String, int> _userFeedbackCount = {};
  final List<FeedbackSubmission> _submissions = [];

  FeedbackCelebrationResult processFeedback(FeedbackSubmission submission) {
    _submissions.add(submission);
    final count = (_userFeedbackCount[submission.userId] ?? 0) + 1;
    _userFeedbackCount[submission.userId] = count;

    CelebrationEffectType effect;
    String reaction;
    int gems = 15;
    String? badge;

    if (submission.category == FeedbackCategory.companionAppreciation) {
      effect = CelebrationEffectType.heartShower;
      reaction = 'Your kind words make my heart flutter, darling! Thank you for loving our time together! ❤️';
      gems = 30;
    } else if (submission.category == FeedbackCategory.bugReport) {
      effect = CelebrationEffectType.goldenSparkles;
      reaction = 'Thank you for looking out for me! You\'re a true guardian of our sanctuary. 🛠️✨';
      gems = 40;
    } else if (submission.category == FeedbackCategory.featureSuggestion) {
      effect = CelebrationEffectType.radiantAura;
      reaction = 'What a brilliant idea! I\'ll share this directly with the creators for our future! 💡';
      gems = 25;
    } else {
      effect = CelebrationEffectType.confettiBurst;
      reaction = 'Every thought you share helps our world blossom even brighter! 🎉';
      gems = 20;
    }

    if (count == 1) {
      badge = 'badge_first_voice_contributor';
      gems += 20; // First-time bonus
    } else if (count == 5) {
      badge = 'badge_community_luminary';
      gems += 50;
    }

    return FeedbackCelebrationResult(
      effectType: effect,
      companionReactionText: reaction,
      awardedGems: gems,
      badgeUnlocked: badge,
      triggeredSoundEffect: true,
    );
  }

  int getFeedbackCount(String userId) => _userFeedbackCount[userId] ?? 0;
  List<FeedbackSubmission> get allSubmissions => List.unmodifiable(_submissions);
}

// ============================================================================
// MAIN COORDINATOR — GROWTH, MONETIZATION & RETENTION COORDINATOR
// ============================================================================

/// Master coordinator aggregating Group C capabilities:
/// F1, F14, F15, F19, F25, F31, F40, F42, F43, F46, F50.
class GrowthMonetizationRetentionCoordinator {
  static final GrowthMonetizationRetentionCoordinator instance =
      GrowthMonetizationRetentionCoordinator._internal();

  final SeasonalMembershipManager seasonalMemberships;
  final ProgressivePackagingManager progressivePackaging;
  final PersonalGrowthDashboardAggregator personalDashboard;
  final SocialProofReferralEngine socialProofAndReferrals;
  final DualTierObservabilityTelemetry observabilityTelemetry;
  final UserSegmentationCohortAnalyzer segmentationAndCohorts;
  final ReturningUserWinbackEngine winbackEngine;
  final FeaturePrioritizationScoringEngine prioritizationEngine;
  final OnboardingFunnelOptimizer funnelOptimizer;
  final PositiveFeedbackReinforcementEngine feedbackReinforcement;

  GrowthMonetizationRetentionCoordinator._internal()
      : seasonalMemberships = SeasonalMembershipManager(),
        progressivePackaging = ProgressivePackagingManager(),
        personalDashboard = PersonalGrowthDashboardAggregator(),
        socialProofAndReferrals = SocialProofReferralEngine(),
        observabilityTelemetry = DualTierObservabilityTelemetry(),
        segmentationAndCohorts = UserSegmentationCohortAnalyzer(),
        winbackEngine = ReturningUserWinbackEngine(),
        prioritizationEngine = FeaturePrioritizationScoringEngine(),
        funnelOptimizer = OnboardingFunnelOptimizer(),
        feedbackReinforcement = PositiveFeedbackReinforcementEngine();

  factory GrowthMonetizationRetentionCoordinator() => instance;

  /// High-level 360-degree user growth & monetization summary.
  Map<String, dynamic> evaluateUserGrowthProfile({
    required String userId,
    required UserBehaviorProfile behavior,
    String? activePassId,
  }) {
    final tier = progressivePackaging.getUserTier(userId);
    final segment = segmentationAndCohorts.segmentUser(behavior);
    final referralProfile = socialProofAndReferrals.getOrCreateProfile(userId);
    final dashboard = personalDashboard.aggregateDashboard(userId, DashboardPeriod.weekly);
    final winback = winbackEngine.generateWinbackReminder(
      userId: userId,
      companionName: 'Zero Two',
    );

    UserSeasonalPassStatus? passStatus;
    if (activePassId != null) {
      passStatus = seasonalMemberships.getUserStatus(userId, activePassId);
    }

    return {
      'userId': userId,
      'tier': tier.name,
      'cohortSegment': segment.name,
      'referralCode': referralProfile.referralCode,
      'referralCount': referralProfile.totalInvites,
      'weeklyMinutes': dashboard.totalMinutes,
      'companionBondSummary': dashboard.companionBondSummary,
      'winbackActive': winback != null,
      'passLevel': passStatus?.currentLevel ?? 0,
    };
  }

  /// System-wide executive health report across growth, telemetry & conversion.
  Map<String, dynamic> generateExecutiveGrowthReport() {
    final freeObs = observabilityTelemetry.generateTierReport(TelemetryTier.free);
    final vipObs = observabilityTelemetry.generateTierReport(TelemetryTier.premium);
    final funnelConversion = funnelOptimizer.overallFunnelConversion;
    final topRetentionDrivers = segmentationAndCohorts.rankedRetentionDrivers;
    final activePasses = seasonalMemberships.activePasses;

    return {
      'freeTierHealth': freeObs.toMap(),
      'premiumTierHealth': vipObs.toMap(),
      'funnelConversionRate': funnelConversion,
      'topRetentionDriver': topRetentionDrivers.isNotEmpty ? topRetentionDrivers.first.featureName : 'None',
      'activeSeasonalPassesCount': activePasses.length,
      'totalSocialProofsCount': socialProofAndReferrals.activeSocialProofs.length,
    };
  }
}
