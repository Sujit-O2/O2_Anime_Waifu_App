import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/product/stretch_backlog_coordinator.dart';

void main() {
  group('Stretch Backlog Coordinator & Subsystems', () {
    late StretchBacklogCoordinator coordinator;

    setUp(() {
      coordinator = StretchBacklogCoordinator();
    });

    tearDown(() {
      coordinator.reset();
    });

    // ========================================================================
    // S1 — Full Roadmap Board
    // ========================================================================
    group('S1 — Roadmap Board & Milestones', () {
      test('RoadmapMilestone serialization and properties', () {
        final milestone = RoadmapMilestone(
          id: 'm-2.4',
          name: 'Companion Growth',
          targetVersion: '2.4.0',
          targetDate: DateTime(2026, 11, 15),
          objective: 'Drive D7/D30 stickiness',
        );

        expect(milestone.id, 'm-2.4');
        expect(milestone.name, 'Companion Growth');
        expect(milestone.isCompleted, isFalse);

        final map = milestone.toMap();
        expect(map['targetVersion'], '2.4.0');
        expect(map['objective'], contains('stickiness'));
      });

      test('RoadmapItem copyWith, toMap, and sizing defaults', () {
        const item = RoadmapItem(
          id: 'R-101',
          title: 'Speech Emotion Synthesizer',
          description: 'Local pitch inflection based on persona tone',
          bucket: RoadmapBucket.now,
          milestoneId: 'm-2.4',
          tags: {'#audio', '#ai-core'},
          effort: TShirtEffort.xl,
          storyPoints: 8,
          owner: 'Voice-Team',
        );

        expect(TShirtEffort.xs.defaultPoints, 1);
        expect(TShirtEffort.s.defaultPoints, 2);
        expect(TShirtEffort.m.defaultPoints, 3);
        expect(TShirtEffort.l.defaultPoints, 5);
        expect(TShirtEffort.xl.defaultPoints, 8);
        expect(TShirtEffort.xxl.defaultPoints, 13);

        final updated = item.copyWith(
          bucket: RoadmapBucket.next,
          status: 'in-review',
        );
        expect(updated.bucket, RoadmapBucket.next);
        expect(updated.status, 'in-review');
        expect(updated.title, item.title);

        final map = item.toMap();
        expect(map['id'], 'R-101');
        expect(map['effort'], 'xl');
        expect(map['tags'], contains('#audio'));
      });

      test('RoadmapBoardManager registers, filters, aggregates points, and removes items', () {
        final manager = coordinator.roadmapBoard;
        manager.registerMilestone(
          RoadmapMilestone(
            id: 'm-1',
            name: 'Phase 1',
            targetVersion: '1.0.0',
            targetDate: DateTime(2026, 12, 1),
            objective: 'Initial launch',
          ),
        );

        manager.addOrUpdateItem(
          const RoadmapItem(
            id: 'item-1',
            title: 'Task A',
            description: 'Desc A',
            bucket: RoadmapBucket.now,
            milestoneId: 'm-1',
            tags: {'#feature', '#ux'},
            effort: TShirtEffort.m,
            storyPoints: 3,
            owner: 'Alice',
          ),
        );
        manager.addOrUpdateItem(
          const RoadmapItem(
            id: 'item-2',
            title: 'Task B',
            description: 'Desc B',
            bucket: RoadmapBucket.now,
            milestoneId: 'm-1',
            tags: {'#ux', '#perf'},
            effort: TShirtEffort.l,
            storyPoints: 5,
            owner: 'Bob',
          ),
        );
        manager.addOrUpdateItem(
          const RoadmapItem(
            id: 'item-3',
            title: 'Task C',
            description: 'Desc C',
            bucket: RoadmapBucket.later,
            milestoneId: 'm-2',
            tags: {'#backend'},
            effort: TShirtEffort.xl,
            storyPoints: 8,
            owner: 'Charlie',
          ),
        );

        expect(manager.milestones.length, 1);
        expect(manager.items.length, 3);

        // Filter by bucket
        final nowItems = manager.getItemsByBucket(RoadmapBucket.now);
        expect(nowItems.length, 2);
        expect(manager.calculateTotalStoryPoints(RoadmapBucket.now), 8);

        // Filter by milestone
        final m1Items = manager.getItemsByMilestone('m-1');
        expect(m1Items.length, 2);

        // Filter by tag
        final uxItems = manager.getItemsByTag('ux');
        expect(uxItems.length, 2);
        final perfItems = manager.getItemsByTag('#perf');
        expect(perfItems.length, 1);

        // Aggregation
        final agg = manager.aggregatePointsByBucket();
        expect(agg[RoadmapBucket.now], 8);
        expect(agg[RoadmapBucket.later], 8);
        expect(agg[RoadmapBucket.next], 0);

        // Remove item
        expect(manager.removeItem('item-1'), isTrue);
        expect(manager.removeItem('non-existent'), isFalse);
        expect(manager.items.length, 2);
      });
    });

    // ========================================================================
    // S2 — Operational Metrics for Engagement
    // ========================================================================
    group('S2 — Operational Metrics & Feature Success', () {
      test('Stickiness ratio calculations and boundary checks', () {
        final tracker = coordinator.metricsTracker;
        expect(tracker.calculateStickinessRatio(dau: 500, mau: 1000), 50.0);
        expect(tracker.calculateStickinessRatio(dau: 100, mau: 0), 0.0);
        expect(tracker.calculateStickinessRatio(dau: 1200, mau: 1000), 100.0);
      });

      test('Session durations average and P90', () {
        final tracker = coordinator.metricsTracker;
        expect(tracker.averageSessionDuration, Duration.zero);
        expect(tracker.p90SessionDuration, Duration.zero);

        tracker.recordSessionDuration(const Duration(minutes: 2));
        tracker.recordSessionDuration(const Duration(minutes: 4));
        tracker.recordSessionDuration(const Duration(minutes: 6));
        tracker.recordSessionDuration(const Duration(minutes: 8));
        tracker.recordSessionDuration(const Duration(minutes: 10));

        expect(tracker.averageSessionDuration, const Duration(minutes: 6));
        expect(tracker.p90SessionDuration, const Duration(minutes: 10));
      });

      test('Retention cohort registration and rate calculation', () {
        final cohort = RetentionCohort(
          cohortId: '2026-W42',
          cohortDate: DateTime(2026, 10, 12),
          initialUsersCount: 1000,
          retainedUsersByDay: {
            1: 850,
            3: 650,
            7: 450,
            14: 350,
            30: 250,
          },
        );

        expect(cohort.getRetentionRate(1), 85.0);
        expect(cohort.getRetentionRate(7), 45.0);
        expect(cohort.getRetentionRate(30), 25.0);
        expect(cohort.getRetentionRate(60), 0.0);

        final map = cohort.toMap();
        expect(map['cohortId'], '2026-W42');
        expect(map['retentionRates']['day_1'], '85.0%');

        final emptyCohort = RetentionCohort(
          cohortId: 'empty',
          cohortDate: DateTime(2026, 1, 1),
          initialUsersCount: 0,
          retainedUsersByDay: {},
        );
        expect(emptyCohort.getRetentionRate(1), 0.0);

        coordinator.metricsTracker.registerCohort(cohort);
        expect(coordinator.metricsTracker.getCohort('2026-W42'), isNotNull);
      });

      test('Feature adoption velocity tracker', () {
        const metric = FeatureAdoptionMetric(
          featureKey: 'voice_notes',
          eligibleUsers: 5000,
          adoptedUsers: 2500,
          daysSinceRelease: 10,
        );

        expect(metric.adoptionPercentage, 50.0);
        expect(metric.adoptionVelocityRate, 250.0);

        final map = metric.toMap();
        expect(map['featureKey'], 'voice_notes');
        expect(map['adoptionPercentage'], 50.0);

        coordinator.metricsTracker.trackFeatureAdoption(metric);
        expect(coordinator.metricsTracker.getAdoption('voice_notes'), isNotNull);
      });
    });

    // ========================================================================
    // S3 — Competitive Feature Comparisons
    // ========================================================================
    group('S3 — Competitive Matrix & Gap Analysis', () {
      test('Competitor registration and capability scoring', () {
        final matrix = coordinator.competitiveMatrix;
        matrix.registerCompetitor(
          const CompetitorProduct(
            id: 'c1',
            name: 'Rival AI',
            description: 'Cloud assistant',
            primaryMarket: 'Global',
          ),
        );

        expect(matrix.competitors.length, 1);

        const leadershipCap = CapabilityEvaluation(
          capabilityName: 'Local Biometric Memory Lock',
          category: 'Security',
          importanceWeight: 5,
          o2Score: 9.0,
          competitorScores: {'c1': 5.0, 'c2': 6.0},
          differentiatorNote: 'Hardware keystore backed',
        );

        expect(leadershipCap.averageCompetitorScore, 5.5);
        expect(leadershipCap.competitiveAdvantageDelta, 3.5);
        expect(leadershipCap.isLeadershipArea, isTrue);
        expect(leadershipCap.isParityRisk, isFalse);

        const parityRiskCap = CapabilityEvaluation(
          capabilityName: 'Voice Group Conference',
          category: 'Social',
          importanceWeight: 3,
          o2Score: 4.0,
          competitorScores: {'c1': 7.0, 'c2': 8.0},
          differentiatorNote: 'Single companion focus',
        );

        expect(parityRiskCap.competitiveAdvantageDelta, -3.5);
        expect(parityRiskCap.isLeadershipArea, isFalse);
        expect(parityRiskCap.isParityRisk, isTrue);

        matrix.addCapabilityEvaluation(leadershipCap);
        matrix.addCapabilityEvaluation(parityRiskCap);

        expect(matrix.getLeadershipDifferentiators().length, 1);
        expect(matrix.getParityRisks().length, 1);

        // Weighted net score: (3.5 * 5 + (-3.5) * 3) / (5 + 3) = (17.5 - 10.5) / 8 = 7.0 / 8 = 0.875
        expect(matrix.calculateNetCompetitiveAdvantageScore(), closeTo(0.875, 0.001));
      });

      test('Empty capability evaluations edge case', () {
        final matrix = coordinator.competitiveMatrix;
        expect(matrix.calculateNetCompetitiveAdvantageScore(), 0.0);

        const capNoCompetitors = CapabilityEvaluation(
          capabilityName: 'Novel Feature',
          category: 'Misc',
          importanceWeight: 2,
          o2Score: 8.0,
          competitorScores: {},
          differentiatorNote: 'Unique',
        );
        expect(capNoCompetitors.averageCompetitorScore, 0.0);
      });
    });

    // ========================================================================
    // S4 — User Story Mapping
    // ========================================================================
    group('S4 — User Story Mapping', () {
      test('User story map slices, activities, and completion calculations', () {
        final storyMap = coordinator.storyMap;

        const activity = BackboneActivity(
          id: 'act-1',
          name: 'Companionship Rituals',
          description: 'Daily check-ins',
          activityOrder: 1,
          userSteps: [
            UserStep(
              id: 'step-1',
              name: 'Morning Greeting',
              stepOrder: 1,
              stories: [
                StoryCard(
                  id: 's-1',
                  title: 'Wakeup alarm chime',
                  userStory: 'As a user I want morning greeting',
                  acceptanceCriteria: ['Play voice line'],
                  slice: StorySlicePriority.walkingSkeleton,
                  targetRelease: '2.4.0',
                  isImplemented: true,
                ),
                StoryCard(
                  id: 's-2',
                  title: 'Weather forecast reflection',
                  userStory: 'As a user I want weather advice',
                  acceptanceCriteria: ['Companion reads weather'],
                  slice: StorySlicePriority.walkingSkeleton,
                  targetRelease: '2.4.0',
                  isImplemented: false,
                ),
                StoryCard(
                  id: 's-3',
                  title: 'Interactive Coffee Mini-game',
                  userStory: 'As a user I want mini game',
                  acceptanceCriteria: ['Make coffee minigame'],
                  slice: StorySlicePriority.slice1Lovable,
                  targetRelease: '2.5.0',
                  isImplemented: false,
                ),
              ],
            ),
          ],
        );

        storyMap.registerActivity(activity);
        expect(storyMap.activities.length, 1);

        final skeletonStories = storyMap.getAllStoriesForSlice(StorySlicePriority.walkingSkeleton);
        expect(skeletonStories.length, 2);
        expect(storyMap.calculateSliceCompletionRate(StorySlicePriority.walkingSkeleton), 50.0);

        final lovableStories = storyMap.getAllStoriesForSlice(StorySlicePriority.slice1Lovable);
        expect(lovableStories.length, 1);
        expect(storyMap.calculateSliceCompletionRate(StorySlicePriority.slice1Lovable), 0.0);

        final habitStories = storyMap.getAllStoriesForSlice(StorySlicePriority.slice2Habit);
        expect(habitStories.isEmpty, isTrue);
        expect(storyMap.calculateSliceCompletionRate(StorySlicePriority.slice2Habit), 0.0);
      });
    });

    // ========================================================================
    // S5 — Quality Checks & Staging Approval Gates
    // ========================================================================
    group('S5 — Quality Checks & Design Review Gates', () {
      test('DesignTokenCheck pass and fail conditions', () {
        const pass = DesignTokenCheck(
          spacingCompliant: true,
          typographyCompliant: true,
          colorPaletteCompliant: true,
        );
        expect(pass.isPassed, isTrue);

        const fail = DesignTokenCheck(
          spacingCompliant: false,
          typographyCompliant: true,
          colorPaletteCompliant: true,
          violations: ['Hardcoded 13px padding in header'],
        );
        expect(fail.isPassed, isFalse);
      });

      test('A11ySignOffRecord validation', () {
        const approved = A11ySignOffRecord(
          contrastRatioPassed: true,
          touchTargetSizingPassed: true,
          screenReaderLabelsPassed: true,
          reduceMotionSupported: true,
          auditorName: 'QA-Lead',
        );
        expect(approved.isApproved, isTrue);

        const rejected = A11ySignOffRecord(
          contrastRatioPassed: false,
          touchTargetSizingPassed: true,
          screenReaderLabelsPassed: true,
          reduceMotionSupported: true,
        );
        expect(rejected.isApproved, isFalse);
      });

      test('PerformanceBudgetCheck validation', () {
        const withinBudget = PerformanceBudgetCheck(
          coldStartMs: 850,
          jankFramePercentage: 1.2,
          memoryUsageMb: 140,
        );
        expect(withinBudget.isPassed, isTrue);

        const overBudget = PerformanceBudgetCheck(
          coldStartMs: 1500,
          jankFramePercentage: 3.5,
          memoryUsageMb: 250,
        );
        expect(overBudget.isColdStartWithinBudget, isFalse);
        expect(overBudget.isJankWithinBudget, isFalse);
        expect(overBudget.isMemoryWithinBudget, isFalse);
        expect(overBudget.isPassed, isFalse);
      });

      test('DesignReviewQualityGate evaluates approval gate with blockers and warnings', () {
        final gate = coordinator.qualityGate;

        // Passing scenario
        final passResult = gate.evaluateStagingGate(
          designTokens: const DesignTokenCheck(
            spacingCompliant: true,
            typographyCompliant: true,
            colorPaletteCompliant: true,
          ),
          a11ySignOff: const A11ySignOffRecord(
            contrastRatioPassed: true,
            touchTargetSizingPassed: true,
            screenReaderLabelsPassed: true,
            reduceMotionSupported: true,
          ),
          performance: const PerformanceBudgetCheck(
            coldStartMs: 900,
            jankFramePercentage: 0.8,
            memoryUsageMb: 120,
          ),
          automatedTestPassRate: 99.5,
          criticalBugsCount: 0,
        );
        expect(passResult.isApproved, isTrue);
        expect(passResult.blockingReasons, isEmpty);
        expect(passResult.warnings, isEmpty);

        // Failing scenario with multiple blockers and warnings
        final failResult = gate.evaluateStagingGate(
          designTokens: const DesignTokenCheck(
            spacingCompliant: false,
            typographyCompliant: true,
            colorPaletteCompliant: false,
            violations: ['Custom HEX color used without theme token'],
          ),
          a11ySignOff: const A11ySignOffRecord(
            contrastRatioPassed: false,
            touchTargetSizingPassed: true,
            screenReaderLabelsPassed: true,
            reduceMotionSupported: true,
          ),
          performance: const PerformanceBudgetCheck(
            coldStartMs: 1400,
            jankFramePercentage: 4.0,
            memoryUsageMb: 220,
          ),
          automatedTestPassRate: 96.0,
          criticalBugsCount: 2,
        );

        expect(failResult.isApproved, isFalse);
        expect(failResult.blockingReasons.length, 6); // tokens, a11y, 3 perf, critical bugs
        expect(failResult.warnings.length, 1); // test pass rate warning
      });
    });

    // ========================================================================
    // S6 — Product Knowledge Base for Future Contributors
    // ========================================================================
    group('S6 — Product Knowledge Base & ADRs', () {
      test('Register and query ADRs, Glossary, and System Topology', () {
        final kb = coordinator.knowledgeBase;

        final adr = ArchitectureDecisionRecord(
          id: 'ADR-101',
          title: 'Provider Architecture for Cross-cutting Concerns',
          status: AdrStatus.accepted,
          date: DateTime(2026, 9, 1),
          context: 'Need modular testable state across features',
          decision: 'Standardize on ChangeNotifier Provider with Coordinator pattern',
          consequencesPositive: ['Testable in isolation', 'Simple DI container'],
          consequencesNegative: ['Boilerplate in unit tests'],
        );

        kb.registerADR(adr);
        expect(kb.getADR('ADR-101'), isNotNull);
        expect(kb.getADRsByStatus(AdrStatus.accepted).length, 1);
        expect(kb.getADRsByStatus(AdrStatus.deprecated).length, 0);

        final map = adr.toMap();
        expect(map['title'], contains('Provider'));
        expect(map['status'], 'accepted');

        // Glossary
        kb.addDomainTerm(
          const DomainTerm(
            term: 'Streak Lock',
            definition: 'Protects user affinity streak for 24h during absence',
            category: 'Gamification',
            relatedTerms: ['Affinity Level'],
          ),
        );
        expect(kb.findTerm('streak lock'), isNotNull);
        expect(kb.findTerm('STREAK LOCK')!.category, 'Gamification');
        expect(kb.findTerm('unknown'), isNull);

        // Topology
        kb.registerTopologyNode(
          const SystemTopologyNode(
            componentName: 'CompanionAudioEngine',
            layer: 'Core/Audio',
            dependencies: ['FlutterTts', 'PiperLocalSynthesizer'],
            primaryResponsibilities: 'Low latency audio playback and stream mixing',
          ),
        );
        expect(kb.getTopologyNode('CompanionAudioEngine'), isNotNull);
        expect(kb.getTopologyNode('Unknown'), isNull);
      });
    });

    // ========================================================================
    // S7 — Release Notes and Milestone Summaries
    // ========================================================================
    group('S7 — Release Notes Engine & Markdown Generation', () {
      test('Changelog generation with breaking changes and migration guide', () {
        final engine = coordinator.releaseNotes;

        final changelog = ReleaseChangelog(
          version: '2.5.0',
          codename: 'Kitsune Dream',
          releaseDate: DateTime(2026, 12, 20),
          highlights: ['Live2D 120fps ultra mode'],
          features: ['Voice tone inflection presets'],
          improvements: ['Memory allocation down 18%'],
          bugFixes: ['Fixed audio mute bug on headset unplug'],
          breakingChanges: [
            const BreakingChangeNotice(
              area: 'VoicePlugin API',
              description: 'Deprecated speakSync() method',
              migrationSteps: 'Use await speakAsync() instead',
            ),
          ],
        );

        engine.registerRelease(changelog);
        expect(engine.getRelease('2.5.0'), isNotNull);

        final markdown = engine.getFormattedChangelog('2.5.0')!;
        expect(markdown, contains('# Release 2.5.0 — "Kitsune Dream"'));
        expect(markdown, contains('### 🌟 Highlights'));
        expect(markdown, contains('### 🚀 New Features'));
        expect(markdown, contains('### ⚡ Improvements & Performance'));
        expect(markdown, contains('### 🛠️ Bug Fixes'));
        expect(markdown, contains('### ⚠️ Breaking Changes & Upgrade Guide'));
        expect(markdown, contains('Use await speakAsync() instead'));
      });
    });

    // ========================================================================
    // S8 — User Support and Feature Education
    // ========================================================================
    group('S8 — User Support & Education Center', () {
      test('Interactive walkthrough tours and completion tracking', () {
        final center = coordinator.userEducation;

        const tour = WalkthroughTour(
          tourId: 'tour-voice',
          featureKey: 'voice_settings',
          title: 'Voice Persona Setup',
          steps: [
            WalkthroughStep(
              stepIndex: 1,
              targetWidgetKey: 'pitch_slider',
              title: 'Tone Pitch',
              description: 'Adjust pitch height',
            ),
          ],
        );

        center.registerTour(tour);
        expect(center.getTour('tour-voice'), isNotNull);
        expect(center.isTourCompleted('tour-voice'), isFalse);

        center.completeTour('tour-voice');
        expect(center.isTourCompleted('tour-voice'), isTrue);
      });

      test('Feature onboarding cards and contextual FAQ search', () {
        final center = coordinator.userEducation;

        center.registerOnboardingCard(
          const FeatureOnboardingCard(
            cardId: 'card-1',
            featureKey: 'diary',
            title: 'Daily Memory Diary',
            summary: 'Your companion writes a nightly journal entry',
            primaryCtaText: 'Read Diary',
            deepLinkRoute: '/diary',
          ),
        );
        expect(center.onboardingCards.length, 1);

        center.registerFaq(
          const FaqItem(
            id: 'faq-1',
            category: 'Account',
            question: 'How do I export my memory vault?',
            answer: 'Go to Settings > Vault > Export Encrypted JSON',
            tags: ['export', 'backup', 'vault'],
          ),
        );
        center.registerFaq(
          const FaqItem(
            id: 'faq-2',
            category: 'Billing',
            question: 'How does the Plus subscription work?',
            answer: 'Plus unlocks unlimited local neural models and voices',
            tags: ['plus', 'subscription', 'price'],
          ),
        );

        // Search by query
        expect(center.searchFaqs(query: 'export').length, 1);
        expect(center.searchFaqs(query: 'plus').length, 1);
        expect(center.searchFaqs(query: 'unknown').length, 0);

        // Search by category
        expect(center.searchFaqs(category: 'Account').length, 1);
        expect(center.searchFaqs(category: 'Billing').length, 1);
        expect(center.searchFaqs(category: 'Security').length, 0);
      });
    });

    // ========================================================================
    // S9 — Roadmapping, Prioritization & Periodic Review
    // ========================================================================
    group('S9 — Prioritization Engine (RICE & ICE)', () {
      test('RICE and ICE scoring mathematics', () {
        const rice = RiceParameters(
          reach: 10000,
          impact: 2.0,
          confidence: 0.8,
          effort: 4.0,
        );
        // (10000 * 2.0 * 0.8) / 4.0 = 16000 / 4 = 4000.0
        expect(rice.calculateRiceScore(), 4000.0);

        const zeroEffort = RiceParameters(
          reach: 1000,
          impact: 1.0,
          confidence: 1.0,
          effort: 0.0,
        );
        expect(zeroEffort.calculateRiceScore(), 0.0);

        const ice = IceParameters(
          impact: 8.0,
          confidence: 9.0,
          ease: 7.0,
        );
        // (8 * 9 * 7) / 10 = 504 / 10 = 50.4
        expect(ice.calculateIceScore(), closeTo(50.4, 0.01));
      });

      test('PrioritizationCandidate composite score and ranking engine', () {
        final engine = coordinator.prioritization;

        const candidateA = PrioritizationCandidate(
          id: 'cand-a',
          title: 'Feature A',
          rice: RiceParameters(reach: 5000, impact: 2.0, confidence: 0.9, effort: 3.0), // 3000
          ice: IceParameters(impact: 9.0, confidence: 9.0, ease: 8.0), // 64.8
        );
        const candidateB = PrioritizationCandidate(
          id: 'cand-b',
          title: 'Feature B',
          rice: RiceParameters(reach: 8000, impact: 3.0, confidence: 1.0, effort: 2.0), // 12000
          ice: IceParameters(impact: 9.5, confidence: 8.0, ease: 7.0), // 53.2
        );
        const candidateC = PrioritizationCandidate(
          id: 'cand-c',
          title: 'Feature C',
          rice: RiceParameters(reach: 1000, impact: 1.0, confidence: 0.5, effort: 5.0), // 100
          ice: IceParameters(impact: 4.0, confidence: 5.0, ease: 4.0), // 8.0
        );

        engine.addCandidate(candidateA);
        engine.addCandidate(candidateB);
        engine.addCandidate(candidateC);

        final riceRanked = engine.rankByRice();
        expect(riceRanked.first.id, 'cand-b');
        expect(riceRanked.last.id, 'cand-c');

        final iceRanked = engine.rankByIce();
        expect(iceRanked.first.id, 'cand-a');
        expect(iceRanked.last.id, 'cand-c');

        final compositeRanked = engine.rankByComposite();
        expect(compositeRanked.first.id, 'cand-b');
        expect(compositeRanked.last.id, 'cand-c');
      });
    });

    // ========================================================================
    // S10 — Experimentation for Discovery and Retention
    // ========================================================================
    group('S10 — Experimentation Engine & Funnels', () {
      test('Discovery funnel conversion and bottleneck detection', () {
        const funnel = DiscoveryFunnel(
          funnelId: 'onboarding-funnel',
          name: 'Onboarding to First Chat',
          steps: [
            FunnelStep(stepIndex: 0, stepName: 'App Open', completionsCount: 10000),
            FunnelStep(stepIndex: 1, stepName: 'Persona Selection', completionsCount: 7500),
            FunnelStep(stepIndex: 2, stepName: 'Voice Setup', completionsCount: 3000), // Drop of 4500
            FunnelStep(stepIndex: 3, stepName: 'First Chat Send', completionsCount: 2800), // Drop of 200
          ],
        );

        // Overall conversion: 2800 / 10000 = 28.0%
        expect(funnel.overallConversionRate, closeTo(28.0, 0.001));
        // Step 1 to 2 had the largest drop (4500 users lost)
        expect(funnel.highestDropOffStepIndex, 1);

        const emptyFunnel = DiscoveryFunnel(
          funnelId: 'empty',
          name: 'Empty',
          steps: [],
        );
        expect(emptyFunnel.overallConversionRate, 0.0);
        expect(emptyFunnel.highestDropOffStepIndex, 0);
      });

      test('Consistent deterministic variant assignment for users', () {
        const experiment = ExperimentDefinition(
          experimentId: 'exp_onboarding_cta',
          name: 'Onboarding CTA copy',
          variants: [
            ExperimentVariant(variantId: 'ctrl', name: 'Start Chatting', weight: 0.5),
            ExperimentVariant(variantId: 'var_a', name: 'Meet Your Companion', weight: 0.5),
          ],
        );

        // Deterministic: Same user always gets same variant
        final user1Variant = experiment.assignVariant('user_alice_123');
        final user1Repeat = experiment.assignVariant('user_alice_123');
        expect(user1Variant.variantId, user1Repeat.variantId);

        final user2Variant = experiment.assignVariant('user_bob_456');
        expect(user2Variant, isNotNull);

        coordinator.experimentation.registerExperiment(experiment);
        final assigned = coordinator.experimentation.assignUserToExperiment('exp_onboarding_cta', 'user_alice_123');
        expect(assigned?.variantId, user1Variant.variantId);
        expect(coordinator.experimentation.assignUserToExperiment('unknown_exp', 'user_1'), isNull);
      });

      test('Retention impact analysis calculations and adequacy validation', () {
        final analysis = coordinator.experimentation.evaluateRetentionImpact(
          controlRetentionRate: 35.0,
          variantRetentionRate: 42.0,
          controlSampleSize: 1500,
          variantSampleSize: 1500,
        );

        expect(analysis.absoluteLift, 7.0);
        expect(analysis.relativeLiftPercentage, closeTo(20.0, 0.01));
        expect(analysis.isStatisticallyAdequate, isTrue);
        expect(analysis.isPositiveImpact, isTrue);

        final underpowered = coordinator.experimentation.evaluateRetentionImpact(
          controlRetentionRate: 30.0,
          variantRetentionRate: 32.0,
          controlSampleSize: 50,
          variantSampleSize: 50,
        );
        expect(underpowered.isStatisticallyAdequate, isFalse);
        expect(underpowered.isPositiveImpact, isFalse);
      });
    });

    // ========================================================================
    // Master Coordinator Lifecycle & Baseline Seed
    // ========================================================================
    group('Master Coordinator Lifecycle', () {
      test('seedDefaultBaseline configures all 10 modules properly', () {
        coordinator.seedDefaultBaseline();

        final summary = coordinator.getHealthSummary();
        expect(summary.totalRoadmapItems, greaterThan(0));
        expect(summary.competitiveLeadershipAreasCount, greaterThan(0));
        expect(summary.walkingSkeletonStoryCompletionRate, greaterThan(0));
        expect(summary.totalADRs, greaterThan(0));
        expect(summary.totalGlossaryTerms, greaterThan(0));
        expect(summary.publishedReleases, greaterThan(0));
        expect(summary.activeFaqs, greaterThan(0));
        expect(summary.activeExperiments, greaterThan(0));

        final json = summary.toJson();
        expect(json, contains('totalRoadmapItems'));
        expect(json, contains('pointsByBucket'));
      });

      test('Singleton instance is accessible and retains state', () {
        final instance = StretchBacklogCoordinator.instance;
        expect(instance, isNotNull);
        instance.reset();
        expect(instance.roadmapBoard.items.isEmpty, isTrue);
      });
    });
  });
}
