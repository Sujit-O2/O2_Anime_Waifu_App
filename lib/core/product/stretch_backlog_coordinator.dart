import 'dart:convert';

// ============================================================================
// S1 — FULL ROADMAP BOARD WITH TAGS, EFFORT, AND RELEASE BUCKETS
// ============================================================================

/// Release planning buckets for the product roadmap (S1).
enum RoadmapBucket {
  now,
  next,
  later,
  future,
}

/// T-shirt effort sizing for roadmap planning (S1).
enum TShirtEffort {
  xs(1),
  s(2),
  m(3),
  l(5),
  xl(8),
  xxl(13);

  final int defaultPoints;
  const TShirtEffort(this.defaultPoints);
}

/// Release milestone definition (S1).
class RoadmapMilestone {
  final String id;
  final String name;
  final String targetVersion;
  final DateTime targetDate;
  final String objective;
  final bool isCompleted;

  const RoadmapMilestone({
    required this.id,
    required this.name,
    required this.targetVersion,
    required this.targetDate,
    required this.objective,
    this.isCompleted = false,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'targetVersion': targetVersion,
        'targetDate': targetDate.toIso8601String(),
        'objective': objective,
        'isCompleted': isCompleted,
      };
}

/// Single item within the product roadmap board (S1).
class RoadmapItem {
  final String id;
  final String title;
  final String description;
  final RoadmapBucket bucket;
  final String milestoneId;
  final Set<String> tags;
  final TShirtEffort effort;
  final int storyPoints;
  final String owner;
  final String status;

  const RoadmapItem({
    required this.id,
    required this.title,
    required this.description,
    required this.bucket,
    required this.milestoneId,
    required this.tags,
    required this.effort,
    required this.storyPoints,
    required this.owner,
    this.status = 'planned',
  });

  RoadmapItem copyWith({
    String? id,
    String? title,
    String? description,
    RoadmapBucket? bucket,
    String? milestoneId,
    Set<String>? tags,
    TShirtEffort? effort,
    int? storyPoints,
    String? owner,
    String? status,
  }) {
    return RoadmapItem(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      bucket: bucket ?? this.bucket,
      milestoneId: milestoneId ?? this.milestoneId,
      tags: tags ?? this.tags,
      effort: effort ?? this.effort,
      storyPoints: storyPoints ?? this.storyPoints,
      owner: owner ?? this.owner,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'description': description,
        'bucket': bucket.name,
        'milestoneId': milestoneId,
        'tags': tags.toList(),
        'effort': effort.name,
        'storyPoints': storyPoints,
        'owner': owner,
        'status': status,
      };
}

/// Manages roadmap board, milestone aggregation, and filtering (S1).
class RoadmapBoardManager {
  final Map<String, RoadmapMilestone> _milestones = {};
  final Map<String, RoadmapItem> _items = {};

  List<RoadmapMilestone> get milestones => _milestones.values.toList();
  List<RoadmapItem> get items => _items.values.toList();

  void registerMilestone(RoadmapMilestone milestone) {
    _milestones[milestone.id] = milestone;
  }

  void addOrUpdateItem(RoadmapItem item) {
    _items[item.id] = item;
  }

  bool removeItem(String id) {
    return _items.remove(id) != null;
  }

  List<RoadmapItem> getItemsByBucket(RoadmapBucket bucket) {
    return _items.values.where((item) => item.bucket == bucket).toList();
  }

  List<RoadmapItem> getItemsByMilestone(String milestoneId) {
    return _items.values
        .where((item) => item.milestoneId == milestoneId)
        .toList();
  }

  List<RoadmapItem> getItemsByTag(String tag) {
    final lowerTag = tag.toLowerCase().replaceAll('#', '');
    return _items.values.where((item) {
      return item.tags.any((t) => t.toLowerCase().replaceAll('#', '') == lowerTag);
    }).toList();
  }

  int calculateTotalStoryPoints(RoadmapBucket bucket) {
    return getItemsByBucket(bucket).fold<int>(0, (sum, i) => sum + i.storyPoints);
  }

  Map<RoadmapBucket, int> aggregatePointsByBucket() {
    final result = <RoadmapBucket, int>{};
    for (final bucket in RoadmapBucket.values) {
      result[bucket] = calculateTotalStoryPoints(bucket);
    }
    return result;
  }

  void clear() {
    _milestones.clear();
    _items.clear();
  }
}

// ============================================================================
// S2 — OPERATIONAL METRICS FOR ENGAGEMENT AND FEATURE SUCCESS
// ============================================================================

/// Retention cohort data snapshot (S2).
class RetentionCohort {
  final String cohortId;
  final DateTime cohortDate;
  final int initialUsersCount;
  final Map<int, int> retainedUsersByDay;

  const RetentionCohort({
    required this.cohortId,
    required this.cohortDate,
    required this.initialUsersCount,
    required this.retainedUsersByDay,
  });

  double getRetentionRate(int day) {
    if (initialUsersCount <= 0) return 0.0;
    final retained = retainedUsersByDay[day] ?? 0;
    return (retained / initialUsersCount) * 100.0;
  }

  Map<String, dynamic> toMap() => {
        'cohortId': cohortId,
        'cohortDate': cohortDate.toIso8601String(),
        'initialUsersCount': initialUsersCount,
        'retentionRates': {
          for (final day in retainedUsersByDay.keys)
            'day_$day': '${getRetentionRate(day).toStringAsFixed(1)}%',
        },
      };
}

/// Feature adoption velocity tracker (S2).
class FeatureAdoptionMetric {
  final String featureKey;
  final int eligibleUsers;
  final int adoptedUsers;
  final int daysSinceRelease;

  const FeatureAdoptionMetric({
    required this.featureKey,
    required this.eligibleUsers,
    required this.adoptedUsers,
    required this.daysSinceRelease,
  });

  double get adoptionPercentage =>
      eligibleUsers > 0 ? (adoptedUsers / eligibleUsers) * 100.0 : 0.0;

  double get adoptionVelocityRate =>
      daysSinceRelease > 0 ? adoptedUsers / daysSinceRelease : 0.0;

  Map<String, dynamic> toMap() => {
        'featureKey': featureKey,
        'eligibleUsers': eligibleUsers,
        'adoptedUsers': adoptedUsers,
        'daysSinceRelease': daysSinceRelease,
        'adoptionPercentage': adoptionPercentage,
        'adoptionVelocityRate': adoptionVelocityRate,
      };
}

/// Operational metrics engine for DAU/MAU, session durations, and cohorts (S2).
class OperationalMetricsTracker {
  final List<Duration> _recordedSessions = [];
  final Map<String, RetentionCohort> _cohorts = {};
  final Map<String, FeatureAdoptionMetric> _adoptionMetrics = {};

  void recordSessionDuration(Duration duration) {
    _recordedSessions.add(duration);
  }

  double calculateStickinessRatio({required int dau, required int mau}) {
    if (mau <= 0) return 0.0;
    final ratio = (dau / mau) * 100.0;
    return ratio > 100.0 ? 100.0 : ratio;
  }

  Duration get averageSessionDuration {
    if (_recordedSessions.isEmpty) return Duration.zero;
    final totalMs = _recordedSessions.fold<int>(0, (sum, d) => sum + d.inMilliseconds);
    return Duration(milliseconds: (totalMs / _recordedSessions.length).round());
  }

  Duration get p90SessionDuration {
    if (_recordedSessions.isEmpty) return Duration.zero;
    final sorted = List<Duration>.from(_recordedSessions)
      ..sort((a, b) => a.compareTo(b));
    final index = (sorted.length * 0.9).floor().clamp(0, sorted.length - 1);
    return sorted[index];
  }

  void registerCohort(RetentionCohort cohort) {
    _cohorts[cohort.cohortId] = cohort;
  }

  RetentionCohort? getCohort(String cohortId) => _cohorts[cohortId];

  void trackFeatureAdoption(FeatureAdoptionMetric metric) {
    _adoptionMetrics[metric.featureKey] = metric;
  }

  FeatureAdoptionMetric? getAdoption(String featureKey) => _adoptionMetrics[featureKey];

  void clear() {
    _recordedSessions.clear();
    _cohorts.clear();
    _adoptionMetrics.clear();
  }
}

// ============================================================================
// S3 — COMPETITIVE FEATURE COMPARISONS FOR PRODUCT DIRECTION
// ============================================================================

/// Competitor profile for capability comparison (S3).
class CompetitorProduct {
  final String id;
  final String name;
  final String description;
  final String primaryMarket;

  const CompetitorProduct({
    required this.id,
    required this.name,
    required this.description,
    required this.primaryMarket,
  });
}

/// Evaluates a single capability area against competitor offerings (S3).
class CapabilityEvaluation {
  final String capabilityName;
  final String category;
  final int importanceWeight; // 1 to 5
  final double o2Score; // 1.0 to 10.0
  final Map<String, double> competitorScores; // competitorId -> score
  final String differentiatorNote;

  const CapabilityEvaluation({
    required this.capabilityName,
    required this.category,
    required this.importanceWeight,
    required this.o2Score,
    required this.competitorScores,
    required this.differentiatorNote,
  });

  double get averageCompetitorScore {
    if (competitorScores.isEmpty) return 0.0;
    final total = competitorScores.values.fold<double>(0.0, (s, v) => s + v);
    return total / competitorScores.length;
  }

  double get competitiveAdvantageDelta => o2Score - averageCompetitorScore;

  bool get isLeadershipArea => competitiveAdvantageDelta >= 1.5;
  bool get isParityRisk => competitiveAdvantageDelta <= -1.0;
}

/// Manages competitive feature comparisons and gap analysis (S3).
class CompetitiveMatrixManager {
  final Map<String, CompetitorProduct> _competitors = {};
  final List<CapabilityEvaluation> _evaluations = [];

  List<CompetitorProduct> get competitors => _competitors.values.toList();
  List<CapabilityEvaluation> get evaluations => List.unmodifiable(_evaluations);

  void registerCompetitor(CompetitorProduct competitor) {
    _competitors[competitor.id] = competitor;
  }

  void addCapabilityEvaluation(CapabilityEvaluation evaluation) {
    _evaluations.add(evaluation);
  }

  List<CapabilityEvaluation> getLeadershipDifferentiators() {
    return _evaluations.where((e) => e.isLeadershipArea).toList();
  }

  List<CapabilityEvaluation> getParityRisks() {
    return _evaluations.where((e) => e.isParityRisk).toList();
  }

  double calculateNetCompetitiveAdvantageScore() {
    if (_evaluations.isEmpty) return 0.0;
    double weightedScore = 0.0;
    int totalWeight = 0;
    for (final e in _evaluations) {
      weightedScore += e.competitiveAdvantageDelta * e.importanceWeight;
      totalWeight += e.importanceWeight;
    }
    return totalWeight > 0 ? weightedScore / totalWeight : 0.0;
  }

  void clear() {
    _competitors.clear();
    _evaluations.clear();
  }
}

// ============================================================================
// S4 — USER STORY MAPPING FOR MAJOR APP EXPERIENCES
// ============================================================================

/// Slice priority for user story mapping (S4).
enum StorySlicePriority {
  walkingSkeleton(0, 'Walking Skeleton (MVP)'),
  slice1Lovable(1, 'Slice 1 (Delight & Lovable)'),
  slice2Habit(2, 'Slice 2 (Engagement & Habit)'),
  slice3Scale(3, 'Slice 3 (Power & Scale)');

  final int level;
  final String label;
  const StorySlicePriority(this.level, this.label);
}

/// Single card in a user story map (S4).
class StoryCard {
  final String id;
  final String title;
  final String userStory;
  final List<String> acceptanceCriteria;
  final StorySlicePriority slice;
  final String targetRelease;
  final bool isImplemented;

  const StoryCard({
    required this.id,
    required this.title,
    required this.userStory,
    required this.acceptanceCriteria,
    required this.slice,
    required this.targetRelease,
    this.isImplemented = false,
  });
}

/// User step within a backbone activity (S4).
class UserStep {
  final String id;
  final String name;
  final int stepOrder;
  final List<StoryCard> stories;

  const UserStep({
    required this.id,
    required this.name,
    required this.stepOrder,
    this.stories = const [],
  });
}

/// Backbone activity representing top-level user journey (S4).
class BackboneActivity {
  final String id;
  final String name;
  final String description;
  final int activityOrder;
  final List<UserStep> userSteps;

  const BackboneActivity({
    required this.id,
    required this.name,
    required this.description,
    required this.activityOrder,
    this.userSteps = const [],
  });
}

/// Manages user story maps across primary app experiences (S4).
class UserStoryMapManager {
  final Map<String, BackboneActivity> _activities = {};

  List<BackboneActivity> get activities {
    final list = _activities.values.toList();
    list.sort((a, b) => a.activityOrder.compareTo(b.activityOrder));
    return list;
  }

  void registerActivity(BackboneActivity activity) {
    _activities[activity.id] = activity;
  }

  List<StoryCard> getAllStoriesForSlice(StorySlicePriority slice) {
    final result = <StoryCard>[];
    for (final act in _activities.values) {
      for (final step in act.userSteps) {
        result.addAll(step.stories.where((s) => s.slice == slice));
      }
    }
    return result;
  }

  double calculateSliceCompletionRate(StorySlicePriority slice) {
    final stories = getAllStoriesForSlice(slice);
    if (stories.isEmpty) return 0.0;
    final done = stories.where((s) => s.isImplemented).length;
    return (done / stories.length) * 100.0;
  }

  void clear() {
    _activities.clear();
  }
}

// ============================================================================
// S5 — QUALITY CHECKS AND DESIGN REVIEW LOOPS
// ============================================================================

/// Design token compliance checklist item (S5).
class DesignTokenCheck {
  final bool spacingCompliant;
  final bool typographyCompliant;
  final bool colorPaletteCompliant;
  final List<String> violations;

  const DesignTokenCheck({
    required this.spacingCompliant,
    required this.typographyCompliant,
    required this.colorPaletteCompliant,
    this.violations = const [],
  });

  bool get isPassed =>
      spacingCompliant && typographyCompliant && colorPaletteCompliant && violations.isEmpty;
}

/// Accessibility audit sign-off record (S5).
class A11ySignOffRecord {
  final bool contrastRatioPassed;
  final bool touchTargetSizingPassed;
  final bool screenReaderLabelsPassed;
  final bool reduceMotionSupported;
  final String? auditorName;

  const A11ySignOffRecord({
    required this.contrastRatioPassed,
    required this.touchTargetSizingPassed,
    required this.screenReaderLabelsPassed,
    required this.reduceMotionSupported,
    this.auditorName,
  });

  bool get isApproved =>
      contrastRatioPassed &&
      touchTargetSizingPassed &&
      screenReaderLabelsPassed &&
      reduceMotionSupported;
}

/// Performance budget limit validation (S5).
class PerformanceBudgetCheck {
  final int coldStartMs;
  final int maxColdStartBudgetMs;
  final double jankFramePercentage;
  final double maxJankFrameBudgetPercentage;
  final int memoryUsageMb;
  final int maxMemoryBudgetMb;

  const PerformanceBudgetCheck({
    required this.coldStartMs,
    this.maxColdStartBudgetMs = 1200,
    required this.jankFramePercentage,
    this.maxJankFrameBudgetPercentage = 2.0,
    required this.memoryUsageMb,
    this.maxMemoryBudgetMb = 200,
  });

  bool get isColdStartWithinBudget => coldStartMs <= maxColdStartBudgetMs;
  bool get isJankWithinBudget => jankFramePercentage <= maxJankFrameBudgetPercentage;
  bool get isMemoryWithinBudget => memoryUsageMb <= maxMemoryBudgetMb;

  bool get isPassed =>
      isColdStartWithinBudget && isJankWithinBudget && isMemoryWithinBudget;
}

/// Overall staging approval gate evaluation result (S5).
class GateEvaluationResult {
  final bool isApproved;
  final List<String> blockingReasons;
  final List<String> warnings;

  const GateEvaluationResult({
    required this.isApproved,
    this.blockingReasons = const [],
    this.warnings = const [],
  });
}

/// Manages quality checks and staging approval review gates (S5).
class DesignReviewQualityGate {
  GateEvaluationResult evaluateStagingGate({
    required DesignTokenCheck designTokens,
    required A11ySignOffRecord a11ySignOff,
    required PerformanceBudgetCheck performance,
    required double automatedTestPassRate,
    required int criticalBugsCount,
  }) {
    final blockers = <String>[];
    final warnings = <String>[];

    if (!designTokens.isPassed) {
      blockers.add('Design tokens non-compliant: ${designTokens.violations.join(', ')}');
    }
    if (!a11ySignOff.isApproved) {
      blockers.add('Accessibility sign-off incomplete or failed standard checks.');
    }
    if (!performance.isPassed) {
      if (!performance.isColdStartWithinBudget) {
        blockers.add('Cold start latency exceeded budget (${performance.coldStartMs}ms > ${performance.maxColdStartBudgetMs}ms)');
      }
      if (!performance.isJankWithinBudget) {
        blockers.add('Jank frames exceeded budget (${performance.jankFramePercentage}% > ${performance.maxJankFrameBudgetPercentage}%)');
      }
      if (!performance.isMemoryWithinBudget) {
        blockers.add('Memory usage exceeded budget (${performance.memoryUsageMb}MB > ${performance.maxMemoryBudgetMb}MB)');
      }
    }
    if (criticalBugsCount > 0) {
      blockers.add('$criticalBugsCount P0/P1 critical bugs open in staging.');
    }
    if (automatedTestPassRate < 95.0) {
      blockers.add('Automated test pass rate below required 95% ($automatedTestPassRate%).');
    } else if (automatedTestPassRate < 99.0) {
      warnings.add('Automated test pass rate is between 95% and 99% ($automatedTestPassRate%).');
    }

    return GateEvaluationResult(
      isApproved: blockers.isEmpty,
      blockingReasons: blockers,
      warnings: warnings,
    );
  }
}

// ============================================================================
// S6 — PRODUCT KNOWLEDGE BASE FOR FUTURE CONTRIBUTORS
// ============================================================================

/// Status for an Architecture Decision Record (S6).
enum AdrStatus { proposed, accepted, deprecated, superseded }

/// Architecture Decision Record (S6).
class ArchitectureDecisionRecord {
  final String id;
  final String title;
  final AdrStatus status;
  final DateTime date;
  final String context;
  final String decision;
  final List<String> consequencesPositive;
  final List<String> consequencesNegative;

  const ArchitectureDecisionRecord({
    required this.id,
    required this.title,
    required this.status,
    required this.date,
    required this.context,
    required this.decision,
    required this.consequencesPositive,
    required this.consequencesNegative,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'status': status.name,
        'date': date.toIso8601String(),
        'context': context,
        'decision': decision,
        'consequencesPositive': consequencesPositive,
        'consequencesNegative': consequencesNegative,
      };
}

/// Domain glossary term (S6).
class DomainTerm {
  final String term;
  final String definition;
  final String category;
  final List<String> relatedTerms;

  const DomainTerm({
    required this.term,
    required this.definition,
    required this.category,
    this.relatedTerms = const [],
  });
}

/// Architectural system topology node (S6).
class SystemTopologyNode {
  final String componentName;
  final String layer;
  final List<String> dependencies;
  final String primaryResponsibilities;

  const SystemTopologyNode({
    required this.componentName,
    required this.layer,
    required this.dependencies,
    required this.primaryResponsibilities,
  });
}

/// Knowledge base manager for contributors, ADRs, glossary, and topology (S6).
class ProductKnowledgeBase {
  final Map<String, ArchitectureDecisionRecord> _adrs = {};
  final Map<String, DomainTerm> _glossary = {};
  final Map<String, SystemTopologyNode> _topologyNodes = {};

  List<ArchitectureDecisionRecord> get adrs => _adrs.values.toList();
  List<DomainTerm> get terms => _glossary.values.toList();
  List<SystemTopologyNode> get topology => _topologyNodes.values.toList();

  void registerADR(ArchitectureDecisionRecord adr) {
    _adrs[adr.id] = adr;
  }

  ArchitectureDecisionRecord? getADR(String id) => _adrs[id];

  List<ArchitectureDecisionRecord> getADRsByStatus(AdrStatus status) {
    return _adrs.values.where((a) => a.status == status).toList();
  }

  void addDomainTerm(DomainTerm term) {
    _glossary[term.term.toLowerCase()] = term;
  }

  DomainTerm? findTerm(String term) => _glossary[term.toLowerCase()];

  void registerTopologyNode(SystemTopologyNode node) {
    _topologyNodes[node.componentName] = node;
  }

  SystemTopologyNode? getTopologyNode(String componentName) =>
      _topologyNodes[componentName];

  void clear() {
    _adrs.clear();
    _glossary.clear();
    _topologyNodes.clear();
  }
}

// ============================================================================
// S7 — RELEASE NOTES AND MILESTONE SUMMARIES
// ============================================================================

/// Breaking change notice with upgrade instructions (S7).
class BreakingChangeNotice {
  final String area;
  final String description;
  final String migrationSteps;

  const BreakingChangeNotice({
    required this.area,
    required this.description,
    required this.migrationSteps,
  });
}

/// Comprehensive milestone release changelog (S7).
class ReleaseChangelog {
  final String version;
  final String codename;
  final DateTime releaseDate;
  final List<String> highlights;
  final List<String> features;
  final List<String> improvements;
  final List<String> bugFixes;
  final List<BreakingChangeNotice> breakingChanges;

  const ReleaseChangelog({
    required this.version,
    required this.codename,
    required this.releaseDate,
    required this.highlights,
    required this.features,
    required this.improvements,
    required this.bugFixes,
    this.breakingChanges = const [],
  });

  String generateMarkdownNotes() {
    final buffer = StringBuffer();
    buffer.writeln('# Release $version — "$codename"');
    buffer.writeln('**Release Date:** ${releaseDate.toIso8601String().substring(0, 10)}\n');

    if (highlights.isNotEmpty) {
      buffer.writeln('### 🌟 Highlights');
      for (final h in highlights) {
        buffer.writeln('- $h');
      }
      buffer.writeln();
    }

    if (features.isNotEmpty) {
      buffer.writeln('### 🚀 New Features');
      for (final f in features) {
        buffer.writeln('- $f');
      }
      buffer.writeln();
    }

    if (improvements.isNotEmpty) {
      buffer.writeln('### ⚡ Improvements & Performance');
      for (final i in improvements) {
        buffer.writeln('- $i');
      }
      buffer.writeln();
    }

    if (bugFixes.isNotEmpty) {
      buffer.writeln('### 🛠️ Bug Fixes');
      for (final b in bugFixes) {
        buffer.writeln('- $b');
      }
      buffer.writeln();
    }

    if (breakingChanges.isNotEmpty) {
      buffer.writeln('### ⚠️ Breaking Changes & Upgrade Guide');
      for (final bc in breakingChanges) {
        buffer.writeln('#### ${bc.area}');
        buffer.writeln('${bc.description}\n');
        buffer.writeln('**Migration:** ${bc.migrationSteps}\n');
      }
    }

    return buffer.toString();
  }
}

/// Release notes generator and registry (S7).
class ReleaseNotesEngine {
  final Map<String, ReleaseChangelog> _releases = {};

  List<ReleaseChangelog> get releases => _releases.values.toList();

  void registerRelease(ReleaseChangelog changelog) {
    _releases[changelog.version] = changelog;
  }

  ReleaseChangelog? getRelease(String version) => _releases[version];

  String? getFormattedChangelog(String version) {
    return _releases[version]?.generateMarkdownNotes();
  }

  void clear() {
    _releases.clear();
  }
}

// ============================================================================
// S8 — USER SUPPORT AND FEATURE EDUCATION CONTENT
// ============================================================================

/// Single step within an interactive walkthrough tour (S8).
class WalkthroughStep {
  final int stepIndex;
  final String targetWidgetKey;
  final String title;
  final String description;
  final String tooltipPosition;
  final bool requiresAction;

  const WalkthroughStep({
    required this.stepIndex,
    required this.targetWidgetKey,
    required this.title,
    required this.description,
    this.tooltipPosition = 'bottom',
    this.requiresAction = false,
  });
}

/// Interactive walkthrough tour configuration (S8).
class WalkthroughTour {
  final String tourId;
  final String featureKey;
  final String title;
  final List<WalkthroughStep> steps;

  const WalkthroughTour({
    required this.tourId,
    required this.featureKey,
    required this.title,
    required this.steps,
  });
}

/// In-app feature onboarding card (S8).
class FeatureOnboardingCard {
  final String cardId;
  final String featureKey;
  final String title;
  final String summary;
  final String primaryCtaText;
  final String? deepLinkRoute;

  const FeatureOnboardingCard({
    required this.cardId,
    required this.featureKey,
    required this.title,
    required this.summary,
    required this.primaryCtaText,
    this.deepLinkRoute,
  });
}

/// Context-sensitive FAQ entry (S8).
class FaqItem {
  final String id;
  final String category;
  final String question;
  final String answer;
  final List<String> tags;

  const FaqItem({
    required this.id,
    required this.category,
    required this.question,
    required this.answer,
    this.tags = const [],
  });
}

/// Central user education, tours, and FAQ manager (S8).
class UserEducationCenter {
  final Map<String, WalkthroughTour> _tours = {};
  final Map<String, FeatureOnboardingCard> _cards = {};
  final List<FaqItem> _faqs = [];
  final Set<String> _completedTours = {};

  void registerTour(WalkthroughTour tour) {
    _tours[tour.tourId] = tour;
  }

  WalkthroughTour? getTour(String tourId) => _tours[tourId];

  void completeTour(String tourId) {
    _completedTours.add(tourId);
  }

  bool isTourCompleted(String tourId) => _completedTours.contains(tourId);

  void registerOnboardingCard(FeatureOnboardingCard card) {
    _cards[card.cardId] = card;
  }

  List<FeatureOnboardingCard> get onboardingCards => _cards.values.toList();

  void registerFaq(FaqItem faq) {
    _faqs.add(faq);
  }

  List<FaqItem> searchFaqs({String? query, String? category}) {
    return _faqs.where((f) {
      if (category != null && f.category != category) return false;
      if (query == null || query.isEmpty) return true;
      final q = query.toLowerCase();
      return f.question.toLowerCase().contains(q) ||
          f.answer.toLowerCase().contains(q) ||
          f.tags.any((t) => t.toLowerCase().contains(q));
    }).toList();
  }

  void clear() {
    _tours.clear();
    _cards.clear();
    _faqs.clear();
    _completedTours.clear();
  }
}

// ============================================================================
// S9 — ROADMAPPING, PRIORITIZATION, AND PERIODIC REVIEW ENGINE
// ============================================================================

/// Parameters for RICE scoring (S9).
class RiceParameters {
  final double reach; // users impacted per cycle
  final double impact; // 0.25 (minimal), 0.5 (low), 1.0 (medium), 2.0 (high), 3.0 (massive)
  final double confidence; // 0.5 (low), 0.8 (medium), 1.0 (high)
  final double effort; // Person-weeks / sprint effort (> 0)

  const RiceParameters({
    required this.reach,
    required this.impact,
    required this.confidence,
    required this.effort,
  });

  double calculateRiceScore() {
    if (effort <= 0) return 0.0;
    return (reach * impact * confidence) / effort;
  }
}

/// Parameters for ICE scoring (S9).
class IceParameters {
  final double impact; // 1 to 10
  final double confidence; // 1 to 10
  final double ease; // 1 to 10

  const IceParameters({
    required this.impact,
    required this.confidence,
    required this.ease,
  });

  double calculateIceScore() {
    return (impact * confidence * ease) / 10.0;
  }
}

/// Backlog candidate for automated ranking and scoring (S9).
class PrioritizationCandidate {
  final String id;
  final String title;
  final RiceParameters rice;
  final IceParameters ice;

  const PrioritizationCandidate({
    required this.id,
    required this.title,
    required this.rice,
    required this.ice,
  });

  double get riceScore => rice.calculateRiceScore();
  double get iceScore => ice.calculateIceScore();

  /// Combined composite score weighting RICE 60% and ICE 40%.
  double get compositeScore => (riceScore * 0.6) + (iceScore * 0.4);
}

/// Scoring and automated priority ranking engine (S9).
class PrioritizationEngine {
  final List<PrioritizationCandidate> _candidates = [];

  void addCandidate(PrioritizationCandidate candidate) {
    _candidates.add(candidate);
  }

  List<PrioritizationCandidate> rankByRice() {
    final list = List<PrioritizationCandidate>.from(_candidates);
    list.sort((a, b) => b.riceScore.compareTo(a.riceScore));
    return list;
  }

  List<PrioritizationCandidate> rankByIce() {
    final list = List<PrioritizationCandidate>.from(_candidates);
    list.sort((a, b) => b.iceScore.compareTo(a.iceScore));
    return list;
  }

  List<PrioritizationCandidate> rankByComposite() {
    final list = List<PrioritizationCandidate>.from(_candidates);
    list.sort((a, b) => b.compositeScore.compareTo(a.compositeScore));
    return list;
  }

  void clear() {
    _candidates.clear();
  }
}

// ============================================================================
// S10 — EXPERIMENTATION FOR DISCOVERY AND RETENTION IMPROVEMENTS
// ============================================================================

/// Step in a discovery or onboarding conversion funnel (S10).
class FunnelStep {
  final int stepIndex;
  final String stepName;
  final int completionsCount;

  const FunnelStep({
    required this.stepIndex,
    required this.stepName,
    required this.completionsCount,
  });
}

/// Funnel analysis representing drop-offs and conversions (S10).
class DiscoveryFunnel {
  final String funnelId;
  final String name;
  final List<FunnelStep> steps;

  const DiscoveryFunnel({
    required this.funnelId,
    required this.name,
    required this.steps,
  });

  double get overallConversionRate {
    if (steps.isEmpty || steps.first.completionsCount <= 0) return 0.0;
    return (steps.last.completionsCount / steps.first.completionsCount) * 100.0;
  }

  /// Finds the step index with the highest absolute user drop-off.
  int get highestDropOffStepIndex {
    if (steps.length < 2) return 0;
    int maxDrop = -1;
    int bottleneckIndex = 0;
    for (int i = 0; i < steps.length - 1; i++) {
      final drop = steps[i].completionsCount - steps[i + 1].completionsCount;
      if (drop > maxDrop) {
        maxDrop = drop;
        bottleneckIndex = i;
      }
    }
    return bottleneckIndex;
  }
}

/// Experiment variant for retention / discovery AB tests (S10).
class ExperimentVariant {
  final String variantId;
  final String name;
  final double weight; // e.g. 0.5 for 50%

  const ExperimentVariant({
    required this.variantId,
    required this.name,
    required this.weight,
  });
}

/// Experiment configuration (S10).
class ExperimentDefinition {
  final String experimentId;
  final String name;
  final List<ExperimentVariant> variants;

  const ExperimentDefinition({
    required this.experimentId,
    required this.name,
    required this.variants,
  });

  /// Deterministically assigns user to a variant using string hash modulo 1000.
  ExperimentVariant assignVariant(String userId) {
    if (variants.isEmpty) {
      throw StateError('Experiment has no variants defined');
    }
    final hashInput = '$userId:$experimentId';
    final hashVal = hashInput.codeUnits.fold<int>(0, (acc, c) => (acc * 31 + c) & 0x7FFFFFFF);
    final bucketRatio = (hashVal % 1000) / 1000.0;

    double cumulative = 0.0;
    for (final variant in variants) {
      cumulative += variant.weight;
      if (bucketRatio <= cumulative) {
        return variant;
      }
    }
    return variants.last;
  }
}

/// Retention impact calculation comparing variant vs control (S10).
class RetentionImpactAnalysis {
  final double controlRetentionRate;
  final double variantRetentionRate;
  final int controlSampleSize;
  final int variantSampleSize;

  const RetentionImpactAnalysis({
    required this.controlRetentionRate,
    required this.variantRetentionRate,
    required this.controlSampleSize,
    required this.variantSampleSize,
  });

  double get absoluteLift => variantRetentionRate - controlRetentionRate;

  double get relativeLiftPercentage =>
      controlRetentionRate > 0 ? (absoluteLift / controlRetentionRate) * 100.0 : 0.0;

  bool get isStatisticallyAdequate =>
      controlSampleSize >= 100 && variantSampleSize >= 100;

  bool get isPositiveImpact => absoluteLift > 0.0 && isStatisticallyAdequate;
}

/// Central experimentation engine for funnels, variants, and retention (S10).
class ExperimentationEngine {
  final Map<String, DiscoveryFunnel> _funnels = {};
  final Map<String, ExperimentDefinition> _experiments = {};

  void registerFunnel(DiscoveryFunnel funnel) {
    _funnels[funnel.funnelId] = funnel;
  }

  DiscoveryFunnel? getFunnel(String funnelId) => _funnels[funnelId];

  void registerExperiment(ExperimentDefinition experiment) {
    _experiments[experiment.experimentId] = experiment;
  }

  ExperimentVariant? assignUserToExperiment(String experimentId, String userId) {
    final exp = _experiments[experimentId];
    if (exp == null) return null;
    return exp.assignVariant(userId);
  }

  RetentionImpactAnalysis evaluateRetentionImpact({
    required double controlRetentionRate,
    required double variantRetentionRate,
    required int controlSampleSize,
    required int variantSampleSize,
  }) {
    return RetentionImpactAnalysis(
      controlRetentionRate: controlRetentionRate,
      variantRetentionRate: variantRetentionRate,
      controlSampleSize: controlSampleSize,
      variantSampleSize: variantSampleSize,
    );
  }

  void clear() {
    _funnels.clear();
    _experiments.clear();
  }
}

// ============================================================================
// COMPREHENSIVE COORDINATOR (S1 THROUGH S10)
// ============================================================================

/// Complete stretch backlog health and execution summary.
class StretchBacklogHealthSummary {
  final int totalRoadmapItems;
  final Map<RoadmapBucket, int> pointsByBucket;
  final int competitiveLeadershipAreasCount;
  final int competitiveParityRisksCount;
  final double walkingSkeletonStoryCompletionRate;
  final int totalADRs;
  final int totalGlossaryTerms;
  final int publishedReleases;
  final int activeFaqs;
  final int activeExperiments;

  const StretchBacklogHealthSummary({
    required this.totalRoadmapItems,
    required this.pointsByBucket,
    required this.competitiveLeadershipAreasCount,
    required this.competitiveParityRisksCount,
    required this.walkingSkeletonStoryCompletionRate,
    required this.totalADRs,
    required this.totalGlossaryTerms,
    required this.publishedReleases,
    required this.activeFaqs,
    required this.activeExperiments,
  });

  Map<String, dynamic> toMap() => {
        'totalRoadmapItems': totalRoadmapItems,
        'pointsByBucket': pointsByBucket.map((k, v) => MapEntry(k.name, v)),
        'competitiveLeadershipAreasCount': competitiveLeadershipAreasCount,
        'competitiveParityRisksCount': competitiveParityRisksCount,
        'walkingSkeletonStoryCompletionRate': walkingSkeletonStoryCompletionRate,
        'totalADRs': totalADRs,
        'totalGlossaryTerms': totalGlossaryTerms,
        'publishedReleases': publishedReleases,
        'activeFaqs': activeFaqs,
        'activeExperiments': activeExperiments,
      };

  String toJson() => jsonEncode(toMap());
}

/// Central coordinator class managing S1 through S10 product initiatives.
class StretchBacklogCoordinator {
  static final StretchBacklogCoordinator instance = StretchBacklogCoordinator();

  final RoadmapBoardManager roadmapBoard; // S1
  final OperationalMetricsTracker metricsTracker; // S2
  final CompetitiveMatrixManager competitiveMatrix; // S3
  final UserStoryMapManager storyMap; // S4
  final DesignReviewQualityGate qualityGate; // S5
  final ProductKnowledgeBase knowledgeBase; // S6
  final ReleaseNotesEngine releaseNotes; // S7
  final UserEducationCenter userEducation; // S8
  final PrioritizationEngine prioritization; // S9
  final ExperimentationEngine experimentation; // S10

  StretchBacklogCoordinator({
    RoadmapBoardManager? roadmapBoard,
    OperationalMetricsTracker? metricsTracker,
    CompetitiveMatrixManager? competitiveMatrix,
    UserStoryMapManager? storyMap,
    DesignReviewQualityGate? qualityGate,
    ProductKnowledgeBase? knowledgeBase,
    ReleaseNotesEngine? releaseNotes,
    UserEducationCenter? userEducation,
    PrioritizationEngine? prioritization,
    ExperimentationEngine? experimentation,
  })  : roadmapBoard = roadmapBoard ?? RoadmapBoardManager(),
        metricsTracker = metricsTracker ?? OperationalMetricsTracker(),
        competitiveMatrix = competitiveMatrix ?? CompetitiveMatrixManager(),
        storyMap = storyMap ?? UserStoryMapManager(),
        qualityGate = qualityGate ?? DesignReviewQualityGate(),
        knowledgeBase = knowledgeBase ?? ProductKnowledgeBase(),
        releaseNotes = releaseNotes ?? ReleaseNotesEngine(),
        userEducation = userEducation ?? UserEducationCenter(),
        prioritization = prioritization ?? PrioritizationEngine(),
        experimentation = experimentation ?? ExperimentationEngine();

  /// Resets all internal stores across all domains.
  void reset() {
    roadmapBoard.clear();
    metricsTracker.clear();
    competitiveMatrix.clear();
    storyMap.clear();
    knowledgeBase.clear();
    releaseNotes.clear();
    userEducation.clear();
    prioritization.clear();
    experimentation.clear();
  }

  /// Seeds default product baseline structures across all 10 areas.
  void seedDefaultBaseline() {
    reset();

    // S1 — Preseed Roadmap Milestones & Items
    roadmapBoard.registerMilestone(
      RoadmapMilestone(
        id: 'm-2.4',
        name: 'Companion Growth & Habits',
        targetVersion: '2.4.0',
        targetDate: DateTime(2026, 11, 15),
        objective: 'Drive D7/D30 stickiness and daily companionship habit loops.',
      ),
    );
    roadmapBoard.registerMilestone(
      RoadmapMilestone(
        id: 'm-3.0',
        name: 'Multiverse Live2D & Offline Voice',
        targetVersion: '3.0.0',
        targetDate: DateTime(2027, 1, 30),
        objective: 'Establish market leadership in local offline neural voice and 60fps avatar animation.',
      ),
    );

    roadmapBoard.addOrUpdateItem(
      const RoadmapItem(
        id: 'R-001',
        title: 'Offline Voice Neural Engine',
        description: 'Run voice inference locally with ONNX/Piper.',
        bucket: RoadmapBucket.now,
        milestoneId: 'm-2.4',
        tags: {'#ai-core', '#performance', '#offline'},
        effort: TShirtEffort.l,
        storyPoints: 5,
        owner: 'AI-Team',
      ),
    );
    roadmapBoard.addOrUpdateItem(
      const RoadmapItem(
        id: 'R-002',
        title: 'Habit Progression Quest System',
        description: 'Daily companion affinity milestones with streak locks.',
        bucket: RoadmapBucket.next,
        milestoneId: 'm-2.4',
        tags: {'#gamification', '#retention'},
        effort: TShirtEffort.m,
        storyPoints: 3,
        owner: 'Product-Eng',
      ),
    );

    // S3 — Preseed Competitive Matrix
    competitiveMatrix.registerCompetitor(
      const CompetitorProduct(
        id: 'c-charai',
        name: 'Character.ai',
        description: 'Cloud LLM conversational platform.',
        primaryMarket: 'Global Web & Mobile',
      ),
    );
    competitiveMatrix.registerCompetitor(
      const CompetitorProduct(
        id: 'c-replika',
        name: 'Replika',
        description: 'Virtual companion with 3D avatar & relationship levels.',
        primaryMarket: 'Mobile AI Companion',
      ),
    );

    competitiveMatrix.addCapabilityEvaluation(
      const CapabilityEvaluation(
        capabilityName: 'Offline Encrypted Memory Sovereignty',
        category: 'Privacy & Architecture',
        importanceWeight: 5,
        o2Score: 9.5,
        competitorScores: {'c-charai': 2.0, 'c-replika': 3.0},
        differentiatorNote: 'Full AES-256 local-first memory store with zero cloud surveillance.',
      ),
    );
    competitiveMatrix.addCapabilityEvaluation(
      const CapabilityEvaluation(
        capabilityName: 'Interactive Mini-Games & Live Mini-Adventures',
        category: 'Engagement & Gamification',
        importanceWeight: 4,
        o2Score: 8.8,
        competitorScores: {'c-charai': 3.5, 'c-replika': 6.0},
        differentiatorNote: 'Direct companion participation in RPG quests and memory puzzles.',
      ),
    );

    // S4 — Preseed User Story Map
    storyMap.registerActivity(
      const BackboneActivity(
        id: 'act-discovery',
        name: 'Discover & Onboard',
        description: 'First app open, personality calibration, and companion selection.',
        activityOrder: 1,
        userSteps: [
          UserStep(
            id: 'step-first-open',
            name: 'Personality Persona Match',
            stepOrder: 1,
            stories: [
              StoryCard(
                id: 'sc-01',
                title: 'Quick Personality Quiz',
                userStory: 'As a new user, I want a 3-question vibe check so my companion matches my energy.',
                acceptanceCriteria: ['Answer 3 questions', 'Preview matching persona', 'Confirm selection'],
                slice: StorySlicePriority.walkingSkeleton,
                targetRelease: '2.4.0',
                isImplemented: true,
              ),
              StoryCard(
                id: 'sc-02',
                title: 'Deep Voice Tone Customizer',
                userStory: 'As a user, I want to tweak pitch and cadence so the voice sounds perfect.',
                acceptanceCriteria: ['Pitch slider', 'Cadence slider', 'Instant audio preview'],
                slice: StorySlicePriority.slice1Lovable,
                targetRelease: '2.5.0',
                isImplemented: false,
              ),
            ],
          ),
        ],
      ),
    );

    // S6 — Preseed Architecture Decision Records & Glossary
    knowledgeBase.registerADR(
      ArchitectureDecisionRecord(
        id: 'ADR-001',
        title: 'Offline-First Local-First Hybrid Data Topology',
        status: AdrStatus.accepted,
        date: DateTime(2026, 8, 1),
        context: 'Companion emotional continuity requires offline resilience without cloud latency dependencies.',
        decision: 'Store all episodic memory, affinity state, and routines in local encrypted stores with opt-in async sync.',
        consequencesPositive: [
          'Zero latency companion response offline',
          'Ironclad user privacy and biometric safety',
          'Zero cloud hosting costs for memory persistence',
        ],
        consequencesNegative: [
          'Local storage migration complexity',
          'Client-side backup file handling required',
        ],
      ),
    );

    knowledgeBase.addDomainTerm(
      const DomainTerm(
        term: 'Affinity Level',
        definition: 'Numeric score (0-1000) measuring cumulative companion intimacy and mutual trust.',
        category: 'Companion Core',
        relatedTerms: ['Streak Lock', 'Memory Milestone', 'Persona Mood'],
      ),
    );

    // S7 — Preseed Release Changelog
    releaseNotes.registerRelease(
      ReleaseChangelog(
        version: '2.4.0',
        codename: 'Sakura Continuum',
        releaseDate: DateTime(2026, 11, 15),
        highlights: [
          'Offline Local Neural Voice synthesis support.',
          'Adaptive companion memory reflections in daily summaries.',
        ],
        features: [
          'New Habit Quest Tracker with affinity streak rewards.',
          'Dynamic background ambient soundscapes based on weather.',
        ],
        improvements: [
          'Startup latency decreased by 34% through parallel service bootstrap.',
          'Frame render budget locked under 16ms during Live2D interactions.',
        ],
        bugFixes: [
          'Fixed occasional chat bubble overlap on compact displays.',
          'Resolved TTS buffer pause on background audio interruptions.',
        ],
        breakingChanges: [
          const BreakingChangeNotice(
            area: 'Local Storage Schema v3',
            description: 'Memory tags migrated from flat string lists to structured tag objects.',
            migrationSteps: 'Run automatic migration via StorageMigrationController on boot.',
          ),
        ],
      ),
    );

    // S8 — Preseed Education & FAQs
    userEducation.registerTour(
      const WalkthroughTour(
        tourId: 'tour-first-chat',
        featureKey: 'chat_interface',
        title: 'Mastering Companion Conversations',
        steps: [
          WalkthroughStep(
            stepIndex: 1,
            targetWidgetKey: 'chat_mic_button',
            title: 'Hands-Free Voice Talk',
            description: 'Hold to speak or tap for continuous listening conversation.',
          ),
          WalkthroughStep(
            stepIndex: 2,
            targetWidgetKey: 'affinity_heart_indicator',
            title: 'Affection & Bonds',
            description: 'Watch your bond grow as you share memories and daily goals.',
          ),
        ],
      ),
    );

    userEducation.registerFaq(
      const FaqItem(
        id: 'faq-01',
        category: 'Privacy',
        question: 'Are my companion conversations stored on cloud servers?',
        answer: 'No. O2 Anime Waifu uses local-first encryption on your device. Your conversations never leave your phone unless you explicitly turn on cloud backup.',
        tags: ['privacy', 'encryption', 'storage'],
      ),
    );

    // S10 — Preseed Experiments
    experimentation.registerExperiment(
      const ExperimentDefinition(
        experimentId: 'exp_onboarding_vibe_check_v1',
        name: 'Interactive Vibe Check vs Plain Selector',
        variants: [
          ExperimentVariant(
            variantId: 'control',
            name: 'Standard Companion Picker',
            weight: 0.5,
          ),
          ExperimentVariant(
            variantId: 'variant_vibe_quiz',
            name: '3-Step Interactive Vibe Quiz',
            weight: 0.5,
          ),
        ],
      ),
    );
  }

  /// Calculates a consolidated health and readiness summary across all S1-S10 areas.
  StretchBacklogHealthSummary getHealthSummary() {
    final leaderships = competitiveMatrix.getLeadershipDifferentiators().length;
    final risks = competitiveMatrix.getParityRisks().length;
    final skeletonRate = storyMap.calculateSliceCompletionRate(StorySlicePriority.walkingSkeleton);

    return StretchBacklogHealthSummary(
      totalRoadmapItems: roadmapBoard.items.length,
      pointsByBucket: roadmapBoard.aggregatePointsByBucket(),
      competitiveLeadershipAreasCount: leaderships,
      competitiveParityRisksCount: risks,
      walkingSkeletonStoryCompletionRate: skeletonRate,
      totalADRs: knowledgeBase.adrs.length,
      totalGlossaryTerms: knowledgeBase.terms.length,
      publishedReleases: releaseNotes.releases.length,
      activeFaqs: userEducation.searchFaqs().length,
      activeExperiments: 1,
    );
  }
}
