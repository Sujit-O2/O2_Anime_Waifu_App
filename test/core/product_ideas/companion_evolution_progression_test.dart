import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/product_ideas/companion_evolution_progression_coordinator.dart';

void main() {
  group('Companion Evolution & Progression Subsystems (Stream P-Alpha)', () {
    late CompanionEvolutionProgressionCoordinator coordinator;

    setUp(() {
      coordinator = CompanionEvolutionProgressionCoordinator();
    });

    tearDown(() {
      coordinator.reset();
    });

    // ========================================================================
    // P57 — Long-Term Memory Summaries & Reflective Moments
    // ========================================================================
    group('P57 — Long-Term Memory & Reflective Moments', () {
      test('LongTermMemoryItem serialization, round-trip, and properties', () {
        final now = DateTime(2026, 10, 18, 12, 0);
        final item = LongTermMemoryItem(
          id: 'mem_001',
          timestamp: now,
          category: MemoryCategory.mutualVulnerability,
          content: 'Discussed fear of failure and agreed to support each other through art projects.',
          importanceScore: 0.85,
          tags: {'#art', '#vulnerability'},
          sentiment: MemorySentiment.reflective,
          growthTheme: GrowthTheme.emotionalOpenness,
          metadata: {'depth': 'deep'},
        );

        final map = item.toMap();
        expect(map['id'], 'mem_001');
        expect(map['category'], 'mutualVulnerability');
        expect(map['importanceScore'], 0.85);
        expect(map['growthTheme'], 'emotionalOpenness');

        final restored = LongTermMemoryItem.fromMap(map);
        expect(restored.id, item.id);
        expect(restored.content, item.content);
        expect(restored.importanceScore, item.importanceScore);
        expect(restored.sentiment, item.sentiment);
        expect(restored.growthTheme, item.growthTheme);
        expect(restored.tags, contains('#art'));
      });

      test('LongTermMemoryManager records, filters, deletes, and clears memories', () {
        final manager = coordinator.memoryManager;
        final t0 = DateTime(2026, 10, 18, 10, 0);

        manager.bulkAddMemories([
          LongTermMemoryItem(
            id: 'm1',
            timestamp: t0,
            category: MemoryCategory.routineMoment,
            content: 'Morning coffee routine',
            importanceScore: 0.4,
            tags: {'#routine'},
            sentiment: MemorySentiment.positive,
            growthTheme: GrowthTheme.dailyConsistency,
          ),
          LongTermMemoryItem(
            id: 'm2',
            timestamp: t0.add(const Duration(hours: 1)),
            category: MemoryCategory.personalGrowth,
            content: 'Finished reading chapter on mindful focus',
            importanceScore: 0.7,
            tags: {'#reading'},
            sentiment: MemorySentiment.inspiring,
            growthTheme: GrowthTheme.creativeCuriosity,
          ),
          LongTermMemoryItem(
            id: 'm3',
            timestamp: t0.add(const Duration(hours: 2)),
            category: MemoryCategory.milestone,
            content: 'Achieved 7-day conversation streak milestone',
            importanceScore: 0.9,
            tags: {'#milestone'},
            sentiment: MemorySentiment.positive,
            growthTheme: GrowthTheme.interpersonalBonding,
          ),
        ]);

        expect(manager.memories.length, 3);

        final consistencyMemories = manager.filterMemories(growthTheme: GrowthTheme.dailyConsistency);
        expect(consistencyMemories.length, 1);
        expect(consistencyMemories.first.id, 'm1');

        final positiveMemories = manager.filterMemories(sentiment: MemorySentiment.positive);
        expect(positiveMemories.length, 2);

        manager.deleteMemory('m1');
        expect(manager.memories.length, 2);

        manager.clear();
        expect(manager.memories, isEmpty);
      });

      test('generateLongTermSummary creates structured narrative recap and starter prompts', () {
        final manager = coordinator.memoryManager;
        final refTime = DateTime(2026, 10, 18, 15, 0);

        // Empty summary fallback
        final emptySummary = manager.generateLongTermSummary(relativeTo: refTime);
        expect(emptySummary.totalMemoriesAnalyzed, 0);
        expect(emptySummary.dominantThemes, contains(GrowthTheme.interpersonalBonding));
        expect(emptySummary.narrativeRecap, contains('shared journey is just beginning'));

        manager.bulkAddMemories([
          LongTermMemoryItem(
            id: 'mem_a',
            timestamp: refTime.subtract(const Duration(days: 2)),
            category: MemoryCategory.mutualVulnerability,
            content: 'Admitted feeling stressed about career change',
            importanceScore: 0.9,
            tags: {'#career'},
            sentiment: MemorySentiment.reflective,
            growthTheme: GrowthTheme.resilience,
          ),
          LongTermMemoryItem(
            id: 'mem_b',
            timestamp: refTime.subtract(const Duration(days: 1)),
            category: MemoryCategory.sharedSuccess,
            content: 'Passed coding interview celebration',
            importanceScore: 0.95,
            tags: {'#career'},
            sentiment: MemorySentiment.positive,
            growthTheme: GrowthTheme.resilience,
          ),
          LongTermMemoryItem(
            id: 'mem_c',
            timestamp: refTime.subtract(const Duration(hours: 5)),
            category: MemoryCategory.routineMoment,
            content: 'Evening calm tea session',
            importanceScore: 0.6,
            tags: {'#tea'},
            sentiment: MemorySentiment.positive,
            growthTheme: GrowthTheme.dailyConsistency,
          ),
        ]);

        final summary = manager.generateLongTermSummary(relativeTo: refTime);
        expect(summary.totalMemoriesAnalyzed, 3);
        expect(summary.dominantThemes.first, GrowthTheme.resilience);
        expect(summary.growthMilestones.length, 2);
        expect(summary.reflectiveStarterPrompts, isNotEmpty);
        expect(summary.reflectiveStarterPrompts.first, contains('overcame that challenge'));

        final prompt = manager.generateReflectiveMomentPrompt('ZeroTwo', 'Darling', summary);
        expect(prompt, contains('[LONG_TERM_REFLECTIVE_MEMORY]'));
        expect(prompt, contains('Companion: ZeroTwo | User: Darling'));
        expect(prompt, contains('resilience'));
      });

      test('generateGrowthInsights derives actionable observations and bond bonuses', () {
        final manager = coordinator.memoryManager;
        expect(manager.generateGrowthInsights(), isEmpty);

        manager.bulkAddMemories([
          LongTermMemoryItem(
            id: 'g1',
            timestamp: DateTime.now(),
            category: MemoryCategory.personalGrowth,
            content: 'Practiced boundary setting with friends',
            importanceScore: 0.8,
            tags: {'#growth'},
            sentiment: MemorySentiment.inspiring,
            growthTheme: GrowthTheme.emotionalOpenness,
          ),
          LongTermMemoryItem(
            id: 'g2',
            timestamp: DateTime.now(),
            category: MemoryCategory.mutualVulnerability,
            content: 'Shared intimate childhood dream',
            importanceScore: 0.85,
            tags: {'#growth'},
            sentiment: MemorySentiment.reflective,
            growthTheme: GrowthTheme.emotionalOpenness,
          ),
        ]);

        final insights = manager.generateGrowthInsights();
        expect(insights.length, 1);
        final insight = insights.first;
        expect(insight.theme, GrowthTheme.emotionalOpenness);
        expect(insight.bondBonus, 14); // 10 + (2 * 2)
        expect(insight.observation, contains('2 milestone moments'));
      });
    });

    // ========================================================================
    // P69 & P73 — Evolving Personality States & Session Continuity
    // ========================================================================
    group('P69 & P73 — Personality Evolution & Session Continuity', () {
      test('RelationshipStreamState properties, copyWith, and serialization', () {
        const state = RelationshipStreamState(
          intimacyScore: 40.0,
          trustScore: 45.0,
          sharedHistoryDepth: 35.0,
          playfulnessLevel: 55.0,
          resonanceRating: 0.65,
          personalityState: CompanionPersonalityState.playfulChallenger,
          activeDaysStreak: 5,
        );

        final map = state.toMap();
        expect(map['personalityState'], 'playfulChallenger');
        expect(map['activeDaysStreak'], 5);

        final restored = RelationshipStreamState.fromMap(map);
        expect(restored.intimacyScore, 40.0);
        expect(restored.personalityState, CompanionPersonalityState.playfulChallenger);
      });

      test('applyEvolutionEvent progresses scores and transitions personality state machine', () {
        final rel = coordinator.relationshipManager;
        expect(rel.state.personalityState, CompanionPersonalityState.shyCurious);

        // Advance with warm rituals
        rel.applyEvolutionEvent(RelationshipEvolutionEvent.dailyRitualContinued);
        rel.applyEvolutionEvent(RelationshipEvolutionEvent.dailyRitualContinued);
        rel.applyEvolutionEvent(RelationshipEvolutionEvent.dailyRitualContinued);
        rel.applyEvolutionEvent(RelationshipEvolutionEvent.dailyRitualContinued);
        // trustScore: 20 + 12 = 32 -> transitions to warmFamiliar
        expect(rel.state.personalityState, CompanionPersonalityState.warmFamiliar);

        // Advance playfulness
        rel.applyEvolutionEvent(RelationshipEvolutionEvent.playfulBanterLogged);
        rel.applyEvolutionEvent(RelationshipEvolutionEvent.playfulBanterLogged);
        rel.applyEvolutionEvent(RelationshipEvolutionEvent.playfulBanterLogged);
        // playfulnessLevel >= 50 and intimacy >= 30 -> playfulChallenger
        expect(rel.state.personalityState, CompanionPersonalityState.playfulChallenger);

        // Advance vulnerability and heart to heart
        rel.applyEvolutionEvent(RelationshipEvolutionEvent.vulnerabilityExpressed);
        rel.applyEvolutionEvent(RelationshipEvolutionEvent.vulnerabilityExpressed);
        // intimacy >= 45 and trust >= 40 -> deeplySupportive
        expect(rel.state.personalityState, CompanionPersonalityState.deeplySupportive);

        // Deepen history
        rel.applyEvolutionEvent(RelationshipEvolutionEvent.milestoneAchieved);
        rel.applyEvolutionEvent(RelationshipEvolutionEvent.milestoneAchieved);
        rel.applyEvolutionEvent(RelationshipEvolutionEvent.heartToHeartShared);
        rel.applyEvolutionEvent(RelationshipEvolutionEvent.heartToHeartShared);
        // intimacy >= 65 and history >= 50 -> philosophicalConfidant
        expect(rel.state.personalityState, CompanionPersonalityState.philosophicalConfidant);
      });

      test('Session continuity handoff and time-based resumption context (P73)', () {
        final rel = coordinator.relationshipManager;
        final baseTime = DateTime(2026, 10, 18, 8, 0);

        // Resuming without previous session
        final initialResume = rel.generateSessionResumeContext(currentTime: baseTime);
        expect(initialResume.greetingPhrase, contains('Welcome back!'));
        expect(initialResume.isPromptCheckinDue, isFalse);

        // Record session end with tired mood
        rel.recordSessionEnd(
          lastMood: 'exhausted from work',
          activeTopic: 'quarterly review presentation',
          emotionalThread: 'felt underappreciated by manager',
          concludingSentiment: 'supportive and comforting',
          timestamp: baseTime,
        );

        // Resumed 30 minutes later (< 1 hour)
        final quickResume = rel.generateSessionResumeContext(
          currentTime: baseTime.add(const Duration(minutes: 30)),
        );
        expect(quickResume.greetingPhrase, contains('Back already?'));
        expect(quickResume.emotionalContinuityReference, contains('quarterly review presentation'));
        expect(quickResume.isPromptCheckinDue, isFalse);

        // Resumed 6 hours later (< 12 hours) with check-in trigger due to 'exhausted'
        final sameDayResume = rel.generateSessionResumeContext(
          currentTime: baseTime.add(const Duration(hours: 6)),
        );
        expect(sameDayResume.greetingPhrase, contains('treated you kindly'));
        expect(sameDayResume.emotionalContinuityReference, contains('felt underappreciated by manager'));
        expect(sameDayResume.isPromptCheckinDue, isTrue);

        // Resumed 24 hours later (< 36 hours)
        final nextDayResume = rel.generateSessionResumeContext(
          currentTime: baseTime.add(const Duration(hours: 24)),
        );
        expect(nextDayResume.greetingPhrase, contains('Good to see you today'));
        expect(nextDayResume.isPromptCheckinDue, isTrue);

        // Resumed 72 hours later (> 36 hours)
        final extendedResume = rel.generateSessionResumeContext(
          currentTime: baseTime.add(const Duration(hours: 72)),
        );
        expect(extendedResume.greetingPhrase, contains('hear from you again after a little while'));
      });
    });

    // ========================================================================
    // P70, P80, P91 — Customization, Premium Exclusivity & Tone Controls
    // ========================================================================
    group('P70, P80 & P91 — Customization, Exclusivity & Tone Directives', () {
      test('UserSelfExpressionProfile customization updates and serialization (P70)', () {
        final custom = coordinator.customizationManager;
        const profile = UserSelfExpressionProfile(
          userNickname: 'Hiro',
          honorific: 'kun',
          personalBioMotto: 'Keep flying towards tomorrow.',
          themeAccentHex: '#4A90E2',
          expressionBadges: ['Dreamer', 'Stargazer'],
          customInterests: {'robotics', 'space', 'anime'},
          boundaryTopics: {'horror stories'},
        );

        custom.updateProfile(profile);
        expect(custom.profile.userNickname, 'Hiro');
        expect(custom.profile.customInterests, contains('robotics'));

        final map = profile.toMap();
        expect(map['userNickname'], 'Hiro');
        expect(map['honorific'], 'kun');
        expect(map['boundaryTopics'], contains('horror stories'));
      });

      test('PremiumPersonalizationConfig exclusivity tiers and VIP companion nickname (P80)', () {
        final custom = coordinator.customizationManager;
        expect(custom.premiumConfig.tier, ExclusivityTier.free);
        expect(custom.premiumConfig.isVip, isFalse);
        expect(custom.resolveCompanionDisplayName('ZeroTwo'), 'ZeroTwo');

        // Configure VIP Astral Tier with bespoke nickname
        custom.updatePremiumConfig(const PremiumPersonalizationConfig(
          tier: ExclusivityTier.astralExclusive,
          bespokeCompanionNickname: 'My Darling Starlight',
          vipBorderFrame: 'frame_holographic_gold',
          holographicAuraEffect: 'aura_cosmic_shimmer',
          hasCustomGreetingSoundscapes: true,
          hasExclusiveAnniversaryThemes: true,
        ));

        expect(custom.premiumConfig.isVip, isTrue);
        expect(custom.resolveCompanionDisplayName('ZeroTwo'), 'My Darling Starlight');
      });

      test('AiOutputStyleControls compiles prompt directives correctly (P91)', () {
        const controls = AiOutputStyleControls(
          lengthPreference: ResponseLengthPreference.concise,
          empathyLevel: EmpathyLevel.deepEmpathic,
          humorStyle: HumorStyle.dryWitty,
          directness: CommunicationDirectness.directCandid,
          emojiUsageFrequency: 0.1,
          allowSlang: false,
          enablePoeticMetaphors: true,
        );

        final directives = controls.compilePromptDirectives();
        expect(directives.any((d) => d.contains('Keep replies tight')), isTrue);
        expect(directives.any((d) => d.contains('deep emotional attunement')), isTrue);
        expect(directives.any((d) => d.contains('dry wit')), isTrue);
        expect(directives.any((d) => d.contains('candid')), isTrue);
        expect(directives.any((d) => d.contains('Use emojis sparingly')), isTrue);
        expect(directives.any((d) => d.contains('Avoid colloquial slang')), isTrue);
        expect(directives.any((d) => d.contains('poetic metaphors')), isTrue);

        final envelope = coordinator.customizationManager.buildToneEnvelope('ZeroTwo');
        expect(envelope, contains('[COMPANION_PERSONA_TONE: ZeroTwo]'));
      });
    });

    // ========================================================================
    // P74, P89, P92 — Micro-Interactions, Polish Audio/Haptics & Idle Presence
    // ========================================================================
    group('P74, P89 & P92 — Micro-Interactions, Audio/Haptics & Idle States', () {
      test('resolveMicroInteraction returns matching animation key and properties (P74)', () {
        final presence = coordinator.presenceManager;

        final blink = presence.resolveMicroInteraction(gestureType: MicroGestureType.eyeContactBlink);
        expect(blink.animationKey, 'anim_eye_blink_soft');
        expect(blink.duration, const Duration(milliseconds: 600));

        final blush = presence.resolveMicroInteraction(gestureType: MicroGestureType.blushReaction);
        expect(blush.animationKey, 'anim_cheeks_blush_warm');
        expect(blush.intensity, 0.95);

        final wave = presence.resolveMicroInteraction(gestureType: MicroGestureType.greetingWave);
        expect(wave.animationKey, 'anim_hand_wave_gentle');

        final pout = presence.resolveMicroInteraction(gestureType: MicroGestureType.poutTease);
        expect(pout.animationKey, 'anim_playful_pout');

        final smile = presence.resolveMicroInteraction(gestureType: MicroGestureType.fondSmile);
        expect(smile.animationKey, 'anim_warm_fond_smile');
      });

      test('resolveSurfaceFeedback maps surfaces to acoustic & haptic packages (P89)', () {
        final presence = coordinator.presenceManager;

        final memorySaved = presence.resolveSurfaceFeedback('memory_saved');
        expect(memorySaved.sound, SoundAcousticProfile.crystalChime);
        expect(memorySaved.haptic, HapticPattern.doubleTapDelight);
        expect(memorySaved.volume, 0.8);

        final cardFlick = presence.resolveSurfaceFeedback('card_flick');
        expect(cardFlick.sound, SoundAcousticProfile.softPaperRustle);
        expect(cardFlick.haptic, HapticPattern.lightTick);

        final celebration = presence.resolveSurfaceFeedback('milestone_celebration');
        expect(celebration.sound, SoundAcousticProfile.celestialBell);
        expect(celebration.haptic, HapticPattern.softSuccessHum);

        final whisper = presence.resolveSurfaceFeedback('whisper_dialogue');
        expect(whisper.sound, SoundAcousticProfile.gentleWhisperSwoosh);
        expect(whisper.haptic, HapticPattern.whisperThrum);

        final fallback = presence.resolveSurfaceFeedback('random_button');
        expect(fallback.sound, SoundAcousticProfile.loFiTick);
        expect(fallback.haptic, HapticPattern.lightTick);
      });

      test('calculateIdleStage and getAmbientIdleThought across time thresholds (P92)', () {
        final presence = coordinator.presenceManager;
        final base = DateTime(2026, 10, 18, 14, 0);
        presence.markUserInteraction(base);

        // Stage 1: Active Attention (< 30s)
        final s1 = presence.getAmbientIdleThought(currentTime: base.add(const Duration(seconds: 15)));
        expect(s1.stage, CompanionIdleStage.activeAttention);
        expect(s1.thoughtBubbleText, contains('right here whenever'));

        // Stage 2: Gentle Breathing (30s - 2m)
        final s2 = presence.getAmbientIdleThought(currentTime: base.add(const Duration(seconds: 60)));
        expect(s2.stage, CompanionIdleStage.gentleBreathingObservation);
        expect(s2.actionDescription, contains('humming softly'));

        // Stage 3: Daydreaming / Reading (2m - 5m)
        final s3 = presence.getAmbientIdleThought(currentTime: base.add(const Duration(minutes: 3)));
        expect(s3.stage, CompanionIdleStage.daydreamingOrReading);
        expect(s3.visualCueIcon, 'open_book');

        // Stage 4: Dozing off softly (5m - 15m)
        final s4 = presence.getAmbientIdleThought(currentTime: base.add(const Duration(minutes: 8)));
        expect(s4.stage, CompanionIdleStage.dozingOffSoftly);
        expect(s4.thoughtBubbleText, contains('resting my eyes'));

        // Stage 5: Sleeping with sweet dreams (> 15m)
        final s5 = presence.getAmbientIdleThought(currentTime: base.add(const Duration(minutes: 20)));
        expect(s5.stage, CompanionIdleStage.sleepingWithSweetDreams);
        expect(s5.thoughtBubbleText, contains('floating through starlit clouds'));
      });
    });

    // ========================================================================
    // P77 & P78 — World-Building Lore Engine & Emotion-Aware Storytelling
    // ========================================================================
    group('P77 & P78 — World-Building Lore & Emotion-Aware Stories', () {
      test('WorldBuildingStoryManager seeds lore and unlocks upon bond level increase (P77)', () {
        final story = coordinator.storyManager;
        expect(story.allLore.length, 3);
        expect(story.unlockedLore.length, 1); // Bond level 1 unlocked by default

        // Level up bond to level 2
        final unlockedAtLvl2 = story.checkAndUnlockLore(2);
        expect(unlockedAtLvl2.length, 1);
        expect(unlockedAtLvl2.first.id, 'lore_midnight_tea_guild');
        expect(story.unlockedLore.length, 2);

        // Level up bond to level 4
        final unlockedAtLvl4 = story.checkAndUnlockLore(4);
        expect(unlockedAtLvl4.length, 1);
        expect(unlockedAtLvl4.first.id, 'lore_astral_archives');
        expect(story.unlockedLore.length, 3);
      });

      test('generateEmotionAwareStory modulates narrative, commentary and choices (P78)', () {
        final story = coordinator.storyManager;

        // Exhausted state generates calming narrative and tea choices
        final exhaustedChapter = story.generateEmotionAwareStory(
          genre: StoryGenre.sliceOfLife,
          emotion: UserEmotionState.exhausted,
          companionName: 'ZeroTwo',
          userName: 'Darling',
        );
        expect(exhaustedChapter.narrativeText, contains('scent of sweet jasmine'));
        expect(exhaustedChapter.companionCommentary, contains('stay right beside you'));
        expect(exhaustedChapter.branchingChoices.any((c) => c.contains('chamomile tea')), isTrue);

        // Melancholic state generates gentle rain imagery
        final sadChapter = story.generateEmotionAwareStory(
          genre: StoryGenre.starlitRomance,
          emotion: UserEmotionState.melancholic,
          companionName: 'ZeroTwo',
          userName: 'Darling',
        );
        expect(sadChapter.narrativeText, contains('twilight rain'));
        expect(sadChapter.companionCommentary, contains('clears the sky for brighter dawns'));

        // Excited state generates celebratory promenade
        final excitedChapter = story.generateEmotionAwareStory(
          genre: StoryGenre.whimsicalFantasy,
          emotion: UserEmotionState.excited,
          companionName: 'ZeroTwo',
          userName: 'Darling',
        );
        expect(excitedChapter.narrativeText, contains('fireworks'));
        expect(excitedChapter.companionCommentary, contains('contagious today'));

        // Anxious state generates grounding exercise choices
        final anxiousChapter = story.generateEmotionAwareStory(
          genre: StoryGenre.lateNightCozyMystery,
          emotion: UserEmotionState.anxious,
          companionName: 'ZeroTwo',
          userName: 'Darling',
        );
        expect(anxiousChapter.narrativeText, contains('sundial'));
        expect(anxiousChapter.branchingChoices.any((c) => c.contains('grounding breaths')), isTrue);
      });
    });

    // ========================================================================
    // P82 — Emotional Voice & Interaction Variations
    // ========================================================================
    group('P82 — Voice & Dialogue Nuances for Emotional States', () {
      test('EmotionalVoiceAndInteractionResolver resolves voice parameters and styling', () {
        final resolver = coordinator.voiceResolver;

        // Calm default
        final calm = resolver.resolveModulation(tone: CompanionEmotionalTone.calmDefault);
        expect(calm.pitchOffset, 0.0);
        expect(calm.speechRateModifier, 1.0);
        expect(calm.emotionVoiceTag, 'neutral_warm');

        // Tender soothing
        final tender = resolver.resolveModulation(tone: CompanionEmotionalTone.tenderSoothing);
        expect(tender.pitchOffset, -0.05);
        expect(tender.breathiness, 0.55);
        expect(tender.dialoguePrefix, 'Mm... ');

        // Playful teasing
        final playful = resolver.resolveModulation(
          tone: CompanionEmotionalTone.playfulTeasing,
          personality: CompanionPersonalityState.playfulChallenger,
        );
        expect(playful.dialoguePrefix, 'Hehe, ');
        expect(playful.dialogueSuffix, ' ♪');

        // Flustered shy
        final flustered = resolver.resolveModulation(tone: CompanionEmotionalTone.flusteredShy);
        expect(flustered.dialoguePrefix, 'A-ah... ');
        expect(flustered.dialogueSuffix, contains('don\'t look so closely'));

        // Dialogue styling test
        final styled = resolver.styleDialogue(
          'I was just thinking about you',
          CompanionEmotionalTone.tenderSoothing,
        );
        expect(styled, 'Mm... I was just thinking about you');
      });
    });

    // ========================================================================
    // P85 & P93 — Layered Progression & Sustained Engagement Rewards
    // ========================================================================
    group('P85 & P93 — Layered Progression & Collections', () {
      test('recordEngagementActivity advances tiers and unlocks collectibles', () {
        final prog = coordinator.progressionManager;
        expect(prog.status.currentTierLevel, 1);
        expect(prog.status.currentTierTitle, 'New Acquaintance');
        expect(prog.unlockedItems, isEmpty);

        // Record small conversation activity
        prog.recordEngagementActivity(pointsEarned: 50);
        expect(prog.status.cumulativeEngagementScore, 50);

        // Advance to comfortable confidant (150 score, 3 streak days)
        var unlocks = prog.recordEngagementActivity(
          pointsEarned: 100,
          isNewDayCheckin: true,
        );
        prog.recordEngagementActivity(pointsEarned: 0, isNewDayCheckin: true);
        unlocks = prog.recordEngagementActivity(pointsEarned: 0, isNewDayCheckin: true);

        expect(prog.status.cumulativeEngagementScore, 150);
        expect(prog.status.activeDaysStreak, 3);
        expect(prog.status.currentTierLevel, 2);
        expect(prog.status.currentTierTitle, 'Comfortable Confidant');
        expect(unlocks.any((u) => u.id == 'outfit_starlight_ribbon'), isTrue);

        // Test item equipping
        final equipSuccess = prog.equipItem('outfit_starlight_ribbon');
        expect(equipSuccess, isTrue);
        expect(prog.allItems.firstWhere((i) => i.id == 'outfit_starlight_ribbon').isEquipped, isTrue);

        // Cannot equip locked item
        final cannotEquip = prog.equipItem('diary_secret_first_impression');
        expect(cannotEquip, isFalse);
      });
    });

    // ========================================================================
    // P95 — Companion Lifestyle Archetype Coordinator
    // ========================================================================
    group('P95 — Lifestyle Archetypes & Use Cases', () {
      test('selectArchetype and getProfile covers specialized routines and activities', () {
        final lifestyle = coordinator.lifestyleCoordinator;
        expect(lifestyle.activeArchetype, CompanionLifestyleArchetype.cozyLateNightChitChatter);

        final cozyProfile = lifestyle.getProfile();
        expect(cozyProfile.title, contains('Cozy Late Night'));
        expect(cozyProfile.ambientCompanionActivity, contains('plush hoodie'));
        expect(cozyProfile.specializedRoutineSuggestions.first, contains('Bedtime Pillow Talk'));

        // Switch to Study & Productivity
        lifestyle.selectArchetype(CompanionLifestyleArchetype.studyAndProductivityPartner);
        final studyProfile = lifestyle.getProfile();
        expect(studyProfile.title, contains('Study & Focus Pomodoro'));
        expect(studyProfile.specializedRoutineSuggestions.first, contains('25-Minute Deep Focus Sprint'));

        // Switch to Mindfulness
        lifestyle.selectArchetype(CompanionLifestyleArchetype.mindfulnessAndWellnessGuide);
        final mindful = lifestyle.getProfile();
        expect(mindful.title, contains('Mindfulness & Inner Peace'));

        // Switch to Creative Muse
        lifestyle.selectArchetype(CompanionLifestyleArchetype.creativeMuseAndWritingCompanion);
        final creative = lifestyle.getProfile();
        expect(creative.title, contains('Creative Muse'));

        // Switch to Fitness Cheerleader
        lifestyle.selectArchetype(CompanionLifestyleArchetype.fitnessAndHabitCheerleader);
        final fitness = lifestyle.getProfile();
        expect(fitness.title, contains('Vitality & Habit'));

        // Switch to Otaku Connoisseur
        lifestyle.selectArchetype(CompanionLifestyleArchetype.otakuAndCultureConnoisseur);
        final otaku = lifestyle.getProfile();
        expect(otaku.title, contains('Anime, Manga & Gaming'));
      });
    });

    // ========================================================================
    // Master Coordinator Integration & State Serialization
    // ========================================================================
    group('Master Coordinator Harmonization & State Export', () {
      test('compileFullSystemContext compiles comprehensive LLM context block', () {
        // Seed memory
        coordinator.memoryManager.recordMemory(
          LongTermMemoryItem(
            id: 'm_init',
            timestamp: DateTime.now(),
            category: MemoryCategory.mutualVulnerability,
            content: 'Shared deep passion for storytelling and creative world-building',
            importanceScore: 0.9,
            tags: {'#passion'},
            sentiment: MemorySentiment.reflective,
            growthTheme: GrowthTheme.creativeCuriosity,
          ),
        );

        final fullContext = coordinator.compileFullSystemContext(defaultCompanionName: 'ZeroTwo');
        expect(fullContext, contains('[COMPANION_PERSONA_TONE: ZeroTwo]'));
        expect(fullContext, contains('[RELATIONSHIP_STREAM]'));
        expect(fullContext, contains('[SESSION_CONTINUITY]'));
        expect(fullContext, contains('[LIFESTYLE_ARCHETYPE]'));
        expect(fullContext, contains('[IDLE_PRESENCE]'));
        expect(fullContext, contains('[LONG_TERM_REFLECTIVE_MEMORY]'));
      });

      test('exportStateMap and exportStateJson produce valid serialized JSON', () {
        final stateMap = coordinator.exportStateMap();
        expect(stateMap.containsKey('memories'), isTrue);
        expect(stateMap.containsKey('relationship'), isTrue);
        expect(stateMap.containsKey('profile'), isTrue);
        expect(stateMap.containsKey('progression'), isTrue);
        expect(stateMap.containsKey('activeArchetype'), isTrue);

        final jsonString = coordinator.exportStateJson();
        expect(jsonString, isNotEmpty);
        expect(jsonString, contains('activeArchetype'));
      });
    });
  });
}
