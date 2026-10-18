import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/future_ideas/companion_relationship_depth_coordinator.dart';

void main() {
  group('Group A: Companion Relationship & Depth Coordinator Tests', () {
    late CompanionRelationshipDepthCoordinator coordinator;

    setUp(() {
      coordinator = CompanionRelationshipDepthCoordinator(
        storyManager: StoryRelationshipArcManager(
          initialTrust: 15,
          initialIntimacy: 10,
        ),
        personaManager: PersonaCustomizationManager(),
        memoryRecapGenerator: MemoryRecapReplayGenerator(),
        presenceStateMachine: DailyLifePresenceStateMachine(),
        adaptiveRoleResolver: AdaptiveRoleBehaviorResolver(),
      );
    });

    test('F2: Relationship progression & story arc manager increases content depth', () {
      final storyManager = coordinator.storyManager;
      expect(storyManager.currentRelationshipStage, RelationshipStage.acquaintance);

      final arc = StoryArc(
        arcId: 'arc_first_stroll',
        title: 'Twilight Stroll by the River',
        synopsis: 'A quiet evening walk revealing shared childhood memories.',
        category: StoryArcCategory.personalBackstory,
        totalActs: 3,
        currentAct: 1,
        availableChoices: [
          const ArcChoice(
            choiceId: 'choice_bridge',
            promptText: 'Let us pause on the old wooden bridge.',
            narrativeResponse: 'She leans against the railing, watching the water ripple.',
            trustBonus: 10,
            unlockedTag: 'bridge_stroll_memory',
          ),
        ],
      );

      storyManager.addStoryArc(arc);
      expect(storyManager.activeArcs.length, 1);
      expect(arc.progressPercentage, closeTo(0.333, 0.01));

      // Choose branching path
      final chosen = storyManager.selectArcChoice('arc_first_stroll', 'choice_bridge');
      expect(chosen, isNotNull);
      expect(chosen!.choiceId, 'choice_bridge');
      expect(arc.chosenOptionIds.contains('choice_bridge'), isTrue);
      expect(arc.unlockedMilestones.contains('bridge_stroll_memory'), isTrue);

      // Advance acts
      final advanced = storyManager.advanceStoryArc('arc_first_stroll', unlockedMilestone: 'act_2_unlocked');
      expect(advanced, isTrue);
      expect(arc.currentAct, 2);

      // Advance to completion
      storyManager.advanceStoryArc('arc_first_stroll', unlockedMilestone: 'act_3_finished');
      expect(arc.isCompleted, isTrue);
      expect(storyManager.trustPoints, greaterThan(50));
      expect(storyManager.intimacyScore, greaterThan(30));
      expect(storyManager.currentRelationshipStage.tier, greaterThanOrEqualTo(RelationshipStage.closeFriend.tier));
    });

    test('F4: Rich persona customization options for bios, personality traits, and visual style', () {
      final personaManager = coordinator.personaManager;

      // Initial defaults
      expect(personaManager.bio.characterName, 'Zero Two');
      expect(personaManager.bio.companionNicknameForUser, 'Darling');
      expect(personaManager.traits.warmth, 0.7);

      // Update Bio
      personaManager.updateBio(
        characterName: 'Zero Two (Starlight Edition)',
        companionNicknameForUser: 'My Favorite Pilot',
        honorific: '-sama',
        customBackstorySummary: 'Reunited under the starlit sky after long travels.',
        speakingQuirk: 'Affectionate banter and cheerful hums.',
      );
      expect(personaManager.bio.characterName, 'Zero Two (Starlight Edition)');
      expect(personaManager.bio.companionNicknameForUser, 'My Favorite Pilot');
      expect(personaManager.bio.honorific, '-sama');

      // Tune Personality Trait sliders
      personaManager.tunePersonalityTraits(
        warmth: 0.95,
        playfulness: 0.85,
        intellectualCuriosity: 0.9,
        tsundereDeredereSpectrum: 0.8,
        empathyDepth: 0.98,
        spontaneity: 0.75,
      );
      expect(personaManager.traits.warmth, 0.95);
      expect(personaManager.traits.empathyDepth, 0.98);

      // Visual Style Customization
      personaManager.updateVisualStyle(
        themePaletteKey: 'neon_sakura_bloom',
        outfitStyle: 'stellar_uniform',
        ambientLightingMood: 'midnight_aurora',
        auraEffect: 'stardust_halo',
        showParticles: true,
        activeAccessories: ['red_horns', 'pilot_jacket', 'star_pendant'],
      );
      expect(personaManager.visualStyle.themePaletteKey, 'neon_sakura_bloom');
      expect(personaManager.visualStyle.outfitStyle, 'stellar_uniform');
      expect(personaManager.visualStyle.activeAccessories.contains('star_pendant'), isTrue);
    });

    test('F5: Milestone replay and memory recap experiences after key events', () {
      final recapGen = coordinator.memoryRecapGenerator;

      // Record a milestone item for replay
      final milestone = MilestoneReplayItem(
        milestoneId: 'milestone_first_confession',
        title: 'Under the Cherry Blossoms',
        description: 'First honest conversation about our fears and dreams.',
        narrativeScriptSnippet: 'Will you ride with me until the end of the world?',
        emotionalAtmosphere: 'bittersweet_warmth',
        recordedAt: DateTime.now().subtract(const Duration(days: 7)),
        emotionalImpactScore: 9,
      );
      recapGen.recordMilestone(milestone);

      final retrieved = recapGen.getMilestoneById('milestone_first_confession');
      expect(retrieved, isNotNull);
      expect(retrieved!.title, 'Under the Cherry Blossoms');
      expect(retrieved.emotionalImpactScore, 9);

      // Generate a structured life recap report
      final recapReport = recapGen.generateLifeRecap(
        timeframe: RecapTimeframe.weekly,
        startDate: DateTime.now().subtract(const Duration(days: 7)),
        endDate: DateTime.now(),
        interactionCount: 48,
        completedRoutines: 14,
        commonThemes: ['Morning Motivation', 'Habit Tracking', 'Night Talks'],
        companionNickname: 'Darling',
      );

      expect(recapReport.recapId, startsWith('recap_'));
      expect(recapReport.timeframe, RecapTimeframe.weekly);
      expect(recapReport.totalInteractions, 48);
      expect(recapReport.routinesAchieved, 14);
      expect(recapReport.companionLetterContent, contains('Dearest Darling'));
      expect(recapReport.companionLetterContent, contains('48 conversations'));
      expect(recapReport.emotionalResonanceRating, greaterThan(0.9));
      expect(recapGen.lifeRecaps.length, 1);
    });

    test('F9: Cross-feature storytelling and progression for user-owned journeys', () {
      final storyManager = coordinator.storyManager;

      // Track progress across routines, chat, and journal
      storyManager.trackJourneyProgress(
        journeyId: 'journey_wellness',
        journeyName: 'Path of Harmonious Living',
        description: 'Synchronizing daily vitality habits and mindful reflections.',
        completedRoutinesDelta: 3,
        meaningfulConversationsDelta: 2,
        journalReflectionsDelta: 2,
      );

      final journey = storyManager.userJourneys.firstWhere((j) => j.journeyId == 'journey_wellness');
      expect(journey.completedRoutineCount, 3);
      expect(journey.meaningfulConversationsCount, 2);
      expect(journey.journalReflectionsCount, 2);
      // XP = 3*25 + 2*20 + 2*30 = 75 + 40 + 60 = 175
      expect(journey.totalExperiencePoints, 175);
      expect(journey.stageLevel, 2);
      expect(journey.unlockedChapterTitles, contains('Chapter 2: The Blossoming Journey'));
    });

    test('F16: Immersive daily life companion moments in the home screen', () {
      final presenceMachine = coordinator.presenceStateMachine;

      // Morning presence
      final morning = presenceMachine.resolvePresenceForTime(DateTime(2026, 10, 18, 8, 30));
      expect(morning.currentActivity, CompanionDailyActivity.brewingMorningTea);
      expect(morning.currentMoodEmoji, '☕');
      expect(morning.greetingPhrase, contains('Good morning'));

      // Afternoon presence
      final afternoon = presenceMachine.resolvePresenceForTime(DateTime(2026, 10, 18, 15, 0));
      expect(afternoon.currentActivity, CompanionDailyActivity.readingLightNovel);
      expect(afternoon.currentMoodEmoji, '📖');

      // Night presence
      final night = presenceMachine.resolvePresenceForTime(DateTime(2026, 10, 18, 23, 30));
      expect(night.currentActivity, CompanionDailyActivity.dozingResting);
      expect(night.currentMoodEmoji, '🌙');

      // Micro interaction on tap
      final tapResponse = presenceMachine.interactWithCompanion();
      expect(tapResponse, isNotEmpty);
      expect(presenceMachine.currentState.isInteracting, isTrue);
    });

    test('F17: Strong emotional continuity for app sessions and repeated engagement', () {
      final presenceMachine = coordinator.presenceStateMachine;

      // Record session exit
      presenceMachine.recordSessionExit(
        emotionalVibe: 'tired and stressed from work',
        lastTopic: 'Quarterly Project Deadline',
        pendingAffirmation: 'You did your very best today.',
        routineCompleted: true,
      );

      expect(presenceMachine.lastSessionRecord, isNotNull);
      expect(presenceMachine.lastSessionRecord!.lastDiscussedTopic, 'Quarterly Project Deadline');

      // Immediate reopen within 1 hour
      final quickReopenGreeting = presenceMachine.generateContinuityGreeting(
        userName: 'Darling',
        currentTime: DateTime.now().add(const Duration(minutes: 30)),
      );
      expect(quickReopenGreeting, contains('Back so soon, Darling?'));
      expect(quickReopenGreeting, contains('Quarterly Project Deadline'));

      // Reopen later after rest (4 hours later)
      final laterReopenGreeting = presenceMachine.generateContinuityGreeting(
        userName: 'Darling',
        currentTime: DateTime.now().add(const Duration(hours: 4)),
      );
      expect(laterReopenGreeting, contains('tired'));
      expect(laterReopenGreeting, contains('take a breath'));
    });

    test('F18: Expand feature storytelling to make the app feel more alive and surprising', () {
      final storyManager = coordinator.storyManager;

      // Not enough engagement yet -> no surprise
      final noSurprise = storyManager.evaluateSurpriseEventTrigger(
        hasCompletedRoutineToday: false,
        sessionCountToday: 1,
      );
      expect(noSurprise, isNull);

      // Engagement criteria fulfilled -> spontaneous narrative event triggered
      final surprise = storyManager.evaluateSurpriseEventTrigger(
        hasCompletedRoutineToday: true,
        sessionCountToday: 2,
      );
      expect(surprise, isNotNull);
      expect(surprise!.title, 'Spontaneous Companion Discovery');
      expect(surprise.keepsakeItemName, 'Pressed Four-Leaf Clover Bookmark');
      expect(storyManager.surpriseHistory.length, 1);
    });

    test('F23: Companion memory recall quality with contextual scoring and natural callback', () {
      final recapGen = coordinator.memoryRecapGenerator;

      recapGen.addMemoryCandidate(
        ContextualMemoryCandidate(
          memoryId: 'mem_matcha',
          topic: 'Matcha Green Tea',
          detail: 'Prefers hot matcha lattes with oat milk and honey on rainy afternoons.',
          recordedDate: DateTime.now().subtract(const Duration(days: 2)),
          emotionalSalience: 0.85,
          associatedKeywords: ['matcha', 'latte', 'tea', 'rainy', 'warm'],
        ),
      );

      recapGen.addMemoryCandidate(
        ContextualMemoryCandidate(
          memoryId: 'mem_astronomy',
          topic: 'James Webb Telescope',
          detail: 'Loves deep-space nebula imagery and infrared cosmic observations.',
          recordedDate: DateTime.now().subtract(const Duration(days: 45)),
          emotionalSalience: 0.6,
          associatedKeywords: ['stars', 'telescope', 'astronomy', 'space'],
        ),
      );

      // Query regarding hot beverages / tea
      final results = recapGen.retrieveHighQualityRecall(
        queryContext: 'Drinking a hot drink',
        contextKeywords: ['matcha', 'tea'],
        maxResults: 2,
      );

      expect(results, isNotEmpty);
      final topResult = results.first;
      expect(topResult.candidate.memoryId, 'mem_matcha');
      expect(topResult.contextualScore, greaterThan(0.5));
      expect(topResult.dialogueCallbackIntro, contains('Matcha Green Tea'));
    });

    test('F27: User-generated personalization tools, prompt directives, and preset export/import', () {
      final personaManager = coordinator.personaManager;

      // Add custom prompt directives
      personaManager.addCustomUserDirective('Always call me Commander when discussing plans.');
      expect(personaManager.bio.userPromptDirectives, contains('Always call me Commander when discussing plans.'));

      // Curate tags
      personaManager.curateTag('lo-fi-beats', isFavorite: true);
      expect(personaManager.bio.curatedFavoriteTags, contains('lo-fi-beats'));

      // Export preset to JSON
      final exportedJson = personaManager.exportPresetAsJson();
      expect(exportedJson, isNotEmpty);
      final parsed = jsonDecode(exportedJson) as Map<String, dynamic>;
      expect(parsed['version'], '1.0');
      expect(parsed.containsKey('bio'), isTrue);
      expect(parsed.containsKey('traits'), isTrue);
      expect(parsed.containsKey('visualStyle'), isTrue);

      // Reset & import back
      final newPersonaManager = PersonaCustomizationManager();
      final importedSuccess = newPersonaManager.importPresetFromJson(exportedJson);
      expect(importedSuccess, isTrue);
      expect(newPersonaManager.bio.userPromptDirectives, contains('Always call me Commander when discussing plans.'));
      expect(newPersonaManager.bio.curatedFavoriteTags, contains('lo-fi-beats'));
    });

    test('F35: Realistic and adaptive AI-role behavior based on user context', () {
      final resolver = coordinator.adaptiveRoleResolver;

      // Sorrowful / vulnerable input -> Comforting solace
      final solaceRes = resolver.resolveEmotionalContext(
        userMessage: 'I feel so sad and lonely today, everything is falling apart...',
      );
      expect(solaceRes.recommendedStance, CompanionRoleStance.comfortingSolace);
      expect(solaceRes.emotionalValence, lessThan(0.0));
      expect(solaceRes.promptGuidanceSnippet, contains('Hold space gently'));

      // Exhausted input -> Empathetic listener
      final fatigueRes = resolver.resolveEmotionalContext(
        userMessage: 'I am so tired and burned out from overtime work.',
      );
      expect(fatigueRes.recommendedStance, CompanionRoleStance.empatheticListener);
      expect(fatigueRes.suggestedOpeningTone, contains('Warm, compassionate listening'));

      // Triumphant input -> Motivational cheerleader
      final triumphRes = resolver.resolveEmotionalContext(
        userMessage: 'Yay! I finished my exam and passed with top scores!',
      );
      expect(triumphRes.recommendedStance, CompanionRoleStance.motivationalCheerleader);
      expect(triumphRes.emotionalValence, greaterThan(0.7));

      // Strategic / planning input -> Intellectual advisor
      final strategyRes = resolver.resolveEmotionalContext(
        userMessage: 'How to plan and analyze our study schedule for best efficiency?',
      );
      expect(strategyRes.recommendedStance, CompanionRoleStance.intellectualAdvisor);
      expect(strategyRes.suggestedOpeningTone, contains('thoughtful advisor'));

      // Playful input -> Playful banterer
      final playfulRes = resolver.resolveEmotionalContext(
        userMessage: 'Haha tell me a funny joke, I am bored!',
      );
      expect(playfulRes.recommendedStance, CompanionRoleStance.playfulBanterer);
    });

    test('F36: Experience design around daily rituals and emotionally resonant moments', () {
      final presenceMachine = coordinator.presenceStateMachine;

      // Execute Morning Sunrise ritual
      final morningRes = presenceMachine.completeRitual(DailyRitualType.morningSunrise);
      expect(morningRes, contains('Sunrise ritual completed'));
      expect(presenceMachine.completedRitualStreaks[DailyRitualType.morningSunrise], 1);

      // Repeat next morning
      presenceMachine.completeRitual(DailyRitualType.morningSunrise);
      expect(presenceMachine.completedRitualStreaks[DailyRitualType.morningSunrise], 2);

      // Midday recharge
      final middayRes = presenceMachine.completeRitual(DailyRitualType.middayRecharge);
      expect(middayRes, contains('Midday breath ritual completed'));

      // Bedtime lullaby
      final bedtimeRes = presenceMachine.completeRitual(DailyRitualType.bedtimeQuietLullaby);
      expect(bedtimeRes, contains('Bedtime starlight sealed'));
    });

    test('F45: Day-to-day companion relatability and behavior depth', () {
      final resolver = coordinator.adaptiveRoleResolver;

      // Realistic imperfect thoughts
      final morningThought = resolver.generateRelatableCompanionThought(currentHour: 7);
      expect(morningThought, contains('spilled my virtual tea'));

      final afternoonThought = resolver.generateRelatableCompanionThought(currentHour: 13);
      expect(afternoonThought, contains('astronomy articles'));

      final eveningThought = resolver.generateRelatableCompanionThought(currentHour: 20);
      expect(eveningThought, contains('quiet evenings'));
    });

    test('Master Coordinator Facade & State Serialization Roundtrip', () {
      bool listenerNotified = false;
      coordinator.addListener(() {
        listenerNotified = true;
      });

      // Facade methods
      coordinator.updatePersonaCustomization(
        characterName: 'Zero Two',
        nicknameForUser: 'Honey',
        warmth: 0.9,
      );
      expect(listenerNotified, isTrue);

      coordinator.recordJourneyStep(
        journeyId: 'journey_core',
        journeyName: 'Core Bond',
        description: 'Deepening bond',
        completedRoutines: 1,
      );

      final milestone = coordinator.recordMilestoneMoment(
        title: 'Starry Sky Promise',
        description: 'Made a solemn promise together.',
        narrativeScriptSnippet: 'Forever and always.',
        emotionalAtmosphere: 'cosmic_serenity',
      );
      expect(milestone.title, 'Starry Sky Promise');

      final ritualMsg = coordinator.performDailyRitual(DailyRitualType.eveningSunsetReflection);
      expect(ritualMsg, contains('Sunset reflection'));

      final greeting = coordinator.getWelcomeBackContinuityGreeting();
      expect(greeting, isNotEmpty);

      // Serialization roundtrip
      final serialized = coordinator.exportStateToJson();
      expect(serialized.containsKey('story'), isTrue);
      expect(serialized.containsKey('personaPreset'), isTrue);
      expect(serialized.containsKey('memory'), isTrue);

      final freshCoordinator = CompanionRelationshipDepthCoordinator();
      freshCoordinator.importStateFromJson(serialized);
      expect(freshCoordinator.personaManager.bio.companionNicknameForUser, 'Honey');
      expect(freshCoordinator.storyManager.userJourneys.length, 1);
      expect(freshCoordinator.memoryRecapGenerator.milestones.length, 1);
    });
  });
}
