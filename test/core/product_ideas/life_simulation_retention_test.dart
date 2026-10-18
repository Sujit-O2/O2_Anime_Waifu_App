import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/product_ideas/life_simulation_retention_coordinator.dart';

void main() {
  group('Stream P-Beta: Life Simulation & Retention Architecture', () {
    late LifeSimulationRetentionCoordinator coordinator;

    setUp(() {
      coordinator = LifeSimulationRetentionCoordinator();
      coordinator.resetForTesting();
    });

    // ------------------------------------------------------------------------
    // P65 — Life simulation depth around routines, events, and calendars
    // ------------------------------------------------------------------------
    test('P65: Calendar resolves diurnal periods, seasons, and companion activities', () {
      final calendar = coordinator.calendar;

      // Diurnal periods
      expect(DiurnalPeriod.fromHour(6), equals(DiurnalPeriod.dawn));
      expect(DiurnalPeriod.fromHour(9), equals(DiurnalPeriod.morning));
      expect(DiurnalPeriod.fromHour(14), equals(DiurnalPeriod.afternoon));
      expect(DiurnalPeriod.fromHour(18), equals(DiurnalPeriod.twilight));
      expect(DiurnalPeriod.fromHour(20), equals(DiurnalPeriod.evening));
      expect(DiurnalPeriod.fromHour(23), equals(DiurnalPeriod.night));
      expect(DiurnalPeriod.fromHour(3), equals(DiurnalPeriod.deepNight));

      // Companion activities
      final morningTime = DateTime(2026, 4, 15, 9, 30);
      final nightTime = DateTime(2026, 4, 15, 23, 15);
      final deepNightTime = DateTime(2026, 4, 15, 3, 0);

      expect(calendar.getCompanionActivity(morningTime), equals(CompanionLifeActivity.breakfastAndTea));
      expect(calendar.getCompanionActivity(nightTime), equals(CompanionLifeActivity.stargazing));
      expect(calendar.getCompanionActivity(deepNightTime), equals(CompanionLifeActivity.sleeping));

      // Seasons
      expect(SeasonType.fromMonth(4), equals(SeasonType.spring));
      expect(SeasonType.fromMonth(7), equals(SeasonType.summer));
      expect(SeasonType.fromMonth(10), equals(SeasonType.autumn));
      expect(SeasonType.fromMonth(1), equals(SeasonType.winter));

      // Built-in holidays
      final newYears = DateTime(2026, 1, 1);
      final holiday = calendar.detectHoliday(newYears);
      expect(holiday, isNotNull);
      expect(holiday!.name, contains('New Year'));
    });

    // ------------------------------------------------------------------------
    // P71 — Improve UX for new users exploring different app modes and features
    // ------------------------------------------------------------------------
    test('P71: Feature explorer guides user across app modes and tracks progression', () {
      final tour = coordinator.tourGuide;
      expect(tour.steps.length, greaterThanOrEqualTo(5));

      final firstStep = tour.currentStep;
      expect(firstStep, isNotNull);
      expect(firstStep!.featureMode, equals(AppFeatureMode.companionChat));

      // Advance step
      final advanced = tour.advanceStep(firstStep.id);
      expect(advanced, isTrue);

      final secondStep = tour.currentStep;
      expect(secondStep, isNotNull);
      expect(secondStep!.featureMode, equals(AppFeatureMode.liveStage2D));

      final progress = tour.progress;
      expect(progress.completedSteps, equals(1));
      expect(progress.isAllCompleted, isFalse);
    });

    // ------------------------------------------------------------------------
    // P72 — Add richer event-like moments into the app’s home-screen experience
    // ------------------------------------------------------------------------
    test('P72: Home-screen event manager triggers interactive moments and celebration banners', () {
      final home = coordinator.homeEvents;

      final moment = home.generateMoment(
        type: HomeScreenEventType.surpriseGift,
        title: 'Mysterious Ribbon Box',
        subtitle: 'A sweet gift arrived from your companion',
        reaction: 'I wrapped this special surprise for you!',
        actionLabel: 'Unwrap',
        priority: 8,
      );

      expect(home.activeMoments.length, equals(1));
      expect(home.activeMoments.first.id, equals(moment.id));

      final banner = home.triggerCelebrationBanner(
        title: '7-Day Harmony Unlocked',
        message: 'You and companion achieved unbroken consistency this week!',
        points: 25,
      );

      expect(home.activeBanners.length, equals(1));
      expect(home.activeBanners.first.id, equals(banner.id));

      // Claim and dismiss
      expect(home.claimMoment(moment.id), isTrue);
      expect(home.activeMoments.isEmpty, isTrue);

      expect(home.dismissBanner(banner.id), isTrue);
      expect(home.activeBanners.isEmpty, isTrue);
    });

    // ------------------------------------------------------------------------
    // P75 — Improve user understanding of AI companion capabilities and limits
    // ------------------------------------------------------------------------
    test('P75: AI capability bounds provides clear capabilities, confidence, and safety notices', () {
      final controller = coordinator.boundsController;

      final supported = controller.supportedCapabilities;
      final limits = controller.limitations;

      expect(supported.isNotEmpty, isTrue);
      expect(limits.isNotEmpty, isTrue);

      final medicalLimit = limits.firstWhere((c) => c.category == AiCapabilityCategory.safetyBoundary);
      expect(medicalLimit.isSupported, isFalse);
      expect(medicalLimit.limitationsNotice, contains('qualified physician'));
    });

    // ------------------------------------------------------------------------
    // P76 — Add more proactive suggestions that match real behavior and routines
    // ------------------------------------------------------------------------
    test('P76: Proactive suggestion engine offers context-sensitive recommendations', () {
      final habitLoop = coordinator.habitLoop;

      final morningTime = DateTime(2026, 5, 10, 8, 30);
      final suggestions = habitLoop.evaluateSuggestions(
        now: morningTime,
        currentStreak: 4,
        period: DiurnalPeriod.morning,
        isIdle: false,
      );

      expect(suggestions.isNotEmpty, isTrue);
      expect(suggestions.first.contextTag, equals('diurnal_morning'));
      expect(suggestions.first.companionQuip, contains('tea'));

      // Apply suggestion
      expect(habitLoop.applySuggestion(suggestions.first.id), isTrue);
      expect(habitLoop.activeSuggestions.isEmpty, isTrue);
    });

    // ------------------------------------------------------------------------
    // P79 — Improve habit tracking loops that connect to companion experiences
    // ------------------------------------------------------------------------
    test('P79: Habit tracking directly boosts companion affinity and awards co-action rewards', () {
      final habitLoop = coordinator.habitLoop;

      final reward = habitLoop.recordHabitCompletion(
        habitId: 'habit_water_hydrate',
        habitName: 'Drink 2L Water',
        currentStreak: 8,
      );

      expect(reward.habitName, equals('Drink 2L Water'));
      expect(reward.streakMultiplier, equals(1.5));
      expect(reward.affinityPointsAwarded, equals(15));
      expect(reward.companionCoActionText, contains('alongside you'));
      expect(reward.dialogueReaction, contains('streak day 8'));
    });

    // ------------------------------------------------------------------------
    // P81 — Add more adaptive event systems tied to dates, moods, and schedules
    // ------------------------------------------------------------------------
    test('P81: Adaptive event system tailors experience to user mood, dates, and holidays', () {
      final calendar = coordinator.calendar;

      // Stressed/exhausted user adaptive comfort sanctuary
      final eveningTime = DateTime(2026, 6, 12, 20, 0);
      final stressEvent = calendar.resolveAdaptiveEvent(
        dateTime: eveningTime,
        mood: UserMoodState.stressed,
      );

      expect(stressEvent.title, equals('Gentle Decompression Sanctuary'));
      expect(stressEvent.companionDialogue, contains('chamomile'));

      // Focused user adaptive flow state
      final focusEvent = calendar.resolveAdaptiveEvent(
        dateTime: eveningTime,
        mood: UserMoodState.focused,
      );
      expect(focusEvent.title, equals('Harmonic Flow State Session'));

      // Holiday adaptive event
      final tanabataDate = DateTime(2026, 7, 7, 19, 0);
      final holidayEvent = calendar.resolveAdaptiveEvent(
        dateTime: tanabataDate,
        mood: UserMoodState.cheerful,
      );
      expect(holidayEvent.title, equals('Star Festival'));
      expect(holidayEvent.priority, equals(10));
    });

    // ------------------------------------------------------------------------
    // P83 — Strengthen time-based engagement triggers and recurring assistant nudges
    // ------------------------------------------------------------------------
    test('P83: Engagement trigger manager enforces quiet hours and gentle cooldowns', () {
      final nudgeManager = coordinator.nudgeManager;

      // Quiet hours check (default 23 to 7)
      final midnight = DateTime(2026, 8, 1, 0, 30);
      expect(nudgeManager.isQuietHours(midnight), isTrue);

      final daytime = DateTime(2026, 8, 1, 14, 0);
      expect(nudgeManager.isQuietHours(daytime), isFalse);

      // Inactivity nudge during active hours
      final lastActive = DateTime(2026, 8, 1, 4, 0);
      final nudge = nudgeManager.evaluateNudge(
        now: daytime,
        lastInteractionTime: lastActive,
        minInactivity: const Duration(hours: 6),
      );

      expect(nudge, isNotNull);
      expect(nudge!.title, contains('Gentle Hello'));

      // Fire nudge
      expect(nudgeManager.fireNudge(nudge.id), isTrue);

      // Immediate subsequent nudge should be blocked by anti-fatigue cooldown
      final immediateFollowup = nudgeManager.evaluateNudge(
        now: daytime.add(const Duration(minutes: 10)),
        lastInteractionTime: lastActive,
      );
      expect(immediateFollowup, isNull);
    });

    // ------------------------------------------------------------------------
    // P84 — Improve product storytelling in onboarding and feature discovery
    // ------------------------------------------------------------------------
    test('P84: Feature steps feature narrative lore dialogue and progressive unlock levels', () {
      final tour = coordinator.tourGuide;

      final memoryStep = tour.getStepForMode(AppFeatureMode.memoryBank);
      expect(memoryStep!.title, contains('Sacred Memory Vault'));
      expect(memoryStep.narrativeStory, contains('permanently preserves'));
      expect(memoryStep.companionLoreDialogue, contains('cherished here'));
      expect(memoryStep.unlockLevel, equals(2));

      // Skip step behavior
      expect(tour.skipStep(memoryStep.id), isTrue);
      final updated = tour.getStepForMode(AppFeatureMode.memoryBank);
      expect(updated!.isSkipped, isTrue);
    });

    // ------------------------------------------------------------------------
    // P86 — Improve app value for users who engage daily versus infrequently
    // ------------------------------------------------------------------------
    test('P86: Dual engagement retention differentiates daily ritualists from casual explorers', () {
      final retention = coordinator.retentionAdapter;

      // Classification
      expect(retention.classifyTier(12), equals(EngagementTier.dailyRitualist));
      expect(retention.classifyTier(3), equals(EngagementTier.casualExplorer));

      // Casual returning user receives guilt-free catch-up digest
      final lastCheckIn = DateTime(2026, 9, 1, 10, 0);
      final returningNow = DateTime(2026, 9, 6, 10, 0); // 5 days away

      final digest = retention.processCheckIn(
        now: returningNow,
        lastCheckIn: lastCheckIn,
      );

      expect(digest.daysAway, equals(5));
      expect(digest.welcomeBackQuote, contains('Welcome back!'));
      expect(digest.summaryHighlights.any((h) => h.contains('zero guilt')), isTrue);
    });

    // ------------------------------------------------------------------------
    // P87 — Expand how the app responds to different user lifestyles and routines
    // ------------------------------------------------------------------------
    test('P87: Lifestyle profile matcher adjusts hours and detects lifestyle patterns', () {
      final matcher = coordinator.lifestyleMatcher;

      // Predefined profile shifts
      matcher.selectProfile(LifestyleProfileType.nightOwl);
      expect(matcher.activeProfile.profileType, equals(LifestyleProfileType.nightOwl));
      expect(matcher.activeProfile.wakeHour, equals(11));
      expect(matcher.activeProfile.hourShift, equals(-4));

      // Night owl diurnal adjustment
      final nightOwlPeriod = coordinator.calendar.resolveDiurnalPeriod(
        DateTime(2026, 9, 10, 9, 0), // 9 AM wall clock
        lifestyleHourShift: matcher.activeProfile.hourShift,
      );
      // Effective hour is 9 - (-4) = 13 % 24 = 13 (afternoon/early waking cycle)
      expect(nightOwlPeriod, equals(DiurnalPeriod.afternoon));

      // Automatic profile inference
      final nightOwlLogs = [23, 0, 1, 2, 23, 1, 14, 15];
      expect(matcher.inferProfileFromActivity(nightOwlLogs), equals(LifestyleProfileType.nightOwl));

      final earlyBirdLogs = [5, 6, 7, 6, 7, 12, 14, 18];
      expect(matcher.inferProfileFromActivity(earlyBirdLogs), equals(LifestyleProfileType.busyProfessional));
    });

    // ------------------------------------------------------------------------
    // P88 — Add more transparent feedback loops to help users understand app actions
    // ------------------------------------------------------------------------
    test('P88: Transparent reasoning records explain autonomous actions and permit overrides', () {
      final bounds = coordinator.boundsController;

      final record = bounds.recordReasonedAction(
        actionType: 'schedule_wind_down_prompt',
        description: 'Suggested wind down reflection at 10 PM',
        triggerRationale: 'Triggered because user reported high fatigue and completed 2 intense study blocks',
        inputSignals: const ['fatigue_score=8', 'study_minutes=120'],
      );

      expect(record.actionType, equals('schedule_wind_down_prompt'));
      expect(record.inputSignals.length, equals(2));
      expect(bounds.auditLog.length, equals(1));

      // User override / revert
      expect(bounds.revertAction(record.id), isTrue);
      expect(bounds.auditLog.first.isReverted, isTrue);
    });

    // ------------------------------------------------------------------------
    // P90 — Add deeper content curation around art, stories, reminders, and routines
    // ------------------------------------------------------------------------
    test('P90: Curated content hub provides multimedia cards and bookmarking', () {
      final hub = coordinator.contentHub;

      expect(hub.deck.length, greaterThanOrEqualTo(4));

      final artCards = hub.filterByType(CuratedContentType.sceneArtIllustration);
      expect(artCards.isNotEmpty, isTrue);
      expect(artCards.first.mediaAssetPathOrUrl, contains('twilight_sakura'));

      final quoteCard = hub.filterByType(CuratedContentType.dailyQuote).first;
      expect(hub.toggleBookmark(quoteCard.id), isTrue);
      expect(hub.bookmarkedCards.length, equals(1));
      expect(hub.bookmarkedCards.first.id, equals(quoteCard.id));
    });

    // ------------------------------------------------------------------------
    // P94 — Improve retention loops around habit streaks, rituals, and personal goals
    // ------------------------------------------------------------------------
    test('P94: Retention loops manage daily ritual quests, streak shields, and personal milestones', () {
      final retention = coordinator.retentionAdapter;

      // Quests progression
      final quest = retention.quests.first;
      expect(quest.isCompleted, isFalse);
      expect(retention.advanceQuest(quest.id), isTrue);
      expect(retention.quests.first.isCompleted, isTrue);

      // Streak shield usage
      retention.streakShieldsAvailable = 1;
      retention.currentStreak = 10;

      final now = DateTime(2026, 10, 15, 12, 0);
      final twoDaysAgo = now.subtract(const Duration(days: 2));

      final digest = retention.processCheckIn(now: now, lastCheckIn: twoDaysAgo);
      expect(digest.streakShieldApplied, isTrue);
      expect(retention.currentStreak, equals(11)); // Protected and incremented
      expect(retention.streakShieldsAvailable, equals(0));

      // Personal goal milestone
      const goal = PersonalGoalMilestone(
        id: 'goal_meditation_100',
        title: 'Complete 100 Mindfulness Minutes',
        targetValue: 100,
        companionPraise: 'You have attained remarkable centered calm!',
      );
      retention.addMilestone(goal);
      expect(retention.advanceMilestone('goal_meditation_100', 100), isTrue);
      expect(retention.milestones.first.isAchieved, isTrue);
    });

    // ------------------------------------------------------------------------
    // Consolidated Coordinator Snapshot Integration
    // ------------------------------------------------------------------------
    test('Consolidated coordinator generates comprehensive daily snapshot', () {
      final snapshot = coordinator.generateDailySnapshot(
        dateTime: DateTime(2026, 10, 18, 14, 0),
        mood: UserMoodState.cheerful,
        activeDaysInLast14Days: 11,
      );

      expect(snapshot.currentPeriod, equals(DiurnalPeriod.afternoon));
      expect(snapshot.engagementTier, equals(EngagementTier.dailyRitualist));
      expect(snapshot.supportedCapabilitiesCount, greaterThan(0));

      final jsonString = snapshot.toJson();
      expect(jsonString, contains('afternoon'));
      expect(jsonString, contains('dailyRitualist'));
    });
  });
}
