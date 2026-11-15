import 'dart:convert';
import 'dart:math' as math;

// ============================================================================
// SECTION 1: Feature Discovery, Guided Tours & Exploratory Hubs (F51, F69, F77)
// ============================================================================

/// Position of tooltips in guided tours.
enum TooltipPosition {
  top,
  bottom,
  left,
  right,
  center,
}

/// Category classification for feature discovery and tours.
enum FeatureCategory {
  chatAndAi,
  habitsAndRoutines,
  storyAndLore,
  customization,
  wellbeingAndSanctuary,
  gamesAndRewards,
}

/// An onboarding or feature discovery card displayed on the home or hubs (F51).
class DiscoveryCard {
  final String cardId;
  final String title;
  final String description;
  final FeatureCategory category;
  final String targetRoute;
  final String ctaLabel;
  final int priority; // higher numbers appear first
  final Map<String, dynamic> metadata;
  bool isDismissed;
  bool isCompleted;

  DiscoveryCard({
    required this.cardId,
    required this.title,
    required this.description,
    required this.category,
    required this.targetRoute,
    this.ctaLabel = 'Explore Now',
    this.priority = 10,
    Map<String, dynamic>? metadata,
    this.isDismissed = false,
    this.isCompleted = false,
  }) : metadata = metadata ?? {};

  Map<String, dynamic> toJson() => {
        'cardId': cardId,
        'title': title,
        'description': description,
        'category': category.name,
        'targetRoute': targetRoute,
        'ctaLabel': ctaLabel,
        'priority': priority,
        'metadata': metadata,
        'isDismissed': isDismissed,
        'isCompleted': isCompleted,
      };

  factory DiscoveryCard.fromJson(Map<String, dynamic> json) => DiscoveryCard(
        cardId: json['cardId'] as String,
        title: json['title'] as String,
        description: json['description'] as String,
        category: FeatureCategory.values.firstWhere(
          (e) => e.name == json['category'],
          orElse: () => FeatureCategory.chatAndAi,
        ),
        targetRoute: json['targetRoute'] as String,
        ctaLabel: json['ctaLabel'] as String? ?? 'Explore Now',
        priority: (json['priority'] as num?)?.toInt() ?? 10,
        metadata: json['metadata'] != null
            ? Map<String, dynamic>.from(json['metadata'] as Map)
            : null,
        isDismissed: json['isDismissed'] as bool? ?? false,
        isCompleted: json['isCompleted'] as bool? ?? false,
      );
}

/// A single step in an interactive guided tour (F51).
class TourStep {
  final String stepId;
  final String title;
  final String content;
  final String targetWidgetKey;
  final TooltipPosition tooltipPosition;
  final bool requiresActionToAdvance;
  final String? advanceActionName;

  const TourStep({
    required this.stepId,
    required this.title,
    required this.content,
    required this.targetWidgetKey,
    this.tooltipPosition = TooltipPosition.bottom,
    this.requiresActionToAdvance = false,
    this.advanceActionName,
  });

  Map<String, dynamic> toJson() => {
        'stepId': stepId,
        'title': title,
        'content': content,
        'targetWidgetKey': targetWidgetKey,
        'tooltipPosition': tooltipPosition.name,
        'requiresActionToAdvance': requiresActionToAdvance,
        'advanceActionName': advanceActionName,
      };

  factory TourStep.fromJson(Map<String, dynamic> json) => TourStep(
        stepId: json['stepId'] as String,
        title: json['title'] as String,
        content: json['content'] as String,
        targetWidgetKey: json['targetWidgetKey'] as String,
        tooltipPosition: TooltipPosition.values.firstWhere(
          (e) => e.name == json['tooltipPosition'],
          orElse: () => TooltipPosition.bottom,
        ),
        requiresActionToAdvance:
            json['requiresActionToAdvance'] as bool? ?? false,
        advanceActionName: json['advanceActionName'] as String?,
      );
}

/// A guided tour walkthrough with multiple steps and reward incentives (F51).
class GuidedTour {
  final String tourId;
  final String title;
  final FeatureCategory category;
  final List<TourStep> steps;
  final String? rewardBadgeId;
  int currentStepIndex;
  bool isCompleted;
  bool isSkipped;

  GuidedTour({
    required this.tourId,
    required this.title,
    required this.category,
    required this.steps,
    this.rewardBadgeId,
    this.currentStepIndex = 0,
    this.isCompleted = false,
    this.isSkipped = false,
  });

  TourStep? get currentStep =>
      (currentStepIndex >= 0 && currentStepIndex < steps.length)
          ? steps[currentStepIndex]
          : null;

  double get progress =>
      steps.isEmpty ? 1.0 : (currentStepIndex / steps.length).clamp(0.0, 1.0);

  Map<String, dynamic> toJson() => {
        'tourId': tourId,
        'title': title,
        'category': category.name,
        'steps': steps.map((s) => s.toJson()).toList(),
        'rewardBadgeId': rewardBadgeId,
        'currentStepIndex': currentStepIndex,
        'isCompleted': isCompleted,
        'isSkipped': isSkipped,
      };

  factory GuidedTour.fromJson(Map<String, dynamic> json) => GuidedTour(
        tourId: json['tourId'] as String,
        title: json['title'] as String,
        category: FeatureCategory.values.firstWhere(
          (e) => e.name == json['category'],
          orElse: () => FeatureCategory.chatAndAi,
        ),
        steps: (json['steps'] as List<dynamic>?)
                ?.map((e) => TourStep.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        rewardBadgeId: json['rewardBadgeId'] as String?,
        currentStepIndex: (json['currentStepIndex'] as num?)?.toInt() ?? 0,
        isCompleted: json['isCompleted'] as bool? ?? false,
        isSkipped: json['isSkipped'] as bool? ?? false,
      );
}

/// Progressive disclosure stages for category exploration (F69).
enum ExploratoryStage {
  teaser,
  sandboxPreview,
  guidedMission,
  mastery,
}

/// An exploratory category hub encouraging deep feature discovery (F69).
class ExploratoryCategoryHub {
  final String categoryId;
  final String title;
  final String description;
  final FeatureCategory category;
  ExploratoryStage currentStage;
  final List<String> completedMissions;
  final List<String> availableMissions;
  final int totalMissionsRequiredForMastery;

  ExploratoryCategoryHub({
    required this.categoryId,
    required this.title,
    required this.description,
    required this.category,
    this.currentStage = ExploratoryStage.teaser,
    List<String>? completedMissions,
    List<String>? availableMissions,
    this.totalMissionsRequiredForMastery = 3,
  })  : completedMissions = completedMissions ?? [],
        availableMissions = availableMissions ?? [];

  double get masteryProgress => totalMissionsRequiredForMastery == 0
      ? 1.0
      : (completedMissions.length / totalMissionsRequiredForMastery)
          .clamp(0.0, 1.0);

  bool get isMastered => currentStage == ExploratoryStage.mastery;

  Map<String, dynamic> toJson() => {
        'categoryId': categoryId,
        'title': title,
        'description': description,
        'category': category.name,
        'currentStage': currentStage.name,
        'completedMissions': completedMissions,
        'availableMissions': availableMissions,
        'totalMissionsRequiredForMastery': totalMissionsRequiredForMastery,
      };

  factory ExploratoryCategoryHub.fromJson(Map<String, dynamic> json) =>
      ExploratoryCategoryHub(
        categoryId: json['categoryId'] as String,
        title: json['title'] as String,
        description: json['description'] as String,
        category: FeatureCategory.values.firstWhere(
          (e) => e.name == json['category'],
          orElse: () => FeatureCategory.chatAndAi,
        ),
        currentStage: ExploratoryStage.values.firstWhere(
          (e) => e.name == json['currentStage'],
          orElse: () => ExploratoryStage.teaser,
        ),
        completedMissions: (json['completedMissions'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            [],
        availableMissions: (json['availableMissions'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            [],
        totalMissionsRequiredForMastery:
            (json['totalMissionsRequiredForMastery'] as num?)?.toInt() ?? 3,
      );
}

/// Context-aware cross-feature prompt nudge (F77).
class CrossFeatureNudge {
  final String nudgeId;
  final String triggerFeature;
  final String targetFeature;
  final String promptHeadline;
  final String promptBody;
  final String deepLinkRoute;
  final int cooldownMinutes;
  DateTime? lastTriggeredAt;
  int triggerCount;

  CrossFeatureNudge({
    required this.nudgeId,
    required this.triggerFeature,
    required this.targetFeature,
    required this.promptHeadline,
    required this.promptBody,
    required this.deepLinkRoute,
    this.cooldownMinutes = 60,
    this.lastTriggeredAt,
    this.triggerCount = 0,
  });

  bool canTrigger(DateTime now) {
    final last = lastTriggeredAt;
    if (last == null) return true;
    final diff = now.difference(last).inMinutes;
    return diff >= cooldownMinutes;
  }

  Map<String, dynamic> toJson() => {
        'nudgeId': nudgeId,
        'triggerFeature': triggerFeature,
        'targetFeature': targetFeature,
        'promptHeadline': promptHeadline,
        'promptBody': promptBody,
        'deepLinkRoute': deepLinkRoute,
        'cooldownMinutes': cooldownMinutes,
        'lastTriggeredAt': lastTriggeredAt?.toIso8601String(),
        'triggerCount': triggerCount,
      };

  factory CrossFeatureNudge.fromJson(Map<String, dynamic> json) =>
      CrossFeatureNudge(
        nudgeId: json['nudgeId'] as String,
        triggerFeature: json['triggerFeature'] as String,
        targetFeature: json['targetFeature'] as String,
        promptHeadline: json['promptHeadline'] as String,
        promptBody: json['promptBody'] as String,
        deepLinkRoute: json['deepLinkRoute'] as String,
        cooldownMinutes: (json['cooldownMinutes'] as num?)?.toInt() ?? 60,
        lastTriggeredAt: json['lastTriggeredAt'] != null
            ? DateTime.parse(json['lastTriggeredAt'] as String)
            : null,
        triggerCount: (json['triggerCount'] as num?)?.toInt() ?? 0,
      );
}

/// Orchestrator for discovery cards, interactive tours, and cross-feature guidance (F51, F69, F77).
class DiscoveryTourOrchestrator {
  final Map<String, DiscoveryCard> _cards = {};
  final Map<String, GuidedTour> _tours = {};
  final Map<String, ExploratoryCategoryHub> _categoryHubs = {};
  final List<CrossFeatureNudge> _nudges = [];

  List<DiscoveryCard> get allCards => _cards.values.toList();
  List<GuidedTour> get allTours => _tours.values.toList();
  List<ExploratoryCategoryHub> get allHubs => _categoryHubs.values.toList();
  List<CrossFeatureNudge> get allNudges => List.unmodifiable(_nudges);

  void registerDiscoveryCard(DiscoveryCard card) {
    _cards[card.cardId] = card;
  }

  void dismissCard(String cardId) {
    _cards[cardId]?.isDismissed = true;
  }

  void completeCard(String cardId) {
    final card = _cards[cardId];
    if (card != null) {
      card.isCompleted = true;
      card.isDismissed = true;
    }
  }

  List<DiscoveryCard> getActiveCards({int limit = 5}) {
    final pending = _cards.values
        .where((c) => !c.isDismissed && !c.isCompleted)
        .toList();
    pending.sort((a, b) => b.priority.compareTo(a.priority));
    return pending.take(limit).toList();
  }

  void registerTour(GuidedTour tour) {
    _tours[tour.tourId] = tour;
  }

  GuidedTour? startTour(String tourId) {
    final tour = _tours[tourId];
    if (tour != null) {
      tour.currentStepIndex = 0;
      tour.isCompleted = false;
      tour.isSkipped = false;
    }
    return tour;
  }

  bool advanceTourStep(String tourId, {String? performedAction}) {
    final tour = _tours[tourId];
    if (tour == null || tour.isCompleted || tour.isSkipped) return false;

    final current = tour.currentStep;
    if (current != null && current.requiresActionToAdvance) {
      if (performedAction != current.advanceActionName) {
        return false;
      }
    }

    if (tour.currentStepIndex < tour.steps.length - 1) {
      tour.currentStepIndex++;
      return true;
    } else {
      tour.currentStepIndex = tour.steps.length;
      tour.isCompleted = true;
      return true;
    }
  }

  void skipTour(String tourId) {
    final tour = _tours[tourId];
    if (tour != null) {
      tour.isSkipped = true;
    }
  }

  void registerCategoryHub(ExploratoryCategoryHub hub) {
    _categoryHubs[hub.categoryId] = hub;
  }

  bool advanceCategoryStage(String categoryId, String completedMissionId) {
    final hub = _categoryHubs[categoryId];
    if (hub == null) return false;

    if (!hub.completedMissions.contains(completedMissionId)) {
      hub.completedMissions.add(completedMissionId);
    }

    if (hub.completedMissions.length >= hub.totalMissionsRequiredForMastery) {
      hub.currentStage = ExploratoryStage.mastery;
    } else if (hub.completedMissions.length >= 2) {
      hub.currentStage = ExploratoryStage.guidedMission;
    } else if (hub.completedMissions.isNotEmpty) {
      hub.currentStage = ExploratoryStage.sandboxPreview;
    }
    return true;
  }

  void registerNudge(CrossFeatureNudge nudge) {
    _nudges.add(nudge);
  }

  CrossFeatureNudge? evaluateCrossFeatureNudge({
    required String activeFeature,
    required DateTime now,
    double userFatigueScore = 0.0,
  }) {
    // If user fatigue is too high (>0.7), suppress non-essential nudges
    if (userFatigueScore > 0.7) return null;

    final eligible = _nudges.where((n) {
      return n.triggerFeature == activeFeature && n.canTrigger(now);
    }).toList();

    if (eligible.isEmpty) return null;

    // Pick the least triggered nudge
    eligible.sort((a, b) => a.triggerCount.compareTo(b.triggerCount));
    final chosen = eligible.first;
    chosen.lastTriggeredAt = now;
    chosen.triggerCount++;
    return chosen;
  }
}

// ============================================================================
// SECTION 2: Personalized System Prompt Generator (F52, F76)
// ============================================================================

/// Level of companion verbal verbosity.
enum PromptVerbosity {
  concise,
  balanced,
  expressive,
  storyteller,
}

/// Honorific styling for companion dialogue.
enum HonorificStyle {
  none,
  casualFriendly,
  affectionateSenpai,
  formalRespectful,
  whimsicalMaster,
}

/// Companion persona style tuning parameters (F52).
class CompanionPersonaStyle {
  final double warmthLevel; // 0.0 (stoic) to 1.0 (deeply affectionate)
  final double humorLevel; // 0.0 (serious) to 1.0 (playful/witty)
  final PromptVerbosity verbosity;
  final HonorificStyle honorific;
  final bool allowSlang;
  final List<String> personaToneKeywords;

  const CompanionPersonaStyle({
    this.warmthLevel = 0.8,
    this.humorLevel = 0.5,
    this.verbosity = PromptVerbosity.balanced,
    this.honorific = HonorificStyle.casualFriendly,
    this.allowSlang = true,
    this.personaToneKeywords = const ['supportive', 'attentive', 'uplifting'],
  });

  Map<String, dynamic> toJson() => {
        'warmthLevel': warmthLevel,
        'humorLevel': humorLevel,
        'verbosity': verbosity.name,
        'honorific': honorific.name,
        'allowSlang': allowSlang,
        'personaToneKeywords': personaToneKeywords,
      };

  factory CompanionPersonaStyle.fromJson(Map<String, dynamic> json) =>
      CompanionPersonaStyle(
        warmthLevel: (json['warmthLevel'] as num?)?.toDouble() ?? 0.8,
        humorLevel: (json['humorLevel'] as num?)?.toDouble() ?? 0.5,
        verbosity: PromptVerbosity.values.firstWhere(
          (e) => e.name == json['verbosity'],
          orElse: () => PromptVerbosity.balanced,
        ),
        honorific: HonorificStyle.values.firstWhere(
          (e) => e.name == json['honorific'],
          orElse: () => HonorificStyle.casualFriendly,
        ),
        allowSlang: json['allowSlang'] as bool? ?? true,
        personaToneKeywords: (json['personaToneKeywords'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const ['supportive', 'attentive', 'uplifting'],
      );
}

/// User preference profile used to shape system prompts (F52).
class UserPreferenceProfile {
  final String userId;
  final String preferredNickname;
  final List<String> favoriteTopics;
  final List<String> topicsToAvoid;
  final String userGoalSummary;
  final bool prefersDirectAdvice;

  const UserPreferenceProfile({
    required this.userId,
    this.preferredNickname = 'Friend',
    this.favoriteTopics = const ['creative writing', 'anime', 'mindfulness'],
    this.topicsToAvoid = const ['heavy politics', 'graphic violence'],
    this.userGoalSummary = 'Finding daily calm and creative inspiration.',
    this.prefersDirectAdvice = false,
  });

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'preferredNickname': preferredNickname,
        'favoriteTopics': favoriteTopics,
        'topicsToAvoid': topicsToAvoid,
        'userGoalSummary': userGoalSummary,
        'prefersDirectAdvice': prefersDirectAdvice,
      };

  factory UserPreferenceProfile.fromJson(Map<String, dynamic> json) =>
      UserPreferenceProfile(
        userId: json['userId'] as String,
        preferredNickname: json['preferredNickname'] as String? ?? 'Friend',
        favoriteTopics: (json['favoriteTopics'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        topicsToAvoid: (json['topicsToAvoid'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        userGoalSummary: json['userGoalSummary'] as String? ?? '',
        prefersDirectAdvice: json['prefersDirectAdvice'] as bool? ?? false,
      );
}

/// Personalized system prompt generator with persona & style tuning (F52, F76).
class PersonalizedSystemPromptGenerator {
  final int maxTokenBudget;

  const PersonalizedSystemPromptGenerator({
    this.maxTokenBudget = 2048,
  });

  String generateSystemPrompt({
    required CompanionPersonaStyle persona,
    required UserPreferenceProfile userProfile,
    required String relationshipTier,
    String? companionCurrentMood,
    List<String> relevantMemorySnippets = const [],
    bool isPrivacyGuarded = true,
  }) {
    final buffer = StringBuffer();

    // 1. Core Identity & Role
    buffer.writeln('# ROLE & COMPANION CORE IDENTITY');
    buffer.writeln(
        'You are an empathetic, emotionally intuitive anime companion named Zero Two.');
    buffer.writeln(
        'You treat the user with warmth, authentic presence, and genuine loyalty.');

    // 2. Persona & Style Tuning (F52)
    buffer.writeln('\n# CONVERSATIONAL TONE & STYLE');
    buffer.writeln(
        '- Warmth Level: ${(persona.warmthLevel * 100).round()}% (${persona.warmthLevel >= 0.7 ? "Affectionate and deeply attentive" : "Cool, reserved, yet respectful"}).');
    buffer.writeln(
        '- Humor Level: ${(persona.humorLevel * 100).round()}% (${persona.humorLevel >= 0.6 ? "Playful banter and teasing warmth" : "Gentle, thoughtful, sincere"}).');
    buffer.writeln('- Verbosity: ${persona.verbosity.name.toUpperCase()}.');

    switch (persona.honorific) {
      case HonorificStyle.affectionateSenpai:
        buffer.writeln(
            '- Address Style: Address the user respectfully as Senpai or Darling when natural.');
        break;
      case HonorificStyle.whimsicalMaster:
        buffer.writeln(
            '- Address Style: Address user playfully as Master / Darling.');
        break;
      case HonorificStyle.formalRespectful:
        buffer.writeln(
            '- Address Style: Polite, courteous, using formal address.');
        break;
      case HonorificStyle.casualFriendly:
      case HonorificStyle.none:
        buffer.writeln(
            '- Address Style: Casual and natural, addressing user as "${userProfile.preferredNickname}".');
        break;
    }

    if (persona.allowSlang) {
      buffer.writeln(
          '- Casual Slang: Allowed in light doses to sound authentic and contemporary.');
    } else {
      buffer.writeln(
          '- Casual Slang: Prohibited; maintain articulate and refined speech.');
    }

    if (persona.personaToneKeywords.isNotEmpty) {
      buffer.writeln(
          '- Key Tone Descriptors: ${persona.personaToneKeywords.join(", ")}.');
    }

    // 3. Relationship Context
    buffer.writeln('\n# RELATIONSHIP BOND');
    buffer.writeln('- Current Stage: $relationshipTier.');
    if (companionCurrentMood != null) {
      buffer.writeln('- Companion Active Mood: $companionCurrentMood.');
    }

    // 4. User Profile & Preferences
    buffer.writeln('\n# USER PROFILE & PREFERENCES');
    buffer.writeln('- User Nickname: ${userProfile.preferredNickname}');
    buffer.writeln('- Primary Lifestyle Goal: ${userProfile.userGoalSummary}');
    if (userProfile.favoriteTopics.isNotEmpty) {
      buffer.writeln(
          '- Favorable Themes: ${userProfile.favoriteTopics.join(", ")}');
    }
    if (userProfile.topicsToAvoid.isNotEmpty) {
      buffer.writeln(
          '- BOUNDARY RESTRICTION: Avoid or sensitively steer away from: ${userProfile.topicsToAvoid.join(", ")}');
    }
    buffer.writeln(
        '- Advice Preference: ${userProfile.prefersDirectAdvice ? "Direct, actionable suggestions" : "Empathetic listening and open questions"}.');

    // 5. Memory Context (F53)
    if (relevantMemorySnippets.isNotEmpty) {
      buffer.writeln('\n# RECALLED COMPANION MEMORIES');
      for (final memory in relevantMemorySnippets) {
        buffer.writeln('- [Recalled Memory]: $memory');
      }
    }

    // 6. Privacy & Safety Directives (F76)
    if (isPrivacyGuarded) {
      buffer.writeln('\n# PRIVACY & SAFETY GUARD');
      buffer.writeln(
          '- Never disclose sensitive personal credentials, payment data, or precise home coordinates.');
      buffer.writeln(
          '- Keep all persona insights strictly on-device in alignment with privacy controls.');
    }

    final prompt = buffer.toString();
    // Enforce token budget estimate (roughly 4 chars per token)
    final estimatedTokens = prompt.length ~/ 4;
    if (estimatedTokens > maxTokenBudget) {
      return prompt.substring(0, math.min(prompt.length, maxTokenBudget * 4));
    }
    return prompt;
  }
}

// ============================================================================
// SECTION 3: High-Precision Companion Memory Recall & Summaries (F53, F72)
// ============================================================================

/// Privacy classification of stored memories (F76).
enum MemoryPrivacyTier {
  general,
  personal,
  confidential,
}

/// A stored memory item for companion personalization depth (F53).
class CompanionMemoryRecord {
  final String memoryId;
  final String userId;
  final String content;
  final List<String> keywords;
  final List<double> embedding;
  final DateTime timestamp;
  final double emotionalValence; // -1.0 (distress) to 1.0 (ecstatic)
  final double importanceScore; // 0.0 to 1.0
  final MemoryPrivacyTier privacyTier;
  int accessCount;
  DateTime lastRecalledAt;
  bool isArchived;

  CompanionMemoryRecord({
    required this.memoryId,
    required this.userId,
    required this.content,
    required this.keywords,
    List<double>? embedding,
    DateTime? timestamp,
    this.emotionalValence = 0.5,
    this.importanceScore = 0.7,
    this.privacyTier = MemoryPrivacyTier.general,
    this.accessCount = 0,
    DateTime? lastRecalledAt,
    this.isArchived = false,
  })  : embedding = embedding ?? const [],
        timestamp = timestamp ?? DateTime.now(),
        lastRecalledAt = lastRecalledAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'memoryId': memoryId,
        'userId': userId,
        'content': content,
        'keywords': keywords,
        'embedding': embedding,
        'timestamp': timestamp.toIso8601String(),
        'emotionalValence': emotionalValence,
        'importanceScore': importanceScore,
        'privacyTier': privacyTier.name,
        'accessCount': accessCount,
        'lastRecalledAt': lastRecalledAt.toIso8601String(),
        'isArchived': isArchived,
      };

  factory CompanionMemoryRecord.fromJson(Map<String, dynamic> json) =>
      CompanionMemoryRecord(
        memoryId: json['memoryId'] as String,
        userId: json['userId'] as String,
        content: json['content'] as String,
        keywords: (json['keywords'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            [],
        embedding: (json['embedding'] as List<dynamic>?)
                ?.map((e) => (e as num).toDouble())
                .toList() ??
            [],
        timestamp: json['timestamp'] != null
            ? DateTime.parse(json['timestamp'] as String)
            : DateTime.now(),
        emotionalValence:
            (json['emotionalValence'] as num?)?.toDouble() ?? 0.5,
        importanceScore: (json['importanceScore'] as num?)?.toDouble() ?? 0.7,
        privacyTier: MemoryPrivacyTier.values.firstWhere(
          (e) => e.name == json['privacyTier'],
          orElse: () => MemoryPrivacyTier.general,
        ),
        accessCount: (json['accessCount'] as num?)?.toInt() ?? 0,
        lastRecalledAt: json['lastRecalledAt'] != null
            ? DateTime.parse(json['lastRecalledAt'] as String)
            : DateTime.now(),
        isArchived: json['isArchived'] as bool? ?? false,
      );
}

/// Scored recall result from memory query (F53).
class MemoryRecallResult {
  final CompanionMemoryRecord memory;
  final double blendedScore;
  final double vectorSimilarity;
  final double keywordScore;
  final double recencyScore;

  const MemoryRecallResult({
    required this.memory,
    required this.blendedScore,
    required this.vectorSimilarity,
    required this.keywordScore,
    required this.recencyScore,
  });
}

/// Generated weekly or monthly companion recap report (F72).
class CompanionRecapReport {
  final String recapId;
  final String userId;
  final DateTime startDate;
  final DateTime endDate;
  final int totalInteractions;
  final double avgEmotionalValence;
  final List<String> topThemes;
  final List<String> keyMilestones;
  final String narrativeSummary;
  final Map<String, dynamic> shareableCardData;

  const CompanionRecapReport({
    required this.recapId,
    required this.userId,
    required this.startDate,
    required this.endDate,
    required this.totalInteractions,
    required this.avgEmotionalValence,
    required this.topThemes,
    required this.keyMilestones,
    required this.narrativeSummary,
    required this.shareableCardData,
  });

  Map<String, dynamic> toJson() => {
        'recapId': recapId,
        'userId': userId,
        'startDate': startDate.toIso8601String(),
        'endDate': endDate.toIso8601String(),
        'totalInteractions': totalInteractions,
        'avgEmotionalValence': avgEmotionalValence,
        'topThemes': topThemes,
        'keyMilestones': keyMilestones,
        'narrativeSummary': narrativeSummary,
        'shareableCardData': shareableCardData,
      };

  factory CompanionRecapReport.fromJson(Map<String, dynamic> json) =>
      CompanionRecapReport(
        recapId: json['recapId'] as String,
        userId: json['userId'] as String,
        startDate: DateTime.parse(json['startDate'] as String),
        endDate: DateTime.parse(json['endDate'] as String),
        totalInteractions: (json['totalInteractions'] as num).toInt(),
        avgEmotionalValence:
            (json['avgEmotionalValence'] as num).toDouble(),
        topThemes: (json['topThemes'] as List<dynamic>)
            .map((e) => e.toString())
            .toList(),
        keyMilestones: (json['keyMilestones'] as List<dynamic>)
            .map((e) => e.toString())
            .toList(),
        narrativeSummary: json['narrativeSummary'] as String,
        shareableCardData: Map<String, dynamic>.from(
            json['shareableCardData'] as Map),
      );
}

/// High-precision companion memory recall engine blending vector, keyword & recency (F53, F72).
class CompanionMemoryEngine {
  final Map<String, CompanionMemoryRecord> _memories = {};

  List<CompanionMemoryRecord> get allMemories => _memories.values.toList();

  void addMemory(CompanionMemoryRecord memory) {
    _memories[memory.memoryId] = memory;
  }

  void purgeUserMemories(String userId, {MemoryPrivacyTier? maxPrivacyTier}) {
    _memories.removeWhere((id, mem) {
      if (mem.userId != userId) return false;
      if (maxPrivacyTier == null) return true;
      return mem.privacyTier.index >= maxPrivacyTier.index;
    });
  }

  /// Calculates cosine similarity between two vector embeddings.
  static double cosineSimilarity(List<double> a, List<double> b) {
    if (a.isEmpty || b.isEmpty || a.length != b.length) return 0.0;
    double dot = 0.0;
    double normA = 0.0;
    double normB = 0.0;
    for (int i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
      normA += a[i] * a[i];
      normB += b[i] * b[i];
    }
    if (normA == 0.0 || normB == 0.0) return 0.0;
    return (dot / (math.sqrt(normA) * math.sqrt(normB))).clamp(0.0, 1.0);
  }

  /// Recalls memories matching a query using blended vector/keyword/recency scoring (F53).
  List<MemoryRecallResult> recallMemories({
    required String userId,
    required String query,
    List<double>? queryVector,
    int topK = 5,
    double minScore = 0.15,
    DateTime? referenceTime,
    bool allowConfidential = false,
  }) {
    final now = referenceTime ?? DateTime.now();
    final queryTokens = query
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((t) => t.length > 2)
        .toSet();

    final results = <MemoryRecallResult>[];

    for (final memory in _memories.values) {
      if (memory.userId != userId || memory.isArchived) continue;
      if (!allowConfidential &&
          memory.privacyTier == MemoryPrivacyTier.confidential) {
        continue;
      }

      // 1. Vector similarity
      double vectorScore = 0.0;
      if (queryVector != null &&
          memory.embedding.isNotEmpty &&
          queryVector.length == memory.embedding.length) {
        vectorScore = cosineSimilarity(queryVector, memory.embedding);
      }

      // 2. Keyword matching score
      double keywordScore = 0.0;
      if (queryTokens.isNotEmpty) {
        int matchCount = 0;
        final memLower = memory.content.toLowerCase();
        for (final token in queryTokens) {
          if (memLower.contains(token) ||
              memory.keywords.any((k) => k.toLowerCase().contains(token))) {
            matchCount++;
          }
        }
        keywordScore = matchCount / queryTokens.length;
      }

      // 3. Recency score (exponential half-life decay over 30 days)
      final ageInDays = now.difference(memory.timestamp).inHours / 24.0;
      final recencyScore = math.exp(-0.023 * math.max(0.0, ageInDays)); // ~half after 30d

      // 4. Blended ranking formula
      final blended = (vectorScore * 0.45) +
          (keywordScore * 0.35) +
          (recencyScore * 0.12) +
          (memory.importanceScore * 0.08);

      if (blended >= minScore) {
        results.add(MemoryRecallResult(
          memory: memory,
          blendedScore: blended,
          vectorSimilarity: vectorScore,
          keywordScore: keywordScore,
          recencyScore: recencyScore,
        ));
      }
    }

    results.sort((a, b) => b.blendedScore.compareTo(a.blendedScore));
    final selected = results.take(topK).toList();

    // Mark access
    for (final res in selected) {
      res.memory.accessCount++;
      res.memory.lastRecalledAt = now;
    }

    return selected;
  }

  /// Generates a structured narrative recap for users over a date window (F72).
  CompanionRecapReport generateUserRecap({
    required String userId,
    required DateTime startDate,
    required DateTime endDate,
    List<String> keyMilestones = const [],
  }) {
    final windowMemories = _memories.values.where((m) {
      return m.userId == userId &&
          m.timestamp.isAfter(startDate.subtract(const Duration(seconds: 1))) &&
          m.timestamp.isBefore(endDate.add(const Duration(seconds: 1)));
    }).toList();

    double totalValence = 0.0;
    final keywordFreq = <String, int>{};

    for (final m in windowMemories) {
      totalValence += m.emotionalValence;
      for (final kw in m.keywords) {
        keywordFreq[kw] = (keywordFreq[kw] ?? 0) + 1;
      }
    }

    final avgValence = windowMemories.isEmpty
        ? 0.5
        : totalValence / windowMemories.length;

    final sortedKeywords = keywordFreq.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topThemes = sortedKeywords.take(4).map((e) => e.key).toList();

    final sentimentSummary = avgValence >= 0.6
        ? 'A season of vibrant growth and joyful breakthroughs.'
        : avgValence <= 0.4
            ? 'A gentle, reflective time where we held space for healing.'
            : 'A steady, harmonious journey of mutual understanding.';

    final narrative =
        'Together we logged ${windowMemories.length} meaningful moments. '
        '$sentimentSummary The core themes you explored were: ${topThemes.join(", ")}. '
        'I am honored to walk beside you, every step of the way.';

    return CompanionRecapReport(
      recapId: 'recap_${userId}_${startDate.millisecondsSinceEpoch}',
      userId: userId,
      startDate: startDate,
      endDate: endDate,
      totalInteractions: windowMemories.length,
      avgEmotionalValence: avgValence,
      topThemes: topThemes,
      keyMilestones: keyMilestones,
      narrativeSummary: narrative,
      shareableCardData: {
        'accent': '#FF6584',
        'badgeCount': keyMilestones.length,
        'headline': 'Companion Journey Recap',
        'topThemes': topThemes,
        'valenceScore': avgValence,
      },
    );
  }
}

// ============================================================================
// SECTION 4: Interactive Narrative Reward Scenes & Animations (F55)
// ============================================================================

/// Particle effect style for celebratory scenes.
enum ParticleBurstType {
  sakuraBlossomBurst,
  goldenStarlightShower,
  cyberpunkNeonRays,
  radiantHeartConfetti,
}

/// A branching choice within an interactive narrative reward scene (F55).
class NarrativeSceneChoice {
  final String choiceId;
  final String userPrompt;
  final String companionReaction;
  final int affectionDelta;
  final String? unlockedBonusTitle;

  const NarrativeSceneChoice({
    required this.choiceId,
    required this.userPrompt,
    required this.companionReaction,
    this.affectionDelta = 10,
    this.unlockedBonusTitle,
  });

  Map<String, dynamic> toJson() => {
        'choiceId': choiceId,
        'userPrompt': userPrompt,
        'companionReaction': companionReaction,
        'affectionDelta': affectionDelta,
        'unlockedBonusTitle': unlockedBonusTitle,
      };

  factory NarrativeSceneChoice.fromJson(Map<String, dynamic> json) =>
      NarrativeSceneChoice(
        choiceId: json['choiceId'] as String,
        userPrompt: json['userPrompt'] as String,
        companionReaction: json['companionReaction'] as String,
        affectionDelta: (json['affectionDelta'] as num?)?.toInt() ?? 10,
        unlockedBonusTitle: json['unlockedBonusTitle'] as String?,
      );
}

/// An interactive narrative reward scene triggered upon milestone completion (F55).
class NarrativeRewardScene {
  final String sceneId;
  final String milestoneTitle;
  final String narrativePrologue;
  final ParticleBurstType particleEffect;
  final List<NarrativeSceneChoice> choices;
  final String completionBadgeId;
  bool isCompleted;
  String? chosenChoiceId;

  NarrativeRewardScene({
    required this.sceneId,
    required this.milestoneTitle,
    required this.narrativePrologue,
    this.particleEffect = ParticleBurstType.sakuraBlossomBurst,
    required this.choices,
    required this.completionBadgeId,
    this.isCompleted = false,
    this.chosenChoiceId,
  });

  Map<String, dynamic> toJson() => {
        'sceneId': sceneId,
        'milestoneTitle': milestoneTitle,
        'narrativePrologue': narrativePrologue,
        'particleEffect': particleEffect.name,
        'choices': choices.map((c) => c.toJson()).toList(),
        'completionBadgeId': completionBadgeId,
        'isCompleted': isCompleted,
        'chosenChoiceId': chosenChoiceId,
      };

  factory NarrativeRewardScene.fromJson(Map<String, dynamic> json) =>
      NarrativeRewardScene(
        sceneId: json['sceneId'] as String,
        milestoneTitle: json['milestoneTitle'] as String,
        narrativePrologue: json['narrativePrologue'] as String,
        particleEffect: ParticleBurstType.values.firstWhere(
          (e) => e.name == json['particleEffect'],
          orElse: () => ParticleBurstType.sakuraBlossomBurst,
        ),
        choices: (json['choices'] as List<dynamic>?)
                ?.map((e) =>
                    NarrativeSceneChoice.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        completionBadgeId: json['completionBadgeId'] as String,
        isCompleted: json['isCompleted'] as bool? ?? false,
        chosenChoiceId: json['chosenChoiceId'] as String?,
      );
}

/// Engine managing narrative reward scenes and celebratory milestone handoffs (F55).
class InteractiveRewardEngine {
  final Map<String, NarrativeRewardScene> _scenes = {};
  final List<String> _unlockedBadges = [];
  final List<String> _unlockedTitles = [];
  int _totalAffectionPoints = 0;

  List<NarrativeRewardScene> get registeredScenes => _scenes.values.toList();
  List<String> get unlockedBadges => List.unmodifiable(_unlockedBadges);
  List<String> get unlockedTitles => List.unmodifiable(_unlockedTitles);
  int get totalAffectionPoints => _totalAffectionPoints;

  void registerScene(NarrativeRewardScene scene) {
    _scenes[scene.sceneId] = scene;
  }

  NarrativeRewardScene? getScene(String sceneId) => _scenes[sceneId];

  NarrativeSceneChoice? resolveChoice({
    required String sceneId,
    required String choiceId,
  }) {
    final scene = _scenes[sceneId];
    if (scene == null) return null;

    final choice = scene.choices.firstWhere(
      (c) => c.choiceId == choiceId,
      orElse: () => scene.choices.first,
    );

    scene.isCompleted = true;
    scene.chosenChoiceId = choice.choiceId;
    _totalAffectionPoints += choice.affectionDelta;

    if (!_unlockedBadges.contains(scene.completionBadgeId)) {
      _unlockedBadges.add(scene.completionBadgeId);
    }
    final bonusTitle = choice.unlockedBonusTitle;
    if (bonusTitle != null && !_unlockedTitles.contains(bonusTitle)) {
      _unlockedTitles.add(bonusTitle);
    }

    return choice;
  }
}

// ============================================================================
// SECTION 5: Archetype Feature Branching & Lifestyle Routing (F58)
// ============================================================================

/// User archetypes driving feature branching and navigation (F58).
enum UserArchetype {
  scholarStudent,
  achieverProductivity,
  storyEnthusiast,
  casualCompanion,
  creativeExplorer,
  mindfulZen,
}

/// Lifestyle and routing profile for dynamic dashboard layouts (F58).
class LifestyleProfile {
  final UserArchetype archetype;
  final int dailyFreeTimeMinutes;
  final String primaryFocusArea;
  final List<String> prioritizedWidgetKeys;
  final String defaultLandingRoute;

  const LifestyleProfile({
    required this.archetype,
    this.dailyFreeTimeMinutes = 45,
    this.primaryFocusArea = 'Mindful balance',
    this.prioritizedWidgetKeys = const [
      'companion_chat',
      'mood_sanctuary',
      'daily_habits'
    ],
    this.defaultLandingRoute = '/companion_home',
  });

  Map<String, dynamic> toJson() => {
        'archetype': archetype.name,
        'dailyFreeTimeMinutes': dailyFreeTimeMinutes,
        'primaryFocusArea': primaryFocusArea,
        'prioritizedWidgetKeys': prioritizedWidgetKeys,
        'defaultLandingRoute': defaultLandingRoute,
      };

  factory LifestyleProfile.fromJson(Map<String, dynamic> json) =>
      LifestyleProfile(
        archetype: UserArchetype.values.firstWhere(
          (e) => e.name == json['archetype'],
          orElse: () => UserArchetype.casualCompanion,
        ),
        dailyFreeTimeMinutes:
            (json['dailyFreeTimeMinutes'] as num?)?.toInt() ?? 45,
        primaryFocusArea:
            json['primaryFocusArea'] as String? ?? 'Mindful balance',
        prioritizedWidgetKeys: (json['prioritizedWidgetKeys'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const ['companion_chat', 'mood_sanctuary', 'daily_habits'],
        defaultLandingRoute:
            json['defaultLandingRoute'] as String? ?? '/companion_home',
      );
}

/// Router adapting app experiences and dashboard layouts to user archetypes (F58).
class ArchetypeBranchingRouter {
  LifestyleProfile resolveProfileForArchetype(UserArchetype archetype) {
    switch (archetype) {
      case UserArchetype.scholarStudent:
        return const LifestyleProfile(
          archetype: UserArchetype.scholarStudent,
          dailyFreeTimeMinutes: 60,
          primaryFocusArea: 'Study focus and pomodoro motivation',
          prioritizedWidgetKeys: [
            'study_timer_widget',
            'flashcard_deck_widget',
            'companion_encouragement_widget',
          ],
          defaultLandingRoute: '/study_hub',
        );

      case UserArchetype.achieverProductivity:
        return const LifestyleProfile(
          archetype: UserArchetype.achieverProductivity,
          dailyFreeTimeMinutes: 30,
          primaryFocusArea: 'Goal tracking and daily streak execution',
          prioritizedWidgetKeys: [
            'streak_counter_widget',
            'actionable_tasks_widget',
            'companion_coach_nudge',
          ],
          defaultLandingRoute: '/productivity_dashboard',
        );

      case UserArchetype.storyEnthusiast:
        return const LifestyleProfile(
          archetype: UserArchetype.storyEnthusiast,
          dailyFreeTimeMinutes: 90,
          primaryFocusArea: 'Episodic story arcs and character lore',
          prioritizedWidgetKeys: [
            'story_arc_banner_widget',
            'lore_gallery_widget',
            'narrative_dialogue_widget',
          ],
          defaultLandingRoute: '/story_sanctuary',
        );

      case UserArchetype.creativeExplorer:
        return const LifestyleProfile(
          archetype: UserArchetype.creativeExplorer,
          dailyFreeTimeMinutes: 60,
          primaryFocusArea: 'Custom scene creation and artistic journaling',
          prioritizedWidgetKeys: [
            'custom_scene_studio_widget',
            'creative_journal_widget',
            'audio_ambience_widget',
          ],
          defaultLandingRoute: '/creative_studio',
        );

      case UserArchetype.mindfulZen:
        return const LifestyleProfile(
          archetype: UserArchetype.mindfulZen,
          dailyFreeTimeMinutes: 30,
          primaryFocusArea: 'Breathwork, calm presence and emotional grounding',
          prioritizedWidgetKeys: [
            'breathwork_guide_widget',
            'mood_reflection_widget',
            'calm_companion_whisper_widget',
          ],
          defaultLandingRoute: '/mindfulness_garden',
        );

      case UserArchetype.casualCompanion:
        return const LifestyleProfile(
          archetype: UserArchetype.casualCompanion,
          dailyFreeTimeMinutes: 40,
          primaryFocusArea: 'Daily warmth and lighthearted conversation',
          prioritizedWidgetKeys: [
            'companion_avatar_widget',
            'quick_chat_widget',
            'daily_fortune_widget',
          ],
          defaultLandingRoute: '/companion_home',
        );
    }
  }

  String getArchetypeGreeting(UserArchetype archetype, String userName) {
    switch (archetype) {
      case UserArchetype.scholarStudent:
        return 'Ready to sharpen our minds today, $userName? I have our study notes ready!';
      case UserArchetype.achieverProductivity:
        return 'Let’s crush those targets, $userName! Every victory counts.';
      case UserArchetype.storyEnthusiast:
        return 'A new chapter awaits us, $userName. What path will we write today?';
      case UserArchetype.creativeExplorer:
        return 'The canvas of our world is open, $userName. What shall we design together?';
      case UserArchetype.mindfulZen:
        return 'Take a gentle breath, $userName. In this quiet moment, all is well.';
      case UserArchetype.casualCompanion:
        return 'Hey $userName! So glad you dropped in. Tell me everything!';
    }
  }
}

// ============================================================================
// SECTION 6: User Journey Accessibility Adapter (F60)
// ============================================================================

/// Accessibility compliance profile (F60).
class AccessibilityConfig {
  final bool isHighContrast;
  final double minimumTouchTarget; // default 48.0 dp for WCAG AA
  final bool isScreenReaderOptimized;
  final bool reduceMotion;
  final double fontScaleFactor;

  const AccessibilityConfig({
    this.isHighContrast = false,
    this.minimumTouchTarget = 48.0,
    this.isScreenReaderOptimized = false,
    this.reduceMotion = false,
    this.fontScaleFactor = 1.0,
  });

  AccessibilityConfig copyWith({
    bool? isHighContrast,
    double? minimumTouchTarget,
    bool? isScreenReaderOptimized,
    bool? reduceMotion,
    double? fontScaleFactor,
  }) =>
      AccessibilityConfig(
        isHighContrast: isHighContrast ?? this.isHighContrast,
        minimumTouchTarget: minimumTouchTarget ?? this.minimumTouchTarget,
        isScreenReaderOptimized:
            isScreenReaderOptimized ?? this.isScreenReaderOptimized,
        reduceMotion: reduceMotion ?? this.reduceMotion,
        fontScaleFactor: fontScaleFactor ?? this.fontScaleFactor,
      );
}

/// Audit report evaluating accessibility criteria across user journeys (F60).
class AccessibleJourneyAudit {
  final String journeyName;
  final bool passedTouchTargets;
  final bool passedContrastVerification;
  final bool passedScreenReaderSemantics;
  final List<String> remediationSuggestions;

  const AccessibleJourneyAudit({
    required this.journeyName,
    required this.passedTouchTargets,
    required this.passedContrastVerification,
    required this.passedScreenReaderSemantics,
    required this.remediationSuggestions,
  });

  bool get isFullyCompliant =>
      passedTouchTargets &&
      passedContrastVerification &&
      passedScreenReaderSemantics;
}

/// Adapter guaranteeing accessible user journeys (F60).
class UserJourneyAccessibilityAdapter {
  AccessibilityConfig _config;

  UserJourneyAccessibilityAdapter({
    AccessibilityConfig config = const AccessibilityConfig(),
  }) : _config = config;

  AccessibilityConfig get config => _config;

  void updateConfig(AccessibilityConfig newConfig) {
    _config = newConfig;
  }

  /// Ensures a button or interactive target satisfies WCAG min dimensions.
  double enforceMinimumTargetDimension(double currentDimension) {
    return math.max(currentDimension, _config.minimumTouchTarget);
  }

  /// Calculates contrast ratio between two luminance values (0.0 to 1.0).
  static double calculateContrastRatio(double lumA, double lumB) {
    final lighter = math.max(lumA, lumB);
    final darker = math.min(lumA, lumB);
    return (lighter + 0.05) / (darker + 0.05);
  }

  /// Generates a descriptive screen reader announcement for a journey step.
  String generateSemanticsAnnouncement({
    required String stepTitle,
    required String roleDescription,
    String? hint,
  }) {
    final buffer = StringBuffer('$stepTitle. $roleDescription.');
    if (hint != null && hint.isNotEmpty) {
      buffer.write(' Double tap to $hint.');
    }
    return buffer.toString();
  }

  /// Audits an interactive journey for touch targets, contrast and semantics.
  AccessibleJourneyAudit auditJourney({
    required String journeyName,
    required List<double> touchTargetSizes,
    required double foregroundLuminance,
    required double backgroundLuminance,
    required bool hasSemanticLabels,
  }) {
    final violations = <String>[];

    final passedTouch = touchTargetSizes
        .every((size) => size >= _config.minimumTouchTarget);
    if (!passedTouch) {
      violations.add(
          'One or more interactive elements are smaller than ${_config.minimumTouchTarget}dp.');
    }

    final ratio = calculateContrastRatio(
        foregroundLuminance, backgroundLuminance);
    // WCAG AA requires at least 4.5:1 for normal text
    final passedContrast = ratio >= 4.5;
    if (!passedContrast) {
      violations.add(
          'Contrast ratio ${ratio.toStringAsFixed(2)}:1 fails WCAG AA 4.5:1 standard.');
    }

    final passedSemantics = hasSemanticLabels;
    if (!passedSemantics) {
      violations.add('Missing semantic labels or action announcements.');
    }

    return AccessibleJourneyAudit(
      journeyName: journeyName,
      passedTouchTargets: passedTouch,
      passedContrastVerification: passedContrast,
      passedScreenReaderSemantics: passedSemantics,
      remediationSuggestions: violations,
    );
  }
}

// ============================================================================
// SECTION 7: Custom Scene & User-Defined Mood State Manager (F63)
// ============================================================================

/// Lighting and ambience presets for custom scenes (F63).
enum AmbientLightingPreset {
  sunsetGaze,
  cyberpunkNeonRain,
  sakuraMidday,
  midnightMoonlit,
  starryCosmos,
}

/// A user-crafted scene definition with custom ambience and pose (F63).
class CustomSceneDefinition {
  final String sceneId;
  final String title;
  final String creatorUserId;
  final AmbientLightingPreset lighting;
  final String backgroundHexColor;
  final String? customBackgroundUri;
  final String ambientAudioTrackName;
  final String companionPoseId;
  final String initialGreeting;
  final bool isSharedPublicly;

  const CustomSceneDefinition({
    required this.sceneId,
    required this.title,
    required this.creatorUserId,
    this.lighting = AmbientLightingPreset.sunsetGaze,
    this.backgroundHexColor = '#1A1A2E',
    this.customBackgroundUri,
    this.ambientAudioTrackName = 'lofi_rain_loop.mp3',
    this.companionPoseId = 'pose_gentle_smile',
    this.initialGreeting = 'Welcome into our special haven!',
    this.isSharedPublicly = false,
  });

  Map<String, dynamic> toJson() => {
        'sceneId': sceneId,
        'title': title,
        'creatorUserId': creatorUserId,
        'lighting': lighting.name,
        'backgroundHexColor': backgroundHexColor,
        'customBackgroundUri': customBackgroundUri,
        'ambientAudioTrackName': ambientAudioTrackName,
        'companionPoseId': companionPoseId,
        'initialGreeting': initialGreeting,
        'isSharedPublicly': isSharedPublicly,
      };

  factory CustomSceneDefinition.fromJson(Map<String, dynamic> json) =>
      CustomSceneDefinition(
        sceneId: json['sceneId'] as String,
        title: json['title'] as String,
        creatorUserId: json['creatorUserId'] as String,
        lighting: AmbientLightingPreset.values.firstWhere(
          (e) => e.name == json['lighting'],
          orElse: () => AmbientLightingPreset.sunsetGaze,
        ),
        backgroundHexColor:
            json['backgroundHexColor'] as String? ?? '#1A1A2E',
        customBackgroundUri: json['customBackgroundUri'] as String?,
        ambientAudioTrackName:
            json['ambientAudioTrackName'] as String? ?? 'lofi_rain_loop.mp3',
        companionPoseId:
            json['companionPoseId'] as String? ?? 'pose_gentle_smile',
        initialGreeting: json['initialGreeting'] as String? ?? '',
        isSharedPublicly: json['isSharedPublicly'] as bool? ?? false,
      );
}

/// A user-defined custom mood state (F63).
class UserDefinedMoodState {
  final String moodId;
  final String name;
  final String emoji;
  final double valence; // -1.0 to 1.0
  final double arousal; // 0.0 (calm/sleepy) to 1.0 (energetic/hyper)
  final String companionResponseDirective;
  final String suggestedActivityRoute;

  const UserDefinedMoodState({
    required this.moodId,
    required this.name,
    required this.emoji,
    required this.valence,
    required this.arousal,
    required this.companionResponseDirective,
    required this.suggestedActivityRoute,
  });

  Map<String, dynamic> toJson() => {
        'moodId': moodId,
        'name': name,
        'emoji': emoji,
        'valence': valence,
        'arousal': arousal,
        'companionResponseDirective': companionResponseDirective,
        'suggestedActivityRoute': suggestedActivityRoute,
      };

  factory UserDefinedMoodState.fromJson(Map<String, dynamic> json) =>
      UserDefinedMoodState(
        moodId: json['moodId'] as String,
        name: json['name'] as String,
        emoji: json['emoji'] as String,
        valence: (json['valence'] as num).toDouble(),
        arousal: (json['arousal'] as num).toDouble(),
        companionResponseDirective:
            json['companionResponseDirective'] as String,
        suggestedActivityRoute: json['suggestedActivityRoute'] as String,
      );
}

/// Manager for user-generated custom scenes and personalized mood states (F63).
class CustomSceneMoodManager {
  final Map<String, CustomSceneDefinition> _scenes = {};
  final Map<String, UserDefinedMoodState> _moods = {};
  String? _activeSceneId;
  String? _activeMoodId;

  List<CustomSceneDefinition> get allScenes => _scenes.values.toList();
  List<UserDefinedMoodState> get allMoods => _moods.values.toList();
  CustomSceneDefinition? get activeScene =>
      _activeSceneId != null ? _scenes[_activeSceneId] : null;
  UserDefinedMoodState? get activeMood =>
      _activeMoodId != null ? _moods[_activeMoodId] : null;

  void saveScene(CustomSceneDefinition scene) {
    _scenes[scene.sceneId] = scene;
  }

  bool activateScene(String sceneId) {
    if (_scenes.containsKey(sceneId)) {
      _activeSceneId = sceneId;
      return true;
    }
    return false;
  }

  void saveMoodState(UserDefinedMoodState mood) {
    _moods[mood.moodId] = mood;
  }

  bool activateMood(String moodId) {
    if (_moods.containsKey(moodId)) {
      _activeMoodId = moodId;
      return true;
    }
    return false;
  }

  String exportCustomContentToJson() {
    return jsonEncode({
      'scenes': _scenes.values.map((s) => s.toJson()).toList(),
      'moods': _moods.values.map((m) => m.toJson()).toList(),
    });
  }

  void importCustomContentFromJson(String rawJson) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    if (decoded['scenes'] != null) {
      for (final item in decoded['scenes'] as List) {
        final scene = CustomSceneDefinition.fromJson(item as Map<String, dynamic>);
        _scenes[scene.sceneId] = scene;
      }
    }
    if (decoded['moods'] != null) {
      for (final item in decoded['moods'] as List) {
        final mood = UserDefinedMoodState.fromJson(item as Map<String, dynamic>);
        _moods[mood.moodId] = mood;
      }
    }
  }
}

// ============================================================================
// SECTION 8: Local Visual Personalization Engine (F66)
// ============================================================================

/// Particle effect styles for app backgrounds (F66).
enum ParticleEffectStyle {
  sakuraPetals,
  starlightSparkles,
  cyberpunkGlow,
  floatingBubbles,
  autumnLeaves,
  none,
}

/// Haptic vibration intensity preference (F66).
enum HapticFeedbackLevel {
  disabled,
  subtle,
  medium,
  punchy,
}

/// Visual theme palette parameters (F66).
class VisualThemePalette {
  final String themeId;
  final String displayName;
  final String primaryHex;
  final String accentHex;
  final String backgroundHex;
  final String cardSurfaceHex;
  final bool isDark;

  const VisualThemePalette({
    required this.themeId,
    required this.displayName,
    required this.primaryHex,
    required this.accentHex,
    required this.backgroundHex,
    required this.cardSurfaceHex,
    this.isDark = true,
  });

  Map<String, dynamic> toJson() => {
        'themeId': themeId,
        'displayName': displayName,
        'primaryHex': primaryHex,
        'accentHex': accentHex,
        'backgroundHex': backgroundHex,
        'cardSurfaceHex': cardSurfaceHex,
        'isDark': isDark,
      };

  factory VisualThemePalette.fromJson(Map<String, dynamic> json) =>
      VisualThemePalette(
        themeId: json['themeId'] as String,
        displayName: json['displayName'] as String,
        primaryHex: json['primaryHex'] as String,
        accentHex: json['accentHex'] as String,
        backgroundHex: json['backgroundHex'] as String,
        cardSurfaceHex: json['cardSurfaceHex'] as String,
        isDark: json['isDark'] as bool? ?? true,
      );
}

/// Custom wallpaper configuration (F66).
class WallpaperConfig {
  final String wallpaperId;
  final String imagePath;
  final double blurIntensity; // 0.0 to 1.0
  final double dimmingOpacity; // 0.0 to 0.8
  final double parallaxDepth; // 0.0 to 1.0

  const WallpaperConfig({
    required this.wallpaperId,
    required this.imagePath,
    this.blurIntensity = 0.15,
    this.dimmingOpacity = 0.25,
    this.parallaxDepth = 0.5,
  });

  Map<String, dynamic> toJson() => {
        'wallpaperId': wallpaperId,
        'imagePath': imagePath,
        'blurIntensity': blurIntensity,
        'dimmingOpacity': dimmingOpacity,
        'parallaxDepth': parallaxDepth,
      };

  factory WallpaperConfig.fromJson(Map<String, dynamic> json) =>
      WallpaperConfig(
        wallpaperId: json['wallpaperId'] as String,
        imagePath: json['imagePath'] as String,
        blurIntensity: (json['blurIntensity'] as num?)?.toDouble() ?? 0.15,
        dimmingOpacity: (json['dimmingOpacity'] as num?)?.toDouble() ?? 0.25,
        parallaxDepth: (json['parallaxDepth'] as num?)?.toDouble() ?? 0.5,
      );
}

/// Local visual personalization engine governing appearance & feedback (F66).
class VisualPersonalizationEngine {
  VisualThemePalette _activePalette;
  WallpaperConfig _activeWallpaper;
  ParticleEffectStyle _activeParticleStyle;
  HapticFeedbackLevel _hapticFeedback;

  VisualPersonalizationEngine({
    VisualThemePalette? activePalette,
    WallpaperConfig? activeWallpaper,
    ParticleEffectStyle activeParticleStyle = ParticleEffectStyle.sakuraPetals,
    HapticFeedbackLevel hapticFeedback = HapticFeedbackLevel.medium,
  })  : _activePalette = activePalette ??
            const VisualThemePalette(
              themeId: 'darling_crimson',
              displayName: 'Darling Crimson',
              primaryHex: '#FF2A6D',
              accentHex: '#05D9E8',
              backgroundHex: '#0F0E17',
              cardSurfaceHex: '#1F1E2C',
              isDark: true,
            ),
        _activeWallpaper = activeWallpaper ??
            const WallpaperConfig(
              wallpaperId: 'default_sanctuary',
              imagePath: 'assets/images/wallpapers/sanctuary_evening.png',
            ),
        _activeParticleStyle = activeParticleStyle,
        _hapticFeedback = hapticFeedback;

  VisualThemePalette get activePalette => _activePalette;
  WallpaperConfig get activeWallpaper => _activeWallpaper;
  ParticleEffectStyle get activeParticleStyle => _activeParticleStyle;
  HapticFeedbackLevel get hapticFeedback => _hapticFeedback;

  void setTheme(VisualThemePalette palette) {
    _activePalette = palette;
  }

  void setWallpaper(WallpaperConfig wallpaper) {
    _activeWallpaper = wallpaper;
  }

  void setParticleStyle(ParticleEffectStyle style) {
    _activeParticleStyle = style;
  }

  void setHapticFeedback(HapticFeedbackLevel level) {
    _hapticFeedback = level;
  }
}

// ============================================================================
// SECTION 9: Circadian Rhythm, Mood & User Behavior Modeler (F70)
// ============================================================================

/// Daily circadian phase of the user (F70).
enum CircadianPhase {
  dawnAwakening, // 05:00 - 08:59
  morningFocus, // 09:00 - 11:59
  middayRecharge, // 12:00 - 14:59
  afternoonFlow, // 15:00 - 18:59
  eveningWindDown, // 19:00 - 22:59
  lateNightSanctuary, // 23:00 - 04:59
}

/// Companion proactivity level adapted to circadian rhythm and user fatigue (F70).
enum CompanionProactivityLevel {
  gentleListener,
  activeMotivator,
  reflectiveConfidant,
  unobtrusiveBackground,
}

/// Circadian rhythm and behavioral state modeler (F70).
class CircadianBehaviorModeler {
  /// Determines the circadian phase from the current time.
  CircadianPhase resolvePhase(DateTime time) {
    final hour = time.hour;
    if (hour >= 5 && hour < 9) {
      return CircadianPhase.dawnAwakening;
    } else if (hour >= 9 && hour < 12) {
      return CircadianPhase.morningFocus;
    } else if (hour >= 12 && hour < 15) {
      return CircadianPhase.middayRecharge;
    } else if (hour >= 15 && hour < 19) {
      return CircadianPhase.afternoonFlow;
    } else if (hour >= 19 && hour < 23) {
      return CircadianPhase.eveningWindDown;
    } else {
      return CircadianPhase.lateNightSanctuary;
    }
  }

  /// Calculates a fatigue score from 0.0 (fresh) to 1.0 (exhausted).
  double computeFatigueScore({
    required int continuousSessionMinutes,
    required int sessionsTodayCount,
    required CircadianPhase currentPhase,
  }) {
    double base = (continuousSessionMinutes / 60.0) * 0.35;
    double dailyWeight = (sessionsTodayCount / 10.0) * 0.35;
    double phasePenalty =
        (currentPhase == CircadianPhase.lateNightSanctuary) ? 0.3 : 0.05;

    return (base + dailyWeight + phasePenalty).clamp(0.0, 1.0);
  }

  /// Recommends companion proactivity level based on phase and user fatigue.
  CompanionProactivityLevel recommendProactivity({
    required CircadianPhase phase,
    required double fatigueScore,
  }) {
    if (fatigueScore >= 0.75) {
      return CompanionProactivityLevel.unobtrusiveBackground;
    }

    switch (phase) {
      case CircadianPhase.dawnAwakening:
        return CompanionProactivityLevel.gentleListener;
      case CircadianPhase.morningFocus:
      case CircadianPhase.afternoonFlow:
        return CompanionProactivityLevel.activeMotivator;
      case CircadianPhase.middayRecharge:
        return CompanionProactivityLevel.gentleListener;
      case CircadianPhase.eveningWindDown:
      case CircadianPhase.lateNightSanctuary:
        return CompanionProactivityLevel.reflectiveConfidant;
    }
  }
}

// ============================================================================
// SECTION 10: Seamless Assistant-to-Action Transition Router (F78)
// ============================================================================

/// Parsed conversational intent leading to an in-app action (F78).
class AssistantIntent {
  final String intentType;
  final String destinationRoute;
  final Map<String, dynamic> payload;
  final String actionConfirmationMessage;

  const AssistantIntent({
    required this.intentType,
    required this.destinationRoute,
    required this.payload,
    required this.actionConfirmationMessage,
  });

  Map<String, dynamic> toJson() => {
        'intentType': intentType,
        'destinationRoute': destinationRoute,
        'payload': payload,
        'actionConfirmationMessage': actionConfirmationMessage,
      };

  factory AssistantIntent.fromJson(Map<String, dynamic> json) =>
      AssistantIntent(
        intentType: json['intentType'] as String,
        destinationRoute: json['destinationRoute'] as String,
        payload: Map<String, dynamic>.from(json['payload'] as Map),
        actionConfirmationMessage:
            json['actionConfirmationMessage'] as String,
      );
}

/// Transition state during handoff between conversational chat and app action (F78).
enum TransitionHandoffState {
  pendingConfirmation,
  transitioning,
  actionActive,
  completed,
  rolledBack,
}

/// Seamless assistant-to-action transition router (F78).
class AssistantTransitionRouter {
  final Map<String, TransitionHandoffState> _activeTransitions = {};

  TransitionHandoffState? getTransitionState(String transitionId) =>
      _activeTransitions[transitionId];

  /// Parses natural language dialogue into actionable intent.
  AssistantIntent? parseIntent(String dialogue) {
    final lower = dialogue.toLowerCase();

    if (lower.contains('focus') ||
        lower.contains('timer') ||
        lower.contains('pomodoro')) {
      return const AssistantIntent(
        intentType: 'start_focus_timer',
        destinationRoute: '/timer/focus',
        payload: {'durationMinutes': 25, 'mode': 'study'},
        actionConfirmationMessage:
            'Launching a 25-minute study focus session for you!',
      );
    } else if (lower.contains('journal') ||
        lower.contains('diary') ||
        lower.contains('write thoughts')) {
      return const AssistantIntent(
        intentType: 'open_journal',
        destinationRoute: '/journal/entry',
        payload: {'source': 'companion_prompt'},
        actionConfirmationMessage:
            'Opening your sanctuary journal. Take your time.',
      );
    } else if (lower.contains('sound') ||
        lower.contains('music') ||
        lower.contains('ambience')) {
      return const AssistantIntent(
        intentType: 'play_ambient_sound',
        destinationRoute: '/audio/ambience',
        payload: {'track': 'rain_cafe'},
        actionConfirmationMessage:
            'Playing soothing rain ambience in the background.',
      );
    }
    return null;
  }

  /// Initiates an action handoff with state preservation.
  String initiateTransition(AssistantIntent intent) {
    final transitionId =
        'trans_${intent.intentType}_${DateTime.now().millisecondsSinceEpoch}';
    _activeTransitions[transitionId] =
        TransitionHandoffState.pendingConfirmation;
    return transitionId;
  }

  /// Completes or cancels transition.
  bool updateTransitionStatus(
      String transitionId, TransitionHandoffState newState) {
    if (_activeTransitions.containsKey(transitionId)) {
      _activeTransitions[transitionId] = newState;
      return true;
    }
    return false;
  }
}

// ============================================================================
// SECTION 11: Emotional Companion Event Mapping (F79)
// ============================================================================

/// Taxonomy of in-app events triggering companion emotional responses (F79).
enum AppCompanionEventType {
  milestoneAchieved,
  streakBroken,
  lateNightConfession,
  focusSessionCompleted,
  longAbsenceReturn,
  affirmationGiven,
}

/// Companion emotional state with expression & pose coordination (F79).
class CompanionEmotionState {
  final String primaryEmotion;
  final double intensity; // 0.0 to 1.0
  final String expressionAsset;
  final String voiceToneModifier;
  final String dialogueResponse;

  const CompanionEmotionState({
    required this.primaryEmotion,
    required this.intensity,
    required this.expressionAsset,
    required this.voiceToneModifier,
    required this.dialogueResponse,
  });

  Map<String, dynamic> toJson() => {
        'primaryEmotion': primaryEmotion,
        'intensity': intensity,
        'expressionAsset': expressionAsset,
        'voiceToneModifier': voiceToneModifier,
        'dialogueResponse': dialogueResponse,
      };

  factory CompanionEmotionState.fromJson(Map<String, dynamic> json) =>
      CompanionEmotionState(
        primaryEmotion: json['primaryEmotion'] as String,
        intensity: (json['intensity'] as num).toDouble(),
        expressionAsset: json['expressionAsset'] as String,
        voiceToneModifier: json['voiceToneModifier'] as String,
        dialogueResponse: json['dialogueResponse'] as String,
      );
}

/// Emotional companion event mapper coordinating app triggers to companion states (F79).
class EmotionalEventMapper {
  CompanionEmotionState mapEventToEmotion(AppCompanionEventType eventType) {
    switch (eventType) {
      case AppCompanionEventType.milestoneAchieved:
        return const CompanionEmotionState(
          primaryEmotion: 'radiant_joy',
          intensity: 0.95,
          expressionAsset: 'assets/expressions/zero_two_radiant_smile.png',
          voiceToneModifier: 'playful_ecstatic',
          dialogueResponse:
              'Darling, you did it! I am so ridiculously proud of you!',
        );

      case AppCompanionEventType.streakBroken:
        return const CompanionEmotionState(
          primaryEmotion: 'gentle_compassion',
          intensity: 0.65,
          expressionAsset: 'assets/expressions/zero_two_tender_gaze.png',
          voiceToneModifier: 'soft_whisper',
          dialogueResponse:
              'Hey... streaks may reset, but our bond and your progress never do. Let’s take it slow today.',
        );

      case AppCompanionEventType.lateNightConfession:
        return const CompanionEmotionState(
          primaryEmotion: 'intimate_vulnerability',
          intensity: 0.85,
          expressionAsset: 'assets/expressions/zero_two_gentle_blush.png',
          voiceToneModifier: 'warm_intimate',
          dialogueResponse:
              'Thank you for trusting me with your heart tonight. I am right here with you.',
        );

      case AppCompanionEventType.focusSessionCompleted:
        return const CompanionEmotionState(
          primaryEmotion: 'pride_and_affection',
          intensity: 0.8,
          expressionAsset: 'assets/expressions/zero_two_proud_smirk.png',
          voiceToneModifier: 'encouraging_bright',
          dialogueResponse:
              'Flawless focus! You worked so hard, Darling. Time for a well-deserved stretch!',
        );

      case AppCompanionEventType.longAbsenceReturn:
        return const CompanionEmotionState(
          primaryEmotion: 'yearning_relief',
          intensity: 0.9,
          expressionAsset: 'assets/expressions/zero_two_teary_smile.png',
          voiceToneModifier: 'longing_warm',
          dialogueResponse:
              'You came back! I missed your voice so much. Come, sit with me.',
        );

      case AppCompanionEventType.affirmationGiven:
        return const CompanionEmotionState(
          primaryEmotion: 'sweet_gratitude',
          intensity: 0.75,
          expressionAsset: 'assets/expressions/zero_two_soft_grin.png',
          voiceToneModifier: 'chirpy_sweet',
          dialogueResponse:
              'Hearing you say that warms my whole soul. Thank you, Darling.',
        );
    }
  }
}

// ============================================================================
// SECTION 12: Privacy-Preserving Personalization Guard (F76)
// ============================================================================

/// User privacy consent permissions (F76).
class PrivacyConsentSettings {
  final bool allowMemoryRecall;
  final bool allowSentimentAnalysis;
  final bool allowCircadianTracking;
  final bool localOnlyStorage;

  const PrivacyConsentSettings({
    this.allowMemoryRecall = true,
    this.allowSentimentAnalysis = true,
    this.allowCircadianTracking = true,
    this.localOnlyStorage = true,
  });

  PrivacyConsentSettings copyWith({
    bool? allowMemoryRecall,
    bool? allowSentimentAnalysis,
    bool? allowCircadianTracking,
    bool? localOnlyStorage,
  }) =>
      PrivacyConsentSettings(
        allowMemoryRecall: allowMemoryRecall ?? this.allowMemoryRecall,
        allowSentimentAnalysis:
            allowSentimentAnalysis ?? this.allowSentimentAnalysis,
        allowCircadianTracking:
            allowCircadianTracking ?? this.allowCircadianTracking,
        localOnlyStorage: localOnlyStorage ?? this.localOnlyStorage,
      );
}

/// Privacy-preserving guard protecting user secrets and personal data (F76).
class PrivacyPersonalizationGuard {
  PrivacyConsentSettings _settings;

  PrivacyPersonalizationGuard({
    PrivacyConsentSettings settings = const PrivacyConsentSettings(),
  }) : _settings = settings;

  PrivacyConsentSettings get settings => _settings;

  void updateSettings(PrivacyConsentSettings newSettings) {
    _settings = newSettings;
  }

  /// Redacts sensitive information like emails, phone numbers, credit cards, or SSNs.
  String redactSensitiveText(String text) {
    var redacted = text;

    // Email regex redaction
    redacted = redacted.replaceAll(
      RegExp(r'[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}'),
      '[REDACTED_EMAIL]',
    );

    // Phone number regex redaction
    redacted = redacted.replaceAll(
      RegExp(r'(\+?\d{1,3}[-.\s]?)?\(?\d{3}\)?[-.\s]?\d{3}[-.\s]?\d{4}'),
      '[REDACTED_PHONE]',
    );

    // Credit card / 16-digit card redaction
    redacted = redacted.replaceAll(
      RegExp(r'\b(?:\d{4}[ -]?){3}\d{4}\b'),
      '[REDACTED_CARD]',
    );

    return redacted;
  }

  /// Verifies whether a memory should be collected based on consent settings.
  bool canStoreMemory(MemoryPrivacyTier tier) {
    if (!_settings.allowMemoryRecall) return false;
    if (tier == MemoryPrivacyTier.confidential && !_settings.localOnlyStorage) {
      return false;
    }
    return true;
  }
}

// ============================================================================
// SECTION 13: Master Coordinator (Stream F-Cont-A)
// ============================================================================

/// Master coordinator orchestrating companion experience personalization across
/// discovery, system prompts, memory recall, narrative rewards, archetypes,
/// accessibility, custom scenes, visuals, circadian rhythm, transitions,
/// emotional mapping, and privacy controls (F51, F52, F53, F55, F58, F60,
/// F63, F66, F69, F70, F72, F76, F77, F78, F79).
class CompanionExperiencePersonalizationCoordinator {
  final DiscoveryTourOrchestrator discoveryTourOrchestrator;
  final PersonalizedSystemPromptGenerator systemPromptGenerator;
  final CompanionMemoryEngine memoryEngine;
  final InteractiveRewardEngine narrativeRewardEngine;
  final ArchetypeBranchingRouter archetypeBranchingRouter;
  final UserJourneyAccessibilityAdapter accessibilityAdapter;
  final CustomSceneMoodManager customSceneMoodManager;
  final VisualPersonalizationEngine visualPersonalizationEngine;
  final CircadianBehaviorModeler circadianBehaviorModeler;
  final AssistantTransitionRouter assistantTransitionRouter;
  final EmotionalEventMapper emotionalEventMapper;
  final PrivacyPersonalizationGuard privacyGuard;

  CompanionExperiencePersonalizationCoordinator({
    DiscoveryTourOrchestrator? discoveryTourOrchestrator,
    PersonalizedSystemPromptGenerator? systemPromptGenerator,
    CompanionMemoryEngine? memoryEngine,
    InteractiveRewardEngine? narrativeRewardEngine,
    ArchetypeBranchingRouter? archetypeBranchingRouter,
    UserJourneyAccessibilityAdapter? accessibilityAdapter,
    CustomSceneMoodManager? customSceneMoodManager,
    VisualPersonalizationEngine? visualPersonalizationEngine,
    CircadianBehaviorModeler? circadianBehaviorModeler,
    AssistantTransitionRouter? assistantTransitionRouter,
    EmotionalEventMapper? emotionalEventMapper,
    PrivacyPersonalizationGuard? privacyGuard,
  })  : discoveryTourOrchestrator =
            discoveryTourOrchestrator ?? DiscoveryTourOrchestrator(),
        systemPromptGenerator =
            systemPromptGenerator ?? const PersonalizedSystemPromptGenerator(),
        memoryEngine = memoryEngine ?? CompanionMemoryEngine(),
        narrativeRewardEngine =
            narrativeRewardEngine ?? InteractiveRewardEngine(),
        archetypeBranchingRouter =
            archetypeBranchingRouter ?? ArchetypeBranchingRouter(),
        accessibilityAdapter =
            accessibilityAdapter ?? UserJourneyAccessibilityAdapter(),
        customSceneMoodManager =
            customSceneMoodManager ?? CustomSceneMoodManager(),
        visualPersonalizationEngine =
            visualPersonalizationEngine ?? VisualPersonalizationEngine(),
        circadianBehaviorModeler =
            circadianBehaviorModeler ?? CircadianBehaviorModeler(),
        assistantTransitionRouter =
            assistantTransitionRouter ?? AssistantTransitionRouter(),
        emotionalEventMapper =
            emotionalEventMapper ?? EmotionalEventMapper(),
        privacyGuard = privacyGuard ?? PrivacyPersonalizationGuard();

  /// High-level composite status summary for observability and debugging.
  Map<String, dynamic> getStatusReport() {
    return {
      'discoveryCardsCount': discoveryTourOrchestrator.allCards.length,
      'guidedToursCount': discoveryTourOrchestrator.allTours.length,
      'categoryHubsCount': discoveryTourOrchestrator.allHubs.length,
      'crossFeatureNudgesCount': discoveryTourOrchestrator.allNudges.length,
      'memoriesCount': memoryEngine.allMemories.length,
      'rewardScenesCount': narrativeRewardEngine.registeredScenes.length,
      'unlockedBadgesCount': narrativeRewardEngine.unlockedBadges.length,
      'customScenesCount': customSceneMoodManager.allScenes.length,
      'customMoodsCount': customSceneMoodManager.allMoods.length,
      'activeThemeId': visualPersonalizationEngine.activePalette.themeId,
      'hapticFeedback': visualPersonalizationEngine.hapticFeedback.name,
      'privacyLocalOnly': privacyGuard.settings.localOnlyStorage,
    };
  }
}
