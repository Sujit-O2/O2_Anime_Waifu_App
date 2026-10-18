import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/future_ideas/trust_education_platform_coordinator.dart';

void main() {
  group('F10 — Device Category Adaptation Engine', () {
    late DeviceCategoryAdaptationEngine engine;

    setUp(() {
      engine = DeviceCategoryAdaptationEngine();
    });

    tearDown(() {
      engine.dispose();
    });

    test('evaluates compact and standard phone layouts correctly', () {
      final compactProfile = engine.evaluateLayout(width: 360, height: 720);
      expect(compactProfile.category, DeviceCategory.phoneCompact);
      expect(compactProfile.columnCount, 1);
      expect(compactProfile.navigationMode, NavigationLayoutMode.bottomBar);
      expect(compactProfile.enableDualPane, isFalse);

      final standardProfile = engine.evaluateLayout(width: 420, height: 840);
      expect(standardProfile.category, DeviceCategory.phoneStandard);
      expect(standardProfile.columnCount, 1);
      expect(standardProfile.fontScaleModifier, 1.0);
    });

    test('evaluates foldable device with hinge angle postures', () {
      // Tabletop posture (hinge angle 90 degrees)
      final tableTop = engine.evaluateLayout(
        width: 700,
        height: 700,
        hingeAngle: 90,
      );
      expect(tableTop.category, DeviceCategory.foldableHalfOpened);
      expect(tableTop.posture, PostureState.tableTop);
      expect(tableTop.useGlanceableCards, isTrue);

      // Book mode (hinge angle 140 degrees)
      final bookMode = engine.evaluateLayout(
        width: 800,
        height: 700,
        hingeAngle: 140,
      );
      expect(bookMode.category, DeviceCategory.foldableUnfolded);
      expect(bookMode.posture, PostureState.bookMode);
      expect(bookMode.enableDualPane, isTrue);

      // Tent mode (hinge angle 45 degrees)
      final tentMode = engine.evaluateLayout(
        width: 400,
        height: 700,
        hingeAngle: 45,
      );
      expect(tentMode.category, DeviceCategory.foldableFolded);
      expect(tentMode.posture, PostureState.tentMode);
    });

    test('evaluates tablet and desktop responsive layouts', () {
      final tablet = engine.evaluateLayout(width: 768, height: 1024);
      expect(tablet.category, DeviceCategory.tabletCompact);
      expect(tablet.navigationMode, NavigationLayoutMode.navigationRail);
      expect(tablet.columnCount, 2);

      final desktop = engine.evaluateLayout(width: 1280, height: 800);
      expect(desktop.category, DeviceCategory.desktopWindowed);
      expect(desktop.columnCount, 3);
      expect(desktop.navigationMode, NavigationLayoutMode.navigationDrawer);

      final ultrawide = engine.evaluateLayout(width: 1920, height: 1080);
      expect(ultrawide.category, DeviceCategory.desktopExpanded);
      expect(ultrawide.columnCount, 4);
      expect(ultrawide.edgeCaseFlags['ultrawidePaneSupported'], isTrue);
    });

    test('evaluates automotive in-car display mode', () {
      final auto = engine.evaluateLayout(
        width: 1200,
        height: 600,
        isAutomotive: true,
      );
      expect(auto.category, DeviceCategory.automotiveDisplay);
      expect(auto.touchTargetMinSize, 64.0);
      expect(auto.useGlanceableCards, isTrue);
      expect(auto.reduceMotion, isTrue);
      expect(auto.edgeCaseFlags['audioFirstMode'], isTrue);
    });

    test('supports custom breakpoint override registration', () {
      const customProfile = DeviceAdaptationProfile(
        category: DeviceCategory.companionDisplay,
        posture: PostureState.floatingWindow,
        navigationMode: NavigationLayoutMode.minimalFloating,
        columnCount: 1,
        touchTargetMinSize: 56.0,
        fontScaleModifier: 0.85,
        enableDualPane: false,
        useGlanceableCards: true,
        reduceMotion: false,
      );

      engine.registerBreakpointOverride('dock_widget', customProfile);
      final resolved = engine.evaluateLayout(
        width: 200,
        height: 200,
        overrideKey: 'dock_widget',
      );
      expect(resolved.category, DeviceCategory.companionDisplay);
      expect(resolved.posture, PostureState.floatingWindow);
      expect(resolved.navigationMode, NavigationLayoutMode.minimalFloating);
    });
  });

  group('F12, F26, F44 — Interactive Walkthrough Tour & Context Prompt Runner', () {
    late WalkthroughAndPromptRunner runner;

    setUp(() {
      runner = WalkthroughAndPromptRunner();
    });

    test('manages tour step progression, backtracking, skip and completion', () {
      final tour = InteractiveTour(
        tourId: 'onboarding_tour',
        title: 'Welcome to Zero Two Companion',
        category: TourCategory.onboardingHelp,
        steps: const [
          TourStep(
            id: 's1',
            targetFeatureId: 'chat_box',
            title: 'Chat with Zero Two',
            content: 'Tap here to begin talking or typing.',
            category: TourCategory.onboardingHelp,
            order: 0,
          ),
          TourStep(
            id: 's2',
            targetFeatureId: 'voice_toggle',
            title: 'Voice Activation',
            content: 'Enable hands-free continuous voice mode.',
            category: TourCategory.onboardingHelp,
            order: 1,
          ),
          TourStep(
            id: 's3',
            targetFeatureId: 'memory_vault',
            title: 'Memory Vault',
            content: 'Review shared emotional memories.',
            category: TourCategory.onboardingHelp,
            order: 2,
          ),
        ],
      );

      runner.registerTour(tour);
      final started = runner.startTour('onboarding_tour');
      expect(started, isNotNull);
      expect(started!.currentStepIndex, 0);
      expect(started.currentStep!.id, 's1');

      // Next step
      final next1 = runner.nextStep('onboarding_tour');
      expect(next1!.id, 's2');
      expect(started.currentStepIndex, 1);

      // Previous step
      final prev = runner.previousStep('onboarding_tour');
      expect(prev!.id, 's1');
      expect(started.currentStepIndex, 0);

      // Step forward to completion
      runner.nextStep('onboarding_tour'); // s2
      runner.nextStep('onboarding_tour'); // s3
      final doneStep = runner.nextStep('onboarding_tour');
      expect(doneStep, isNull);
      expect(started.isCompleted, isTrue);
    });

    test('evaluates contextual prompt triggers with cooldown & frequency caps', () {
      final now = DateTime(2026, 10, 18, 10, 0);
      final prompt = runner.evaluatePromptTrigger(
        'voice_session_started',
        now: now,
      );

      expect(prompt, isNotNull);
      expect(prompt!.promptId, 'prompt_premium_neural_voice');
      expect(prompt.displayedCount, 1);

      // Immediate second trigger within cooldown should return null
      final secondTry = runner.evaluatePromptTrigger(
        'voice_session_started',
        now: now.add(const Duration(minutes: 5)),
      );
      expect(secondTry, isNull);

      // Trigger after cooldown duration (12 hours) succeeds
      final afterCooldown = runner.evaluatePromptTrigger(
        'voice_session_started',
        now: now.add(const Duration(hours: 13)),
      );
      expect(afterCooldown, isNotNull);
      expect(afterCooldown!.displayedCount, 2);
    });

    test('dismissing prompt prevents future triggers', () {
      runner.dismissPrompt('prompt_companion_affinity');
      final prompt = runner.evaluatePromptTrigger('affinity_level_up');
      expect(prompt, isNull);
    });

    test('F26: provides teaching moments for premium features & AI behavior', () {
      final premiumHelp = runner.getTeachingMomentForPremium('unlimited_voice');
      expect(premiumHelp, contains('onnx runtime'));

      final memoryHelp = runner.getTeachingMomentForPremium('deep_memory_vault');
      expect(memoryHelp, contains('episodic dialogue context'));

      final moodBehavior = runner.getTeachingMomentForAiBehavior('mood_swings');
      expect(moodBehavior, contains('AI Emotion Vector'));

      final nudgeBehavior = runner.getTeachingMomentForAiBehavior('proactive_nudge');
      expect(nudgeBehavior, contains('Proactive Engagement'));
    });

    test('F44: provides companion concept lessons', () {
      final affinityLesson = runner.getCompanionConceptLesson('affinity_engine');
      expect(affinityLesson['title'], contains('Affinity & Reciprocity Engine'));
      expect(affinityLesson['actionableTip'], contains('shared focus sessions'));

      final routineLesson = runner.getCompanionConceptLesson('daily_routine_sync');
      expect(routineLesson['title'], contains('Autonomous Companion Schedule'));
      expect(routineLesson['coreConcept'], contains('sleeps, reads, and studies'));
    });
  });

  group('F20 — Dynamic Content Declutter Refresh Controller', () {
    late DynamicContentDeclutterController controller;

    setUp(() {
      controller = DynamicContentDeclutterController(
        maxActiveCards: 3,
        staleDuration: const Duration(hours: 24),
      );
    });

    test('calculates clutter score and sorts visible feed prioritizing pinned items', () {
      final t0 = DateTime(2026, 10, 18, 12, 0);

      controller.addCard(DeclutterCard(
        id: 'c1',
        category: 'routine',
        title: 'Morning Yoga',
        body: 'Start your morning session.',
        publishedAt: t0.subtract(const Duration(hours: 2)),
      ));

      controller.addCard(DeclutterCard(
        id: 'c2',
        category: 'story',
        title: 'Chapter 4 Unlocked',
        body: 'New bond chapter available.',
        publishedAt: t0.subtract(const Duration(hours: 1)),
        isPinned: true,
      ));

      controller.addCard(DeclutterCard(
        id: 'c3',
        category: 'wellness',
        title: 'Hydration Check',
        body: 'Time for water.',
        publishedAt: t0.subtract(const Duration(hours: 50)), // Stale
        viewCount: 1,
      ));

      final score = controller.calculateClutterScore(now: t0);
      expect(score, greaterThan(0.0));

      final feed = controller.getVisibleFeed(now: t0);
      // c2 is pinned, should be first
      expect(feed.first.id, 'c2');
      expect(feed.any((c) => c.id == 'c1'), isTrue);
    });

    test('runDeclutterCycle archives stale viewed items and collapses unviewed', () {
      final t0 = DateTime(2026, 10, 18, 12, 0);

      controller.addCard(DeclutterCard(
        id: 'stale_viewed',
        category: 'news',
        title: 'Old Announcement',
        body: 'Read yesterday.',
        publishedAt: t0.subtract(const Duration(hours: 30)),
        viewCount: 2,
      ));

      controller.addCard(DeclutterCard(
        id: 'stale_unviewed',
        category: 'tip',
        title: 'Ignored Tip',
        body: 'Not opened.',
        publishedAt: t0.subtract(const Duration(hours: 26)),
        viewCount: 0,
        cognitiveWeight: 1.0,
      ));

      final result = controller.runDeclutterCycle(now: t0);
      expect(result.archivedCardsCount, 1);
      expect(result.collapsedCardsCount, 1);

      final feed = controller.getVisibleFeed(now: t0);
      expect(feed.any((c) => c.id == 'stale_viewed'), isFalse);
      final unviewed = feed.firstWhere((c) => c.id == 'stale_unviewed');
      expect(unviewed.cognitiveWeight, 0.3); // Collapsed
    });

    test('pullToRefresh updates existing card without losing interaction stats', () {
      final t0 = DateTime(2026, 10, 18, 12, 0);

      controller.addCard(DeclutterCard(
        id: 'c1',
        category: 'routine',
        title: 'Original Title',
        body: 'Original Body',
        publishedAt: t0,
        viewCount: 5,
        isPinned: true,
      ));

      controller.pullToRefresh([
        DeclutterCard(
          id: 'c1',
          category: 'routine',
          title: 'Updated Title',
          body: 'Updated Body',
          publishedAt: t0.add(const Duration(hours: 1)),
        ),
        DeclutterCard(
          id: 'c2_new',
          category: 'alert',
          title: 'Brand New Card',
          body: 'Fresh item',
          publishedAt: t0.add(const Duration(hours: 1)),
        ),
      ]);

      final updated = controller.allCards.firstWhere((c) => c.id == 'c1');
      expect(updated.title, 'Updated Title');
      expect(updated.viewCount, 5); // Preserved
      expect(updated.isPinned, isTrue); // Preserved

      expect(controller.allCards.any((c) => c.id == 'c2_new'), isTrue);
    });
  });

  group('F24 — Theme & Visual Identity Builder with Dynamic Palette Tinting', () {
    late ThemeVisualIdentityBuilder builder;

    setUp(() {
      builder = ThemeVisualIdentityBuilder();
    });

    test('calculates relative luminance and contrast ratio accurately', () {
      // Black and White contrast should be 21.0:1
      final contrast = ThemePalette.calculateContrastRatio(0xFFFFFFFF, 0xFF000000);
      expect(contrast, closeTo(21.0, 0.1));

      // White on White contrast should be 1.0:1
      final whiteOnWhite =
          ThemePalette.calculateContrastRatio(0xFFFFFFFF, 0xFFFFFFFF);
      expect(whiteOnWhite, closeTo(1.0, 0.05));
    });

    test('generates dynamic harmonious palette from seed color hex', () {
      final profile = builder.generateFromSeedColor(
        'Custom Crimson Violet',
        0xFF8A2BE2, // BlueViolet
        cornerRadius: 14.0,
      );

      expect(profile.name, 'Custom Crimson Violet');
      expect(profile.cornerRadius, 14.0);
      expect(profile.palette.primary, 0xFF8A2BE2);
      expect(profile.palette.accent, isNotNull);
      expect(profile.palette.background, isNotNull);

      // Contrast of white text on dark background should pass WCAG AA
      final isCompliant = profile.palette.isWcagCompliant(
        profile.palette.textPrimary,
        profile.palette.background,
      );
      expect(isCompliant, isTrue);
    });

    test('applies custom tint blend to existing profile', () {
      final base = builder.getPreset('midnight_o2');
      expect(base, isNotNull);

      final tinted = builder.applyCustomTint(base!, 0xFFFF007F, 0.5);
      expect(tinted.name, contains('Custom Tinted'));
      expect(tinted.palette.primary, isNot(equals(base.palette.primary)));
    });

    test('exports and imports theme JSON reliably', () {
      final base = builder.getPreset('pastel_sakura')!;
      final json = builder.exportThemeJson(base);

      final imported = builder.importThemeJson(json);
      expect(imported.id, base.id);
      expect(imported.name, base.name);
      expect(imported.palette.primary, base.palette.primary);
      expect(imported.cornerRadius, base.cornerRadius);
      expect(imported.particleAura, base.particleAura);
    });
  });

  group('F29 — Granular Interruption & Notification Frequency Throttler', () {
    late InterruptionFrequencyThrottler throttler;

    setUp(() {
      throttler = InterruptionFrequencyThrottler(
        policy: const InterruptionFrequencyPolicy(
          maxPerHour: 2,
          maxPerDay: 5,
          minGapBetweenInterruptions: Duration(minutes: 10),
          quietHoursActive: true,
          quietHoursStartHour: 22,
          quietHoursEndHour: 7,
        ),
      );
    });

    test('blocks non-urgent interruptions during quiet hours', () {
      final nightTime = DateTime(2026, 10, 18, 23, 30); // 23:30 (Quiet hours)

      final allowRoutine = throttler.shouldAllowInterruption(
        InterruptionChannel.companionGreetings,
        InterruptionPriority.normal,
        now: nightTime,
      );
      expect(allowRoutine, isFalse);

      // Critical urgent alert bypasses quiet hours
      final allowCritical = throttler.shouldAllowInterruption(
        InterruptionChannel.criticalAlerts,
        InterruptionPriority.criticalUrgent,
        now: nightTime,
      );
      expect(allowCritical, isTrue);
    });

    test('enforces minimum gap and hourly rate limits during daytime', () {
      final dayTime = DateTime(2026, 10, 18, 14, 0); // 14:00

      // First interruption allowed
      expect(
        throttler.shouldAllowInterruption(
          InterruptionChannel.ritualReminders,
          InterruptionPriority.normal,
          now: dayTime,
        ),
        isTrue,
      );
      throttler.recordInterruption(
        InterruptionChannel.ritualReminders,
        now: dayTime,
      );

      // Second interruption 3 minutes later rejected due to 10-min gap
      expect(
        throttler.shouldAllowInterruption(
          InterruptionChannel.wellnessPrompts,
          InterruptionPriority.normal,
          now: dayTime.add(const Duration(minutes: 3)),
        ),
        isFalse,
      );

      // Interruption 15 minutes later allowed
      final time2 = dayTime.add(const Duration(minutes: 15));
      expect(
        throttler.shouldAllowInterruption(
          InterruptionChannel.wellnessPrompts,
          InterruptionPriority.normal,
          now: time2,
        ),
        isTrue,
      );
      throttler.recordInterruption(
        InterruptionChannel.wellnessPrompts,
        now: time2,
      );

      // Third interruption in the same hour rejected due to maxPerHour: 2
      final time3 = dayTime.add(const Duration(minutes: 35));
      expect(
        throttler.shouldAllowInterruption(
          InterruptionChannel.storyAlerts,
          InterruptionPriority.normal,
          now: time3,
        ),
        isFalse,
      );
    });

    test('buffers deferred digest during suppressed periods and flushes cleanly', () {
      throttler.queueDigestItem(
        InterruptionChannel.companionGreetings,
        'Good evening, darling! I left a note in your journal.',
      );
      throttler.queueDigestItem(
        InterruptionChannel.wellnessPrompts,
        'Remember to hydrate before bedtime.',
      );

      expect(throttler.deferredDigestBuffer.length, 2);

      final digest = throttler.flushDigest();
      expect(digest.length, 2);
      expect(digest.first, contains('Good evening'));
      expect(throttler.deferredDigestBuffer, isEmpty);
    });
  });

  group('F32 — Multi-Modal Accessibility Adapter', () {
    late MultiModalAccessibilityAdapter adapter;

    setUp(() {
      adapter = MultiModalAccessibilityAdapter(
        profile: const AccessibilityProfile(
          highContrast: false,
          minimumTouchTargetSize: 48.0,
          screenReaderHintsEnabled: true,
        ),
      );
    });

    test('formats screen reader semantic labels with roles, states, and hints', () {
      final label = adapter.formatSemanticLabel(
        'Voice Assistant Switch',
        role: 'button',
        isSelected: true,
        hint: 'Double tap to toggle listening mode',
      );

      expect(label, contains('Voice Assistant Switch, button, selected. Hint: Double tap'));
    });

    test('enforces minimum touch target dimensions', () {
      expect(adapter.computeEffectiveTouchTarget(32.0), 48.0);
      expect(adapter.computeEffectiveTouchTarget(64.0), 64.0);
    });

    test('audits elements for touch targets, semantic labels, and contrast compliance', () {
      // Element with small size, missing label, low contrast
      final failingAudit = adapter.auditElement(
        id: 'btn_tiny',
        width: 24.0,
        height: 24.0,
        semanticLabel: '',
        fgColor: 0xFF888888,
        bgColor: 0xFF999999, // Low contrast
      );

      expect(failingAudit.passed, isFalse);
      expect(failingAudit.violations.length, 3);
      expect(failingAudit.recommendations.length, 3);

      // Element meeting all guidelines
      final passingAudit = adapter.auditElement(
        id: 'btn_good',
        width: 56.0,
        height: 56.0,
        semanticLabel: 'Send Message',
        fgColor: 0xFFFFFFFF,
        bgColor: 0xFF000000,
      );

      expect(passingAudit.passed, isTrue);
      expect(passingAudit.violations, isEmpty);
    });
  });

  group('F33 — Long-Tail Feature Health Analyzer & Modernization Register', () {
    late LongTailFeatureHealthAnalyzer analyzer;

    setUp(() {
      analyzer = LongTailFeatureHealthAnalyzer();

      analyzer.registerFeature(LongTailFeatureEntry(
        id: 'feature_modern_chat',
        name: 'Neural Chat Stream',
        activeUsersCount: 150,
        crashRatePerThousand: 0.1,
        testCoveragePercent: 95.0,
        cyclomaticComplexity: 5,
        lastModifiedDate: DateTime(2026, 10, 1),
      ));

      analyzer.registerFeature(LongTailFeatureEntry(
        id: 'feature_legacy_tarot',
        name: 'Vintage Tarot Minigame',
        activeUsersCount: 65,
        crashRatePerThousand: 1.0,
        testCoveragePercent: 55.0,
        cyclomaticComplexity: 10,
        lastModifiedDate: DateTime(2025, 4, 1),
      ));

      analyzer.registerFeature(LongTailFeatureEntry(
        id: 'feature_abandoned_export',
        name: 'Legacy Raw CSV Dumper',
        activeUsersCount: 2,
        crashRatePerThousand: 8.0,
        testCoveragePercent: 0.0,
        cyclomaticComplexity: 25,
        lastModifiedDate: DateTime(2024, 1, 1),
      ));
    });

    test('computes health scores and assigns appropriate modernization actions', () {
      final healthy = analyzer.analyzeFeature('feature_modern_chat');
      expect(healthy.overallScore, greaterThanOrEqualTo(75.0));
      expect(healthy.recommendedAction, ModernizationAction.keepAndMaintain);

      final legacy = analyzer.analyzeFeature('feature_legacy_tarot');
      expect(legacy.recommendedAction, ModernizationAction.modernizeArchitecture);

      final abandoned = analyzer.analyzeFeature('feature_abandoned_export');
      expect(abandoned.recommendedAction, ModernizationAction.sunsetAndDeprecate);
    });

    test('generates modernization report and identifies deprecation candidates', () {
      final report = analyzer.generateModernizationReport();
      expect(report.length, 3);

      final deprecationCandidates = analyzer.getDeprecationCandidates();
      expect(deprecationCandidates, contains('feature_abandoned_export'));

      final modernizationCandidates = analyzer.getModernizationCandidates();
      expect(modernizationCandidates, contains('feature_legacy_tarot'));
    });
  });

  group('F34 — Encrypted System-Level Backup & Restore Vault', () {
    late SystemBackupRestoreVault vault;

    setUp(() {
      vault = SystemBackupRestoreVault();
    });

    test('creates encrypted backup and successfully verifies and restores data', () async {
      final userData = {
        'profile': {'username': 'DarlingUser', 'affinity': 95},
        'themes': ['midnight_o2', 'pastel_sakura'],
        'rituals': [
          {'name': 'Morning Greeting', 'hour': 7},
          {'name': 'Night Confession', 'hour': 23},
        ],
      };

      const keyPhrase = 'SuperSecretEncryptionPassphrase123!';

      final snapshot = await vault.createEncryptedBackup(
        data: userData,
        encryptionKeyPhrase: keyPhrase,
      );

      expect(snapshot.id, startsWith('backup_'));
      expect(snapshot.checksumSha256, isNotEmpty);
      expect(snapshot.encryptedPayloadBase64, isNotEmpty);
      expect(snapshot.containedDomains, containsAll(['profile', 'themes', 'rituals']));

      // Full restore with valid key
      final restoreResult = await vault.verifyAndRestore(
        snapshot: snapshot,
        encryptionKeyPhrase: keyPhrase,
      );

      expect(restoreResult.success, isTrue);
      expect(restoreResult.restoredDomains, containsAll(['profile', 'themes', 'rituals']));
      expect(restoreResult.restoredRecordsCount, greaterThan(0));

      // Selective restore for only themes
      final selectiveResult = await vault.verifyAndRestore(
        snapshot: snapshot,
        encryptionKeyPhrase: keyPhrase,
        selectiveDomains: ['themes'],
      );
      expect(selectiveResult.success, isTrue);
      expect(selectiveResult.restoredDomains, ['themes']);
      expect(selectiveResult.restoredRecordsCount, 2);
    });

    test('rejects restore with invalid passphrase', () async {
      final snapshot = await vault.createEncryptedBackup(
        data: {'key': 'value'},
        encryptionKeyPhrase: 'CorrectPassword123',
      );

      final result = await vault.verifyAndRestore(
        snapshot: snapshot,
        encryptionKeyPhrase: 'WrongPassword!',
      );

      expect(result.success, isFalse);
      expect(result.errorMessage, contains('Decryption failed'));
    });

    test('manages snapshot retention pruning old or excess backups', () async {
      for (int i = 0; i < 7; i++) {
        await vault.createEncryptedBackup(
          data: {'index': i},
          encryptionKeyPhrase: 'test_key',
        );
      }
      expect(vault.listSnapshots().length, 7);

      vault.manageRetention(maxSnapshots: 3);
      expect(vault.listSnapshots().length, 3);
    });
  });

  group('F39 & F48 — Status Transparency Cue Manager & AI Reason/Provenance Explainer', () {
    late StatusTransparencyCueManager manager;

    setUp(() {
      manager = StatusTransparencyCueManager();
    });

    tearDown(() {
      manager.dispose();
    });

    test('updates operational states and emits transparency cues', () async {
      final emissions = <TransparencyStatusCue>[];
      final sub = manager.cueStream.listen(emissions.add);

      manager.updateCue(
        state: AiOperationalState.vectorMemorySearch,
        privacyCue: DataPrivacyCue.onDeviceIsolated,
        latencyMs: 12,
      );

      manager.updateCue(
        state: AiOperationalState.tokenInference,
        latencyMs: 45,
      );

      await pumpEventQueue();

      expect(emissions.length, 2);
      expect(emissions[0].state, AiOperationalState.vectorMemorySearch);
      expect(emissions[0].descriptiveMessage, contains('semantic memory index'));
      expect(emissions[1].state, AiOperationalState.tokenInference);
      expect(manager.currentCue.latencyMs, 45);

      await sub.cancel();
    });

    test('F48: records and serves AI reason and provenance attribution', () {
      final provenance = AiReasonProvenance(
        interactionId: 'turn_4091',
        triggerReason: 'User inquired about favorite books after evening study session',
        memoriesConsulted: [
          'mem_reading_preference_dune',
          'mem_study_habit_night',
        ],
        personalityTraitsApplied: const {
          'warmth': 0.9,
          'tsundere': 0.3,
          'intellectual': 0.85,
        },
        confidenceScore: 0.94,
        safetyChecksPassed: const [
          'pii_scrubbed',
          'content_policy_cleared',
          'sentiment_grounded',
        ],
        privacyGuarantee: '100% on-device private model inference',
        timestamp: DateTime(2026, 10, 18, 15, 30),
      );

      manager.recordProvenance(provenance);

      final retrieved = manager.getProvenance('turn_4091');
      expect(retrieved, isNotNull);
      expect(retrieved!.triggerReason, contains('evening study session'));
      expect(retrieved.memoriesConsulted.length, 2);
      expect(retrieved.confidenceScore, 0.94);
      expect(retrieved.privacyGuarantee, contains('on-device private'));

      final recent = manager.getRecentProvenances(limit: 5);
      expect(recent.length, 1);
      expect(recent.first.interactionId, 'turn_4091');
    });
  });

  group('F41 — Heavy AI & Sync Operation Stability Guard / Backpressure Limiter', () {
    late HeavyOperationStabilityGuard guard;

    setUp(() {
      guard = HeavyOperationStabilityGuard(
        maxConcurrentOperations: 2,
        failureThreshold: 2,
        circuitResetCooldown: const Duration(milliseconds: 100),
      );
    });

    test('executes tasks successfully under normal concurrency', () async {
      final task = HeavyOperationTask<String>(
        id: 'task_onnx_embed',
        operationName: 'Vector Embedding Synthesis',
        priority: HeavyOpPriority.normal,
        executable: () async {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return 'embeddings_ready';
        },
      );

      final result = await guard.runWithGuard(task);
      expect(result, 'embeddings_ready');
      expect(guard.circuitState, CircuitBreakerState.closed);
      expect(guard.getMetrics().completedTasksCount, 1);
    });

    test('enforces backpressure concurrency limit for non-critical tasks', () async {
      final completer1 = Completer<void>();
      final completer2 = Completer<void>();

      final task1 = HeavyOperationTask<int>(
        id: 'task1',
        operationName: 'Heavy Image Filter',
        priority: HeavyOpPriority.normal,
        executable: () async {
          await completer1.future;
          return 1;
        },
      );

      final task2 = HeavyOperationTask<int>(
        id: 'task2',
        operationName: 'Heavy Audio Stream',
        priority: HeavyOpPriority.normal,
        executable: () async {
          await completer2.future;
          return 2;
        },
      );

      // Start 2 concurrent operations (filling max capacity)
      final future1 = guard.runWithGuard(task1);
      final future2 = guard.runWithGuard(task2);

      // Third task should be rejected due to backpressure
      final task3 = HeavyOperationTask<int>(
        id: 'task3',
        operationName: 'Bulk Cloud Sync',
        priority: HeavyOpPriority.low,
        executable: () async => 3,
      );

      expect(
        () => guard.runWithGuard(task3),
        throwsA(isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('Backpressure threshold reached'),
        )),
      );

      completer1.complete();
      completer2.complete();
      await Future.wait([future1, future2]);
    });

    test('trips circuit breaker upon repeated failures and rejects subsequent tasks', () async {
      final failingTask = HeavyOperationTask<void>(
        id: 'fail_task',
        operationName: 'Fragile Remote API Call',
        priority: HeavyOpPriority.normal,
        executable: () async => throw Exception('Remote endpoint timeout'),
      );

      // First failure
      await expectLater(() => guard.runWithGuard(failingTask), throwsException);
      expect(guard.circuitState, CircuitBreakerState.closed);

      // Second failure trips circuit to OPEN
      await expectLater(() => guard.runWithGuard(failingTask), throwsException);
      expect(guard.circuitState, CircuitBreakerState.open);

      // Subsequent execution rejected by circuit breaker without running
      final safeTask = HeavyOperationTask<String>(
        id: 'safe_task',
        operationName: 'Harmless Task',
        priority: HeavyOpPriority.normal,
        executable: () async => 'ok',
      );

      expect(
        () => guard.runWithGuard(safeTask),
        throwsA(isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('Circuit breaker is OPEN'),
        )),
      );

      // Manual reset restores circuit
      guard.resetCircuitBreaker();
      expect(guard.circuitState, CircuitBreakerState.closed);
    });
  });

  group('Unified Master Coordinator: TrustEducationPlatformCoordinator', () {
    late TrustEducationPlatformCoordinator coordinator;

    setUp(() {
      coordinator = TrustEducationPlatformCoordinator();
    });

    tearDown(() {
      coordinator.dispose();
    });

    test('initializes all 10 domain engines and compiles diagnostic report', () {
      final report = coordinator.generatePlatformDiagnosticsReport();

      expect(report.containsKey('deviceAdaptation'), isTrue);
      expect(report.containsKey('declutterFeed'), isTrue);
      expect(report.containsKey('themeIdentity'), isTrue);
      expect(report.containsKey('throttling'), isTrue);
      expect(report.containsKey('accessibility'), isTrue);
      expect(report.containsKey('longTailRegister'), isTrue);
      expect(report.containsKey('backupVault'), isTrue);
      expect(report.containsKey('transparency'), isTrue);
      expect(report.containsKey('stabilityBackpressure'), isTrue);

      expect(report['deviceAdaptation']['currentCategory'], 'phoneStandard');
      expect(report['transparency']['state'], 'idle');
      expect(report['stabilityBackpressure']['circuitState'], 'closed');
    });
  });
}
