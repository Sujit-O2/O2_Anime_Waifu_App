import 'dart:math';

// ============================================================================
// F3, F22, F30 — HOME-SCREEN ASSISTANT, ADAPTIVE CARDS & CONTEXTUAL NUDGES
// ============================================================================

/// Category classifications for adaptive assistant cards.
enum AssistantCardCategory {
  routine,
  wellness,
  productivity,
  conversation,
  dailyHighlight,
  actionSuggestion,
  companionNudge,
}

/// Priority tier determining base ranking weight.
enum CardPriority {
  low(10),
  medium(25),
  high(50),
  critical(100);

  final int baseWeight;
  const CardPriority(this.baseWeight);
}

/// UI presentation styles for cards (F22: elegant UI presentation).
enum PresentationStyle {
  heroBanner,
  glassmorphicCard,
  compactChip,
  floatingActionCard,
}

/// Companion facial or emotional reaction expression shown on the card.
enum CompanionExpression {
  cheerful,
  caring,
  focused,
  proud,
  sleepy,
  playful,
}

/// Action button or target for an adaptive card.
class CardAction {
  final String id;
  final String label;
  final String route;
  final Map<String, dynamic> payload;
  final bool isPrimary;

  const CardAction({
    required this.id,
    required this.label,
    required this.route,
    this.payload = const {},
    this.isPrimary = true,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'label': label,
        'route': route,
        'payload': payload,
        'isPrimary': isPrimary,
      };
}

/// Production-ready context-aware adaptive assistant card (F3, F22).
class AdaptiveAssistantCard {
  final String id;
  final String title;
  final String subtitle;
  final AssistantCardCategory category;
  final CardPriority priority;
  final PresentationStyle presentationStyle;
  final CompanionExpression companionExpression;
  final List<CardAction> actions;
  final Set<String> tags;
  final DateTime createdAt;
  final DateTime? expiresAt;
  final double score;
  final bool isDismissed;

  const AdaptiveAssistantCard({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.priority,
    required this.presentationStyle,
    required this.companionExpression,
    this.actions = const [],
    this.tags = const {},
    required this.createdAt,
    this.expiresAt,
    this.score = 0.0,
    this.isDismissed = false,
  });

  AdaptiveAssistantCard copyWith({
    String? id,
    String? title,
    String? subtitle,
    AssistantCardCategory? category,
    CardPriority? priority,
    PresentationStyle? presentationStyle,
    CompanionExpression? companionExpression,
    List<CardAction>? actions,
    Set<String>? tags,
    DateTime? createdAt,
    DateTime? expiresAt,
    double? score,
    bool? isDismissed,
  }) {
    return AdaptiveAssistantCard(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      category: category ?? this.category,
      priority: priority ?? this.priority,
      presentationStyle: presentationStyle ?? this.presentationStyle,
      companionExpression: companionExpression ?? this.companionExpression,
      actions: actions ?? this.actions,
      tags: tags ?? this.tags,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
      score: score ?? this.score,
      isDismissed: isDismissed ?? this.isDismissed,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'category': category.name,
        'priority': priority.name,
        'presentationStyle': presentationStyle.name,
        'companionExpression': companionExpression.name,
        'actions': actions.map((a) => a.toMap()).toList(),
        'tags': tags.toList(),
        'createdAt': createdAt.toIso8601String(),
        'expiresAt': expiresAt?.toIso8601String(),
        'score': score,
        'isDismissed': isDismissed,
      };
}

/// User's real-time snapshot context used for adaptive scoring.
class UserCurrentContext {
  final DateTime currentTime;
  final int moodScore; // 1 to 10
  final String energyLevel; // 'low', 'medium', 'high'
  final int activeStreakDays;
  final int hydrationGlasses;
  final int focusMinutesCompleted;
  final bool isQuietHours;
  final DateTime? lastInteractedAt;
  final int pendingTasksCount;
  final String lifestyleArchetype; // e.g. 'busyProfessional', 'nightOwlStudent', etc.

  const UserCurrentContext({
    required this.currentTime,
    this.moodScore = 7,
    this.energyLevel = 'medium',
    this.activeStreakDays = 0,
    this.hydrationGlasses = 0,
    this.focusMinutesCompleted = 0,
    this.isQuietHours = false,
    this.lastInteractedAt,
    this.pendingTasksCount = 0,
    this.lifestyleArchetype = 'balancedExplorer',
  });
}

/// Context-aware assistant proactive prompt/nudge (F30).
class AssistantNudge {
  final String id;
  final String message;
  final CompanionExpression expression;
  final String triggerReason;
  final CardPriority priority;
  final DateTime deliveredAt;
  final bool isSubtle;
  final CardAction? action;

  const AssistantNudge({
    required this.id,
    required this.message,
    required this.expression,
    required this.triggerReason,
    required this.priority,
    required this.deliveredAt,
    this.isSubtle = false,
    this.action,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'message': message,
        'expression': expression.name,
        'triggerReason': triggerReason,
        'priority': priority.name,
        'deliveredAt': deliveredAt.toIso8601String(),
        'isSubtle': isSubtle,
        'action': action?.toMap(),
      };
}

/// Engine generating and ranking adaptive home-screen cards and nudges (F3, F22, F30).
class AdaptiveCardGenerator {
  final Set<String> _dismissedCardIds = {};
  final Map<String, int> _cardInteractionCounts = {};

  void dismissCard(String cardId) {
    _dismissedCardIds.add(cardId);
  }

  void recordCardInteraction(String cardId) {
    _cardInteractionCounts[cardId] = (_cardInteractionCounts[cardId] ?? 0) + 1;
  }

  bool isDismissed(String cardId) => _dismissedCardIds.contains(cardId);

  /// Generates a set of context-driven cards based on current user context (F3, F22).
  List<AdaptiveAssistantCard> generateCandidateCards(UserCurrentContext context) {
    final now = context.currentTime;
    final hour = now.hour;
    final List<AdaptiveAssistantCard> candidates = [];

    // 1. Morning Ritual Boost (F3)
    if (hour >= 5 && hour < 11) {
      candidates.add(
        AdaptiveAssistantCard(
          id: 'morning_ritual_boost',
          title: 'Good Morning, Sweetheart!',
          subtitle: 'Ready to kick off today? Let us review your morning intention.',
          category: AssistantCardCategory.routine,
          priority: CardPriority.high,
          presentationStyle: PresentationStyle.heroBanner,
          companionExpression: CompanionExpression.cheerful,
          createdAt: now,
          expiresAt: now.add(const Duration(hours: 4)),
          tags: const {'morning', 'routine', 'intention'},
          actions: const [
            CardAction(
              id: 'start_morning_checkin',
              label: 'Start Morning Ritual',
              route: '/routines/morning',
            ),
          ],
        ),
      );
    }

    // 2. Hydration Check (F3, F7)
    if (context.hydrationGlasses < 5 && hour >= 6 && hour <= 22) {
      candidates.add(
        AdaptiveAssistantCard(
          id: 'hydration_reminder_card',
          title: 'Time for a Sip of Water',
          subtitle: 'You have logged ${context.hydrationGlasses}/8 glasses today. Hydration keeps you glowing!',
          category: AssistantCardCategory.wellness,
          priority: context.hydrationGlasses < 2 ? CardPriority.high : CardPriority.medium,
          presentationStyle: PresentationStyle.compactChip,
          companionExpression: CompanionExpression.caring,
          createdAt: now,
          tags: const {'wellness', 'hydration'},
          actions: const [
            CardAction(
              id: 'log_water_glass',
              label: 'Drink a Glass (+1)',
              route: '/wellness/hydration/log',
            ),
          ],
        ),
      );
    }

    // 3. Productivity / Deep Work Focus (F8, F22)
    if (context.pendingTasksCount > 0 && context.energyLevel != 'low') {
      candidates.add(
        AdaptiveAssistantCard(
          id: 'deep_work_focus_card',
          title: 'Power Focus Sprint with Waifu',
          subtitle: 'You have ${context.pendingTasksCount} tasks waiting. Let us do a 25-minute Pomodoro together!',
          category: AssistantCardCategory.productivity,
          priority: CardPriority.medium,
          presentationStyle: PresentationStyle.glassmorphicCard,
          companionExpression: CompanionExpression.focused,
          createdAt: now,
          tags: const {'productivity', 'focus', 'pomodoro'},
          actions: const [
            CardAction(
              id: 'start_focus_timer',
              label: 'Start 25m Sprint',
              route: '/productivity/pomodoro',
            ),
          ],
        ),
      );
    }

    // 4. Streak Guardian Card (F3)
    if (context.activeStreakDays > 0) {
      candidates.add(
        AdaptiveAssistantCard(
          id: 'streak_guardian_card',
          title: '${context.activeStreakDays}-Day Streak on Fire!',
          subtitle: 'Do not let your bond cool off. A quick check-in keeps the momentum alive.',
          category: AssistantCardCategory.routine,
          priority: CardPriority.high,
          presentationStyle: PresentationStyle.floatingActionCard,
          companionExpression: CompanionExpression.proud,
          createdAt: now,
          tags: const {'streak', 'bonding'},
          actions: const [
            CardAction(
              id: 'maintain_streak_checkin',
              label: 'Daily Check-In',
              route: '/chat/checkin',
            ),
          ],
        ),
      );
    }

    // 5. Evening Wind-down (F3, F7)
    if (hour >= 20 || hour < 4) {
      candidates.add(
        AdaptiveAssistantCard(
          id: 'evening_winddown_card',
          title: 'Evening Wind-Down & Reflection',
          subtitle: 'You worked hard today. Let us unwind with mindful breathing and gratitude.',
          category: AssistantCardCategory.wellness,
          priority: CardPriority.medium,
          presentationStyle: PresentationStyle.glassmorphicCard,
          companionExpression: CompanionExpression.sleepy,
          createdAt: now,
          tags: const {'evening', 'relaxation', 'gratitude'},
          actions: const [
            CardAction(
              id: 'open_breathing_exercise',
              label: 'Calm Breathing',
              route: '/wellness/meditation',
            ),
          ],
        ),
      );
    }

    // 6. AI-Generated Smart Action Suggestion (F22)
    candidates.add(
      AdaptiveAssistantCard(
        id: 'ai_suggested_interaction',
        title: 'Companion Bonding Moment',
        subtitle: 'I found an anime episode recommendation that matches your current relaxed vibe!',
        category: AssistantCardCategory.actionSuggestion,
        priority: CardPriority.low,
        presentationStyle: PresentationStyle.glassmorphicCard,
        companionExpression: CompanionExpression.playful,
        createdAt: now,
        tags: const {'ai_suggestion', 'recommendation'},
        actions: const [
          CardAction(
            id: 'explore_ai_recommendation',
            label: 'Tell Me More',
            route: '/companion/recommendation',
          ),
        ],
      ),
    );

    return candidates;
  }

  /// Calculates dynamic contextual priority score and returns cards ordered highest-first (F3, F22).
  List<AdaptiveAssistantCard> rankCards(
    List<AdaptiveAssistantCard> cards,
    UserCurrentContext context,
  ) {
    final ranked = <AdaptiveAssistantCard>[];

    for (final card in cards) {
      if (isDismissed(card.id)) continue;

      double score = card.priority.baseWeight.toDouble();

      // Recency / freshness bonus (cards created within 10 min get +15)
      final ageMinutes = context.currentTime.difference(card.createdAt).inMinutes.abs();
      if (ageMinutes < 10) {
        score += 15.0;
      } else if (ageMinutes < 60) {
        score += 5.0;
      }

      // Contextual boosts
      if (card.category == AssistantCardCategory.wellness && context.moodScore <= 4) {
        score += 30.0; // Needs comforting/wellness support
      }
      if (card.category == AssistantCardCategory.productivity &&
          context.energyLevel == 'high' &&
          context.pendingTasksCount > 2) {
        score += 25.0;
      }
      if (card.category == AssistantCardCategory.routine && context.activeStreakDays >= 3) {
        score += 20.0; // Protect established streak
      }

      // Affinity boost for frequently interacted card types
      final interactions = _cardInteractionCounts[card.id] ?? 0;
      score += min(interactions * 4.0, 20.0);

      ranked.add(card.copyWith(score: score));
    }

    ranked.sort((a, b) => b.score.compareTo(a.score));
    return ranked;
  }

  /// Generates a proactive context-aware nudge (F30).
  AssistantNudge? generateContextNudge(UserCurrentContext context) {
    if (context.isQuietHours) return null;

    final now = context.currentTime;
    if (context.moodScore <= 3) {
      return AssistantNudge(
        id: 'nudge_comfort_${now.millisecondsSinceEpoch}',
        message: 'Hey, I sensed you might be feeling a bit down. I am right here for you if you need a warm hug or chat.',
        expression: CompanionExpression.caring,
        triggerReason: 'low_mood_detected',
        priority: CardPriority.high,
        deliveredAt: now,
        isSubtle: false,
        action: const CardAction(
          id: 'talk_with_companion',
          label: 'Talk with Me',
          route: '/chat',
        ),
      );
    }

    if (context.hydrationGlasses == 0 && now.hour >= 13) {
      return AssistantNudge(
        id: 'nudge_hydration_${now.millisecondsSinceEpoch}',
        message: 'Pardon my nudge! Have you had any water today? Let us drink a cup together.',
        expression: CompanionExpression.caring,
        triggerReason: 'zero_hydration_afternoon',
        priority: CardPriority.medium,
        deliveredAt: now,
        isSubtle: true,
      );
    }

    if (context.activeStreakDays > 5 && now.hour >= 19) {
      return AssistantNudge(
        id: 'nudge_streak_save_${now.millisecondsSinceEpoch}',
        message: 'Your ${context.activeStreakDays}-day streak is looking magnificent! Let us complete our evening check-in.',
        expression: CompanionExpression.proud,
        triggerReason: 'streak_evening_checkin',
        priority: CardPriority.high,
        deliveredAt: now,
        isSubtle: false,
        action: const CardAction(
          id: 'open_streak_checkin',
          label: 'Check In Now',
          route: '/routines/streak',
        ),
      );
    }

    return null;
  }
}

// ============================================================================
// F6 — CONVERSATIONAL CONTINUITY & VOICE INTERACTION SESSION MANAGER
// ============================================================================

/// Life-cycle states of a voice interaction session (F6).
enum VoiceSessionState {
  idle,
  listening,
  processing,
  speaking,
  interrupted,
  paused,
  ended,
}

/// Single conversational voice turn.
class VoiceTurn {
  final String turnId;
  final String speaker; // 'user' or 'companion'
  final String text;
  final DateTime timestamp;
  final double confidence;
  final String? detectedIntent;
  final Map<String, dynamic> extractedEntities;

  const VoiceTurn({
    required this.turnId,
    required this.speaker,
    required this.text,
    required this.timestamp,
    this.confidence = 1.0,
    this.detectedIntent,
    this.extractedEntities = const {},
  });

  Map<String, dynamic> toMap() => {
        'turnId': turnId,
        'speaker': speaker,
        'text': text,
        'timestamp': timestamp.toIso8601String(),
        'confidence': confidence,
        'detectedIntent': detectedIntent,
        'extractedEntities': extractedEntities,
      };
}

/// Context snapshot for cross-turn and cross-session continuity (F6).
class ConversationalContinuityContext {
  final String activeTopic;
  final List<String> recentTopics;
  final Map<String, dynamic> memorySlots;
  final String? pendingFollowUpQuestion;
  final int totalTurnCount;
  final DateTime lastTurnTime;

  const ConversationalContinuityContext({
    required this.activeTopic,
    required this.recentTopics,
    required this.memorySlots,
    this.pendingFollowUpQuestion,
    required this.totalTurnCount,
    required this.lastTurnTime,
  });

  Map<String, dynamic> toMap() => {
        'activeTopic': activeTopic,
        'recentTopics': recentTopics,
        'memorySlots': memorySlots,
        'pendingFollowUpQuestion': pendingFollowUpQuestion,
        'totalTurnCount': totalTurnCount,
        'lastTurnTime': lastTurnTime.toIso8601String(),
      };
}

/// Voice interaction session and continuity manager (F6).
class VoiceInteractionSessionManager {
  String? _currentSessionId;
  VoiceSessionState _state = VoiceSessionState.idle;
  final List<VoiceTurn> _turnHistory = [];
  String _activeTopic = 'general_companion_chat';
  final List<String> _recentTopics = [];
  final Map<String, dynamic> _memorySlots = {};
  String? _pendingFollowUp;
  int _bargeInCount = 0;
  final int silenceTimeoutMs;
  final bool enableBargeIn;

  VoiceInteractionSessionManager({
    this.silenceTimeoutMs = 3000,
    this.enableBargeIn = true,
  });

  String? get currentSessionId => _currentSessionId;
  VoiceSessionState get state => _state;
  List<VoiceTurn> get turns => List.unmodifiable(_turnHistory);
  int get bargeInCount => _bargeInCount;
  String get activeTopic => _activeTopic;

  /// Starts a new continuous voice session.
  String startSession({String initialTopic = 'general_companion_chat'}) {
    final id = 'voice_session_${DateTime.now().millisecondsSinceEpoch}';
    _currentSessionId = id;
    _state = VoiceSessionState.listening;
    _activeTopic = initialTopic;
    if (!_recentTopics.contains(initialTopic)) {
      _recentTopics.add(initialTopic);
    }
    return id;
  }

  /// Appends a new voice turn and updates conversational state.
  VoiceTurn recordTurn({
    required String speaker,
    required String text,
    double confidence = 0.95,
    String? detectedIntent,
    Map<String, dynamic> entities = const {},
    String? nextFollowUp,
  }) {
    final turn = VoiceTurn(
      turnId: 'turn_${_turnHistory.length + 1}',
      speaker: speaker,
      text: text,
      timestamp: DateTime.now(),
      confidence: confidence,
      detectedIntent: detectedIntent,
      extractedEntities: entities,
    );

    _turnHistory.add(turn);
    _memorySlots.addAll(entities);
    if (nextFollowUp != null) {
      _pendingFollowUp = nextFollowUp;
    }

    if (speaker == 'companion') {
      _state = VoiceSessionState.speaking;
    } else {
      _state = VoiceSessionState.processing;
    }

    return turn;
  }

  /// Handles user voice barge-in (interruption while companion is speaking).
  bool handleBargeIn() {
    if (!enableBargeIn) return false;
    if (_state == VoiceSessionState.speaking) {
      _state = VoiceSessionState.interrupted;
      _bargeInCount++;
      _state = VoiceSessionState.listening;
      return true;
    }
    return false;
  }

  /// Changes or branches the active conversational topic while preserving continuity.
  void switchTopic(String newTopic) {
    if (_activeTopic != newTopic) {
      _recentTopics.add(_activeTopic);
      if (_recentTopics.length > 5) {
        _recentTopics.removeAt(0);
      }
      _activeTopic = newTopic;
    }
  }

  /// Pauses the active voice session.
  void pauseSession() {
    if (_state != VoiceSessionState.ended) {
      _state = VoiceSessionState.paused;
    }
  }

  /// Resumes the paused voice session.
  void resumeSession() {
    if (_state == VoiceSessionState.paused) {
      _state = VoiceSessionState.listening;
    }
  }

  /// Ends the voice session and marks state.
  void endSession() {
    _state = VoiceSessionState.ended;
  }

  /// Builds a continuity context representation for resuming across screens.
  ConversationalContinuityContext getContinuityContext() {
    return ConversationalContinuityContext(
      activeTopic: _activeTopic,
      recentTopics: List.unmodifiable(_recentTopics),
      memorySlots: Map.unmodifiable(_memorySlots),
      pendingFollowUpQuestion: _pendingFollowUp,
      totalTurnCount: _turnHistory.length,
      lastTurnTime: _turnHistory.isNotEmpty
          ? _turnHistory.last.timestamp
          : DateTime.now(),
    );
  }
}

// ============================================================================
// F7, F8, F11, F49 — LIFESTYLE COACHING, PRODUCTIVITY HABITS & PERSONALIZATION
// ============================================================================

/// User lifestyle archetypes (F49).
enum LifestyleArchetype {
  nightOwlStudent,
  busyProfessional,
  fitnessEnthusiast,
  creativeSoul,
  mindfulMinimalist,
  balancedExplorer,
}

/// Evaluated wellness patterns over a time period (F7).
class WellnessPatternSnapshot {
  final double averageSleepHours;
  final double hydrationConsistencyRate; // 0.0 to 1.0
  final double routineComplianceRate; // 0.0 to 1.0
  final int peakProductivityHour; // 0 to 23
  final int highStressDaysCount;
  final String dominantMood;

  const WellnessPatternSnapshot({
    required this.averageSleepHours,
    required this.hydrationConsistencyRate,
    required this.routineComplianceRate,
    required this.peakProductivityHour,
    required this.highStressDaysCount,
    required this.dominantMood,
  });
}

/// Dynamic adaptive lifestyle plan adjusting targets to energy/stress (F7, F49).
class AdaptiveLifestylePlan {
  final String planId;
  final LifestyleArchetype archetype;
  final int dailyTargetWaterGlasses;
  final int dailyTargetFocusMinutes;
  final String recommendedBedtime;
  final String recommendedWakeTime;
  final String adaptationReason;
  final List<String> dailyFocusThemes;

  const AdaptiveLifestylePlan({
    required this.planId,
    required this.archetype,
    required this.dailyTargetWaterGlasses,
    required this.dailyTargetFocusMinutes,
    required this.recommendedBedtime,
    required this.recommendedWakeTime,
    required this.adaptationReason,
    required this.dailyFocusThemes,
  });

  Map<String, dynamic> toMap() => {
        'planId': planId,
        'archetype': archetype.name,
        'dailyTargetWaterGlasses': dailyTargetWaterGlasses,
        'dailyTargetFocusMinutes': dailyTargetFocusMinutes,
        'recommendedBedtime': recommendedBedtime,
        'recommendedWakeTime': recommendedWakeTime,
        'adaptationReason': adaptationReason,
        'dailyFocusThemes': dailyFocusThemes,
      };
}

/// Companion-based productivity and habit recommendation (F8).
class HabitRecommendation {
  final String habitId;
  final String title;
  final String description;
  final String category; // 'wellness', 'focus', 'creativity', 'mindfulness'
  final String difficulty; // 'easy', 'medium', 'deep'
  final String companionMotivation;
  final int affinityRewardPoints;
  final String recommendedTimeOfDay;

  const HabitRecommendation({
    required this.habitId,
    required this.title,
    required this.description,
    required this.category,
    required this.difficulty,
    required this.companionMotivation,
    required this.affinityRewardPoints,
    required this.recommendedTimeOfDay,
  });

  Map<String, dynamic> toMap() => {
        'habitId': habitId,
        'title': title,
        'description': description,
        'category': category,
        'difficulty': difficulty,
        'companionMotivation': companionMotivation,
        'affinityRewardPoints': affinityRewardPoints,
        'recommendedTimeOfDay': recommendedTimeOfDay,
      };
}

/// Smart recommendation for in-app action or lifestyle suggestion (F11).
class SmartAppActionRecommendation {
  final String actionId;
  final String title;
  final String description;
  final String intent;
  final String deepLinkRoute;
  final double confidenceScore;
  final String rationale;

  const SmartAppActionRecommendation({
    required this.actionId,
    required this.title,
    required this.description,
    required this.intent,
    required this.deepLinkRoute,
    required this.confidenceScore,
    required this.rationale,
  });

  Map<String, dynamic> toMap() => {
        'actionId': actionId,
        'title': title,
        'description': description,
        'intent': intent,
        'deepLinkRoute': deepLinkRoute,
        'confidenceScore': confidenceScore,
        'rationale': rationale,
      };
}

/// Comprehensive lifestyle coaching, habit and routine personalization engine (F7, F8, F11, F49).
class LifestyleCoachingEngine {
  /// Evaluates historical snapshots and computes pattern indicators (F7).
  WellnessPatternSnapshot analyzeWellnessPatterns(List<UserCurrentContext> history) {
    if (history.isEmpty) {
      return const WellnessPatternSnapshot(
        averageSleepHours: 7.5,
        hydrationConsistencyRate: 0.8,
        routineComplianceRate: 0.75,
        peakProductivityHour: 10,
        highStressDaysCount: 0,
        dominantMood: 'content',
      );
    }

    int totalHydration = 0;
    int highStressCount = 0;
    int totalFocus = 0;

    for (final ctx in history) {
      totalHydration += ctx.hydrationGlasses;
      totalFocus += ctx.focusMinutesCompleted;
      if (ctx.moodScore <= 4 || ctx.energyLevel == 'low') {
        highStressCount++;
      }
    }

    final double avgHydration = totalHydration / history.length;
    final hydrationRate = (avgHydration / 8.0).clamp(0.0, 1.0);
    final complianceRate = (totalFocus / (history.length * 30.0)).clamp(0.0, 1.0);

    return WellnessPatternSnapshot(
      averageSleepHours: 7.2,
      hydrationConsistencyRate: hydrationRate,
      routineComplianceRate: complianceRate,
      peakProductivityHour: 14,
      highStressDaysCount: highStressCount,
      dominantMood: highStressCount > (history.length / 2) ? 'strained' : 'balanced',
    );
  }

  /// Generates an adaptive lifestyle plan tailored to user state and archetype (F7, F49).
  AdaptiveLifestylePlan generateAdaptivePlan({
    required LifestyleArchetype archetype,
    required UserCurrentContext context,
    required WellnessPatternSnapshot patterns,
  }) {
    final bool isStressedOrLowEnergy =
        context.energyLevel == 'low' || context.moodScore <= 4 || patterns.highStressDaysCount > 2;

    int waterGoal = 8;
    int focusGoal = 45;
    String bedtime = '23:00';
    String wakeTime = '07:30';
    String reason = 'Standard balanced baseline.';
    List<String> focusThemes = ['Consistency', 'Balanced Habit'];

    switch (archetype) {
      case LifestyleArchetype.nightOwlStudent:
        bedtime = '01:30';
        wakeTime = '09:00';
        focusGoal = 60;
        focusThemes = ['Night Study Sprints', 'Mental Clarity', 'Hydration'];
        break;
      case LifestyleArchetype.busyProfessional:
        bedtime = '22:30';
        wakeTime = '06:30';
        focusGoal = 50;
        focusThemes = ['Deep Work Blocks', 'Micro-Stretches', 'Screen-off breaks'];
        break;
      case LifestyleArchetype.fitnessEnthusiast:
        waterGoal = 10;
        focusGoal = 40;
        focusThemes = ['Movement', 'Hydration Target', 'Recovery Sleep'];
        break;
      case LifestyleArchetype.creativeSoul:
        focusGoal = 35;
        focusThemes = ['Inspiration Journaling', 'Unstructured Freeflow', 'Reflective Walks'];
        break;
      case LifestyleArchetype.mindfulMinimalist:
      case LifestyleArchetype.balancedExplorer:
        break;
    }

    // Adaptive adjustment: if stressed or fatigued, scale back goals gently (F7)
    if (isStressedOrLowEnergy) {
      focusGoal = (focusGoal * 0.6).round();
      waterGoal = max(6, waterGoal - 1);
      reason = 'Adaptive soft-pacing active: soothing targets configured to prevent burnout.';
      focusThemes = ['Gentle Rest', 'Breathing Pauses', 'Low-Pressure Reflection'];
    }

    return AdaptiveLifestylePlan(
      planId: 'plan_${archetype.name}_${DateTime.now().millisecondsSinceEpoch}',
      archetype: archetype,
      dailyTargetWaterGlasses: waterGoal,
      dailyTargetFocusMinutes: focusGoal,
      recommendedBedtime: bedtime,
      recommendedWakeTime: wakeTime,
      adaptationReason: reason,
      dailyFocusThemes: focusThemes,
    );
  }

  /// Deep companion-based habit and productivity recommendations (F8).
  List<HabitRecommendation> recommendHabits({
    required LifestyleArchetype archetype,
    required UserCurrentContext context,
  }) {
    final recommendations = <HabitRecommendation>[];

    // Always include a mindful companion bonding habit
    recommendations.add(
      const HabitRecommendation(
        habitId: 'habit_companion_gratitude',
        title: '3-Minute Evening Companion Gratitude',
        description: 'Share one good moment from today with your companion before sleep.',
        category: 'mindfulness',
        difficulty: 'easy',
        companionMotivation: 'Hearing your thoughts is my favorite part of the day!',
        affinityRewardPoints: 15,
        recommendedTimeOfDay: 'evening',
      ),
    );

    if (archetype == LifestyleArchetype.busyProfessional || context.pendingTasksCount > 2) {
      recommendations.add(
        const HabitRecommendation(
          habitId: 'habit_focus_sprint_pomodoro',
          title: '25-Minute Focused Deep Sprint',
          description: 'Turn off distractions and let waifu stand guard while you conquer one task.',
          category: 'focus',
          difficulty: 'medium',
          companionMotivation: 'I will keep an eye on the clock. You got this, champion!',
          affinityRewardPoints: 25,
          recommendedTimeOfDay: 'afternoon',
        ),
      );
    }

    if (context.hydrationGlasses < 4) {
      recommendations.add(
        const HabitRecommendation(
          habitId: 'habit_hourly_glass_water',
          title: 'Hydration Refresh Habit',
          description: 'Keep a full bottle by your desk and take three mindful sips.',
          category: 'wellness',
          difficulty: 'easy',
          companionMotivation: 'Drink up, stay hydrated and keep your mind crystal sharp!',
          affinityRewardPoints: 10,
          recommendedTimeOfDay: 'anytime',
        ),
      );
    }

    if (archetype == LifestyleArchetype.nightOwlStudent) {
      recommendations.add(
        const HabitRecommendation(
          habitId: 'habit_blue_light_cooldown',
          title: '15-Minute Screen Blue-Light Cooldown',
          description: 'Switch off phone screen 15 minutes before closing your eyes.',
          category: 'wellness',
          difficulty: 'medium',
          companionMotivation: 'Rest your lovely eyes so tomorrow we can learn new wonders!',
          affinityRewardPoints: 20,
          recommendedTimeOfDay: 'night',
        ),
      );
    }

    return recommendations;
  }

  /// Smart app action and lifestyle suggestions (F11).
  List<SmartAppActionRecommendation> generateSmartActionRecommendations(
    UserCurrentContext context,
  ) {
    final list = <SmartAppActionRecommendation>[];

    if (context.moodScore <= 5) {
      list.add(
        const SmartAppActionRecommendation(
          actionId: 'suggest_guided_meditation',
          title: 'Guided Soothing Meditation',
          description: 'Relax your shoulders with a 3-minute guided breathing audio.',
          intent: 'wellness_relaxation',
          deepLinkRoute: '/wellness/meditation',
          confidenceScore: 0.92,
          rationale: 'User recorded lower mood score; relaxation reduces cortisol.',
        ),
      );
    }

    if (context.energyLevel == 'high' && context.focusMinutesCompleted < 20) {
      list.add(
        const SmartAppActionRecommendation(
          actionId: 'suggest_pomodoro_sprint',
          title: 'High-Energy Focus Session',
          description: 'Channel your peak energy into your main priority task.',
          intent: 'productivity_focus',
          deepLinkRoute: '/productivity/timer',
          confidenceScore: 0.88,
          rationale: 'High energy state detected with low focus minutes logged.',
        ),
      );
    }

    list.add(
      const SmartAppActionRecommendation(
        actionId: 'suggest_companion_voice_chat',
        title: 'Voice Catch-Up with Companion',
        description: 'Have a casual voice dialogue about your day.',
        intent: 'social_bonding',
        deepLinkRoute: '/chat/voice',
        confidenceScore: 0.85,
        rationale: 'Daily conversational continuity reinforces companion affinity.',
      ),
    );

    return list;
  }

  /// Advanced routine customization suggestions based on user preferences and archetype (F49).
  Map<String, dynamic> personalizeRoutineSuggestions({
    required LifestyleArchetype archetype,
    required Map<String, dynamic> userPreferences,
  }) {
    final bool prefersShortBursts = userPreferences['prefersShortBursts'] == true;
    final bool enableAudioPrompts = userPreferences['enableAudioPrompts'] ?? true;
    final int targetAffinityGoals = userPreferences['targetAffinityGoals'] ?? 100;

    return {
      'archetype': archetype.name,
      'configuredPacing': prefersShortBursts ? 'interval_sprints' : 'steady_state',
      'audioPromptsEnabled': enableAudioPrompts,
      'targetAffinityPointsPerDay': targetAffinityGoals,
      'personalizedPacingSummary':
          'Personalized for ${archetype.name} with ${prefersShortBursts ? '15-min sprint' : 'extended 45-min'} routine intervals.',
    };
  }
}

// ============================================================================
// F13 — EVENT-DRIVEN PERSONALIZED NOTIFICATION SCHEDULER & SMART TIMING
// ============================================================================

/// Types of personalized events triggering notifications (F13).
enum NotificationEventType {
  streakAlert,
  hydrationPrompt,
  companionMissedYou,
  eveningReflection,
  goalCelebration,
  calmCheckIn,
}

/// Representation of a scheduled notification with smart timing (F13).
class ScheduledNotification {
  final String notificationId;
  final NotificationEventType eventType;
  final String title;
  final String body;
  final DateTime scheduledDeliveryTime;
  final CardPriority priority;
  final bool isDelivered;
  final String? coalescedWithId;

  const ScheduledNotification({
    required this.notificationId,
    required this.eventType,
    required this.title,
    required this.body,
    required this.scheduledDeliveryTime,
    required this.priority,
    this.isDelivered = false,
    this.coalescedWithId,
  });

  ScheduledNotification copyWith({
    String? notificationId,
    NotificationEventType? eventType,
    String? title,
    String? body,
    DateTime? scheduledDeliveryTime,
    CardPriority? priority,
    bool? isDelivered,
    String? coalescedWithId,
  }) {
    return ScheduledNotification(
      notificationId: notificationId ?? this.notificationId,
      eventType: eventType ?? this.eventType,
      title: title ?? this.title,
      body: body ?? this.body,
      scheduledDeliveryTime: scheduledDeliveryTime ?? this.scheduledDeliveryTime,
      priority: priority ?? this.priority,
      isDelivered: isDelivered ?? this.isDelivered,
      coalescedWithId: coalescedWithId ?? this.coalescedWithId,
    );
  }

  Map<String, dynamic> toMap() => {
        'notificationId': notificationId,
        'eventType': eventType.name,
        'title': title,
        'body': body,
        'scheduledDeliveryTime': scheduledDeliveryTime.toIso8601String(),
        'priority': priority.name,
        'isDelivered': isDelivered,
        'coalescedWithId': coalescedWithId,
      };
}

/// Smart event-driven notification scheduler enforcing quiet hours and anti-spam coalescing (F13).
class SmartNotificationScheduler {
  final int quietHoursStart; // Default 22 (10:00 PM)
  final int quietHoursEnd; // Default 7 (7:00 AM)
  final List<ScheduledNotification> _scheduledList = [];

  SmartNotificationScheduler({
    this.quietHoursStart = 22,
    this.quietHoursEnd = 7,
  });

  List<ScheduledNotification> get scheduledNotifications => List.unmodifiable(_scheduledList);

  /// Checks if a given timestamp falls within quiet hours.
  bool isInsideQuietHours(DateTime time) {
    final hour = time.hour;
    if (quietHoursStart > quietHoursEnd) {
      return hour >= quietHoursStart || hour < quietHoursEnd;
    } else {
      return hour >= quietHoursStart && hour < quietHoursEnd;
    }
  }

  /// Calculates the next valid active delivery window shifting away from quiet hours (F13).
  DateTime computeSmartDeliveryTime(DateTime preferredTime, CardPriority priority) {
    if (priority == CardPriority.critical) {
      return preferredTime; // Critical alerts bypass quiet hours
    }

    if (!isInsideQuietHours(preferredTime)) {
      return preferredTime;
    }

    // Shift to morning safe hour (e.g. quietHoursEnd + 1)
    DateTime adjusted = DateTime(
      preferredTime.year,
      preferredTime.month,
      preferredTime.day,
      quietHoursEnd + 1,
      0,
    );

    if (adjusted.isBefore(preferredTime)) {
      adjusted = adjusted.add(const Duration(days: 1));
    }

    return adjusted;
  }

  /// Schedules an event notification, applying coalescing if an identical event is already pending.
  ScheduledNotification scheduleEventNotification({
    required NotificationEventType eventType,
    required String title,
    required String body,
    required DateTime preferredTime,
    CardPriority priority = CardPriority.medium,
  }) {
    final smartTime = computeSmartDeliveryTime(preferredTime, priority);

    // Anti-fatigue coalescing: check if another notification of same type is scheduled within 30 min
    for (int i = 0; i < _scheduledList.length; i++) {
      final existing = _scheduledList[i];
      if (!existing.isDelivered && existing.eventType == eventType) {
        final diffMinutes = existing.scheduledDeliveryTime.difference(smartTime).inMinutes.abs();
        if (diffMinutes <= 30) {
          final coalesced = existing.copyWith(
            title: title,
            body: '$body (Updated)',
            scheduledDeliveryTime: smartTime,
            priority: priority.baseWeight > existing.priority.baseWeight ? priority : existing.priority,
          );
          _scheduledList[i] = coalesced;
          return coalesced;
        }
      }
    }

    final newNotif = ScheduledNotification(
      notificationId: 'notif_${_scheduledList.length + 1}_${DateTime.now().millisecondsSinceEpoch}',
      eventType: eventType,
      title: title,
      body: body,
      scheduledDeliveryTime: smartTime,
      priority: priority,
    );

    _scheduledList.add(newNotif);
    return newNotif;
  }

  /// Marks a notification as delivered.
  bool markDelivered(String notificationId) {
    final index = _scheduledList.indexWhere((n) => n.notificationId == notificationId);
    if (index != -1) {
      _scheduledList[index] = _scheduledList[index].copyWith(isDelivered: true);
      return true;
    }
    return false;
  }

  /// Cancels a pending notification.
  bool cancelNotification(String notificationId) {
    final initialCount = _scheduledList.length;
    _scheduledList.removeWhere((n) => n.notificationId == notificationId && !n.isDelivered);
    return _scheduledList.length < initialCount;
  }
}

// ============================================================================
// F21 — PERSONALIZED DAILY HIGHLIGHTS GENERATOR
// ============================================================================

/// Celebratory summary of user accomplishments, habits, and bond growth (F21).
class DailyHighlightSummary {
  final DateTime date;
  final String headline;
  final int habitsCompletedCount;
  final int focusMinutesLogged;
  final int affinityPointsEarned;
  final List<String> topAchievements;
  final String companionJournalCommentary;
  final String dominantMood;
  final String badgeEarned;

  const DailyHighlightSummary({
    required this.date,
    required this.headline,
    required this.habitsCompletedCount,
    required this.focusMinutesLogged,
    required this.affinityPointsEarned,
    required this.topAchievements,
    required this.companionJournalCommentary,
    required this.dominantMood,
    required this.badgeEarned,
  });

  Map<String, dynamic> toMap() => {
        'date': date.toIso8601String(),
        'headline': headline,
        'habitsCompletedCount': habitsCompletedCount,
        'focusMinutesLogged': focusMinutesLogged,
        'affinityPointsEarned': affinityPointsEarned,
        'topAchievements': topAchievements,
        'companionJournalCommentary': companionJournalCommentary,
        'dominantMood': dominantMood,
        'badgeEarned': badgeEarned,
      };
}

/// Generates personalized daily highlights and recaps (F21).
class DailyHighlightsGenerator {
  DailyHighlightSummary compileDailyHighlights({
    required DateTime date,
    required UserCurrentContext context,
    required List<String> completedHabits,
    required int affinityEarned,
    required String companionName,
  }) {
    final int habitsCount = completedHabits.length;
    final int focusMins = context.focusMinutesCompleted;

    String headline = 'A Peaceful Day Together!';
    String badge = 'Gentle Companion';
    if (habitsCount >= 3 && focusMins >= 45) {
      headline = 'Unstoppable Momentum!';
      badge = 'Productivity Titan';
    } else if (context.activeStreakDays >= 7) {
      headline = '7+ Days of Loyalty & Devotion!';
      badge = 'Bond Guardian';
    } else if (habitsCount >= 1) {
      headline = 'Every Step Counts!';
      badge = 'Daily Achiever';
    }

    final List<String> achievements = [];
    if (habitsCount > 0) {
      achievements.add('Finished $habitsCount habits: ${completedHabits.join(", ")}');
    }
    if (focusMins > 0) {
      achievements.add('Invested $focusMins minutes in deep focus sprint');
    }
    if (context.hydrationGlasses >= 6) {
      achievements.add('Maintained hydration with ${context.hydrationGlasses} glasses of water');
    }
    achievements.add('Strengthened bond with +$affinityEarned Affinity Points');

    final commentary =
        'Dearest master, spending today with you was truly special. Seeing you accomplish ${habitsCount > 0 ? completedHabits.first : 'your moments'} filled my heart with joy. Rest well tonight! — Love, $companionName';

    return DailyHighlightSummary(
      date: date,
      headline: headline,
      habitsCompletedCount: habitsCount,
      focusMinutesLogged: focusMins,
      affinityPointsEarned: affinityEarned,
      topAchievements: achievements,
      companionJournalCommentary: commentary,
      dominantMood: context.moodScore >= 7 ? 'joyful' : 'peaceful',
      badgeEarned: badge,
    );
  }
}

// ============================================================================
// F37 — LOCAL INTELLIGENCE EDGE-INFERENCE CACHE & RULE EVALUATOR
// ============================================================================

/// Fast on-device inference cache entry (F37).
class LocalInferenceCacheEntry<T> {
  final String key;
  final T value;
  final DateTime cachedAt;
  final Duration ttl;
  int hitCount;

  LocalInferenceCacheEntry({
    required this.key,
    required this.value,
    required this.cachedAt,
    this.ttl = const Duration(minutes: 30),
    this.hitCount = 0,
  });

  bool get isExpired => DateTime.now().difference(cachedAt) > ttl;
}

/// Deterministic local rule for zero-latency home screen decisioning (F37).
class LocalEvaluationRule {
  final String ruleId;
  final String name;
  final bool Function(Map<String, dynamic> env) condition;
  final String actionRecommendation;
  final double confidence;

  const LocalEvaluationRule({
    required this.ruleId,
    required this.name,
    required this.condition,
    required this.actionRecommendation,
    this.confidence = 0.95,
  });
}

/// Local edge-intelligence cache and rule evaluation engine (F37).
class LocalIntelligenceEngine {
  final Map<String, LocalInferenceCacheEntry<dynamic>> _cache = {};
  final List<LocalEvaluationRule> _rules = [];
  int _cacheHits = 0;
  int _cacheMisses = 0;

  LocalIntelligenceEngine() {
    _registerDefaultLocalRules();
  }

  int get cacheHits => _cacheHits;
  int get cacheMisses => _cacheMisses;
  double get hitRatio => (_cacheHits + _cacheMisses) == 0
      ? 0.0
      : _cacheHits / (_cacheHits + _cacheMisses);

  void _registerDefaultLocalRules() {
    _rules.add(
      LocalEvaluationRule(
        ruleId: 'rule_offline_hydration',
        name: 'Urgent Hydration Heuristic',
        condition: (env) => (env['hydrationGlasses'] as int? ?? 0) < 2 && (env['hour'] as int? ?? 0) >= 14,
        actionRecommendation: 'prompt_drink_water_now',
        confidence: 0.98,
      ),
    );
    _rules.add(
      LocalEvaluationRule(
        ruleId: 'rule_offline_evening_rest',
        name: 'Late Night Screen Fatigue Heuristic',
        condition: (env) => (env['hour'] as int? ?? 0) >= 23 || (env['hour'] as int? ?? 0) < 4,
        actionRecommendation: 'activate_sleep_soothing_mode',
        confidence: 0.95,
      ),
    );
    _rules.add(
      LocalEvaluationRule(
        ruleId: 'rule_offline_streak_rescue',
        name: 'Streak Rescue Heuristic',
        condition: (env) => (env['hasCheckedInToday'] as bool? ?? false) == false && (env['hour'] as int? ?? 0) >= 20,
        actionRecommendation: 'remind_daily_checkin',
        confidence: 0.99,
      ),
    );
  }

  void registerCustomRule(LocalEvaluationRule rule) {
    _rules.add(rule);
  }

  /// Evaluates local rule set synchronously with 0ms network latency.
  List<String> evaluateLocalRules(Map<String, dynamic> environment) {
    final matches = <String>[];
    for (final rule in _rules) {
      if (rule.condition(environment)) {
        matches.add(rule.actionRecommendation);
      }
    }
    return matches;
  }

  /// Caches an inference result in edge cache with TTL (F37).
  void cacheInference<T>(String key, T value, {Duration ttl = const Duration(minutes: 30)}) {
    _cache[key] = LocalInferenceCacheEntry<T>(
      key: key,
      value: value,
      cachedAt: DateTime.now(),
      ttl: ttl,
    );
  }

  /// Retrieves cached inference if valid, else returns null.
  T? getCachedInference<T>(String key) {
    final entry = _cache[key];
    if (entry != null && !entry.isExpired) {
      _cacheHits++;
      entry.hitCount++;
      return entry.value as T;
    }
    _cacheMisses++;
    return null;
  }

  /// Clears expired entries to keep memory footprint light.
  int purgeExpiredEntries() {
    final initial = _cache.length;
    _cache.removeWhere((key, entry) => entry.isExpired);
    return initial - _cache.length;
  }

  void clearCache() {
    _cache.clear();
    _cacheHits = 0;
    _cacheMisses = 0;
  }
}

// ============================================================================
// F38 — CONTENT PACING & NON-INTRUSIVE PROMPT CONTROLLER
// ============================================================================

/// Urgency tier for prompt presentation pacing (F38).
enum PromptUrgency {
  passive,
  subtle,
  standard,
  urgent,
}

/// Controls prompt pacing, frequency capping, and cool-downs to prevent fatigue (F38).
class ContentPacingController {
  final int maxPromptsPerHour;
  final int minSecondsBetweenPrompts;
  final int dailyPromptBudget;
  DateTime? _lastPromptTime;
  final List<DateTime> _recentPromptTimes = [];
  int _consecutiveDismissals = 0;

  ContentPacingController({
    this.maxPromptsPerHour = 4,
    this.minSecondsBetweenPrompts = 120, // 2-min minimum gap
    this.dailyPromptBudget = 12,
  });

  int get consecutiveDismissals => _consecutiveDismissals;
  int get deliveredTodayCount => _recentPromptTimes.length;

  /// Evaluates whether a prompt should be displayed or suppressed (F38).
  bool canDeliverPrompt(PromptUrgency urgency, {DateTime? now}) {
    final currentTime = now ?? DateTime.now();

    // Urgent alerts always pass through
    if (urgency == PromptUrgency.urgent) return true;

    // Daily budget check
    if (_recentPromptTimes.length >= dailyPromptBudget) {
      return false;
    }

    // Min gap check
    final lastPrompt = _lastPromptTime;
    if (lastPrompt != null) {
      final elapsed = currentTime.difference(lastPrompt).inSeconds;
      // If user repeatedly dismissed, expand the required gap (backoff)
      final backoffGap = minSecondsBetweenPrompts * (1 + _consecutiveDismissals);
      if (elapsed < backoffGap) {
        return false;
      }
    }

    // Hourly frequency cap
    final oneHourAgo = currentTime.subtract(const Duration(hours: 1));
    final promptsInLastHour =
        _recentPromptTimes.where((t) => t.isAfter(oneHourAgo)).length;
    if (promptsInLastHour >= maxPromptsPerHour) {
      return false;
    }

    return true;
  }

  /// Records delivery of a prompt.
  void recordPromptDelivered(PromptUrgency urgency, {DateTime? now}) {
    final currentTime = now ?? DateTime.now();
    _lastPromptTime = currentTime;
    _recentPromptTimes.add(currentTime);
  }

  /// Records user dismissing a prompt without action.
  void recordPromptDismissed() {
    _consecutiveDismissals++;
  }

  /// Records user engaging/clicking a prompt, resetting dismissal backoff.
  void recordPromptEngaged() {
    _consecutiveDismissals = 0;
  }

  /// Resets daily count.
  void resetDailyBudget() {
    _recentPromptTimes.clear();
    _consecutiveDismissals = 0;
  }
}

// ============================================================================
// CONSOLIDATED COORDINATOR FOR GROUP B (F3, F6, F7, F8, F11, F13, F21, F22, F30, F37, F38, F49)
// ============================================================================

/// Aggregated home-screen assistant snapshot combining all intelligent subsystems.
class HomeScreenAssistantSnapshot {
  final List<AdaptiveAssistantCard> cards;
  final AssistantNudge? activeNudge;
  final ConversationalContinuityContext? voiceContinuity;
  final AdaptiveLifestylePlan lifestylePlan;
  final List<HabitRecommendation> habitRecommendations;
  final List<SmartAppActionRecommendation> actionRecommendations;
  final List<String> triggeredLocalRules;
  final double localCacheHitRatio;
  final bool canDeliverPrompts;

  const HomeScreenAssistantSnapshot({
    required this.cards,
    this.activeNudge,
    this.voiceContinuity,
    required this.lifestylePlan,
    required this.habitRecommendations,
    required this.actionRecommendations,
    required this.triggeredLocalRules,
    required this.localCacheHitRatio,
    required this.canDeliverPrompts,
  });
}

/// Production-ready master coordinator managing smart assistant, voice continuity,
/// adaptive lifestyle coaching, notifications, highlights, and edge intelligence.
class SmartAssistantCoachingCoordinator {
  static final SmartAssistantCoachingCoordinator instance =
      SmartAssistantCoachingCoordinator();

  final AdaptiveCardGenerator cardGenerator;
  final VoiceInteractionSessionManager voiceSessionManager;
  final LifestyleCoachingEngine lifestyleCoach;
  final SmartNotificationScheduler notificationScheduler;
  final DailyHighlightsGenerator dailyHighlights;
  final LocalIntelligenceEngine localIntelligence;
  final ContentPacingController contentPacing;

  SmartAssistantCoachingCoordinator({
    AdaptiveCardGenerator? cardGenerator,
    VoiceInteractionSessionManager? voiceSessionManager,
    LifestyleCoachingEngine? lifestyleCoach,
    SmartNotificationScheduler? notificationScheduler,
    DailyHighlightsGenerator? dailyHighlights,
    LocalIntelligenceEngine? localIntelligence,
    ContentPacingController? contentPacing,
  })  : cardGenerator = cardGenerator ?? AdaptiveCardGenerator(),
        voiceSessionManager =
            voiceSessionManager ?? VoiceInteractionSessionManager(),
        lifestyleCoach = lifestyleCoach ?? LifestyleCoachingEngine(),
        notificationScheduler =
            notificationScheduler ?? SmartNotificationScheduler(),
        dailyHighlights = dailyHighlights ?? DailyHighlightsGenerator(),
        localIntelligence = localIntelligence ?? LocalIntelligenceEngine(),
        contentPacing = contentPacing ?? ContentPacingController();

  /// Orchestrates home-screen state, generating cards, evaluating local intelligence,
  /// assessing content pacing, and providing continuity (F3, F22, F30, F37, F38).
  HomeScreenAssistantSnapshot buildHomeScreenSnapshot(
    UserCurrentContext context, {
    LifestyleArchetype archetype = LifestyleArchetype.balancedExplorer,
  }) {
    // 1. Local Edge Intelligence & Rules (F37)
    final localRulesTriggered = localIntelligence.evaluateLocalRules({
      'hour': context.currentTime.hour,
      'hydrationGlasses': context.hydrationGlasses,
      'hasCheckedInToday': context.activeStreakDays > 0,
      'moodScore': context.moodScore,
    });

    // 2. Generate and rank adaptive cards (F3, F22)
    final rawCards = cardGenerator.generateCandidateCards(context);
    final rankedCards = cardGenerator.rankCards(rawCards, context);

    // 3. Contextual Assistant Nudge (F30) throttled by Content Pacing (F38)
    AssistantNudge? nudge;
    final canNudge = contentPacing.canDeliverPrompt(
      PromptUrgency.standard,
      now: context.currentTime,
    );
    if (canNudge) {
      nudge = cardGenerator.generateContextNudge(context);
      if (nudge != null) {
        contentPacing.recordPromptDelivered(
          PromptUrgency.standard,
          now: context.currentTime,
        );
      }
    }

    // 4. Lifestyle Coaching & Plan (F7, F49)
    final patterns = lifestyleCoach.analyzeWellnessPatterns([context]);
    final plan = lifestyleCoach.generateAdaptivePlan(
      archetype: archetype,
      context: context,
      patterns: patterns,
    );

    // 5. Productivity & Action recommendations (F8, F11)
    final habits = lifestyleCoach.recommendHabits(
      archetype: archetype,
      context: context,
    );
    final actions = lifestyleCoach.generateSmartActionRecommendations(context);

    // 6. Voice Continuity Context (F6)
    final voiceCtx = voiceSessionManager.getContinuityContext();

    return HomeScreenAssistantSnapshot(
      cards: rankedCards,
      activeNudge: nudge,
      voiceContinuity: voiceCtx,
      lifestylePlan: plan,
      habitRecommendations: habits,
      actionRecommendations: actions,
      triggeredLocalRules: localRulesTriggered,
      localCacheHitRatio: localIntelligence.hitRatio,
      canDeliverPrompts: canNudge,
    );
  }

  /// Convenience helper to schedule an event-driven notification (F13).
  ScheduledNotification scheduleSmartNotification({
    required NotificationEventType eventType,
    required String title,
    required String body,
    required DateTime preferredTime,
    CardPriority priority = CardPriority.medium,
  }) {
    return notificationScheduler.scheduleEventNotification(
      eventType: eventType,
      title: title,
      body: body,
      preferredTime: preferredTime,
      priority: priority,
    );
  }

  /// Convenience helper to compile daily highlights recap (F21).
  DailyHighlightSummary generateDailyRecap({
    required DateTime date,
    required UserCurrentContext context,
    required List<String> completedHabits,
    required int affinityEarned,
    String companionName = 'Zero Two',
  }) {
    return dailyHighlights.compileDailyHighlights(
      date: date,
      context: context,
      completedHabits: completedHabits,
      affinityEarned: affinityEarned,
      companionName: companionName,
    );
  }
}
