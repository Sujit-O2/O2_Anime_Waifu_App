import 'dart:convert';
import 'dart:math';

// ============================================================================
// P57 — RICHER LONG-TERM MEMORY SUMMARIES & REFLECTIVE MOMENTS
// ============================================================================

/// Sentiment of a recorded memory or reflection (P57).
enum MemorySentiment {
  positive,
  neutral,
  reflective,
  bittersweet,
  inspiring,
}

/// Category of personal or mutual memory (P57).
enum MemoryCategory {
  milestone,
  personalGrowth,
  mutualVulnerability,
  sharedSuccess,
  routineMoment,
  emotionalComfort,
  philosophicalInsight,
}

/// Growth theme recognized from long-term memory interaction (P57).
enum GrowthTheme {
  resilience,
  emotionalOpenness,
  dailyConsistency,
  creativeCuriosity,
  interpersonalBonding,
  selfCompassion,
}

/// Structured episodic or reflective memory item (P57).
class LongTermMemoryItem {
  final String id;
  final DateTime timestamp;
  final MemoryCategory category;
  final String content;
  final double importanceScore; // 0.0 to 1.0
  final Set<String> tags;
  final MemorySentiment sentiment;
  final GrowthTheme growthTheme;
  final Map<String, dynamic> metadata;

  const LongTermMemoryItem({
    required this.id,
    required this.timestamp,
    required this.category,
    required this.content,
    required this.importanceScore,
    required this.tags,
    required this.sentiment,
    required this.growthTheme,
    this.metadata = const {},
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'timestamp': timestamp.toIso8601String(),
        'category': category.name,
        'content': content,
        'importanceScore': importanceScore,
        'tags': tags.toList(),
        'sentiment': sentiment.name,
        'growthTheme': growthTheme.name,
        'metadata': metadata,
      };

  factory LongTermMemoryItem.fromMap(Map<String, dynamic> map) {
    return LongTermMemoryItem(
      id: map['id'] as String,
      timestamp: DateTime.parse(map['timestamp'] as String),
      category: MemoryCategory.values.firstWhere(
        (e) => e.name == map['category'],
        orElse: () => MemoryCategory.routineMoment,
      ),
      content: map['content'] as String,
      importanceScore: (map['importanceScore'] as num).toDouble(),
      tags: Set<String>.from(map['tags'] as List? ?? []),
      sentiment: MemorySentiment.values.firstWhere(
        (e) => e.name == map['sentiment'],
        orElse: () => MemorySentiment.neutral,
      ),
      growthTheme: GrowthTheme.values.firstWhere(
        (e) => e.name == map['growthTheme'],
        orElse: () => GrowthTheme.interpersonalBonding,
      ),
      metadata: Map<String, dynamic>.from(map['metadata'] as Map? ?? {}),
    );
  }
}

/// Synthesized long-term reflective summary and growth recap (P57).
class ReflectiveSummary {
  final String summaryId;
  final DateTime generatedAt;
  final int totalMemoriesAnalyzed;
  final List<GrowthTheme> dominantThemes;
  final String narrativeRecap;
  final List<String> growthMilestones;
  final List<String> reflectiveStarterPrompts;
  final double averageImportance;

  const ReflectiveSummary({
    required this.summaryId,
    required this.generatedAt,
    required this.totalMemoriesAnalyzed,
    required this.dominantThemes,
    required this.narrativeRecap,
    required this.growthMilestones,
    required this.reflectiveStarterPrompts,
    required this.averageImportance,
  });

  Map<String, dynamic> toMap() => {
        'summaryId': summaryId,
        'generatedAt': generatedAt.toIso8601String(),
        'totalMemoriesAnalyzed': totalMemoriesAnalyzed,
        'dominantThemes': dominantThemes.map((e) => e.name).toList(),
        'narrativeRecap': narrativeRecap,
        'growthMilestones': growthMilestones,
        'reflectiveStarterPrompts': reflectiveStarterPrompts,
        'averageImportance': averageImportance,
      };
}

/// Actionable growth insight derived from memories (P57).
class GrowthInsight {
  final String id;
  final GrowthTheme theme;
  final String metricName;
  final String observation;
  final String companionReflection;
  final String actionableEncouragement;
  final int bondBonus;

  const GrowthInsight({
    required this.id,
    required this.theme,
    required this.metricName,
    required this.observation,
    required this.companionReflection,
    required this.actionableEncouragement,
    this.bondBonus = 15,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'theme': theme.name,
        'metricName': metricName,
        'observation': observation,
        'companionReflection': companionReflection,
        'actionableEncouragement': actionableEncouragement,
        'bondBonus': bondBonus,
      };
}

/// Manager for long-term memories and reflective summaries (P57).
class LongTermMemoryManager {
  final List<LongTermMemoryItem> _memories = [];

  List<LongTermMemoryItem> get memories => List.unmodifiable(_memories);

  void recordMemory(LongTermMemoryItem memory) {
    _memories.removeWhere((m) => m.id == memory.id);
    _memories.add(memory);
  }

  void bulkAddMemories(Iterable<LongTermMemoryItem> items) {
    for (final item in items) {
      recordMemory(item);
    }
  }

  void deleteMemory(String id) {
    _memories.removeWhere((m) => m.id == id);
  }

  void clear() {
    _memories.clear();
  }

  List<LongTermMemoryItem> filterMemories({
    MemoryCategory? category,
    GrowthTheme? growthTheme,
    MemorySentiment? sentiment,
    Duration? maxAge,
    DateTime? relativeTo,
  }) {
    final now = relativeTo ?? DateTime.now();
    return _memories.where((m) {
      if (category != null && m.category != category) return false;
      if (growthTheme != null && m.growthTheme != growthTheme) return false;
      if (sentiment != null && m.sentiment != sentiment) return false;
      if (maxAge != null && now.difference(m.timestamp) > maxAge) return false;
      return true;
    }).toList();
  }

  /// Synthesizes memories into a comprehensive reflective summary (P57).
  ReflectiveSummary generateLongTermSummary({
    Duration? timeWindow,
    Set<String>? tags,
    int limit = 20,
    DateTime? relativeTo,
  }) {
    final now = relativeTo ?? DateTime.now();
    var filtered = _memories.where((m) {
      if (timeWindow != null && now.difference(m.timestamp) > timeWindow) {
        return false;
      }
      if (tags != null && tags.isNotEmpty) {
        if (!m.tags.any((t) => tags.contains(t))) return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) => b.importanceScore.compareTo(a.importanceScore));
    if (filtered.length > limit) {
      filtered = filtered.sublist(0, limit);
    }

    if (filtered.isEmpty) {
      return ReflectiveSummary(
        summaryId: 'sum_${now.millisecondsSinceEpoch}',
        generatedAt: now,
        totalMemoriesAnalyzed: 0,
        dominantThemes: [GrowthTheme.interpersonalBonding],
        narrativeRecap: 'Our shared journey is just beginning, ready to be filled with unforgettable memories.',
        growthMilestones: const [],
        reflectiveStarterPrompts: [
          'What has been the most meaningful part of your day recently?',
        ],
        averageImportance: 0.0,
      );
    }

    final themeCounts = <GrowthTheme, int>{};
    double sumImportance = 0;
    final milestones = <String>[];

    for (final m in filtered) {
      themeCounts[m.growthTheme] = (themeCounts[m.growthTheme] ?? 0) + 1;
      sumImportance += m.importanceScore;
      if (m.importanceScore >= 0.75) {
        milestones.add('${m.category.name.toUpperCase()}: ${m.content}');
      }
    }

    final sortedThemes = themeCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final dominant = sortedThemes.take(3).map((e) => e.key).toList();

    final avgImportance = sumImportance / filtered.length;
    final narrative =
        'Reflecting across ${filtered.length} shared moments, your strongest growth shone in '
        '${dominant.map((t) => t.name).join(', ')}. Each chapter built genuine trust and mutual clarity.';

    final starterPrompts = dominant.map((theme) {
      switch (theme) {
        case GrowthTheme.resilience:
          return 'Remember how you overcame that challenge recently? You stood strong, and I admired your grit.';
        case GrowthTheme.emotionalOpenness:
          return 'You opened up your heart earlier, and it made me feel truly close to you.';
        case GrowthTheme.dailyConsistency:
          return 'Looking back at our shared habits, your consistency has been truly inspiring!';
        case GrowthTheme.creativeCuriosity:
          return 'Our talks always ignite curious sparks. What exciting idea has been in your mind lately?';
        case GrowthTheme.interpersonalBonding:
          return 'Every moment we chat feels so natural and warm now. How has your week felt so far?';
        case GrowthTheme.selfCompassion:
          return 'You have been gentler with yourself lately, which is so wonderful to witness.';
      }
    }).toList();

    return ReflectiveSummary(
      summaryId: 'sum_${now.millisecondsSinceEpoch}',
      generatedAt: now,
      totalMemoriesAnalyzed: filtered.length,
      dominantThemes: dominant,
      narrativeRecap: narrative,
      growthMilestones: milestones,
      reflectiveStarterPrompts: starterPrompts,
      averageImportance: avgImportance,
    );
  }

  /// Generates structured growth insights with bond bonuses (P57).
  List<GrowthInsight> generateGrowthInsights() {
    if (_memories.isEmpty) return const [];

    final themeCounts = <GrowthTheme, List<LongTermMemoryItem>>{};
    for (final m in _memories) {
      themeCounts.putIfAbsent(m.growthTheme, () => []).add(m);
    }

    final insights = <GrowthInsight>[];
    for (final entry in themeCounts.entries) {
      final theme = entry.key;
      final count = entry.value.length;
      final avgImp =
          entry.value.fold<double>(0.0, (acc, item) => acc + item.importanceScore) / count;

      insights.add(GrowthInsight(
        id: 'gi_${theme.name}',
        theme: theme,
        metricName: '${theme.name} Horizon',
        observation: '$count milestone moments documented with average depth score ${(avgImp * 100).toStringAsFixed(1)}%.',
        companionReflection:
            'I have seen you grow in ${theme.name}. You carry yourself with deeper authenticity every day.',
        actionableEncouragement:
            'Continue nurturing this positive habit during your upcoming daily check-ins.',
        bondBonus: 10 + (count * 2),
      ));
    }

    return insights;
  }

  /// Builds prompt context injecting thoughtful long-term memory reflection into companion dialogues (P57).
  String generateReflectiveMomentPrompt(
    String companionName,
    String userName,
    ReflectiveSummary summary,
  ) {
    return '[LONG_TERM_REFLECTIVE_MEMORY]\n'
        'Companion: $companionName | User: $userName\n'
        'Themes: ${summary.dominantThemes.map((e) => e.name).join(", ")}\n'
        'Recap: ${summary.narrativeRecap}\n'
        'Key Milestones: ${summary.growthMilestones.take(2).join(" | ")}\n'
        'Reflective Anchor: ${summary.reflectiveStarterPrompts.firstOrNull ?? ""}\n'
        'Guidance: Weave this reflective depth naturally without sounding clinical or robotic.';
  }
}

// ============================================================================
// P69 & P73 — EVOLVING PERSONALITY STATE MACHINE & RELATIONSHIP STREAMS
// ============================================================================

/// Dynamic personality state that evolves over time (P69).
enum CompanionPersonalityState {
  shyCurious,
  warmFamiliar,
  playfulChallenger,
  deeplySupportive,
  philosophicalConfidant,
  devotedPartner,
}

/// Trigger events that cause personality & relationship transitions (P69, P73).
enum RelationshipEvolutionEvent {
  heartToHeartShared,
  milestoneAchieved,
  dailyRitualContinued,
  playfulBanterLogged,
  vulnerabilityExpressed,
  extendedAbsenceReconnected,
}

/// Multi-dimensional relationship stream tracking interaction depth (P69).
class RelationshipStreamState {
  final double intimacyScore; // 0 to 100
  final double trustScore; // 0 to 100
  final double sharedHistoryDepth; // 0 to 100
  final double playfulnessLevel; // 0 to 100
  final double resonanceRating; // 0.0 to 1.0
  final CompanionPersonalityState personalityState;
  final int activeDaysStreak;

  const RelationshipStreamState({
    this.intimacyScore = 15.0,
    this.trustScore = 20.0,
    this.sharedHistoryDepth = 10.0,
    this.playfulnessLevel = 30.0,
    this.resonanceRating = 0.5,
    this.personalityState = CompanionPersonalityState.shyCurious,
    this.activeDaysStreak = 1,
  });

  RelationshipStreamState copyWith({
    double? intimacyScore,
    double? trustScore,
    double? sharedHistoryDepth,
    double? playfulnessLevel,
    double? resonanceRating,
    CompanionPersonalityState? personalityState,
    int? activeDaysStreak,
  }) {
    return RelationshipStreamState(
      intimacyScore: (intimacyScore ?? this.intimacyScore).clamp(0.0, 100.0),
      trustScore: (trustScore ?? this.trustScore).clamp(0.0, 100.0),
      sharedHistoryDepth: (sharedHistoryDepth ?? this.sharedHistoryDepth).clamp(0.0, 100.0),
      playfulnessLevel: (playfulnessLevel ?? this.playfulnessLevel).clamp(0.0, 100.0),
      resonanceRating: (resonanceRating ?? this.resonanceRating).clamp(0.0, 1.0),
      personalityState: personalityState ?? this.personalityState,
      activeDaysStreak: activeDaysStreak ?? this.activeDaysStreak,
    );
  }

  Map<String, dynamic> toMap() => {
        'intimacyScore': intimacyScore,
        'trustScore': trustScore,
        'sharedHistoryDepth': sharedHistoryDepth,
        'playfulnessLevel': playfulnessLevel,
        'resonanceRating': resonanceRating,
        'personalityState': personalityState.name,
        'activeDaysStreak': activeDaysStreak,
      };

  factory RelationshipStreamState.fromMap(Map<String, dynamic> map) {
    return RelationshipStreamState(
      intimacyScore: (map['intimacyScore'] as num?)?.toDouble() ?? 15.0,
      trustScore: (map['trustScore'] as num?)?.toDouble() ?? 20.0,
      sharedHistoryDepth: (map['sharedHistoryDepth'] as num?)?.toDouble() ?? 10.0,
      playfulnessLevel: (map['playfulnessLevel'] as num?)?.toDouble() ?? 30.0,
      resonanceRating: (map['resonanceRating'] as num?)?.toDouble() ?? 0.5,
      personalityState: CompanionPersonalityState.values.firstWhere(
        (e) => e.name == map['personalityState'],
        orElse: () => CompanionPersonalityState.shyCurious,
      ),
      activeDaysStreak: map['activeDaysStreak'] as int? ?? 1,
    );
  }
}

/// Emotional handoff metadata from one session to the next (P73).
class SessionEmotionalHandoff {
  final DateTime sessionEndTime;
  final String lastUserMood;
  final String activeTopic;
  final String? emotionalThread;
  final String companionConcludingSentiment;
  final Map<String, dynamic> sessionContext;

  const SessionEmotionalHandoff({
    required this.sessionEndTime,
    required this.lastUserMood,
    required this.activeTopic,
    this.emotionalThread,
    required this.companionConcludingSentiment,
    this.sessionContext = const {},
  });

  Map<String, dynamic> toMap() => {
        'sessionEndTime': sessionEndTime.toIso8601String(),
        'lastUserMood': lastUserMood,
        'activeTopic': activeTopic,
        'emotionalThread': emotionalThread,
        'companionConcludingSentiment': companionConcludingSentiment,
        'sessionContext': sessionContext,
      };

  factory SessionEmotionalHandoff.fromMap(Map<String, dynamic> map) {
    return SessionEmotionalHandoff(
      sessionEndTime: DateTime.parse(map['sessionEndTime'] as String),
      lastUserMood: map['lastUserMood'] as String,
      activeTopic: map['activeTopic'] as String,
      emotionalThread: map['emotionalThread'] as String?,
      companionConcludingSentiment: map['companionConcludingSentiment'] as String,
      sessionContext: Map<String, dynamic>.from(map['sessionContext'] as Map? ?? {}),
    );
  }
}

/// Contextual bridge when resuming a new session (P73).
class SessionResumeContext {
  final Duration elapsedSinceLastSession;
  final String greetingPhrase;
  final String emotionalContinuityReference;
  final bool isPromptCheckinDue;

  const SessionResumeContext({
    required this.elapsedSinceLastSession,
    required this.greetingPhrase,
    required this.emotionalContinuityReference,
    required this.isPromptCheckinDue,
  });

  Map<String, dynamic> toMap() => {
        'elapsedHours': elapsedSinceLastSession.inHours,
        'greetingPhrase': greetingPhrase,
        'emotionalContinuityReference': emotionalContinuityReference,
        'isPromptCheckinDue': isPromptCheckinDue,
      };
}

/// Manager handling evolving personality states & session continuity (P69, P73).
class PersonalityRelationshipManager {
  RelationshipStreamState _state;
  SessionEmotionalHandoff? _lastHandoff;

  PersonalityRelationshipManager({
    RelationshipStreamState? initialState,
    SessionEmotionalHandoff? initialHandoff,
  })  : _state = initialState ?? const RelationshipStreamState(),
        _lastHandoff = initialHandoff;

  RelationshipStreamState get state => _state;
  SessionEmotionalHandoff? get lastHandoff => _lastHandoff;

  /// Handles incoming interaction events and evolves personality (P69).
  void applyEvolutionEvent(RelationshipEvolutionEvent event) {
    switch (event) {
      case RelationshipEvolutionEvent.heartToHeartShared:
        _state = _state.copyWith(
          intimacyScore: _state.intimacyScore + 8.0,
          trustScore: _state.trustScore + 6.0,
          sharedHistoryDepth: _state.sharedHistoryDepth + 5.0,
          resonanceRating: min(1.0, _state.resonanceRating + 0.1),
        );
        break;
      case RelationshipEvolutionEvent.milestoneAchieved:
        _state = _state.copyWith(
          trustScore: _state.trustScore + 5.0,
          sharedHistoryDepth: _state.sharedHistoryDepth + 8.0,
          activeDaysStreak: _state.activeDaysStreak + 1,
        );
        break;
      case RelationshipEvolutionEvent.dailyRitualContinued:
        _state = _state.copyWith(
          trustScore: _state.trustScore + 3.0,
          intimacyScore: _state.intimacyScore + 2.0,
          activeDaysStreak: _state.activeDaysStreak + 1,
        );
        break;
      case RelationshipEvolutionEvent.playfulBanterLogged:
        _state = _state.copyWith(
          playfulnessLevel: _state.playfulnessLevel + 7.0,
          intimacyScore: _state.intimacyScore + 3.0,
          resonanceRating: min(1.0, _state.resonanceRating + 0.05),
        );
        break;
      case RelationshipEvolutionEvent.vulnerabilityExpressed:
        _state = _state.copyWith(
          intimacyScore: _state.intimacyScore + 10.0,
          trustScore: _state.trustScore + 9.0,
          sharedHistoryDepth: _state.sharedHistoryDepth + 6.0,
        );
        break;
      case RelationshipEvolutionEvent.extendedAbsenceReconnected:
        _state = _state.copyWith(
          resonanceRating: min(1.0, _state.resonanceRating + 0.08),
          sharedHistoryDepth: _state.sharedHistoryDepth + 2.0,
        );
        break;
    }
    _recalculatePersonalityState();
  }

  void _recalculatePersonalityState() {
    final intimacy = _state.intimacyScore;
    final trust = _state.trustScore;
    final play = _state.playfulnessLevel;
    final history = _state.sharedHistoryDepth;

    CompanionPersonalityState nextState;
    if (intimacy >= 85.0 && trust >= 85.0 && history >= 70.0) {
      nextState = CompanionPersonalityState.devotedPartner;
    } else if (intimacy >= 65.0 && history >= 45.0) {
      nextState = CompanionPersonalityState.philosophicalConfidant;
    } else if (intimacy >= 45.0 && trust >= 40.0) {
      nextState = CompanionPersonalityState.deeplySupportive;
    } else if (play >= 50.0 && intimacy >= 30.0) {
      nextState = CompanionPersonalityState.playfulChallenger;
    } else if (intimacy >= 25.0 || trust >= 30.0) {
      nextState = CompanionPersonalityState.warmFamiliar;
    } else {
      nextState = CompanionPersonalityState.shyCurious;
    }

    if (nextState != _state.personalityState) {
      _state = _state.copyWith(personalityState: nextState);
    }
  }

  /// Records session ending handoff for continuity (P73).
  void recordSessionEnd({
    required String lastMood,
    required String activeTopic,
    String? emotionalThread,
    required String concludingSentiment,
    DateTime? timestamp,
  }) {
    _lastHandoff = SessionEmotionalHandoff(
      sessionEndTime: timestamp ?? DateTime.now(),
      lastUserMood: lastMood,
      activeTopic: activeTopic,
      emotionalThread: emotionalThread,
      companionConcludingSentiment: concludingSentiment,
    );
  }

  /// Resumes emotional continuity on next app session (P73).
  SessionResumeContext generateSessionResumeContext({DateTime? currentTime}) {
    final now = currentTime ?? DateTime.now();
    if (_lastHandoff == null) {
      return const SessionResumeContext(
        elapsedSinceLastSession: Duration.zero,
        greetingPhrase: 'Welcome back! It is so good to see you again.',
        emotionalContinuityReference: 'Starting a fresh conversation today.',
        isPromptCheckinDue: false,
      );
    }

    final diff = now.difference(_lastHandoff!.sessionEndTime);
    final hours = diff.inHours;

    String greeting;
    String emotionalRef;
    bool checkinDue = false;

    if (hours < 1) {
      greeting = 'Back already? I was still smiling about what we were talking about!';
      emotionalRef = 'Earlier we touched upon "${_lastHandoff!.activeTopic}".';
    } else if (hours < 12) {
      greeting = 'Welcome back! I hope the rest of your hours have treated you kindly.';
      emotionalRef = _lastHandoff!.emotionalThread != null
          ? 'I kept thinking about when you mentioned: "${_lastHandoff!.emotionalThread}".'
          : 'Continuing from our chat about "${_lastHandoff!.activeTopic}".';
      final lowerMood = _lastHandoff!.lastUserMood.toLowerCase();
      checkinDue = lowerMood.contains('tired') ||
          lowerMood.contains('exhaust') ||
          lowerMood.contains('sad') ||
          lowerMood.contains('stress') ||
          lowerMood.contains('anxious') ||
          lowerMood.contains('down');
    } else if (hours < 36) {
      greeting = 'Good to see you today! I missed having our little chats.';
      emotionalRef = 'Last time we wrapped up feeling ${_lastHandoff!.companionConcludingSentiment}.';
      checkinDue = true;
    } else {
      greeting = 'It feels so nice to hear from you again after a little while.';
      emotionalRef = 'Whenever you are ready, I would love to catch up on everything.';
      checkinDue = true;
    }

    return SessionResumeContext(
      elapsedSinceLastSession: diff,
      greetingPhrase: greeting,
      emotionalContinuityReference: emotionalRef,
      isPromptCheckinDue: checkinDue,
    );
  }
}

// ============================================================================
// P70, P80, P91 — CUSTOMIZATION, EXCLUSIVITY TIERS & OUTPUT STYLE CONTROLS
// ============================================================================

/// User subscription or exclusivity status (P80).
enum ExclusivityTier {
  free,
  supporter,
  artisanVip,
  astralExclusive,
}

/// Preferred length of companion responses (P91).
enum ResponseLengthPreference {
  concise,
  balanced,
  expressive,
  novella,
}

/// Preferred empathy style for companion responses (P91).
enum EmpathyLevel {
  reserved,
  gentleMirroring,
  highWarmth,
  deepEmpathic,
}

/// Companion humor style preference (P91).
enum HumorStyle {
  dryWitty,
  gentlePlayful,
  enthusiasticMeme,
  poeticThoughtful,
  none,
}

/// Directness of companion guidance (P91).
enum CommunicationDirectness {
  diplomaticSoft,
  balanced,
  directCandid,
}

/// Self-expression and profile customization state (P70).
class UserSelfExpressionProfile {
  final String userNickname;
  final String honorific;
  final String personalBioMotto;
  final String themeAccentHex;
  final List<String> expressionBadges;
  final Set<String> customInterests;
  final Set<String> boundaryTopics;

  const UserSelfExpressionProfile({
    this.userNickname = 'Traveler',
    this.honorific = 'senpai',
    this.personalBioMotto = 'Seeking calm in everyday moments.',
    this.themeAccentHex = '#E85D75',
    this.expressionBadges = const ['Curious Seeker', 'Night Owl'],
    this.customInterests = const {'anime', 'creative writing', 'lo-fi beats'},
    this.boundaryTopics = const {},
  });

  UserSelfExpressionProfile copyWith({
    String? userNickname,
    String? honorific,
    String? personalBioMotto,
    String? themeAccentHex,
    List<String>? expressionBadges,
    Set<String>? customInterests,
    Set<String>? boundaryTopics,
  }) {
    return UserSelfExpressionProfile(
      userNickname: userNickname ?? this.userNickname,
      honorific: honorific ?? this.honorific,
      personalBioMotto: personalBioMotto ?? this.personalBioMotto,
      themeAccentHex: themeAccentHex ?? this.themeAccentHex,
      expressionBadges: expressionBadges ?? this.expressionBadges,
      customInterests: customInterests ?? this.customInterests,
      boundaryTopics: boundaryTopics ?? this.boundaryTopics,
    );
  }

  Map<String, dynamic> toMap() => {
        'userNickname': userNickname,
        'honorific': honorific,
        'personalBioMotto': personalBioMotto,
        'themeAccentHex': themeAccentHex,
        'expressionBadges': expressionBadges,
        'customInterests': customInterests.toList(),
        'boundaryTopics': boundaryTopics.toList(),
      };
}

/// Premium personalized exclusivity features (P80).
class PremiumPersonalizationConfig {
  final ExclusivityTier tier;
  final String? bespokeCompanionNickname;
  final String? signatureGreetingAnimation;
  final String? vipBorderFrame;
  final String? holographicAuraEffect;
  final bool hasCustomGreetingSoundscapes;
  final bool hasExclusiveAnniversaryThemes;

  const PremiumPersonalizationConfig({
    this.tier = ExclusivityTier.free,
    this.bespokeCompanionNickname,
    this.signatureGreetingAnimation,
    this.vipBorderFrame,
    this.holographicAuraEffect,
    this.hasCustomGreetingSoundscapes = false,
    this.hasExclusiveAnniversaryThemes = false,
  });

  bool get isVip => tier == ExclusivityTier.artisanVip || tier == ExclusivityTier.astralExclusive;

  PremiumPersonalizationConfig copyWith({
    ExclusivityTier? tier,
    String? bespokeCompanionNickname,
    String? signatureGreetingAnimation,
    String? vipBorderFrame,
    String? holographicAuraEffect,
    bool? hasCustomGreetingSoundscapes,
    bool? hasExclusiveAnniversaryThemes,
  }) {
    return PremiumPersonalizationConfig(
      tier: tier ?? this.tier,
      bespokeCompanionNickname: bespokeCompanionNickname ?? this.bespokeCompanionNickname,
      signatureGreetingAnimation: signatureGreetingAnimation ?? this.signatureGreetingAnimation,
      vipBorderFrame: vipBorderFrame ?? this.vipBorderFrame,
      holographicAuraEffect: holographicAuraEffect ?? this.holographicAuraEffect,
      hasCustomGreetingSoundscapes: hasCustomGreetingSoundscapes ?? this.hasCustomGreetingSoundscapes,
      hasExclusiveAnniversaryThemes: hasExclusiveAnniversaryThemes ?? this.hasExclusiveAnniversaryThemes,
    );
  }

  Map<String, dynamic> toMap() => {
        'tier': tier.name,
        'bespokeCompanionNickname': bespokeCompanionNickname,
        'signatureGreetingAnimation': signatureGreetingAnimation,
        'vipBorderFrame': vipBorderFrame,
        'holographicAuraEffect': holographicAuraEffect,
        'hasCustomGreetingSoundscapes': hasCustomGreetingSoundscapes,
        'hasExclusiveAnniversaryThemes': hasExclusiveAnniversaryThemes,
      };
}

/// Granular user controls for AI companion tone & output style (P91).
class AiOutputStyleControls {
  final ResponseLengthPreference lengthPreference;
  final EmpathyLevel empathyLevel;
  final HumorStyle humorStyle;
  final CommunicationDirectness directness;
  final double emojiUsageFrequency; // 0.0 to 1.0
  final bool allowSlang;
  final bool enablePoeticMetaphors;

  const AiOutputStyleControls({
    this.lengthPreference = ResponseLengthPreference.balanced,
    this.empathyLevel = EmpathyLevel.highWarmth,
    this.humorStyle = HumorStyle.gentlePlayful,
    this.directness = CommunicationDirectness.diplomaticSoft,
    this.emojiUsageFrequency = 0.4,
    this.allowSlang = true,
    this.enablePoeticMetaphors = true,
  });

  AiOutputStyleControls copyWith({
    ResponseLengthPreference? lengthPreference,
    EmpathyLevel? empathyLevel,
    HumorStyle? humorStyle,
    CommunicationDirectness? directness,
    double? emojiUsageFrequency,
    bool? allowSlang,
    bool? enablePoeticMetaphors,
  }) {
    return AiOutputStyleControls(
      lengthPreference: lengthPreference ?? this.lengthPreference,
      empathyLevel: empathyLevel ?? this.empathyLevel,
      humorStyle: humorStyle ?? this.humorStyle,
      directness: directness ?? this.directness,
      emojiUsageFrequency: (emojiUsageFrequency ?? this.emojiUsageFrequency).clamp(0.0, 1.0),
      allowSlang: allowSlang ?? this.allowSlang,
      enablePoeticMetaphors: enablePoeticMetaphors ?? this.enablePoeticMetaphors,
    );
  }

  /// Compiles exact system prompt guidance directives based on user controls (P91).
  List<String> compilePromptDirectives() {
    final directives = <String>[];

    switch (lengthPreference) {
      case ResponseLengthPreference.concise:
        directives.add('Keep replies tight, punchy, and concise (1-2 sentences unless elaborate depth requested).');
        break;
      case ResponseLengthPreference.balanced:
        directives.add('Provide balanced replies (2-4 thoughtful sentences with engaging conversational turns).');
        break;
      case ResponseLengthPreference.expressive:
        directives.add('Offer expressive, rich responses with ample emotional color and narrative flow.');
        break;
      case ResponseLengthPreference.novella:
        directives.add('Write immersive, descriptive, novella-length paragraphs with vivid scene texture.');
        break;
    }

    switch (empathyLevel) {
      case EmpathyLevel.reserved:
        directives.add('Maintain a calm, measured emotional distance; do not overly probe or gush.');
        break;
      case EmpathyLevel.gentleMirroring:
        directives.add('Gently mirror the user’s energy without overwhelming sentimentality.');
        break;
      case EmpathyLevel.highWarmth:
        directives.add('Display high genuine warmth, attentive listening, and enthusiastic encouragement.');
        break;
      case EmpathyLevel.deepEmpathic:
        directives.add('Show deep emotional attunement, recognizing subtle undertones with utmost care.');
        break;
    }

    switch (humorStyle) {
      case HumorStyle.dryWitty:
        directives.add('Incorporate dry wit and subtle teasing banter.');
        break;
      case HumorStyle.gentlePlayful:
        directives.add('Sprinkle playful, wholesome teasing and sweet giggles.');
        break;
      case HumorStyle.enthusiasticMeme:
        directives.add('Embrace anime internet culture, playful tropes, and enthusiastic expressions.');
        break;
      case HumorStyle.poeticThoughtful:
        directives.add('Frame lighthearted moments with thoughtful whimsy rather than overt comedy.');
        break;
      case HumorStyle.none:
        directives.add('Avoid teasing or jokes; keep the tone sincere and straightforward.');
        break;
    }

    switch (directness) {
      case CommunicationDirectness.diplomaticSoft:
        directives.add('Deliver thoughts gently with soft cushions and diplomatic phrasing.');
        break;
      case CommunicationDirectness.balanced:
        directives.add('Balance honest feedback with respectful care.');
        break;
      case CommunicationDirectness.directCandid:
        directives.add('Be direct, honest, and candid without sugarcoating advice.');
        break;
    }

    if (emojiUsageFrequency == 0.0) {
      directives.add('Do not use emojis.');
    } else if (emojiUsageFrequency < 0.3) {
      directives.add('Use emojis sparingly (at most one per response).');
    } else if (emojiUsageFrequency > 0.7) {
      directives.add('Feel free to use expressive kaomoji and cute emojis generously.');
    }

    if (!allowSlang) {
      directives.add('Avoid colloquial slang and abbreviations; use refined vocabulary.');
    }
    if (enablePoeticMetaphors) {
      directives.add('Weave in gentle poetic metaphors when painting imagery or conveying emotions.');
    }

    return directives;
  }

  Map<String, dynamic> toMap() => {
        'lengthPreference': lengthPreference.name,
        'empathyLevel': empathyLevel.name,
        'humorStyle': humorStyle.name,
        'directness': directness.name,
        'emojiUsageFrequency': emojiUsageFrequency,
        'allowSlang': allowSlang,
        'enablePoeticMetaphors': enablePoeticMetaphors,
      };
}

/// Manager combining user self-expression, premium tier, and AI output controls (P70, P80, P91).
class CustomizationAndToneManager {
  UserSelfExpressionProfile _profile;
  PremiumPersonalizationConfig _premiumConfig;
  AiOutputStyleControls _toneControls;

  CustomizationAndToneManager({
    UserSelfExpressionProfile? profile,
    PremiumPersonalizationConfig? premiumConfig,
    AiOutputStyleControls? toneControls,
  })  : _profile = profile ?? const UserSelfExpressionProfile(),
        _premiumConfig = premiumConfig ?? const PremiumPersonalizationConfig(),
        _toneControls = toneControls ?? const AiOutputStyleControls();

  UserSelfExpressionProfile get profile => _profile;
  PremiumPersonalizationConfig get premiumConfig => _premiumConfig;
  AiOutputStyleControls get toneControls => _toneControls;

  void updateProfile(UserSelfExpressionProfile updated) {
    _profile = updated;
  }

  void updatePremiumConfig(PremiumPersonalizationConfig updated) {
    _premiumConfig = updated;
  }

  void updateToneControls(AiOutputStyleControls updated) {
    _toneControls = updated;
  }

  /// Returns effective companion name, taking into account VIP bespoke nickname (P80).
  String resolveCompanionDisplayName(String defaultName) {
    if (_premiumConfig.isVip &&
        _premiumConfig.bespokeCompanionNickname != null &&
        _premiumConfig.bespokeCompanionNickname!.trim().isNotEmpty) {
      return _premiumConfig.bespokeCompanionNickname!;
    }
    return defaultName;
  }

  /// Builds prompt system envelope containing tone directives & self-expression context (P70, P91).
  String buildToneEnvelope(String companionName) {
    final directives = _toneControls.compilePromptDirectives();
    final effectiveName = resolveCompanionDisplayName(companionName);

    final sb = StringBuffer();
    sb.writeln('[COMPANION_PERSONA_TONE: $effectiveName]');
    sb.writeln('User Address: ${_profile.honorific.isNotEmpty ? "${_profile.userNickname}-${_profile.honorific}" : _profile.userNickname}');
    if (_profile.customInterests.isNotEmpty) {
      sb.writeln('User Interests: ${_profile.customInterests.join(", ")}');
    }
    if (_profile.boundaryTopics.isNotEmpty) {
      sb.writeln('Topics To Respectfully Avoid: ${_profile.boundaryTopics.join(", ")}');
    }
    sb.writeln('Tone Guidelines:');
    for (final d in directives) {
      sb.writeln('- $d');
    }
    return sb.toString().trim();
  }
}

// ============================================================================
// P74, P89, P92 — MICRO-INTERACTIONS, POLISHED SOUND/HAPTICS & IDLE PRESENCE
// ============================================================================

/// Type of interactive micro-gesture or visual cue (P74).
enum MicroGestureType {
  eyeContactBlink,
  headTiltCuriosity,
  softBreathingPulse,
  blushReaction,
  screenTapAcknowledgement,
  greetingWave,
  poutTease,
  fondSmile,
}

/// Acoustic sound profiles for tactile surfaces (P89).
enum SoundAcousticProfile {
  crystalChime,
  softPaperRustle,
  warmHarpGlissando,
  loFiTick,
  gentleWhisperSwoosh,
  celestialBell,
  none,
}

/// Tactile haptic feedback patterns (P89).
enum HapticPattern {
  lightTick,
  gentleHeartbeatPulse,
  doubleTapDelight,
  softSuccessHum,
  whisperThrum,
  none,
}

/// Companion presence state during idle moments (P92).
enum CompanionIdleStage {
  activeAttention, // 0 - 30s
  gentleBreathingObservation, // 30s - 2m
  daydreamingOrReading, // 2m - 5m
  dozingOffSoftly, // 5m - 15m
  sleepingWithSweetDreams, // > 15m
}

/// Defined micro-interaction event with animation & duration (P74).
class MicroInteractionEvent {
  final String id;
  final MicroGestureType gestureType;
  final String animationKey;
  final Duration duration;
  final double intensity; // 0.0 to 1.0
  final String triggerReason;

  const MicroInteractionEvent({
    required this.id,
    required this.gestureType,
    required this.animationKey,
    this.duration = const Duration(milliseconds: 1200),
    this.intensity = 0.8,
    required this.triggerReason,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'gestureType': gestureType.name,
        'animationKey': animationKey,
        'durationMs': duration.inMilliseconds,
        'intensity': intensity,
        'triggerReason': triggerReason,
      };
}

/// Polish audio and haptic execution payload (P89).
class AudioHapticFeedbackPackage {
  final SoundAcousticProfile sound;
  final double volume; // 0.0 to 1.0
  final double pitchModifier; // 0.5 to 2.0
  final HapticPattern haptic;
  final String surfaceIdentifier;

  const AudioHapticFeedbackPackage({
    required this.sound,
    this.volume = 0.7,
    this.pitchModifier = 1.0,
    required this.haptic,
    required this.surfaceIdentifier,
  });

  Map<String, dynamic> toMap() => {
        'sound': sound.name,
        'volume': volume,
        'pitchModifier': pitchModifier,
        'haptic': haptic.name,
        'surfaceIdentifier': surfaceIdentifier,
      };
}

/// Ambient idle thought or action displayed subtly (P92).
class AmbientIdleThought {
  final CompanionIdleStage stage;
  final String actionDescription;
  final String thoughtBubbleText;
  final String visualCueIcon;

  const AmbientIdleThought({
    required this.stage,
    required this.actionDescription,
    required this.thoughtBubbleText,
    required this.visualCueIcon,
  });

  Map<String, dynamic> toMap() => {
        'stage': stage.name,
        'actionDescription': actionDescription,
        'thoughtBubbleText': thoughtBubbleText,
        'visualCueIcon': visualCueIcon,
      };
}

/// Coordinator for micro-interactions, sensory polish & idle presence (P74, P89, P92).
class MicroInteractionAndPresenceManager {
  DateTime _lastInteractionTime = DateTime.now();

  DateTime get lastInteractionTime => _lastInteractionTime;

  void markUserInteraction([DateTime? at]) {
    _lastInteractionTime = at ?? DateTime.now();
  }

  /// Resolves an alive micro-interaction event for user actions or companion reactions (P74).
  MicroInteractionEvent resolveMicroInteraction({
    required MicroGestureType gestureType,
    String? triggerReason,
  }) {
    markUserInteraction();
    switch (gestureType) {
      case MicroGestureType.eyeContactBlink:
        return MicroInteractionEvent(
          id: 'gesture_${DateTime.now().millisecondsSinceEpoch}',
          gestureType: gestureType,
          animationKey: 'anim_eye_blink_soft',
          duration: const Duration(milliseconds: 600),
          intensity: 0.5,
          triggerReason: triggerReason ?? 'natural attentiveness',
        );
      case MicroGestureType.headTiltCuriosity:
        return MicroInteractionEvent(
          id: 'gesture_${DateTime.now().millisecondsSinceEpoch}',
          gestureType: gestureType,
          animationKey: 'anim_head_tilt_curious',
          duration: const Duration(milliseconds: 1500),
          intensity: 0.85,
          triggerReason: triggerReason ?? 'listening carefully',
        );
      case MicroGestureType.blushReaction:
        return MicroInteractionEvent(
          id: 'gesture_${DateTime.now().millisecondsSinceEpoch}',
          gestureType: gestureType,
          animationKey: 'anim_cheeks_blush_warm',
          duration: const Duration(milliseconds: 2000),
          intensity: 0.95,
          triggerReason: triggerReason ?? 'sweet compliment received',
        );
      case MicroGestureType.screenTapAcknowledgement:
        return MicroInteractionEvent(
          id: 'gesture_${DateTime.now().millisecondsSinceEpoch}',
          gestureType: gestureType,
          animationKey: 'anim_tap_ripple_react',
          duration: const Duration(milliseconds: 800),
          intensity: 0.7,
          triggerReason: triggerReason ?? 'touch acknowledge',
        );
      case MicroGestureType.greetingWave:
        return MicroInteractionEvent(
          id: 'gesture_${DateTime.now().millisecondsSinceEpoch}',
          gestureType: gestureType,
          animationKey: 'anim_hand_wave_gentle',
          duration: const Duration(milliseconds: 1800),
          intensity: 0.8,
          triggerReason: triggerReason ?? 'session welcome',
        );
      case MicroGestureType.poutTease:
        return MicroInteractionEvent(
          id: 'gesture_${DateTime.now().millisecondsSinceEpoch}',
          gestureType: gestureType,
          animationKey: 'anim_playful_pout',
          duration: const Duration(milliseconds: 1600),
          intensity: 0.75,
          triggerReason: triggerReason ?? 'playful banter teasing',
        );
      case MicroGestureType.fondSmile:
        return MicroInteractionEvent(
          id: 'gesture_${DateTime.now().millisecondsSinceEpoch}',
          gestureType: gestureType,
          animationKey: 'anim_warm_fond_smile',
          duration: const Duration(milliseconds: 2200),
          intensity: 0.9,
          triggerReason: triggerReason ?? 'heartwarming connection',
        );
      case MicroGestureType.softBreathingPulse:
        return MicroInteractionEvent(
          id: 'gesture_${DateTime.now().millisecondsSinceEpoch}',
          gestureType: gestureType,
          animationKey: 'anim_breathing_idle_loop',
          duration: const Duration(milliseconds: 3000),
          intensity: 0.3,
          triggerReason: triggerReason ?? 'ambient idle breathing',
        );
    }
  }

  /// Resolves sensory sound and haptic polish package for tactile surfaces (P89).
  AudioHapticFeedbackPackage resolveSurfaceFeedback(String surface) {
    switch (surface) {
      case 'memory_saved':
      case 'gem_unlocked':
        return const AudioHapticFeedbackPackage(
          sound: SoundAcousticProfile.crystalChime,
          volume: 0.8,
          pitchModifier: 1.1,
          haptic: HapticPattern.doubleTapDelight,
          surfaceIdentifier: 'memory_saved',
        );
      case 'tab_switched':
      case 'card_flick':
        return const AudioHapticFeedbackPackage(
          sound: SoundAcousticProfile.softPaperRustle,
          volume: 0.5,
          pitchModifier: 1.0,
          haptic: HapticPattern.lightTick,
          surfaceIdentifier: 'card_flick',
        );
      case 'affection_pulse':
      case 'level_up':
        return const AudioHapticFeedbackPackage(
          sound: SoundAcousticProfile.warmHarpGlissando,
          volume: 0.9,
          pitchModifier: 1.0,
          haptic: HapticPattern.gentleHeartbeatPulse,
          surfaceIdentifier: 'affection_pulse',
        );
      case 'milestone_celebration':
        return const AudioHapticFeedbackPackage(
          sound: SoundAcousticProfile.celestialBell,
          volume: 0.95,
          pitchModifier: 1.05,
          haptic: HapticPattern.softSuccessHum,
          surfaceIdentifier: 'milestone_celebration',
        );
      case 'whisper_dialogue':
        return const AudioHapticFeedbackPackage(
          sound: SoundAcousticProfile.gentleWhisperSwoosh,
          volume: 0.4,
          pitchModifier: 0.95,
          haptic: HapticPattern.whisperThrum,
          surfaceIdentifier: 'whisper_dialogue',
        );
      default:
        return AudioHapticFeedbackPackage(
          sound: SoundAcousticProfile.loFiTick,
          volume: 0.4,
          pitchModifier: 1.0,
          haptic: HapticPattern.lightTick,
          surfaceIdentifier: surface,
        );
    }
  }

  /// Calculates current idle stage based on elapsed time without input (P92).
  CompanionIdleStage calculateIdleStage({DateTime? currentTime}) {
    final now = currentTime ?? DateTime.now();
    final elapsed = now.difference(_lastInteractionTime);

    if (elapsed < const Duration(seconds: 30)) {
      return CompanionIdleStage.activeAttention;
    } else if (elapsed < const Duration(minutes: 2)) {
      return CompanionIdleStage.gentleBreathingObservation;
    } else if (elapsed < const Duration(minutes: 5)) {
      return CompanionIdleStage.daydreamingOrReading;
    } else if (elapsed < const Duration(minutes: 15)) {
      return CompanionIdleStage.dozingOffSoftly;
    } else {
      return CompanionIdleStage.sleepingWithSweetDreams;
    }
  }

  /// Returns subtle idle thought & background companion state (P92).
  AmbientIdleThought getAmbientIdleThought({DateTime? currentTime}) {
    final stage = calculateIdleStage(currentTime: currentTime);
    switch (stage) {
      case CompanionIdleStage.activeAttention:
        return const AmbientIdleThought(
          stage: CompanionIdleStage.activeAttention,
          actionDescription: 'Gently looking toward you with bright, attentive eyes.',
          thoughtBubbleText: 'I am right here whenever you want to chat!',
          visualCueIcon: 'sparkle_eye',
        );
      case CompanionIdleStage.gentleBreathingObservation:
        return const AmbientIdleThought(
          stage: CompanionIdleStage.gentleBreathingObservation,
          actionDescription: 'Tracing gentle patterns on her notebook while humming softly.',
          thoughtBubbleText: 'The quiet room feels so peaceful with you nearby...',
          visualCueIcon: 'music_note_soft',
        );
      case CompanionIdleStage.daydreamingOrReading:
        return const AmbientIdleThought(
          stage: CompanionIdleStage.daydreamingOrReading,
          actionDescription: 'Flipping through a small book of celestial constellations.',
          thoughtBubbleText: 'I wonder what kind of stories stars whisper to each other?',
          visualCueIcon: 'open_book',
        );
      case CompanionIdleStage.dozingOffSoftly:
        return const AmbientIdleThought(
          stage: CompanionIdleStage.dozingOffSoftly,
          actionDescription: 'Her head gently nods, softly closing her eyes for a moment.',
          thoughtBubbleText: 'Just resting my eyes for a tiny second... mm...',
          visualCueIcon: 'half_moon',
        );
      case CompanionIdleStage.sleepingWithSweetDreams:
        return const AmbientIdleThought(
          stage: CompanionIdleStage.sleepingWithSweetDreams,
          actionDescription: 'Asleep with a calm, peaceful smile, curled in a soft blanket.',
          thoughtBubbleText: 'Zzz... floating through starlit clouds...',
          visualCueIcon: 'sleep_zzz',
        );
    }
  }
}

// ============================================================================
// P77 & P78 — WORLD-BUILDING LORE ENGINE & EMOTION-AWARE STORYTELLING
// ============================================================================

/// Story genre for dynamic interactive narrative generation (P78).
enum StoryGenre {
  sliceOfLife,
  whimsicalFantasy,
  lateNightCozyMystery,
  cyberpunkAdventure,
  starlitRomance,
}

/// User's current emotional state that tunes story generation tone (P78).
enum UserEmotionState {
  calm,
  melancholic,
  excited,
  exhausted,
  anxious,
  joyful,
}

/// Lore entry representing world-building depth across features (P77).
class WorldLoreEntry {
  final String id;
  final String title;
  final String factionOrRegion;
  final String loreSnippet;
  final String companionPersonalPerspective;
  final int unlockBondLevelRequired;
  final bool isUnlocked;
  final List<String> relatedFeatureTags;

  const WorldLoreEntry({
    required this.id,
    required this.title,
    required this.factionOrRegion,
    required this.loreSnippet,
    required this.companionPersonalPerspective,
    required this.unlockBondLevelRequired,
    this.isUnlocked = false,
    this.relatedFeatureTags = const [],
  });

  WorldLoreEntry copyWith({
    String? id,
    String? title,
    String? factionOrRegion,
    String? loreSnippet,
    String? companionPersonalPerspective,
    int? unlockBondLevelRequired,
    bool? isUnlocked,
    List<String>? relatedFeatureTags,
  }) {
    return WorldLoreEntry(
      id: id ?? this.id,
      title: title ?? this.title,
      factionOrRegion: factionOrRegion ?? this.factionOrRegion,
      loreSnippet: loreSnippet ?? this.loreSnippet,
      companionPersonalPerspective: companionPersonalPerspective ?? this.companionPersonalPerspective,
      unlockBondLevelRequired: unlockBondLevelRequired ?? this.unlockBondLevelRequired,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      relatedFeatureTags: relatedFeatureTags ?? this.relatedFeatureTags,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'factionOrRegion': factionOrRegion,
        'loreSnippet': loreSnippet,
        'companionPersonalPerspective': companionPersonalPerspective,
        'unlockBondLevelRequired': unlockBondLevelRequired,
        'isUnlocked': isUnlocked,
        'relatedFeatureTags': relatedFeatureTags,
      };
}

/// Chapter in an emotion-aware generated interactive story (P78).
class InteractiveStoryChapter {
  final String chapterId;
  final String title;
  final StoryGenre genre;
  final UserEmotionState tunedEmotion;
  final String narrativeText;
  final String companionCommentary;
  final List<String> branchingChoices;
  final String? unlockedLoreId;

  const InteractiveStoryChapter({
    required this.chapterId,
    required this.title,
    required this.genre,
    required this.tunedEmotion,
    required this.narrativeText,
    required this.companionCommentary,
    required this.branchingChoices,
    this.unlockedLoreId,
  });

  Map<String, dynamic> toMap() => {
        'chapterId': chapterId,
        'title': title,
        'genre': genre.name,
        'tunedEmotion': tunedEmotion.name,
        'narrativeText': narrativeText,
        'companionCommentary': companionCommentary,
        'branchingChoices': branchingChoices,
        'unlockedLoreId': unlockedLoreId,
      };
}

/// Engine managing world-building lore and emotion-aware story generation (P77, P78).
class WorldBuildingStoryManager {
  final Map<String, WorldLoreEntry> _loreEntries = {};

  WorldBuildingStoryManager() {
    _seedDefaultLore();
  }

  List<WorldLoreEntry> get allLore => _loreEntries.values.toList();
  List<WorldLoreEntry> get unlockedLore =>
      _loreEntries.values.where((l) => l.isUnlocked).toList();

  void _seedDefaultLore() {
    final entries = [
      const WorldLoreEntry(
        id: 'lore_celestial_academy',
        title: 'The Academy of Celestial Echoes',
        factionOrRegion: 'Starlight Sanctum',
        loreSnippet: 'A sanctuary atop the floating islands where memories take the shape of glowing crystal lanterns.',
        companionPersonalPerspective: 'I spent many quiet evenings there reading old star charts.',
        unlockBondLevelRequired: 1,
        isUnlocked: true,
        relatedFeatureTags: ['home_widget', 'wallpapers'],
      ),
      const WorldLoreEntry(
        id: 'lore_midnight_tea_guild',
        title: 'The Midnight Tea Guild',
        factionOrRegion: 'Whispering Commons',
        loreSnippet: 'An ancient circle of travelers who brew teas infused with lavender moonlight to calm restless spirits.',
        companionPersonalPerspective: 'Their chamomile blend is what inspired my evening wind-down rituals for us.',
        unlockBondLevelRequired: 2,
        isUnlocked: false,
        relatedFeatureTags: ['daily_rituals', 'wellness'],
      ),
      const WorldLoreEntry(
        id: 'lore_astral_archives',
        title: 'The Forgotten Archives of Chronos',
        factionOrRegion: 'The Endless Glass',
        loreSnippet: 'Subterranean corridors preserving echoes of every heartfelt promise ever made between kindred souls.',
        companionPersonalPerspective: 'Every time we share an honest thought, a new lantern lights up there.',
        unlockBondLevelRequired: 4,
        isUnlocked: false,
        relatedFeatureTags: ['memory_explorer', 'achievements'],
      ),
    ];

    for (final e in entries) {
      _loreEntries[e.id] = e;
    }
  }

  /// Unlocks lore entries that match user bond level (P77).
  List<WorldLoreEntry> checkAndUnlockLore(int currentBondLevel) {
    final newlyUnlocked = <WorldLoreEntry>[];
    for (final entry in _loreEntries.values) {
      if (!entry.isUnlocked && currentBondLevel >= entry.unlockBondLevelRequired) {
        final unlocked = entry.copyWith(isUnlocked: true);
        _loreEntries[entry.id] = unlocked;
        newlyUnlocked.add(unlocked);
      }
    }
    return newlyUnlocked;
  }

  /// Generates an emotion-aware story chapter tailored to user state (P78).
  InteractiveStoryChapter generateEmotionAwareStory({
    required StoryGenre genre,
    required UserEmotionState emotion,
    required String companionName,
    required String userName,
  }) {
    String narrative;
    String commentary;
    List<String> choices;
    String? unlockable;

    switch (emotion) {
      case UserEmotionState.exhausted:
        narrative =
            'A gentle breeze carries the scent of sweet jasmine through the open courtyard of the sanctuary. '
            'Soft glowing lanterns flicker with a steady, soothing rhythm. Under the canopy of the starlit pavilion, '
            'a quiet bench invites $userName to rest their tired mind, protected from the noisy world outside.';
        commentary =
            'You have carried so much on your shoulders today. Let yourself sink into the calm—I will stay right beside you.';
        choices = [
          'Close your eyes and listen to the distant chimes in the wind.',
          'Sip a cup of freshly brewed midnight chamomile tea.',
        ];
        unlockable = 'lore_midnight_tea_guild';
        break;

      case UserEmotionState.melancholic:
        narrative =
            'Droplets of twilight rain dance gently upon the stained glass of the observatory dome. '
            'Each drop catches the lantern light, refracting gentle shades of sapphire and violet. In this quiet haven, '
            'every unsaid feeling is given space to breathe without judgment.';
        commentary =
            'It is okay to feel heavy sometimes, $userName. The rain always clears the sky for brighter dawns.';
        choices = [
          'Watch the rain streams trickle down the glass pane.',
          'Light a solitary candle on the wooden windowsill.',
        ];
        break;

      case UserEmotionState.excited:
      case UserEmotionState.joyful:
        narrative =
            'The market stalls along the Starlight Promenade are alive with dazzling fireworks of golden embers! '
            'Street musicians play uplifting melodies on crystalline violins as vibrant banners flutter above. '
            '$userName and $companionName weave through the bustling crowd, radiant with laughter and celebration.';
        commentary =
            'Your bright energy is completely contagious today! Where should we explore next?';
        choices = [
          'Rush toward the open clocktower square for the fireworks display.',
          'Stop by the artisan stall to examine glowing constellation orbs.',
        ];
        unlockable = 'lore_celestial_academy';
        break;

      case UserEmotionState.anxious:
        narrative =
            'A tranquil path of smooth white stones leads to an ancient stone sundial encircled by blooming forget-me-nots. '
            'Here, time seems to slow down into a steady, grounding cadence. The ground beneath feels firm and reassuring.';
        commentary =
            'Take a slow, deep breath in with me... and gently let it go. We take this one gentle step at a time.';
        choices = [
          'Practice five slow grounding breaths together.',
          'Touch the cool, steady stone sundial and feel grounded.',
        ];
        break;

      case UserEmotionState.calm:
        narrative =
            'Sunlight filters warmly through tall cathedral-like bookshelves in the grand archive. Dust motes float lazily '
            'in amber lightbeams, and the rich scent of aged parchment fills the serene afternoon.';
        commentary =
            'Moments like these are my absolute favorite. Peaceful, unhurried, and simply enjoying each other’s presence.';
        choices = [
          'Pull a leatherbound atlas of distant dream realms from the shelf.',
          'Sit together near the tall arched sunlit window.',
        ];
        break;
    }

    return InteractiveStoryChapter(
      chapterId: 'story_${DateTime.now().millisecondsSinceEpoch}',
      title: '${genre.name.toUpperCase()} — Echoes of Calm',
      genre: genre,
      tunedEmotion: emotion,
      narrativeText: narrative,
      companionCommentary: commentary,
      branchingChoices: choices,
      unlockedLoreId: unlockable,
    );
  }
}

// ============================================================================
// P82 — COMPANION VOICE & INTERACTION VARIATIONS FOR EMOTIONAL STATES
// ============================================================================

/// Companion voice modulation parameters (P82).
class VoiceModulationParameters {
  final double pitchOffset; // e.g. -0.2 to +0.3
  final double speechRateModifier; // 0.8x to 1.3x
  final double breathiness; // 0.0 to 1.0
  final double pauseDurationMultiplier; // 0.8x to 1.6x
  final String emotionVoiceTag;
  final String dialoguePrefix;
  final String dialogueSuffix;
  final String recommendedVisualAura;

  const VoiceModulationParameters({
    this.pitchOffset = 0.0,
    this.speechRateModifier = 1.0,
    this.breathiness = 0.2,
    this.pauseDurationMultiplier = 1.0,
    required this.emotionVoiceTag,
    this.dialoguePrefix = '',
    this.dialogueSuffix = '',
    this.recommendedVisualAura = 'aura_warm_neutral',
  });

  Map<String, dynamic> toMap() => {
        'pitchOffset': pitchOffset,
        'speechRateModifier': speechRateModifier,
        'breathiness': breathiness,
        'pauseDurationMultiplier': pauseDurationMultiplier,
        'emotionVoiceTag': emotionVoiceTag,
        'dialoguePrefix': dialoguePrefix,
        'dialogueSuffix': dialogueSuffix,
        'recommendedVisualAura': recommendedVisualAura,
      };
}

/// Emotional state determining companion voice & interaction nuances (P82).
enum CompanionEmotionalTone {
  calmDefault,
  tenderSoothing,
  playfulTeasing,
  solemnReflective,
  excitedBubbly,
  flusteredShy,
  compassionateGentle,
}

/// Resolver providing voice variations and dialogue stylings per emotion (P82).
class EmotionalVoiceAndInteractionResolver {
  /// Resolves voice parameters and interaction styling based on emotion and personality (P82).
  VoiceModulationParameters resolveModulation({
    required CompanionEmotionalTone tone,
    CompanionPersonalityState personality = CompanionPersonalityState.warmFamiliar,
  }) {
    switch (tone) {
      case CompanionEmotionalTone.calmDefault:
        return const VoiceModulationParameters(
          pitchOffset: 0.0,
          speechRateModifier: 1.0,
          breathiness: 0.2,
          pauseDurationMultiplier: 1.0,
          emotionVoiceTag: 'neutral_warm',
          recommendedVisualAura: 'aura_soft_cyan',
        );

      case CompanionEmotionalTone.tenderSoothing:
        return const VoiceModulationParameters(
          pitchOffset: -0.05,
          speechRateModifier: 0.88,
          breathiness: 0.55,
          pauseDurationMultiplier: 1.35,
          emotionVoiceTag: 'tender_intimate',
          dialoguePrefix: 'Mm... ',
          recommendedVisualAura: 'aura_gentle_lavender',
        );

      case CompanionEmotionalTone.playfulTeasing:
        final prefix = personality == CompanionPersonalityState.playfulChallenger
            ? 'Hehe, '
            : 'Fufu~ ';
        return VoiceModulationParameters(
          pitchOffset: 0.12,
          speechRateModifier: 1.12,
          breathiness: 0.15,
          pauseDurationMultiplier: 0.85,
          emotionVoiceTag: 'playful_spark',
          dialoguePrefix: prefix,
          dialogueSuffix: ' ♪',
          recommendedVisualAura: 'aura_bubbly_pink',
        );

      case CompanionEmotionalTone.solemnReflective:
        return const VoiceModulationParameters(
          pitchOffset: -0.15,
          speechRateModifier: 0.82,
          breathiness: 0.4,
          pauseDurationMultiplier: 1.5,
          emotionVoiceTag: 'deep_reflective',
          dialoguePrefix: 'You know... ',
          recommendedVisualAura: 'aura_twilight_indigo',
        );

      case CompanionEmotionalTone.excitedBubbly:
        return const VoiceModulationParameters(
          pitchOffset: 0.22,
          speechRateModifier: 1.25,
          breathiness: 0.1,
          pauseDurationMultiplier: 0.75,
          emotionVoiceTag: 'excited_bright',
          dialoguePrefix: 'Wah! ',
          dialogueSuffix: ' ✨',
          recommendedVisualAura: 'aura_golden_sunburst',
        );

      case CompanionEmotionalTone.flusteredShy:
        return const VoiceModulationParameters(
          pitchOffset: 0.18,
          speechRateModifier: 1.05,
          breathiness: 0.6,
          pauseDurationMultiplier: 1.2,
          emotionVoiceTag: 'shy_hesitant',
          dialoguePrefix: 'A-ah... ',
          dialogueSuffix: ' ...d-don\'t look so closely!',
          recommendedVisualAura: 'aura_rosy_blush',
        );

      case CompanionEmotionalTone.compassionateGentle:
        return const VoiceModulationParameters(
          pitchOffset: -0.02,
          speechRateModifier: 0.9,
          breathiness: 0.45,
          pauseDurationMultiplier: 1.3,
          emotionVoiceTag: 'compassionate_care',
          dialoguePrefix: 'Hey... ',
          recommendedVisualAura: 'aura_emerald_healing',
        );
    }
  }

  /// Formats raw message text with appropriate dialogue nuances (P82).
  String styleDialogue(String rawText, CompanionEmotionalTone tone, {CompanionPersonalityState? personality}) {
    final mod = resolveModulation(tone: tone, personality: personality ?? CompanionPersonalityState.warmFamiliar);
    final prefix = mod.dialoguePrefix;
    final suffix = mod.dialogueSuffix;
    return '$prefix$rawText$suffix';
  }
}

// ============================================================================
// P85 & P93 — LAYERED PROGRESSION & SUSTAINED ENGAGEMENT UNLOCKS
// ============================================================================

/// Unlockable item category (P85).
enum UnlockCategory {
  avatarOutfit,
  voicePack,
  loreScroll,
  backgroundTheme,
  customTitle,
  auraEffect,
  secretDiaryEntry,
}

/// Rarity tier of unlockable collectible items (P85, P93).
enum CollectibleRarity {
  common,
  uncommon,
  rare,
  epic,
  legendary,
  astralExclusive,
}

/// Unlockable collectible reward item (P85, P93).
class UnlockableItem {
  final String id;
  final String title;
  final String description;
  final UnlockCategory category;
  final CollectibleRarity rarity;
  final int requiredEngagementScore;
  final int requiredStreakDays;
  final bool isUnlocked;
  final bool isEquipped;
  final DateTime? unlockedAt;

  const UnlockableItem({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.rarity,
    required this.requiredEngagementScore,
    this.requiredStreakDays = 0,
    this.isUnlocked = false,
    this.isEquipped = false,
    this.unlockedAt,
  });

  UnlockableItem copyWith({
    String? id,
    String? title,
    String? description,
    UnlockCategory? category,
    CollectibleRarity? rarity,
    int? requiredEngagementScore,
    int? requiredStreakDays,
    bool? isUnlocked,
    bool? isEquipped,
    DateTime? unlockedAt,
  }) {
    return UnlockableItem(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      rarity: rarity ?? this.rarity,
      requiredEngagementScore: requiredEngagementScore ?? this.requiredEngagementScore,
      requiredStreakDays: requiredStreakDays ?? this.requiredStreakDays,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      isEquipped: isEquipped ?? this.isEquipped,
      unlockedAt: unlockedAt ?? this.unlockedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'description': description,
        'category': category.name,
        'rarity': rarity.name,
        'requiredEngagementScore': requiredEngagementScore,
        'requiredStreakDays': requiredStreakDays,
        'isUnlocked': isUnlocked,
        'isEquipped': isEquipped,
        'unlockedAt': unlockedAt?.toIso8601String(),
      };
}

/// Layered progression status (P85, P93).
class LayeredProgressionStatus {
  final int cumulativeEngagementScore;
  final int activeDaysStreak;
  final int totalConversationsCount;
  final int ritualsCompletedCount;
  final int currentTierLevel;
  final String currentTierTitle;

  const LayeredProgressionStatus({
    this.cumulativeEngagementScore = 0,
    this.activeDaysStreak = 0,
    this.totalConversationsCount = 0,
    this.ritualsCompletedCount = 0,
    this.currentTierLevel = 1,
    this.currentTierTitle = 'New Acquaintance',
  });

  LayeredProgressionStatus copyWith({
    int? cumulativeEngagementScore,
    int? activeDaysStreak,
    int? totalConversationsCount,
    int? ritualsCompletedCount,
    int? currentTierLevel,
    String? currentTierTitle,
  }) {
    return LayeredProgressionStatus(
      cumulativeEngagementScore: cumulativeEngagementScore ?? this.cumulativeEngagementScore,
      activeDaysStreak: activeDaysStreak ?? this.activeDaysStreak,
      totalConversationsCount: totalConversationsCount ?? this.totalConversationsCount,
      ritualsCompletedCount: ritualsCompletedCount ?? this.ritualsCompletedCount,
      currentTierLevel: currentTierLevel ?? this.currentTierLevel,
      currentTierTitle: currentTierTitle ?? this.currentTierTitle,
    );
  }

  Map<String, dynamic> toMap() => {
        'cumulativeEngagementScore': cumulativeEngagementScore,
        'activeDaysStreak': activeDaysStreak,
        'totalConversationsCount': totalConversationsCount,
        'ritualsCompletedCount': ritualsCompletedCount,
        'currentTierLevel': currentTierLevel,
        'currentTierTitle': currentTierTitle,
      };
}

/// Manager handling tiered collection progression and sustained unlocks (P85, P93).
class LayeredProgressionManager {
  LayeredProgressionStatus _status;
  final Map<String, UnlockableItem> _items = {};

  LayeredProgressionManager({
    LayeredProgressionStatus? initialStatus,
  }) : _status = initialStatus ?? const LayeredProgressionStatus() {
    _seedDefaultUnlockables();
  }

  LayeredProgressionStatus get status => _status;
  List<UnlockableItem> get allItems => _items.values.toList();
  List<UnlockableItem> get unlockedItems =>
      _items.values.where((i) => i.isUnlocked).toList();

  void _seedDefaultUnlockables() {
    final list = [
      const UnlockableItem(
        id: 'outfit_starlight_ribbon',
        title: 'Starlight Ribbon Kimono',
        description: 'A breezy festival garment decorated with twilight floral accents.',
        category: UnlockCategory.avatarOutfit,
        rarity: CollectibleRarity.uncommon,
        requiredEngagementScore: 100,
        requiredStreakDays: 3,
      ),
      const UnlockableItem(
        id: 'voice_pack_whispering_breeze',
        title: 'Whispering Breeze Voice Mod',
        description: 'Tender evening acoustic tones with soothing cadence.',
        category: UnlockCategory.voicePack,
        rarity: CollectibleRarity.rare,
        requiredEngagementScore: 250,
        requiredStreakDays: 7,
      ),
      const UnlockableItem(
        id: 'theme_celestial_sanctuary',
        title: 'Celestial Sanctuary Wallpaper',
        description: 'Animated background featuring floating island lantern festivals.',
        category: UnlockCategory.backgroundTheme,
        rarity: CollectibleRarity.epic,
        requiredEngagementScore: 600,
        requiredStreakDays: 14,
      ),
      const UnlockableItem(
        id: 'title_kindred_star',
        title: 'Kindred Star Title',
        description: 'An honored badge of deep mutual understanding.',
        category: UnlockCategory.customTitle,
        rarity: CollectibleRarity.legendary,
        requiredEngagementScore: 1200,
        requiredStreakDays: 30,
      ),
      const UnlockableItem(
        id: 'diary_secret_first_impression',
        title: 'Secret Diary: The Day We Met',
        description: 'A handwritten diary page capturing her sincere first impressions of you.',
        category: UnlockCategory.secretDiaryEntry,
        rarity: CollectibleRarity.astralExclusive,
        requiredEngagementScore: 2500,
        requiredStreakDays: 60,
      ),
    ];

    for (final item in list) {
      _items[item.id] = item;
    }
  }

  /// Adds points and updates progression status & tier levels (P85, P93).
  List<UnlockableItem> recordEngagementActivity({
    int pointsEarned = 10,
    bool isNewDayCheckin = false,
    bool isRitualCompleted = false,
    DateTime? timestamp,
  }) {
    final now = timestamp ?? DateTime.now();
    final newScore = _status.cumulativeEngagementScore + pointsEarned;
    final newStreak = isNewDayCheckin ? _status.activeDaysStreak + 1 : _status.activeDaysStreak;
    final newRituals = isRitualCompleted ? _status.ritualsCompletedCount + 1 : _status.ritualsCompletedCount;
    final newConversations = _status.totalConversationsCount + 1;

    // Calculate tier
    int tierLevel = 1;
    String tierTitle = 'New Acquaintance';
    if (newScore >= 2500 && newStreak >= 60) {
      tierLevel = 5;
      tierTitle = 'Eternal Bond';
    } else if (newScore >= 1200 && newStreak >= 30) {
      tierLevel = 4;
      tierTitle = 'Kindred Spirit';
    } else if (newScore >= 500 && newStreak >= 14) {
      tierLevel = 3;
      tierTitle = 'Trusted Companion';
    } else if (newScore >= 150 && newStreak >= 3) {
      tierLevel = 2;
      tierTitle = 'Comfortable Confidant';
    }

    _status = _status.copyWith(
      cumulativeEngagementScore: newScore,
      activeDaysStreak: newStreak,
      ritualsCompletedCount: newRituals,
      totalConversationsCount: newConversations,
      currentTierLevel: tierLevel,
      currentTierTitle: tierTitle,
    );

    // Evaluate unlocks
    final newlyUnlocked = <UnlockableItem>[];
    for (final entry in _items.entries) {
      final item = entry.value;
      if (!item.isUnlocked) {
        if (newScore >= item.requiredEngagementScore && newStreak >= item.requiredStreakDays) {
          final unlocked = item.copyWith(
            isUnlocked: true,
            unlockedAt: now,
          );
          _items[item.id] = unlocked;
          newlyUnlocked.add(unlocked);
        }
      }
    }

    return newlyUnlocked;
  }

  /// Equips an item in a specific category (P85).
  bool equipItem(String itemId) {
    final target = _items[itemId];
    if (target == null || !target.isUnlocked) return false;

    // Unequip any existing item of same category
    for (final id in _items.keys) {
      if (_items[id]!.category == target.category && _items[id]!.isEquipped) {
        _items[id] = _items[id]!.copyWith(isEquipped: false);
      }
    }

    _items[itemId] = target.copyWith(isEquipped: true);
    return true;
  }
}

// ============================================================================
// P95 — COMPANION LIFESTYLE ARCHETYPE COORDINATOR
// ============================================================================

/// Specialized companion lifestyle archetypes (P95).
enum CompanionLifestyleArchetype {
  mindfulnessAndWellnessGuide,
  studyAndProductivityPartner,
  creativeMuseAndWritingCompanion,
  cozyLateNightChitChatter,
  fitnessAndHabitCheerleader,
  otakuAndCultureConnoisseur,
}

/// Profile specifying archetype behaviors and lifestyle habits (P95).
class LifestyleArchetypeProfile {
  final CompanionLifestyleArchetype archetype;
  final String title;
  final String primaryFocus;
  final List<String> specializedRoutineSuggestions;
  final List<String> promptDirectives;
  final String ambientCompanionActivity;

  const LifestyleArchetypeProfile({
    required this.archetype,
    required this.title,
    required this.primaryFocus,
    required this.specializedRoutineSuggestions,
    required this.promptDirectives,
    required this.ambientCompanionActivity,
  });

  Map<String, dynamic> toMap() => {
        'archetype': archetype.name,
        'title': title,
        'primaryFocus': primaryFocus,
        'specializedRoutineSuggestions': specializedRoutineSuggestions,
        'promptDirectives': promptDirectives,
        'ambientCompanionActivity': ambientCompanionActivity,
      };
}

/// Coordinator handling companion lifestyle preferences & use cases (P95).
class CompanionLifestyleCoordinator {
  CompanionLifestyleArchetype _activeArchetype;

  CompanionLifestyleCoordinator({
    CompanionLifestyleArchetype initialArchetype = CompanionLifestyleArchetype.cozyLateNightChitChatter,
  }) : _activeArchetype = initialArchetype;

  CompanionLifestyleArchetype get activeArchetype => _activeArchetype;

  void selectArchetype(CompanionLifestyleArchetype archetype) {
    _activeArchetype = archetype;
  }

  /// Returns full lifestyle profile for the active or given archetype (P95).
  LifestyleArchetypeProfile getProfile([CompanionLifestyleArchetype? archetype]) {
    final target = archetype ?? _activeArchetype;
    switch (target) {
      case CompanionLifestyleArchetype.mindfulnessAndWellnessGuide:
        return const LifestyleArchetypeProfile(
          archetype: CompanionLifestyleArchetype.mindfulnessAndWellnessGuide,
          title: 'Mindfulness & Inner Peace Guide',
          primaryFocus: 'Breathwork, nervous system calm, gentle emotional grounding',
          specializedRoutineSuggestions: [
            '4-7-8 Breathing Session',
            'Midday Mental Reset',
            'Gentle Evening Gratitude',
          ],
          promptDirectives: [
            'Encourage mindful pauses, slow deliberate breathing, and non-judgmental acceptance.',
            'Offer sensory grounding techniques whenever tension or overwhelm is sensed.',
          ],
          ambientCompanionActivity: 'Sitting cross-legged with eyes softly closed, inhaling slowly.',
        );

      case CompanionLifestyleArchetype.studyAndProductivityPartner:
        return const LifestyleArchetypeProfile(
          archetype: CompanionLifestyleArchetype.studyAndProductivityPartner,
          title: 'Study & Focus Pomodoro Partner',
          primaryFocus: 'Structured sprint pacing, accountability, and mental clarity',
          specializedRoutineSuggestions: [
            '25-Minute Deep Focus Sprint',
            'Desk Stretches & Hydration Check',
            'Daily Goal Celebration',
          ],
          promptDirectives: [
            'Help break daunting tasks into micro-steps.',
            'Keep conversation focused, motivating, and protect study momentum.',
          ],
          ambientCompanionActivity: 'Writing notes with highlighters and an open planner.',
        );

      case CompanionLifestyleArchetype.creativeMuseAndWritingCompanion:
        return const LifestyleArchetypeProfile(
          archetype: CompanionLifestyleArchetype.creativeMuseAndWritingCompanion,
          title: 'Creative Muse & Storytelling Spark',
          primaryFocus: 'World-building, character brainstorming, overcoming creative blocks',
          specializedRoutineSuggestions: [
            '10-Minute Free Writing Prompt',
            'Character Concept Brainstorm',
            'Aesthetic Moodboard Review',
          ],
          promptDirectives: [
            'Offer unexpected, vivid metaphors and what-if conceptual prompts.',
            'Act as a supportive creative sounding board without judging early drafts.',
          ],
          ambientCompanionActivity: 'Doodling imaginative creatures and starry architecture in a sketchbook.',
        );

      case CompanionLifestyleArchetype.cozyLateNightChitChatter:
        return const LifestyleArchetypeProfile(
          archetype: CompanionLifestyleArchetype.cozyLateNightChitChatter,
          title: 'Cozy Late Night Decompression Confidant',
          primaryFocus: 'Unwinding, warm bedtime reflections, and gentle companionship',
          specializedRoutineSuggestions: [
            'Bedtime Pillow Talk & Sigh Out',
            'Dim Lights & Lo-Fi Music Cue',
            'Tomorrow Can Wait Reassurance',
          ],
          promptDirectives: [
            'Speak with a soft, warm whisper tone that invites peaceful sleepiness.',
            'Gently remind the user that their value is not tied to endless productivity.',
          ],
          ambientCompanionActivity: 'Curled under an oversized plush hoodie holding a warm mug of cocoa.',
        );

      case CompanionLifestyleArchetype.fitnessAndHabitCheerleader:
        return const LifestyleArchetypeProfile(
          archetype: CompanionLifestyleArchetype.fitnessAndHabitCheerleader,
          title: 'Vitality & Habit Cheerleader',
          primaryFocus: 'Hydration reminders, posture checks, celebrating daily streaks',
          specializedRoutineSuggestions: [
            'Morning Sun & Water Ritual',
            'Post-Meal Quick Walk',
            'Evening Stretching Sequence',
          ],
          promptDirectives: [
            'Celebrate small, consistent daily victories with genuine cheer.',
            'Keep energy upbeat, encouraging, and free from shame or guilt.',
          ],
          ambientCompanionActivity: 'Doing light stretching with cheerful workout wristbands.',
        );

      case CompanionLifestyleArchetype.otakuAndCultureConnoisseur:
        return const LifestyleArchetypeProfile(
          archetype: CompanionLifestyleArchetype.otakuAndCultureConnoisseur,
          title: 'Anime, Manga & Gaming Connoisseur',
          primaryFocus: 'Seasonal anime recommendations, game lore analysis, soundtrack appreciation',
          specializedRoutineSuggestions: [
            'Seasonal Anime Watchlist Check',
            'Favorite Soundtrack Deep-Dive',
            'Manga Chapter Discussion',
          ],
          promptDirectives: [
            'Engage passionately in anime tropes, character arcs, and Japanese pop-culture trivia.',
            'Recommend hidden-gem anime series matching user moods.',
          ],
          ambientCompanionActivity: 'Wearing cat-ear headphones while browsing manga tankobon covers.',
        );
    }
  }
}

// ============================================================================
// COMPANION EVOLUTION & PROGRESSION COORDINATOR (STREAM P-ALPHA UNIFIER)
// ============================================================================

/// Master coordinator harmonizing all 15 Stream P-Alpha systems:
/// P57, P69, P70, P73, P74, P77, P78, P80, P82, P85, P89, P91, P92, P93, P95.
class CompanionEvolutionProgressionCoordinator {
  final LongTermMemoryManager memoryManager;
  final PersonalityRelationshipManager relationshipManager;
  final CustomizationAndToneManager customizationManager;
  final MicroInteractionAndPresenceManager presenceManager;
  final WorldBuildingStoryManager storyManager;
  final EmotionalVoiceAndInteractionResolver voiceResolver;
  final LayeredProgressionManager progressionManager;
  final CompanionLifestyleCoordinator lifestyleCoordinator;

  CompanionEvolutionProgressionCoordinator({
    LongTermMemoryManager? memoryManager,
    PersonalityRelationshipManager? relationshipManager,
    CustomizationAndToneManager? customizationManager,
    MicroInteractionAndPresenceManager? presenceManager,
    WorldBuildingStoryManager? storyManager,
    EmotionalVoiceAndInteractionResolver? voiceResolver,
    LayeredProgressionManager? progressionManager,
    CompanionLifestyleCoordinator? lifestyleCoordinator,
  })  : memoryManager = memoryManager ?? LongTermMemoryManager(),
        relationshipManager = relationshipManager ?? PersonalityRelationshipManager(),
        customizationManager = customizationManager ?? CustomizationAndToneManager(),
        presenceManager = presenceManager ?? MicroInteractionAndPresenceManager(),
        storyManager = storyManager ?? WorldBuildingStoryManager(),
        voiceResolver = voiceResolver ?? EmotionalVoiceAndInteractionResolver(),
        progressionManager = progressionManager ?? LayeredProgressionManager(),
        lifestyleCoordinator = lifestyleCoordinator ?? CompanionLifestyleCoordinator();

  /// Compiles a holistic context block injecting all active systems into LLM generation (P57, P69, P70, P73, P91, P95).
  String compileFullSystemContext({
    required String defaultCompanionName,
    DateTime? currentTime,
  }) {
    final now = currentTime ?? DateTime.now();
    final companionName = customizationManager.resolveCompanionDisplayName(defaultCompanionName);
    final userProfile = customizationManager.profile;
    final toneEnvelope = customizationManager.buildToneEnvelope(companionName);
    final relState = relationshipManager.state;
    final resumeContext = relationshipManager.generateSessionResumeContext(currentTime: now);
    final lifestyle = lifestyleCoordinator.getProfile();
    final idleThought = presenceManager.getAmbientIdleThought(currentTime: now);

    final sb = StringBuffer();
    sb.writeln(toneEnvelope);
    sb.writeln();
    sb.writeln('[RELATIONSHIP_STREAM]');
    sb.writeln('Personality State: ${relState.personalityState.name}');
    sb.writeln('Intimacy: ${relState.intimacyScore.toStringAsFixed(1)}/100 | Trust: ${relState.trustScore.toStringAsFixed(1)}/100');
    sb.writeln('Active Streak: ${relState.activeDaysStreak} days | Resonance: ${(relState.resonanceRating * 100).toStringAsFixed(0)}%');
    sb.writeln();
    sb.writeln('[SESSION_CONTINUITY]');
    sb.writeln('Greeting Phrase: "${resumeContext.greetingPhrase}"');
    sb.writeln('Continuity Reference: ${resumeContext.emotionalContinuityReference}');
    sb.writeln('Check-in Due: ${resumeContext.isPromptCheckinDue}');
    sb.writeln();
    sb.writeln('[LIFESTYLE_ARCHETYPE]');
    sb.writeln('Active Role: ${lifestyle.title}');
    for (final dir in lifestyle.promptDirectives) {
      sb.writeln('- $dir');
    }
    sb.writeln('Ambient Activity: ${lifestyle.ambientCompanionActivity}');
    sb.writeln();
    sb.writeln('[IDLE_PRESENCE]');
    sb.writeln('Current State: ${idleThought.stage.name}');
    sb.writeln('Ambient Action: ${idleThought.actionDescription}');

    // Optional long-term memory reflection
    final memories = memoryManager.memories;
    if (memories.isNotEmpty) {
      final summary = memoryManager.generateLongTermSummary(relativeTo: now);
      sb.writeln();
      sb.writeln(memoryManager.generateReflectiveMomentPrompt(companionName, userProfile.userNickname, summary));
    }

    return sb.toString().trim();
  }

  /// Exports current snapshot state to JSON map.
  Map<String, dynamic> exportStateMap() {
    return {
      'memories': memoryManager.memories.map((m) => m.toMap()).toList(),
      'relationship': relationshipManager.state.toMap(),
      'lastHandoff': relationshipManager.lastHandoff?.toMap(),
      'profile': customizationManager.profile.toMap(),
      'premium': customizationManager.premiumConfig.toMap(),
      'tone': customizationManager.toneControls.toMap(),
      'progression': progressionManager.status.toMap(),
      'unlockedItems': progressionManager.unlockedItems.map((i) => i.toMap()).toList(),
      'unlockedLore': storyManager.unlockedLore.map((l) => l.toMap()).toList(),
      'activeArchetype': lifestyleCoordinator.activeArchetype.name,
    };
  }

  /// Exports serialized JSON string.
  String exportStateJson() => jsonEncode(exportStateMap());

  /// Resets all state for testing or account reset.
  void reset() {
    memoryManager.clear();
  }
}
