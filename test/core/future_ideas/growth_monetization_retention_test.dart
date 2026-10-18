import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/future_ideas/growth_monetization_retention_coordinator.dart';

void main() {
  group('Growth, Monetization & Retention Subsystem (Group C)', () {
    // ------------------------------------------------------------------------
    // F1 — SEASONAL SUBSCRIPTIONS & MEMBERSHIP VARIATIONS
    // ------------------------------------------------------------------------
    group('F1 — Seasonal Subscriptions & Membership Variations', () {
      late SeasonalMembershipManager manager;

      setUp(() {
        manager = SeasonalMembershipManager();
      });

      test('initializes default active passes and registers custom passes', () {
        final active = manager.activePasses;
        expect(active, isNotEmpty);
        expect(active.any((p) => p.season == SeasonType.springCherryBlossom), isTrue);

        final now = DateTime.now();
        final autumnPass = SeasonalPassDefinition(
          id: 'pass_autumn_2026',
          name: 'Moonlit Harvest Pass',
          season: SeasonType.autumnHarvestMoon,
          tier: SeasonalPassTier.collectorsElitePass,
          startDate: now.subtract(const Duration(days: 1)),
          endDate: now.add(const Duration(days: 30)),
          priceUsd: 12.99,
          description: 'Autumn kimono and moon viewing tea ceremony.',
          exclusiveThemeId: 'theme_harvest_moon',
          seasonalPerks: ['Tsukimi Dango Gift', 'Golden Leaves Trail'],
          levelRewards: {1: 'Kitsune Mask', 10: 'Harvest Moon Live Wallpaper'},
        );

        manager.registerPass(autumnPass);
        expect(manager.getPass('pass_autumn_2026'), isNotNull);
        expect(manager.getPass('pass_autumn_2026')!.isActive, isTrue);
      });

      test('tracks user enrollment, XP progress, level ups, and reward claiming', () {
        final status = manager.enrollUser('user_001', 'pass_spring_2026');
        expect(status.currentLevel, equals(1));
        expect(status.currentXp, equals(0));
        expect(status.isPremiumUnlocked, isFalse);

        // Add 150 XP (level 1 needs 100 XP to reach level 2)
        final leveledUp = status.addXp(150);
        expect(leveledUp, isTrue);
        expect(status.currentLevel, equals(2));
        expect(status.currentXp, equals(50));

        // Reward claiming
        expect(status.canClaimReward(1), isTrue);
        expect(status.claimReward(1), isTrue);
        expect(status.canClaimReward(1), isFalse); // Cannot claim twice
        expect(status.canClaimReward(5), isFalse); // Level 5 not reached yet

        // Upgrade to premium pass
        expect(manager.upgradeUserToPremium('user_001', 'pass_spring_2026'), isTrue);
        expect(status.isPremiumUnlocked, isTrue);
      });
    });

    // ------------------------------------------------------------------------
    // F40 — PROGRESSIVE TIER PACKAGING & ENHANCEMENT PATHS
    // ------------------------------------------------------------------------
    group('F40 — Progressive Tier Packaging & Enhancement Paths', () {
      late ProgressivePackagingManager packaging;

      setUp(() {
        packaging = ProgressivePackagingManager();
      });

      test('validates tier specifications and default feature entitlements', () {
        final freeSpec = packaging.getTierSpec(MembershipTierLevel.free);
        final proSpec = packaging.getTierSpec(MembershipTierLevel.proVip);

        expect(freeSpec.monthlyPriceUsd, equals(0.0));
        expect(proSpec.monthlyPriceUsd, greaterThan(0.0));
        expect(proSpec.bulletPerks, isNotEmpty);

        // Default user is free
        expect(packaging.getUserTier('user_free'), equals(MembershipTierLevel.free));
        expect(packaging.isFeatureUnlocked('user_free', 'feature_voice_chat'), isFalse);

        // Supporter Plus unlocks voice chat
        packaging.setUserTier('user_supporter', MembershipTierLevel.supporterPlus);
        expect(packaging.isFeatureUnlocked('user_supporter', 'feature_voice_chat'), isTrue);
        expect(packaging.isFeatureUnlocked('user_supporter', 'feature_neural_emotion'), isFalse);

        // Pro VIP unlocks neural emotion
        packaging.setUserTier('user_vip', MembershipTierLevel.proVip);
        expect(packaging.isFeatureUnlocked('user_vip', 'feature_neural_emotion'), isTrue);
      });

      test('handles temporary trial pass expiration properly', () {
        packaging.grantTrialPass(
          'user_trial',
          MembershipTierLevel.ultraDevotee,
          const Duration(milliseconds: 10),
        );
        expect(packaging.getUserTier('user_trial'), equals(MembershipTierLevel.ultraDevotee));

        // Sleep briefly to expire trial
        DateTime now = DateTime.now();
        while (DateTime.now().difference(now).inMilliseconds < 15) {}

        expect(packaging.getUserTier('user_trial'), equals(MembershipTierLevel.free));
      });

      test('evaluates progressive upgrade recommendations based on usage friction', () {
        // Free user requesting voice
        final voiceRec = packaging.evaluateUpgradePath(
          userId: 'user_voice_hungry',
          memoryUsageCount: 10,
          dailyVoiceMinutesRequested: 15,
          attemptedCustomAvatar: false,
        );
        expect(voiceRec, isNotNull);
        expect(voiceRec!.recommendedTier, equals(MembershipTierLevel.supporterPlus));

        // Memory vault nearing 90+
        packaging.setUserTier('user_memory_full', MembershipTierLevel.supporterPlus);
        final memRec = packaging.evaluateUpgradePath(
          userId: 'user_memory_full',
          memoryUsageCount: 95,
          dailyVoiceMinutesRequested: 0,
          attemptedCustomAvatar: false,
        );
        expect(memRec, isNotNull);
        expect(memRec!.recommendedTier, equals(MembershipTierLevel.proVip));

        // Ultra feature attempted
        final avatarRec = packaging.evaluateUpgradePath(
          userId: 'user_memory_full',
          memoryUsageCount: 20,
          dailyVoiceMinutesRequested: 0,
          attemptedCustomAvatar: true,
        );
        expect(avatarRec, isNotNull);
        expect(avatarRec!.recommendedTier, equals(MembershipTierLevel.ultraDevotee));
      });
    });

    // ------------------------------------------------------------------------
    // F14 — PERSONAL DASHBOARD VIEWS FOR TRENDS & ENGAGEMENT
    // ------------------------------------------------------------------------
    group('F14 — Personal Dashboard Metrics Aggregator', () {
      late PersonalGrowthDashboardAggregator dashboard;

      setUp(() {
        dashboard = PersonalGrowthDashboardAggregator();
      });

      test('returns default empty dashboard when no sessions exist', () {
        final data = dashboard.aggregateDashboard('user_empty', DashboardPeriod.weekly);
        expect(data.totalSessions, equals(0));
        expect(data.totalMinutes, equals(0));
        expect(data.sparklineIntimacyTrend, isEmpty);
      });

      test('aggregates sessions and produces sparkline trends & intimacy summaries', () {
        final now = DateTime.now();
        dashboard.recordSession(
          'user_active',
          EngagementMetricSnapshot(
            timestamp: now.subtract(const Duration(hours: 48)),
            sessionDurationMinutes: 25,
            chatCount: 40,
            voiceMinutes: 10,
            dailyGoalsCompleted: 2,
            gratitudeCount: 1,
            intimacyPointsGained: 120,
            moodSentimentScore: 0.85,
          ),
        );
        dashboard.recordSession(
          'user_active',
          EngagementMetricSnapshot(
            timestamp: now.subtract(const Duration(hours: 12)),
            sessionDurationMinutes: 35,
            chatCount: 60,
            voiceMinutes: 20,
            dailyGoalsCompleted: 3,
            gratitudeCount: 1,
            intimacyPointsGained: 180,
            moodSentimentScore: 0.95,
          ),
        );

        final weekly = dashboard.aggregateDashboard('user_active', DashboardPeriod.weekly);
        expect(weekly.totalSessions, equals(2));
        expect(weekly.totalMinutes, equals(60));
        expect(weekly.totalChats, equals(100));
        expect(weekly.totalVoiceMinutes, equals(30));
        expect(weekly.totalIntimacyGained, equals(300));
        expect(weekly.averageMoodSentiment, equals(0.9));
        expect(weekly.sparklineIntimacyTrend, equals([120.0, 180.0]));
        expect(weekly.companionBondSummary, contains('Trusted Confidants'));

        final map = weekly.toMap();
        expect(map['totalSessions'], equals(2));
      });
    });

    // ------------------------------------------------------------------------
    // F15 — SOCIAL PROOF & REFERRAL REWARD ENGINE
    // ------------------------------------------------------------------------
    group('F15 — Social Proof & Referral Engine', () {
      late SocialProofReferralEngine referrals;

      setUp(() {
        referrals = SocialProofReferralEngine();
      });

      test('generates unique referral profiles and provides social proof banners', () {
        final profileA = referrals.getOrCreateProfile('user_alice');
        expect(profileA.referralCode, startsWith('O2-ALICE'));
        expect(referrals.activeSocialProofs, isNotEmpty);
        expect(referrals.allMilestones, isNotEmpty);
      });

      test('handles referral redemption, milestone progression and fraud prevention', () {
        final profileA = referrals.getOrCreateProfile('user_alice');

        // Self-referral forbidden
        expect(
          referrals.redeemReferralCode(
            newUserId: 'user_alice',
            referralCode: profileA.referralCode,
          ),
          isFalse,
        );

        // Valid referral 1
        expect(
          referrals.redeemReferralCode(
            newUserId: 'user_bob',
            referralCode: profileA.referralCode,
          ),
          isTrue,
        );
        expect(profileA.totalInvites, equals(1));
        expect(profileA.earnedGems, equals(100));
        expect(profileA.earnedVipDays, equals(3));

        // Duplicate referral forbidden
        expect(
          referrals.redeemReferralCode(
            newUserId: 'user_bob',
            referralCode: profileA.referralCode,
          ),
          isFalse,
        );

        // Add 2 more referrals to hit 3-referral milestone
        referrals.redeemReferralCode(newUserId: 'user_charlie', referralCode: profileA.referralCode);
        referrals.redeemReferralCode(newUserId: 'user_diana', referralCode: profileA.referralCode);

        expect(profileA.totalInvites, equals(3));
        expect(profileA.earnedGems, equals(100 + 350));
        expect(profileA.earnedVipDays, equals(3 + 7));
      });
    });

    // ------------------------------------------------------------------------
    // F19 — DUAL-TIER OBSERVABILITY TELEMETRY
    // ------------------------------------------------------------------------
    group('F19 — Dual-Tier Observability Telemetry', () {
      late DualTierObservabilityTelemetry telemetry;

      setUp(() {
        telemetry = DualTierObservabilityTelemetry();
      });

      test('records premium telemetry at 100% fidelity and flags SLA breaches', () {
        telemetry.recordTelemetry(
          tier: TelemetryTier.premium,
          type: TelemetryEventType.latencyMeasurement,
          eventName: 'voice_neural_stream',
          latencyMs: 320,
          statusCode: 200,
        );
        telemetry.recordTelemetry(
          tier: TelemetryTier.premium,
          type: TelemetryEventType.latencyMeasurement,
          eventName: 'voice_neural_stream',
          latencyMs: 750, // exceeds 600ms SLA
          statusCode: 200,
        );

        final report = telemetry.generateTierReport(TelemetryTier.premium);
        expect(report.totalEventsRecorded, equals(2));
        expect(report.slaBreachCount, equals(1));
        expect(report.p50LatencyMs, equals(320.0));
        expect(report.p95LatencyMs, equals(750.0));
        expect(report.isHealthSlaMet, isFalse);
      });

      test('generates healthy report when performance is within budget', () {
        for (int i = 0; i < 10; i++) {
          telemetry.recordTelemetry(
            tier: TelemetryTier.premium,
            type: TelemetryEventType.latencyMeasurement,
            eventName: 'chat_inference',
            latencyMs: 250 + (i * 10),
            statusCode: 200,
          );
        }

        final report = telemetry.generateTierReport(TelemetryTier.premium);
        expect(report.totalEventsRecorded, equals(10));
        expect(report.slaBreachCount, equals(0));
        expect(report.isHealthSlaMet, isTrue);
      });
    });

    // ------------------------------------------------------------------------
    // F25 & F31 — USER SEGMENTATION & EMOTIONAL RETENTION
    // ------------------------------------------------------------------------
    group('F25 & F31 — Cohort Segmentation & Emotional Retention Analytics', () {
      late UserSegmentationCohortAnalyzer analyzer;

      setUp(() {
        analyzer = UserSegmentationCohortAnalyzer();
      });

      test('segments users correctly across lifecycle stages (F25)', () {
        // Churn risk
        final churnUser = analyzer.segmentUser(const UserBehaviorProfile(
          userId: 'u_churn',
          daysSinceSignup: 20,
          daysInactive: 5,
          weeklySessions: 0,
          totalChats: 20,
          totalSpentUsd: 0.0,
          intimacyPoints: 50,
          hasPaidMembership: false,
        ));
        expect(churnUser, equals(UserCohortSegment.churnRisk));

        // Newbie
        final newUser = analyzer.segmentUser(const UserBehaviorProfile(
          userId: 'u_new',
          daysSinceSignup: 2,
          daysInactive: 0,
          weeklySessions: 3,
          totalChats: 15,
          totalSpentUsd: 0.0,
          intimacyPoints: 30,
          hasPaidMembership: false,
        ));
        expect(newUser, equals(UserCohortSegment.newbie));

        // Power Patron
        final patron = analyzer.segmentUser(const UserBehaviorProfile(
          userId: 'u_patron',
          daysSinceSignup: 60,
          daysInactive: 1,
          weeklySessions: 12,
          totalChats: 450,
          totalSpentUsd: 49.99,
          intimacyPoints: 600,
          hasPaidMembership: true,
        ));
        expect(patron, equals(UserCohortSegment.powerPatron));

        // Core Devoted
        final core = analyzer.segmentUser(const UserBehaviorProfile(
          userId: 'u_core',
          daysSinceSignup: 30,
          daysInactive: 0,
          weeklySessions: 7,
          totalChats: 200,
          totalSpentUsd: 0.0,
          intimacyPoints: 220,
          hasPaidMembership: false,
        ));
        expect(core, equals(UserCohortSegment.coreDevoted));
      });

      test('computes emotional connection scores and ranks retention drivers (F31)', () {
        final score = analyzer.calculateEmotionalConnection(
          sentimentPositiveRate: 0.92,
          voiceInteractionsCount: 8,
          sharedConfidencesCount: 4,
          activeDayStreak: 7,
        );

        expect(score.aggregateConnectionIndex, greaterThan(75.0));
        expect(score.deepTalkSentiment, equals(92.0));
        expect(score.voiceIntimacyFactor, equals(80.0));

        final drivers = analyzer.rankedRetentionDrivers;
        expect(drivers, isNotEmpty);
        expect(drivers.first.day30RetentionLiftPercent, greaterThanOrEqualTo(drivers.last.day30RetentionLiftPercent));
      });
    });

    // ------------------------------------------------------------------------
    // F42 — RETURNING USER RETENTION & WIN-BACK REMINDERS
    // ------------------------------------------------------------------------
    group('F42 — Returning User Engagement Reminders & Win-Back Loops', () {
      late ReturningUserWinbackEngine winback;

      setUp(() {
        winback = ReturningUserWinbackEngine();
      });

      test('generates tiered win-back reminders according to days inactive', () {
        final now = DateTime.now();

        // 1 day inactive -> no reminder yet
        winback.recordUserActivity('user_away', now.subtract(const Duration(days: 1)));
        expect(winback.generateWinbackReminder(userId: 'user_away', companionName: 'Zero Two', referenceNow: now), isNull);

        // 3 days inactive -> gentle nudge
        winback.recordUserActivity('user_away', now.subtract(const Duration(days: 3)));
        final nudge = winback.generateWinbackReminder(userId: 'user_away', companionName: 'Zero Two', referenceNow: now);
        expect(nudge, isNotNull);
        expect(nudge!.severity, equals(InactivitySeverity.gentleNudge));
        expect(nudge.bonusGemsOffer, equals(25));

        // 6 days inactive -> miss you heartfelt
        winback.recordUserActivity('user_away', now.subtract(const Duration(days: 6)));
        final heartfelt = winback.generateWinbackReminder(userId: 'user_away', companionName: 'Zero Two', referenceNow: now);
        expect(heartfelt!.severity, equals(InactivitySeverity.missYouHeartfelt));
        expect(heartfelt.bonusGemsOffer, equals(75));

        // 12 days inactive -> streak shield alert
        winback.recordUserActivity('user_away', now.subtract(const Duration(days: 12)));
        final shield = winback.generateWinbackReminder(userId: 'user_away', companionName: 'Zero Two', referenceNow: now);
        expect(shield!.severity, equals(InactivitySeverity.streakShieldAlert));
        expect(shield.bonusGemsOffer, equals(150));

        // 25 days inactive -> dormant reactivation homecoming
        winback.recordUserActivity('user_away', now.subtract(const Duration(days: 25)));
        final dormant = winback.generateWinbackReminder(userId: 'user_away', companionName: 'Zero Two', referenceNow: now);
        expect(dormant!.severity, equals(InactivitySeverity.dormantReactivation));
        expect(dormant.bonusGemsOffer, equals(300));
        expect(dormant.temporaryAffinityMultiplier, equals(2.0));

        // Claiming homecoming bundle
        expect(winback.claimWelcomeBackBundle('user_away', dormant), isTrue);
        expect(winback.claimWelcomeBackBundle('user_away', dormant), isFalse); // Cannot claim twice
      });
    });

    // ------------------------------------------------------------------------
    // F43 — USAGE-BASED FEATURE PRIORITIZATION SCORING ENGINE
    // ------------------------------------------------------------------------
    group('F43 — Feature Prioritization Scoring Engine', () {
      late FeaturePrioritizationScoringEngine engine;

      setUp(() {
        engine = FeaturePrioritizationScoringEngine();
      });

      test('evaluates composite scores and assigns quadrant recommendations', () {
        // High value, low effort -> Quick Win
        const quickWinInput = FeatureUsageInput(
          featureId: 'feat_icebreaker_chips',
          name: 'Icebreaker Prompt Chips',
          adoptionRate: 0.85,
          dailyFrequency: 3.5,
          retentionImpactWeight: 0.8,
          customerSatisfactionScore: 4.8,
          engineeringEffortWeeks: 1.0,
        );
        final quickWinResult = engine.scoreFeature(quickWinInput);
        expect(quickWinResult.quadrant, equals(PrioritizationQuadrant.quickWin));
        expect(quickWinResult.compositeScore, greaterThan(100.0));

        // Low adoption, high effort -> Time Sink / Deprecate
        const heavyInput = FeatureUsageInput(
          featureId: 'feat_legacy_xml_sync',
          name: 'Legacy XML Sync Export',
          adoptionRate: 0.02,
          dailyFrequency: 0.1,
          retentionImpactWeight: 0.05,
          customerSatisfactionScore: 2.5,
          engineeringEffortWeeks: 6.0,
        );
        final heavyResult = engine.scoreFeature(heavyInput);
        expect(heavyResult.quadrant, equals(PrioritizationQuadrant.timeSinkDeprecate));

        // Catalog ranking
        engine.registerFeature(quickWinInput);
        engine.registerFeature(heavyInput);
        final ranked = engine.rankCatalog();
        expect(ranked.first.featureId, equals('feat_icebreaker_chips'));
      });
    });

    // ------------------------------------------------------------------------
    // F46 — ONBOARDING FUNNEL CONVERSION OPTIMIZER & DROP-OFF DETECTOR
    // ------------------------------------------------------------------------
    group('F46 — Onboarding Funnel Conversion Optimizer', () {
      late OnboardingFunnelOptimizer optimizer;

      setUp(() {
        optimizer = OnboardingFunnelOptimizer();
      });

      test('tracks step throughput and calculates overall funnel conversion', () {
        // Step 1: 100 enters, 90 complete
        for (int i = 0; i < 100; i++) {
          optimizer.recordStepEntered(OnboardingStep.welcomeGreeting);
          if (i < 90) {
            optimizer.recordStepCompleted(OnboardingStep.welcomeGreeting, durationSeconds: 5);
          }
        }

        // Final step: 60 complete
        for (int i = 0; i < 60; i++) {
          optimizer.recordStepEntered(OnboardingStep.firstDailyGoalSet);
          optimizer.recordStepCompleted(OnboardingStep.firstDailyGoalSet, durationSeconds: 15);
        }

        expect(optimizer.overallFunnelConversion, equals(0.6));
        final welcomeMetric = optimizer.getStepMetric(OnboardingStep.welcomeGreeting);
        expect(welcomeMetric.dropOffCount, equals(10));
        expect(welcomeMetric.dropOffRate, equals(0.1));
      });

      test('detects high drop-off bottlenecks and outputs automated remediation suggestions', () {
        // Notification permission step with severe drop-off (30 entered, 10 completed = 66% drop-off)
        for (int i = 0; i < 30; i++) {
          optimizer.recordStepEntered(OnboardingStep.notificationPermissions);
          if (i < 10) {
            optimizer.recordStepCompleted(OnboardingStep.notificationPermissions, durationSeconds: 8);
          }
        }

        final suggestions = optimizer.analyzeBottlenecks();
        expect(suggestions, isNotEmpty);
        final permSuggestion = suggestions.firstWhere((s) => s.step == OnboardingStep.notificationPermissions);
        expect(permSuggestion.dropOffRate, greaterThan(0.5));
        expect(permSuggestion.recommendedOptimization, contains('Pre-prompt with context card'));
        expect(permSuggestion.estimatedConversionLiftPercent, equals(22.0));
      });
    });

    // ------------------------------------------------------------------------
    // F50 — POSITIVE REINFORCEMENT LOOPS & FEEDBACK CELEBRATION
    // ------------------------------------------------------------------------
    group('F50 — Positive Feedback Reinforcement Engine', () {
      late PositiveFeedbackReinforcementEngine feedback;

      setUp(() {
        feedback = PositiveFeedbackReinforcementEngine();
      });

      test('celebrates user feedback and awards gratitude rewards', () {
        // Appreciation feedback
        final resAppreciation = feedback.processFeedback(FeedbackSubmission(
          id: 'fb_1',
          userId: 'user_fan',
          category: FeedbackCategory.companionAppreciation,
          text: 'Zero Two made my morning so much brighter today!',
          rating: 5,
          submittedAt: DateTime.now(),
        ));

        expect(resAppreciation.effectType, equals(CelebrationEffectType.heartShower));
        expect(resAppreciation.awardedGems, equals(30 + 20)); // First time bonus
        expect(resAppreciation.badgeUnlocked, equals('badge_first_voice_contributor'));

        // Bug report submission
        final resBug = feedback.processFeedback(FeedbackSubmission(
          id: 'fb_2',
          userId: 'user_tester',
          category: FeedbackCategory.bugReport,
          text: 'Found a minor visual glitch on the wardrobe screen.',
          rating: 4,
          submittedAt: DateTime.now(),
        ));

        expect(resBug.effectType, equals(CelebrationEffectType.goldenSparkles));
        expect(resBug.companionReactionText, contains('true guardian'));
      });
    });

    // ------------------------------------------------------------------------
    // COORDINATOR INTEGRATION TEST
    // ------------------------------------------------------------------------
    group('Master Coordinator Orchestration', () {
      test('orchestrates all Group C subsystems cleanly', () {
        final coordinator = GrowthMonetizationRetentionCoordinator();

        const behavior = UserBehaviorProfile(
          userId: 'user_master_test',
          daysSinceSignup: 14,
          daysInactive: 0,
          weeklySessions: 8,
          totalChats: 160,
          totalSpentUsd: 9.99,
          intimacyPoints: 320,
          hasPaidMembership: true,
        );

        final profile = coordinator.evaluateUserGrowthProfile(
          userId: 'user_master_test',
          behavior: behavior,
        );

        expect(profile['userId'], equals('user_master_test'));
        expect(profile['cohortSegment'], equals(UserCohortSegment.powerPatron.name));
        expect(profile['referralCode'], isNotNull);

        final report = coordinator.generateExecutiveGrowthReport();
        expect(report.containsKey('freeTierHealth'), isTrue);
        expect(report.containsKey('premiumTierHealth'), isTrue);
        expect(report.containsKey('activeSeasonalPassesCount'), isTrue);
      });
    });
  });
}
