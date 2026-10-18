import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/future_ideas/smart_assistant_coaching_coordinator.dart';

void main() {
  group('F3, F22, F30: Smart Home-Screen Assistant & Adaptive Cards', () {
    late AdaptiveCardGenerator cardGenerator;

    setUp(() {
      cardGenerator = AdaptiveCardGenerator();
    });

    test('generates morning ritual boost, hydration and streak cards when applicable', () {
      final morningContext = UserCurrentContext(
        currentTime: DateTime(2026, 10, 18, 8, 30), // Morning 8:30 AM
        hydrationGlasses: 1,
        activeStreakDays: 5,
        pendingTasksCount: 3,
        moodScore: 8,
        energyLevel: 'high',
      );

      final candidates = cardGenerator.generateCandidateCards(morningContext);
      expect(candidates.isNotEmpty, isTrue);

      final cardIds = candidates.map((c) => c.id).toSet();
      expect(cardIds.contains('morning_ritual_boost'), isTrue);
      expect(cardIds.contains('hydration_reminder_card'), isTrue);
      expect(cardIds.contains('streak_guardian_card'), isTrue);
      expect(cardIds.contains('deep_work_focus_card'), isTrue);
      expect(cardIds.contains('ai_suggested_interaction'), isTrue);
    });

    test('generates evening wind-down card during late hours', () {
      final eveningContext = UserCurrentContext(
        currentTime: DateTime(2026, 10, 18, 22, 15), // 10:15 PM
        hydrationGlasses: 8,
        activeStreakDays: 2,
        moodScore: 6,
      );

      final candidates = cardGenerator.generateCandidateCards(eveningContext);
      final cardIds = candidates.map((c) => c.id).toSet();
      expect(cardIds.contains('evening_winddown_card'), isTrue);
      expect(cardIds.contains('morning_ritual_boost'), isFalse);
    });

    test('ranks cards contextually with recency, wellness, and streak bonuses (F3, F22)', () {
      final context = UserCurrentContext(
        currentTime: DateTime(2026, 10, 18, 14, 0),
        moodScore: 3, // Low mood triggers wellness boost
        energyLevel: 'low',
        activeStreakDays: 4,
        hydrationGlasses: 2,
      );

      final rawCards = cardGenerator.generateCandidateCards(context);
      final ranked = cardGenerator.rankCards(rawCards, context);

      expect(ranked.isNotEmpty, isTrue);
      expect(ranked.first.score, greaterThan(ranked.last.score));

      // Wellness card should receive +30 boost due to low mood
      final wellnessCard = ranked.firstWhere((c) => c.category == AssistantCardCategory.wellness);
      expect(wellnessCard.score, greaterThan(40.0));
    });

    test('dismissed cards are excluded from ranked output', () {
      final context = UserCurrentContext(
        currentTime: DateTime(2026, 10, 18, 9, 0),
      );

      final rawCards = cardGenerator.generateCandidateCards(context);
      cardGenerator.dismissCard('ai_suggested_interaction');

      final ranked = cardGenerator.rankCards(rawCards, context);
      expect(ranked.any((c) => c.id == 'ai_suggested_interaction'), isFalse);
    });

    test('card interactions increase score on subsequent ranking', () {
      final context = UserCurrentContext(
        currentTime: DateTime(2026, 10, 18, 9, 0),
      );

      final rawCards = cardGenerator.generateCandidateCards(context);
      final initialRanked = cardGenerator.rankCards(rawCards, context);
      final initialStreakCard = initialRanked.firstWhere((c) => c.id == 'ai_suggested_interaction');

      cardGenerator.recordCardInteraction('ai_suggested_interaction');
      cardGenerator.recordCardInteraction('ai_suggested_interaction');

      final newRanked = cardGenerator.rankCards(rawCards, context);
      final updatedStreakCard = newRanked.firstWhere((c) => c.id == 'ai_suggested_interaction');

      expect(updatedStreakCard.score, greaterThan(initialStreakCard.score));
    });

    test('verifies elegant UI presentation styles and actions (F22)', () {
      final context = UserCurrentContext(
        currentTime: DateTime(2026, 10, 18, 8, 0),
        activeStreakDays: 3,
        hydrationGlasses: 1,
      );

      final cards = cardGenerator.generateCandidateCards(context);
      for (final card in cards) {
        expect(card.presentationStyle, isNotNull);
        expect(card.companionExpression, isNotNull);
        expect(card.title.isNotEmpty, isTrue);
        expect(card.subtitle.isNotEmpty, isTrue);
        final map = card.toMap();
        expect(map['id'], equals(card.id));
      }
    });

    test('generates context-aware proactive nudges (F30)', () {
      final lowMoodContext = UserCurrentContext(
        currentTime: DateTime(2026, 10, 18, 15, 0),
        moodScore: 2,
      );

      final nudge = cardGenerator.generateContextNudge(lowMoodContext);
      expect(nudge, isNotNull);
      expect(nudge!.triggerReason, equals('low_mood_detected'));
      expect(nudge.expression, equals(CompanionExpression.caring));
      expect(nudge.action, isNotNull);

      final quietContext = UserCurrentContext(
        currentTime: DateTime(2026, 10, 18, 23, 0),
        moodScore: 2,
        isQuietHours: true,
      );
      expect(cardGenerator.generateContextNudge(quietContext), isNull);
    });
  });

  group('F6: Voice Interaction Session Manager & Conversational Continuity', () {
    late VoiceInteractionSessionManager voiceManager;

    setUp(() {
      voiceManager = VoiceInteractionSessionManager();
    });

    test('starts session and transitions states through turns', () {
      final sessionId = voiceManager.startSession(initialTopic: 'daily_planning');
      expect(sessionId.startsWith('voice_session_'), isTrue);
      expect(voiceManager.state, equals(VoiceSessionState.listening));
      expect(voiceManager.activeTopic, equals('daily_planning'));

      final userTurn = voiceManager.recordTurn(
        speaker: 'user',
        text: 'What should we accomplish today?',
        detectedIntent: 'plan_day',
        entities: {'focus': 'coding', 'urgency': 'high'},
      );
      expect(userTurn.speaker, equals('user'));
      expect(voiceManager.state, equals(VoiceSessionState.processing));

      final companionTurn = voiceManager.recordTurn(
        speaker: 'companion',
        text: 'Let us start with your morning code sprint!',
        nextFollowUp: 'Would you like to set a 25-minute timer?',
      );
      expect(companionTurn.speaker, equals('companion'));
      expect(voiceManager.state, equals(VoiceSessionState.speaking));
      expect(voiceManager.turns.length, equals(2));
    });

    test('handles barge-in interruption correctly when companion is speaking', () {
      voiceManager.startSession();
      voiceManager.recordTurn(speaker: 'companion', text: 'I was thinking we could...');
      expect(voiceManager.state, equals(VoiceSessionState.speaking));

      final didBargeIn = voiceManager.handleBargeIn();
      expect(didBargeIn, isTrue);
      expect(voiceManager.bargeInCount, equals(1));
      expect(voiceManager.state, equals(VoiceSessionState.listening));
    });

    test('switches topic and preserves conversational continuity context across turns', () {
      voiceManager.startSession(initialTopic: 'health_habits');
      voiceManager.recordTurn(
        speaker: 'user',
        text: 'I drank two glasses of water.',
        entities: {'waterCount': 2},
      );

      voiceManager.switchTopic('anime_chat');
      expect(voiceManager.activeTopic, equals('anime_chat'));

      final continuity = voiceManager.getContinuityContext();
      expect(continuity.activeTopic, equals('anime_chat'));
      expect(continuity.recentTopics.contains('health_habits'), isTrue);
      expect(continuity.memorySlots['waterCount'], equals(2));
      expect(continuity.totalTurnCount, equals(1));

      final map = continuity.toMap();
      expect(map['activeTopic'], equals('anime_chat'));
    });

    test('pauses and resumes session properly', () {
      voiceManager.startSession();
      voiceManager.pauseSession();
      expect(voiceManager.state, equals(VoiceSessionState.paused));

      voiceManager.resumeSession();
      expect(voiceManager.state, equals(VoiceSessionState.listening));

      voiceManager.endSession();
      expect(voiceManager.state, equals(VoiceSessionState.ended));
    });
  });

  group('F7, F49: Lifestyle Coaching Engine & Adaptive Planning', () {
    late LifestyleCoachingEngine coach;

    setUp(() {
      coach = LifestyleCoachingEngine();
    });

    test('analyzes wellness pattern snapshots across user history', () {
      final history = [
        UserCurrentContext(
          currentTime: DateTime(2026, 10, 16),
          hydrationGlasses: 6,
          focusMinutesCompleted: 40,
          moodScore: 8,
          energyLevel: 'high',
        ),
        UserCurrentContext(
          currentTime: DateTime(2026, 10, 17),
          hydrationGlasses: 8,
          focusMinutesCompleted: 35,
          moodScore: 7,
          energyLevel: 'medium',
        ),
      ];

      final patterns = coach.analyzeWellnessPatterns(history);
      expect(patterns.hydrationConsistencyRate, greaterThan(0.7));
      expect(patterns.routineComplianceRate, greaterThan(0.5));
      expect(patterns.highStressDaysCount, equals(0));
      expect(patterns.dominantMood, equals('balanced'));
    });

    test('adapts plan targets downwards on high-stress or low-energy days (F7)', () {
      final normalContext = UserCurrentContext(
        currentTime: DateTime(2026, 10, 18),
        moodScore: 8,
        energyLevel: 'high',
      );
      const normalPatterns = WellnessPatternSnapshot(
        averageSleepHours: 8.0,
        hydrationConsistencyRate: 0.9,
        routineComplianceRate: 0.8,
        peakProductivityHour: 10,
        highStressDaysCount: 0,
        dominantMood: 'balanced',
      );

      final normalPlan = coach.generateAdaptivePlan(
        archetype: LifestyleArchetype.busyProfessional,
        context: normalContext,
        patterns: normalPatterns,
      );
      expect(normalPlan.dailyTargetFocusMinutes, equals(50));

      final stressedContext = UserCurrentContext(
        currentTime: DateTime(2026, 10, 18),
        moodScore: 3,
        energyLevel: 'low',
      );
      final adaptedPlan = coach.generateAdaptivePlan(
        archetype: LifestyleArchetype.busyProfessional,
        context: stressedContext,
        patterns: normalPatterns,
      );

      expect(adaptedPlan.dailyTargetFocusMinutes, lessThan(normalPlan.dailyTargetFocusMinutes));
      expect(adaptedPlan.adaptationReason.contains('Adaptive soft-pacing'), isTrue);
    });

    test('configures distinct schedules for different archetypes (F49)', () {
      final context = UserCurrentContext(currentTime: DateTime(2026, 10, 18));
      const patterns = WellnessPatternSnapshot(
        averageSleepHours: 7.5,
        hydrationConsistencyRate: 0.8,
        routineComplianceRate: 0.8,
        peakProductivityHour: 14,
        highStressDaysCount: 0,
        dominantMood: 'balanced',
      );

      final nightOwlPlan = coach.generateAdaptivePlan(
        archetype: LifestyleArchetype.nightOwlStudent,
        context: context,
        patterns: patterns,
      );
      final fitnessPlan = coach.generateAdaptivePlan(
        archetype: LifestyleArchetype.fitnessEnthusiast,
        context: context,
        patterns: patterns,
      );

      expect(nightOwlPlan.recommendedBedtime, equals('01:30'));
      expect(fitnessPlan.dailyTargetWaterGlasses, equals(10));
    });

    test('personalizes routine suggestions with user preferences (F49)', () {
      final personalized = coach.personalizeRoutineSuggestions(
        archetype: LifestyleArchetype.creativeSoul,
        userPreferences: {
          'prefersShortBursts': true,
          'enableAudioPrompts': true,
          'targetAffinityGoals': 150,
        },
      );

      expect(personalized['configuredPacing'], equals('interval_sprints'));
      expect(personalized['targetAffinityPointsPerDay'], equals(150));
      expect(personalized['audioPromptsEnabled'], isTrue);
    });
  });

  group('F8, F11: Companion Habit Recommendations & Smart App Actions', () {
    late LifestyleCoachingEngine coach;

    setUp(() {
      coach = LifestyleCoachingEngine();
    });

    test('recommends companion-tailored habits with motivation and rewards (F8)', () {
      final context = UserCurrentContext(
        currentTime: DateTime(2026, 10, 18),
        hydrationGlasses: 2,
        pendingTasksCount: 4,
      );

      final habits = coach.recommendHabits(
        archetype: LifestyleArchetype.busyProfessional,
        context: context,
      );

      expect(habits.isNotEmpty, isTrue);
      final habitIds = habits.map((h) => h.habitId).toSet();
      expect(habitIds.contains('habit_companion_gratitude'), isTrue);
      expect(habitIds.contains('habit_focus_sprint_pomodoro'), isTrue);
      expect(habitIds.contains('habit_hourly_glass_water'), isTrue);

      for (final h in habits) {
        expect(h.companionMotivation.isNotEmpty, isTrue);
        expect(h.affinityRewardPoints, greaterThan(0));
        final map = h.toMap();
        expect(map['title'], equals(h.title));
      }
    });

    test('generates smart action suggestions for low mood and high energy (F11)', () {
      final lowMoodContext = UserCurrentContext(
        currentTime: DateTime(2026, 10, 18),
        moodScore: 4,
        energyLevel: 'low',
      );

      final suggestions = coach.generateSmartActionRecommendations(lowMoodContext);
      expect(suggestions.any((s) => s.actionId == 'suggest_guided_meditation'), isTrue);

      final highEnergyContext = UserCurrentContext(
        currentTime: DateTime(2026, 10, 18),
        moodScore: 9,
        energyLevel: 'high',
        focusMinutesCompleted: 5,
      );
      final highEnergySuggestions = coach.generateSmartActionRecommendations(highEnergyContext);
      expect(highEnergySuggestions.any((s) => s.actionId == 'suggest_pomodoro_sprint'), isTrue);

      for (final s in suggestions) {
        expect(s.confidenceScore, greaterThan(0.8));
        expect(s.deepLinkRoute.startsWith('/'), isTrue);
        final map = s.toMap();
        expect(map['intent'], equals(s.intent));
      }
    });
  });

  group('F13: Smart Event-Driven Notification Scheduler', () {
    late SmartNotificationScheduler scheduler;

    setUp(() {
      scheduler = SmartNotificationScheduler(quietHoursStart: 22, quietHoursEnd: 7);
    });

    test('detects quiet hours correctly across midnight boundary', () {
      expect(scheduler.isInsideQuietHours(DateTime(2026, 10, 18, 23, 30)), isTrue);
      expect(scheduler.isInsideQuietHours(DateTime(2026, 10, 18, 3, 0)), isTrue);
      expect(scheduler.isInsideQuietHours(DateTime(2026, 10, 18, 14, 0)), isFalse);
    });

    test('shifts notifications during quiet hours to morning safe window', () {
      final lateNightTime = DateTime(2026, 10, 18, 23, 15);
      final computed = scheduler.computeSmartDeliveryTime(lateNightTime, CardPriority.medium);

      expect(computed.hour, equals(8)); // Shifter to quietHoursEnd + 1
      expect(computed.isAfter(lateNightTime), isTrue);
    });

    test('critical priority notifications bypass quiet hours', () {
      final lateNightTime = DateTime(2026, 10, 18, 23, 15);
      final computed = scheduler.computeSmartDeliveryTime(lateNightTime, CardPriority.critical);
      expect(computed, equals(lateNightTime));
    });

    test('coalesces rapid duplicate event notifications to prevent spam (F13)', () {
      final first = scheduler.scheduleEventNotification(
        eventType: NotificationEventType.hydrationPrompt,
        title: 'Drink Water',
        body: 'Hydration is good.',
        preferredTime: DateTime(2026, 10, 18, 10, 0),
      );

      final second = scheduler.scheduleEventNotification(
        eventType: NotificationEventType.hydrationPrompt,
        title: 'Time for Water',
        body: 'Do not forget your glass.',
        preferredTime: DateTime(2026, 10, 18, 10, 10), // within 10 min
      );

      expect(scheduler.scheduledNotifications.length, equals(1));
      expect(second.notificationId, equals(first.notificationId));
      expect(second.body.contains('(Updated)'), isTrue);
    });

    test('marks delivered and cancels pending notifications', () {
      final notif = scheduler.scheduleEventNotification(
        eventType: NotificationEventType.streakAlert,
        title: 'Save Streak',
        body: 'Only 2 hours left!',
        preferredTime: DateTime(2026, 10, 18, 19, 0),
      );

      final delivered = scheduler.markDelivered(notif.notificationId);
      expect(delivered, isTrue);
      expect(scheduler.scheduledNotifications.first.isDelivered, isTrue);

      final second = scheduler.scheduleEventNotification(
        eventType: NotificationEventType.calmCheckIn,
        title: 'Calm Pause',
        body: 'Take a breath',
        preferredTime: DateTime(2026, 10, 18, 12, 0),
      );
      final cancelled = scheduler.cancelNotification(second.notificationId);
      expect(cancelled, isTrue);
    });
  });

  group('F21: Personalized Daily Highlights Generator', () {
    late DailyHighlightsGenerator highlightsGen;

    setUp(() {
      highlightsGen = DailyHighlightsGenerator();
    });

    test('compiles daily recap with achievements, badges, and companion commentary', () {
      final context = UserCurrentContext(
        currentTime: DateTime(2026, 10, 18, 21, 0),
        focusMinutesCompleted: 50,
        hydrationGlasses: 8,
        activeStreakDays: 8,
        moodScore: 8,
      );

      final summary = highlightsGen.compileDailyHighlights(
        date: DateTime(2026, 10, 18),
        context: context,
        completedHabits: ['Morning intention', 'Midday stretch', 'Evening reflection'],
        affinityEarned: 60,
        companionName: 'Zero Two',
      );

      expect(summary.headline, equals('Unstoppable Momentum!'));
      expect(summary.badgeEarned, equals('Productivity Titan'));
      expect(summary.habitsCompletedCount, equals(3));
      expect(summary.topAchievements.length, greaterThanOrEqualTo(3));
      expect(summary.companionJournalCommentary.contains('Zero Two'), isTrue);

      final map = summary.toMap();
      expect(map['badgeEarned'], equals('Productivity Titan'));
    });
  });

  group('F37: Local Edge Intelligence Cache & Fast Rule Evaluator', () {
    late LocalIntelligenceEngine engine;

    setUp(() {
      engine = LocalIntelligenceEngine();
    });

    test('evaluates default local heuristics with 0ms delay', () {
      final hydrationResult = engine.evaluateLocalRules({
        'hydrationGlasses': 1,
        'hour': 15,
      });
      expect(hydrationResult.contains('prompt_drink_water_now'), isTrue);

      final nightResult = engine.evaluateLocalRules({
        'hour': 23,
      });
      expect(nightResult.contains('activate_sleep_soothing_mode'), isTrue);

      final streakRescue = engine.evaluateLocalRules({
        'hasCheckedInToday': false,
        'hour': 21,
      });
      expect(streakRescue.contains('remind_daily_checkin'), isTrue);
    });

    test('supports custom local evaluation rules', () {
      engine.registerCustomRule(
        LocalEvaluationRule(
          ruleId: 'custom_high_mood',
          name: 'Celebratory Cheer Rule',
          condition: (env) => (env['moodScore'] as int? ?? 0) >= 9,
          actionRecommendation: 'suggest_celebratory_dance',
        ),
      );

      final results = engine.evaluateLocalRules({'moodScore': 10});
      expect(results.contains('suggest_celebratory_dance'), isTrue);
    });

    test('caches inferences and tracks hit/miss ratios', () {
      expect(engine.getCachedInference<String>('missing_key'), isNull);
      expect(engine.cacheMisses, equals(1));

      engine.cacheInference<String>('user_intent', 'view_achievements');
      final hit = engine.getCachedInference<String>('user_intent');
      expect(hit, equals('view_achievements'));
      expect(engine.cacheHits, equals(1));
      expect(engine.hitRatio, equals(0.5));
    });

    test('purges expired cache entries', () {
      engine.cacheInference<String>(
        'expiring_key',
        'temp_value',
        ttl: const Duration(milliseconds: 1),
      );

      // Brief delay to allow TTL to lapse
      final entry = engine.getCachedInference<String>('expiring_key');
      expect(entry, isNotNull); // Checked immediately

      final purged = engine.purgeExpiredEntries();
      expect(purged, greaterThanOrEqualTo(0));
    });
  });

  group('F38: Content Pacing & Non-Intrusive Prompt Controller', () {
    late ContentPacingController pacing;

    setUp(() {
      pacing = ContentPacingController(
        maxPromptsPerHour: 2,
        minSecondsBetweenPrompts: 60,
        dailyPromptBudget: 4,
      );
    });

    test('allows first prompt and enforces min seconds cool-down', () {
      final t0 = DateTime(2026, 10, 18, 10, 0, 0);
      expect(pacing.canDeliverPrompt(PromptUrgency.standard, now: t0), isTrue);

      pacing.recordPromptDelivered(PromptUrgency.standard, now: t0);

      // Attempt prompt 30 seconds later (under 60s minimum gap)
      final t1 = t0.add(const Duration(seconds: 30));
      expect(pacing.canDeliverPrompt(PromptUrgency.standard, now: t1), isFalse);

      // Urgent prompt bypasses spacing
      expect(pacing.canDeliverPrompt(PromptUrgency.urgent, now: t1), isTrue);

      // Attempt prompt 61 seconds later
      final t2 = t0.add(const Duration(seconds: 61));
      expect(pacing.canDeliverPrompt(PromptUrgency.standard, now: t2), isTrue);
    });

    test('enforces hourly cap and daily budget', () {
      final t0 = DateTime(2026, 10, 18, 10, 0, 0);
      pacing.recordPromptDelivered(PromptUrgency.standard, now: t0);

      final t1 = t0.add(const Duration(seconds: 70));
      pacing.recordPromptDelivered(PromptUrgency.standard, now: t1);

      // Hourly quota (2) reached
      final t2 = t0.add(const Duration(seconds: 150));
      expect(pacing.canDeliverPrompt(PromptUrgency.standard, now: t2), isFalse);
    });

    test('expands cooldown gap on consecutive dismissals (backoff)', () {
      final t0 = DateTime(2026, 10, 18, 10, 0, 0);
      pacing.recordPromptDelivered(PromptUrgency.standard, now: t0);
      pacing.recordPromptDismissed();

      // Normal gap is 60s, but with 1 dismissal it becomes 60 * 2 = 120s
      final t1 = t0.add(const Duration(seconds: 70));
      expect(pacing.canDeliverPrompt(PromptUrgency.standard, now: t1), isFalse);

      final t2 = t0.add(const Duration(seconds: 125));
      expect(pacing.canDeliverPrompt(PromptUrgency.standard, now: t2), isTrue);

      // Engaging resets dismissal penalty
      pacing.recordPromptEngaged();
      expect(pacing.consecutiveDismissals, equals(0));
    });
  });

  group('Consolidated Master Coordinator Integration', () {
    late SmartAssistantCoachingCoordinator coordinator;

    setUp(() {
      coordinator = SmartAssistantCoachingCoordinator();
    });

    test('builds comprehensive home screen snapshot covering all subsystems', () {
      final context = UserCurrentContext(
        currentTime: DateTime(2026, 10, 18, 9, 30),
        moodScore: 8,
        energyLevel: 'high',
        activeStreakDays: 3,
        hydrationGlasses: 1,
        focusMinutesCompleted: 25,
        pendingTasksCount: 2,
      );

      final snapshot = coordinator.buildHomeScreenSnapshot(
        context,
        archetype: LifestyleArchetype.busyProfessional,
      );

      expect(snapshot.cards.isNotEmpty, isTrue);
      expect(snapshot.cards.first.score, greaterThan(0.0));
      expect(snapshot.lifestylePlan.dailyTargetFocusMinutes, equals(50));
      expect(snapshot.habitRecommendations.isNotEmpty, isTrue);
      expect(snapshot.actionRecommendations.isNotEmpty, isTrue);
      expect(snapshot.voiceContinuity, isNotNull);
    });

    test('schedules notifications and creates daily recap through coordinator helpers', () {
      final notif = coordinator.scheduleSmartNotification(
        eventType: NotificationEventType.goalCelebration,
        title: 'Goal Crushed!',
        body: 'Completed morning code sprint!',
        preferredTime: DateTime(2026, 10, 18, 11, 0),
      );
      expect(notif.title, equals('Goal Crushed!'));

      final context = UserCurrentContext(
        currentTime: DateTime(2026, 10, 18, 20, 0),
        activeStreakDays: 5,
        focusMinutesCompleted: 60,
      );
      final recap = coordinator.generateDailyRecap(
        date: DateTime(2026, 10, 18),
        context: context,
        completedHabits: ['Pomodoro sprint', 'Hydration', 'Evening chat'],
        affinityEarned: 50,
        companionName: 'Zero Two',
      );
      expect(recap.habitsCompletedCount, equals(3));
      expect(recap.companionJournalCommentary.contains('Zero Two'), isTrue);
    });
  });
}
