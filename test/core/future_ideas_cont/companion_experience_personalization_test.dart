import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/future_ideas_cont/companion_experience_personalization_coordinator.dart';

void main() {
  group('Stream F-Cont-A: Companion Experience Personalization Tests', () {
    late CompanionExperiencePersonalizationCoordinator coordinator;

    setUp(() {
      coordinator = CompanionExperiencePersonalizationCoordinator();
    });

    test('F51: Feature discovery through onboarding cards and guided tours', () {
      final orchestrator = coordinator.discoveryTourOrchestrator;

      final card1 = DiscoveryCard(
        cardId: 'card_welcome',
        title: 'Meet Zero Two',
        description: 'Explore the companion sanctuary and say hello.',
        category: FeatureCategory.chatAndAi,
        targetRoute: '/companion_sanctuary',
        priority: 50,
      );

      final card2 = DiscoveryCard(
        cardId: 'card_habits',
        title: 'Daily Rhythms',
        description: 'Set your morning and evening focus routines.',
        category: FeatureCategory.habitsAndRoutines,
        targetRoute: '/habits',
        priority: 30,
      );

      orchestrator.registerDiscoveryCard(card1);
      orchestrator.registerDiscoveryCard(card2);

      expect(orchestrator.allCards.length, 2);
      final active = orchestrator.getActiveCards();
      expect(active.length, 2);
      expect(active.first.cardId, 'card_welcome'); // higher priority first

      // Dismiss card
      orchestrator.dismissCard('card_welcome');
      expect(card1.isDismissed, isTrue);
      expect(orchestrator.getActiveCards().length, 1);

      // Guided Tour
      final tour = GuidedTour(
        tourId: 'tour_sanctuary',
        title: 'Sanctuary Walkthrough',
        category: FeatureCategory.chatAndAi,
        steps: const [
          TourStep(
            stepId: 'step_avatar',
            title: 'Your Companion',
            content: 'Tap Zero Two to view her expressions.',
            targetWidgetKey: 'companion_avatar_key',
            tooltipPosition: TooltipPosition.bottom,
          ),
          TourStep(
            stepId: 'step_mic',
            title: 'Voice Interaction',
            content: 'Press and hold to speak.',
            targetWidgetKey: 'mic_button_key',
            tooltipPosition: TooltipPosition.top,
            requiresActionToAdvance: true,
            advanceActionName: 'hold_mic',
          ),
        ],
        rewardBadgeId: 'badge_tour_sanctuary_master',
      );

      orchestrator.registerTour(tour);
      final started = orchestrator.startTour('tour_sanctuary');
      expect(started, isNotNull);
      expect(tour.currentStepIndex, 0);
      expect(tour.currentStep?.stepId, 'step_avatar');

      // Advance step 1 (no required action)
      final advancedStep1 = orchestrator.advanceTourStep('tour_sanctuary');
      expect(advancedStep1, isTrue);
      expect(tour.currentStepIndex, 1);
      expect(tour.currentStep?.stepId, 'step_mic');

      // Attempt advance without required action -> fails
      final failAdvance = orchestrator.advanceTourStep('tour_sanctuary');
      expect(failAdvance, isFalse);

      // Advance with correct action -> succeeds and completes tour
      final succeedAdvance = orchestrator.advanceTourStep(
        'tour_sanctuary',
        performedAction: 'hold_mic',
      );
      expect(succeedAdvance, isTrue);
      expect(tour.isCompleted, isTrue);
      expect(tour.progress, 1.0);
    });

    test('F52: Personalized system prompts that match user preferences and persona', () {
      const persona = CompanionPersonaStyle(
        warmthLevel: 0.95,
        humorLevel: 0.75,
        verbosity: PromptVerbosity.expressive,
        honorific: HonorificStyle.affectionateSenpai,
        allowSlang: true,
        personaToneKeywords: ['devoted', 'witty', 'reassuring'],
      );

      const userProfile = UserPreferenceProfile(
        userId: 'user_hiro_01',
        preferredNickname: 'Hiro',
        favoriteTopics: ['stargazing', 'robotic mechanics', 'poetry'],
        topicsToAvoid: ['abandonment', 'cold silence'],
        userGoalSummary: 'Building an unbreakable bond of trust and courage.',
        prefersDirectAdvice: true,
      );

      final promptGenerator = coordinator.systemPromptGenerator;
      final prompt = promptGenerator.generateSystemPrompt(
        persona: persona,
        userProfile: userProfile,
        relationshipTier: 'Soulbound Companion',
        companionCurrentMood: 'tender_sparkle',
        relevantMemorySnippets: [
          'Hiro bought a red horn hairpin yesterday.',
          'Hiro prefers hot sweet tea during night study sessions.',
        ],
      );

      expect(prompt, contains('Zero Two'));
      expect(prompt, contains('Hiro'));
      expect(prompt, contains('Senpai or Darling'));
      expect(prompt, contains('Soulbound Companion'));
      expect(prompt, contains('stargazing, robotic mechanics, poetry'));
      expect(prompt, contains('abandonment, cold silence'));
      expect(prompt, contains('red horn hairpin'));
      expect(prompt, contains('Direct, actionable suggestions'));
      expect(prompt, contains('PRIVACY & SAFETY GUARD'));
    });

    test('F53: Companion memory recall with vector/keyword blend and recency scoring', () {
      final memoryEngine = coordinator.memoryEngine;

      final mem1 = CompanionMemoryRecord(
        memoryId: 'mem_favorite_food',
        userId: 'user_101',
        content: 'Hiro loves sweet honey drizzled over pancakes for breakfast.',
        keywords: ['honey', 'pancakes', 'breakfast', 'sweets'],
        embedding: [0.9, 0.1, 0.0, 0.3],
        timestamp: DateTime.now().subtract(const Duration(hours: 1)),
        emotionalValence: 0.8,
        importanceScore: 0.9,
      );

      final mem2 = CompanionMemoryRecord(
        memoryId: 'mem_study_struggles',
        userId: 'user_101',
        content: 'Hiro felt stressed about the upcoming calculus midterm exam.',
        keywords: ['calculus', 'exam', 'midterm', 'stress', 'study'],
        embedding: [0.1, 0.8, 0.7, 0.2],
        timestamp: DateTime.now().subtract(const Duration(days: 10)),
        emotionalValence: -0.4,
        importanceScore: 0.85,
      );

      final mem3 = CompanionMemoryRecord(
        memoryId: 'mem_other_user',
        userId: 'user_999',
        content: 'Different user memory entirely.',
        keywords: ['unrelated'],
        embedding: [0.0, 0.0, 0.0, 1.0],
      );

      memoryEngine.addMemory(mem1);
      memoryEngine.addMemory(mem2);
      memoryEngine.addMemory(mem3);

      expect(memoryEngine.allMemories.length, 3);

      // Recall query matching pancakes and breakfast
      final results = memoryEngine.recallMemories(
        userId: 'user_101',
        query: 'What does Hiro like for breakfast pancakes?',
        queryVector: [0.85, 0.15, 0.0, 0.25],
        topK: 2,
      );

      expect(results.isNotEmpty, isTrue);
      expect(results.first.memory.memoryId, 'mem_favorite_food');
      expect(results.first.vectorSimilarity, greaterThan(0.9));
      expect(results.first.keywordScore, greaterThan(0.0));
      expect(results.first.memory.accessCount, 1);
    });

    test('F55: Interactive narrative reward scenes and milestone celebrations', () {
      final rewardEngine = coordinator.narrativeRewardEngine;

      final scene = NarrativeRewardScene(
        sceneId: 'scene_milestone_100_days',
        milestoneTitle: '100 Days of Shared Horizons',
        narrativePrologue:
            'The night sky glimmers above the balcony as Zero Two stands close.',
        particleEffect: ParticleBurstType.goldenStarlightShower,
        completionBadgeId: 'badge_centennial_bond',
        choices: const [
          NarrativeSceneChoice(
            choiceId: 'choice_embrace',
            userPrompt: 'Gently take her hand under the stars.',
            companionReaction:
                'Her eyes light up with tears of joy. "I never want this journey to end."',
            affectionDelta: 25,
            unlockedBonusTitle: 'Keeper of the Centennial Star',
          ),
          NarrativeSceneChoice(
            choiceId: 'choice_toast',
            userPrompt: 'Raise sweet drinks in celebration.',
            companionReaction:
                'She clinks glasses with a radiant grin. "To a thousand more days!"',
            affectionDelta: 20,
            unlockedBonusTitle: 'Festive Soulmate',
          ),
        ],
      );

      rewardEngine.registerScene(scene);
      expect(rewardEngine.registeredScenes.length, 1);

      final resolved = rewardEngine.resolveChoice(
        sceneId: 'scene_milestone_100_days',
        choiceId: 'choice_embrace',
      );

      expect(resolved, isNotNull);
      expect(resolved!.choiceId, 'choice_embrace');
      expect(scene.isCompleted, isTrue);
      expect(rewardEngine.totalAffectionPoints, 25);
      expect(rewardEngine.unlockedBadges.contains('badge_centennial_bond'), isTrue);
      expect(rewardEngine.unlockedTitles.contains('Keeper of the Centennial Star'), isTrue);
    });

    test('F58: Archetype feature branching and lifestyle routing', () {
      final router = coordinator.archetypeBranchingRouter;

      final studentProfile =
          router.resolveProfileForArchetype(UserArchetype.scholarStudent);
      expect(studentProfile.defaultLandingRoute, '/study_hub');
      expect(studentProfile.prioritizedWidgetKeys, contains('study_timer_widget'));

      final achieverProfile =
          router.resolveProfileForArchetype(UserArchetype.achieverProductivity);
      expect(achieverProfile.defaultLandingRoute, '/productivity_dashboard');
      expect(achieverProfile.prioritizedWidgetKeys, contains('streak_counter_widget'));

      final storyProfile =
          router.resolveProfileForArchetype(UserArchetype.storyEnthusiast);
      expect(storyProfile.defaultLandingRoute, '/story_sanctuary');

      final mindfulProfile =
          router.resolveProfileForArchetype(UserArchetype.mindfulZen);
      expect(mindfulProfile.defaultLandingRoute, '/mindfulness_garden');

      final greeting =
          router.getArchetypeGreeting(UserArchetype.creativeExplorer, 'Hiro');
      expect(greeting, contains('Hiro'));
      expect(greeting, contains('canvas of our world'));
    });

    test('F60: Accessibility improvements across key user journeys', () {
      final a11y = coordinator.accessibilityAdapter;

      // Minimum touch target enforcement
      const smallDimension = 32.0;
      final compliantDimension =
          a11y.enforceMinimumTargetDimension(smallDimension);
      expect(compliantDimension, 48.0);

      // Contrast ratio calculation
      final contrast =
          UserJourneyAccessibilityAdapter.calculateContrastRatio(0.95, 0.05);
      expect(contrast, greaterThan(4.5)); // Passes WCAG AA

      // Screen reader announcements
      final announcement = a11y.generateSemanticsAnnouncement(
        stepTitle: 'Voice Input Button',
        roleDescription: 'Interactive button',
        hint: 'record voice message for Zero Two',
      );
      expect(announcement, contains('Voice Input Button. Interactive button.'));
      expect(announcement, contains('Double tap to record voice message'));

      // Journey Audit
      final audit = a11y.auditJourney(
        journeyName: 'Home Screen Onboarding',
        touchTargetSizes: [48.0, 52.0, 48.0],
        foregroundLuminance: 0.9,
        backgroundLuminance: 0.1,
        hasSemanticLabels: true,
      );

      expect(audit.isFullyCompliant, isTrue);
      expect(audit.remediationSuggestions, isEmpty);

      // Audit with failure
      final failingAudit = a11y.auditJourney(
        journeyName: 'Sub-menu with tiny icons',
        touchTargetSizes: [24.0, 48.0],
        foregroundLuminance: 0.4,
        backgroundLuminance: 0.35,
        hasSemanticLabels: false,
      );
      expect(failingAudit.isFullyCompliant, isFalse);
      expect(failingAudit.remediationSuggestions.length, 3);
    });

    test('F63: User-generated custom scenes and mood states manager', () {
      final manager = coordinator.customSceneMoodManager;

      const scene = CustomSceneDefinition(
        sceneId: 'custom_lake_sunset',
        title: 'Twilight Lakeside Haven',
        creatorUserId: 'user_hiro_01',
        lighting: AmbientLightingPreset.sunsetGaze,
        backgroundHexColor: '#FF7E5F',
        ambientAudioTrackName: 'gentle_water_waves.mp3',
        companionPoseId: 'pose_sitting_together',
        initialGreeting: 'Look how the golden light reflects off the water...',
      );

      const mood = UserDefinedMoodState(
        moodId: 'mood_dreamy_nostalgia',
        name: 'Dreamy Nostalgia',
        emoji: '🌅',
        valence: 0.65,
        arousal: 0.35,
        companionResponseDirective:
            'Speak in gentle poetic prose, reminiscing on warm past memories.',
        suggestedActivityRoute: '/music/nostalgia_playlist',
      );

      manager.saveScene(scene);
      manager.saveMoodState(mood);

      expect(manager.allScenes.length, 1);
      expect(manager.allMoods.length, 1);

      expect(manager.activateScene('custom_lake_sunset'), isTrue);
      expect(manager.activeScene?.title, 'Twilight Lakeside Haven');

      expect(manager.activateMood('mood_dreamy_nostalgia'), isTrue);
      expect(manager.activeMood?.name, 'Dreamy Nostalgia');

      // Export & Import verification
      final rawJson = manager.exportCustomContentToJson();
      final freshManager = CustomSceneMoodManager();
      freshManager.importCustomContentFromJson(rawJson);

      expect(freshManager.allScenes.length, 1);
      expect(freshManager.allMoods.length, 1);
      expect(freshManager.allScenes.first.title, 'Twilight Lakeside Haven');
    });

    test('F66: Local visual personalization for themes, wallpapers, and particles', () {
      final visual = coordinator.visualPersonalizationEngine;

      const customTheme = VisualThemePalette(
        themeId: 'sakura_blossom_theme',
        displayName: 'Sakura Blossom',
        primaryHex: '#FFB7C5',
        accentHex: '#FF69B4',
        backgroundHex: '#1A0B12',
        cardSurfaceHex: '#2B131E',
        isDark: true,
      );

      const customWallpaper = WallpaperConfig(
        wallpaperId: 'wall_tokyo_night',
        imagePath: 'assets/images/wallpapers/tokyo_night.png',
        blurIntensity: 0.2,
        dimmingOpacity: 0.3,
        parallaxDepth: 0.7,
      );

      visual.setTheme(customTheme);
      visual.setWallpaper(customWallpaper);
      visual.setParticleStyle(ParticleEffectStyle.starlightSparkles);
      visual.setHapticFeedback(HapticFeedbackLevel.punchy);

      expect(visual.activePalette.themeId, 'sakura_blossom_theme');
      expect(visual.activeWallpaper.imagePath, contains('tokyo_night.png'));
      expect(visual.activeParticleStyle, ParticleEffectStyle.starlightSparkles);
      expect(visual.hapticFeedback, HapticFeedbackLevel.punchy);
    });

    test('F69: Exploratory flows for new app features and categories', () {
      final orchestrator = coordinator.discoveryTourOrchestrator;

      final hub = ExploratoryCategoryHub(
        categoryId: 'hub_ai_lab',
        title: 'Companion AI Lab',
        description: 'Experiment with neural voice, dreamscapes, and memories.',
        category: FeatureCategory.chatAndAi,
        currentStage: ExploratoryStage.teaser,
        totalMissionsRequiredForMastery: 3,
      );

      orchestrator.registerCategoryHub(hub);
      expect(orchestrator.allHubs.length, 1);
      expect(hub.currentStage, ExploratoryStage.teaser);

      // Advance mission 1 -> sandbox
      orchestrator.advanceCategoryStage('hub_ai_lab', 'mission_voice_tuning');
      expect(hub.currentStage, ExploratoryStage.sandboxPreview);
      expect(hub.completedMissions.length, 1);

      // Advance mission 2 -> guided mission
      orchestrator.advanceCategoryStage('hub_ai_lab', 'mission_dreamscape_prompt');
      expect(hub.currentStage, ExploratoryStage.guidedMission);

      // Advance mission 3 -> mastery
      orchestrator.advanceCategoryStage('hub_ai_lab', 'mission_memory_linking');
      expect(hub.currentStage, ExploratoryStage.mastery);
      expect(hub.isMastered, isTrue);
      expect(hub.masteryProgress, 1.0);
    });

    test('F70: Behavior modeling across circadian rhythms, time, and fatigue', () {
      final modeler = coordinator.circadianBehaviorModeler;

      // Time of day phase resolution
      final morning = DateTime(2026, 10, 18, 10, 30);
      expect(modeler.resolvePhase(morning), CircadianPhase.morningFocus);

      final evening = DateTime(2026, 10, 18, 20, 15);
      expect(modeler.resolvePhase(evening), CircadianPhase.eveningWindDown);

      final lateNight = DateTime(2026, 10, 18, 2, 0);
      expect(modeler.resolvePhase(lateNight), CircadianPhase.lateNightSanctuary);

      // Fatigue calculation
      final lowFatigue = modeler.computeFatigueScore(
        continuousSessionMinutes: 15,
        sessionsTodayCount: 2,
        currentPhase: CircadianPhase.morningFocus,
      );
      expect(lowFatigue, lessThan(0.35));

      final highFatigue = modeler.computeFatigueScore(
        continuousSessionMinutes: 90,
        sessionsTodayCount: 8,
        currentPhase: CircadianPhase.lateNightSanctuary,
      );
      expect(highFatigue, greaterThan(0.75));

      // Companion Proactivity Recommendation
      final morningProactivity = modeler.recommendProactivity(
        phase: CircadianPhase.morningFocus,
        fatigueScore: lowFatigue,
      );
      expect(morningProactivity, CompanionProactivityLevel.activeMotivator);

      final exhaustedProactivity = modeler.recommendProactivity(
        phase: CircadianPhase.lateNightSanctuary,
        fatigueScore: highFatigue,
      );
      expect(exhaustedProactivity, CompanionProactivityLevel.unobtrusiveBackground);
    });

    test('F72: In-app summaries and recaps for users', () {
      final memoryEngine = coordinator.memoryEngine;

      final now = DateTime(2026, 10, 18, 12, 0);
      memoryEngine.addMemory(CompanionMemoryRecord(
        memoryId: 'm1',
        userId: 'user_recap_test',
        content: 'Achieved 7-day morning meditation streak together.',
        keywords: ['meditation', 'streak', 'mindfulness'],
        timestamp: now.subtract(const Duration(days: 3)),
        emotionalValence: 0.9,
      ));

      memoryEngine.addMemory(CompanionMemoryRecord(
        memoryId: 'm2',
        userId: 'user_recap_test',
        content: 'Explored new ambient forest rain soundtrack.',
        keywords: ['soundtrack', 'rain', 'relaxation'],
        timestamp: now.subtract(const Duration(days: 1)),
        emotionalValence: 0.7,
      ));

      final recap = memoryEngine.generateUserRecap(
        userId: 'user_recap_test',
        startDate: now.subtract(const Duration(days: 7)),
        endDate: now,
        keyMilestones: ['7-Day Meditation Streak', 'Lofi Explorer'],
      );

      expect(recap.userId, 'user_recap_test');
      expect(recap.totalInteractions, 2);
      expect(recap.avgEmotionalValence, greaterThan(0.7));
      expect(recap.topThemes, contains('meditation'));
      expect(recap.narrativeSummary, contains('logged 2 meaningful moments'));
      expect(recap.shareableCardData['headline'], 'Companion Journey Recap');
    });

    test('F76: Privacy-preserving personalization controls and sensitive data scrubbing', () {
      final privacyGuard = coordinator.privacyGuard;

      // Scrubbing sensitive PII text
      const rawSensitiveInput =
          'Contact me at hiro_02@darlingmail.com or call +1-555-123-4567, credit card 4111 2222 3333 4444.';
      final scrubbed = privacyGuard.redactSensitiveText(rawSensitiveInput);

      expect(scrubbed, isNot(contains('hiro_02@darlingmail.com')));
      expect(scrubbed, contains('[REDACTED_EMAIL]'));
      expect(scrubbed, isNot(contains('555-123-4567')));
      expect(scrubbed, contains('[REDACTED_PHONE]'));
      expect(scrubbed, isNot(contains('4111 2222 3333 4444')));
      expect(scrubbed, contains('[REDACTED_CARD]'));

      // Consent settings checks
      expect(privacyGuard.canStoreMemory(MemoryPrivacyTier.general), isTrue);

      privacyGuard.updateSettings(
        privacyGuard.settings.copyWith(allowMemoryRecall: false),
      );
      expect(privacyGuard.canStoreMemory(MemoryPrivacyTier.general), isFalse);

      // Memory Purge by User
      final memoryEngine = coordinator.memoryEngine;
      memoryEngine.addMemory(CompanionMemoryRecord(
        memoryId: 'mem_to_purge',
        userId: 'purge_user',
        content: 'Confidential secret memory.',
        keywords: ['secret'],
        privacyTier: MemoryPrivacyTier.confidential,
      ));
      expect(memoryEngine.allMemories.any((m) => m.userId == 'purge_user'), isTrue);

      memoryEngine.purgeUserMemories('purge_user');
      expect(memoryEngine.allMemories.any((m) => m.userId == 'purge_user'), isFalse);
    });

    test('F77: Cross-feature prompts and user guidance in the app', () {
      final orchestrator = coordinator.discoveryTourOrchestrator;

      final nudge = CrossFeatureNudge(
        nudgeId: 'nudge_chat_to_focus',
        triggerFeature: 'chat',
        targetFeature: 'focus_timer',
        promptHeadline: 'Ready to study with Zero Two?',
        promptBody: 'Let’s start a 25-minute focus session together!',
        deepLinkRoute: '/timer/focus',
        cooldownMinutes: 30,
      );

      orchestrator.registerNudge(nudge);

      final now = DateTime(2026, 10, 18, 14, 0);

      // Low fatigue -> triggers nudge
      final triggered = orchestrator.evaluateCrossFeatureNudge(
        activeFeature: 'chat',
        now: now,
        userFatigueScore: 0.2,
      );

      expect(triggered, isNotNull);
      expect(triggered!.nudgeId, 'nudge_chat_to_focus');
      expect(nudge.triggerCount, 1);

      // Immediate subsequent call within cooldown -> returns null
      final cooldownBlocked = orchestrator.evaluateCrossFeatureNudge(
        activeFeature: 'chat',
        now: now.add(const Duration(minutes: 10)),
        userFatigueScore: 0.2,
      );
      expect(cooldownBlocked, null);

      // High fatigue (>0.7) -> suppresses nudge even after cooldown
      final fatigueSuppressed = orchestrator.evaluateCrossFeatureNudge(
        activeFeature: 'chat',
        now: now.add(const Duration(minutes: 45)),
        userFatigueScore: 0.85,
      );
      expect(fatigueSuppressed, null);
    });

    test('F78: Transitions between assistant activities and app actions', () {
      final router = coordinator.assistantTransitionRouter;

      // Intent parsing from conversational dialogue
      final focusIntent = router.parseIntent('Zero Two, let us start a pomodoro focus session!');
      expect(focusIntent, isNotNull);
      expect(focusIntent!.intentType, 'start_focus_timer');
      expect(focusIntent.destinationRoute, '/timer/focus');

      final journalIntent = router.parseIntent('I want to write my thoughts in my diary journal.');
      expect(journalIntent, isNotNull);
      expect(journalIntent!.intentType, 'open_journal');

      // State machine for handoff
      final transitionId = router.initiateTransition(focusIntent);
      expect(router.getTransitionState(transitionId), TransitionHandoffState.pendingConfirmation);

      router.updateTransitionStatus(transitionId, TransitionHandoffState.transitioning);
      expect(router.getTransitionState(transitionId), TransitionHandoffState.transitioning);

      router.updateTransitionStatus(transitionId, TransitionHandoffState.actionActive);
      expect(router.getTransitionState(transitionId), TransitionHandoffState.actionActive);

      router.updateTransitionStatus(transitionId, TransitionHandoffState.completed);
      expect(router.getTransitionState(transitionId), TransitionHandoffState.completed);
    });

    test('F79: Emotional companion event mapping across app events', () {
      final eventMapper = coordinator.emotionalEventMapper;

      final joyState = eventMapper.mapEventToEmotion(AppCompanionEventType.milestoneAchieved);
      expect(joyState.primaryEmotion, 'radiant_joy');
      expect(joyState.intensity, greaterThan(0.9));
      expect(joyState.dialogueResponse, contains('Darling'));

      final compassionState = eventMapper.mapEventToEmotion(AppCompanionEventType.streakBroken);
      expect(compassionState.primaryEmotion, 'gentle_compassion');
      expect(compassionState.voiceToneModifier, 'soft_whisper');

      final vulnerabilityState = eventMapper.mapEventToEmotion(AppCompanionEventType.lateNightConfession);
      expect(vulnerabilityState.primaryEmotion, 'intimate_vulnerability');
      expect(vulnerabilityState.expressionAsset, contains('blush'));

      final focusState = eventMapper.mapEventToEmotion(AppCompanionEventType.focusSessionCompleted);
      expect(focusState.primaryEmotion, 'pride_and_affection');

      final returnState = eventMapper.mapEventToEmotion(AppCompanionEventType.longAbsenceReturn);
      expect(returnState.primaryEmotion, 'yearning_relief');
    });

    test('Master Coordinator Status Report and JSON Serialization', () {
      final report = coordinator.getStatusReport();
      expect(report, containsPair('privacyLocalOnly', true));
      expect(report.containsKey('discoveryCardsCount'), isTrue);
      expect(report.containsKey('guidedToursCount'), isTrue);
      expect(report.containsKey('memoriesCount'), isTrue);

      // Serialization verification of models
      final card = DiscoveryCard(
        cardId: 'c1',
        title: 'Title',
        description: 'Desc',
        category: FeatureCategory.wellbeingAndSanctuary,
        targetRoute: '/wellbeing',
      );
      final cardJson = card.toJson();
      final cardFrom = DiscoveryCard.fromJson(cardJson);
      expect(cardFrom.cardId, 'c1');
      expect(cardFrom.category, FeatureCategory.wellbeingAndSanctuary);

      const style = CompanionPersonaStyle();
      final styleJson = style.toJson();
      final styleFrom = CompanionPersonaStyle.fromJson(styleJson);
      expect(styleFrom.warmthLevel, 0.8);

      const sceneDef = CustomSceneDefinition(
        sceneId: 's1',
        title: 'Title',
        creatorUserId: 'u1',
      );
      final sceneDefFrom = CustomSceneDefinition.fromJson(sceneDef.toJson());
      expect(sceneDefFrom.sceneId, 's1');

      const moodDef = UserDefinedMoodState(
        moodId: 'm1',
        name: 'Chill',
        emoji: '😎',
        valence: 0.5,
        arousal: 0.2,
        companionResponseDirective: 'Be chill',
        suggestedActivityRoute: '/chill',
      );
      final moodDefFrom = UserDefinedMoodState.fromJson(moodDef.toJson());
      expect(moodDefFrom.name, 'Chill');
    });
  });
}
