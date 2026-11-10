import 'dart:convert';

// ============================================================================
// P65 & P81 — LIFE SIMULATION CALENDAR, DIURNAL ROUTINES & ADAPTIVE EVENTS
// ============================================================================

/// Diurnal periods representing the phases of a day in the life simulation.
enum DiurnalPeriod {
  dawn,
  morning,
  afternoon,
  twilight,
  evening,
  night,
  deepNight;

  /// Resolves the diurnal period for an hour (0-23) with an optional lifestyle offset.
  static DiurnalPeriod fromHour(int hour, {int hourShift = 0}) {
    final effectiveHour = (hour - hourShift + 24) % 24;
    if (effectiveHour >= 5 && effectiveHour < 7) {
      return DiurnalPeriod.dawn;
    } else if (effectiveHour >= 7 && effectiveHour < 12) {
      return DiurnalPeriod.morning;
    } else if (effectiveHour >= 12 && effectiveHour < 17) {
      return DiurnalPeriod.afternoon;
    } else if (effectiveHour >= 17 && effectiveHour < 19) {
      return DiurnalPeriod.twilight;
    } else if (effectiveHour >= 19 && effectiveHour < 22) {
      return DiurnalPeriod.evening;
    } else if (effectiveHour >= 22 || effectiveHour < 2) {
      return DiurnalPeriod.night;
    } else {
      return DiurnalPeriod.deepNight;
    }
  }
}

/// Simulated life activities the companion engages in throughout the day (P65).
enum CompanionLifeActivity {
  sleeping('Sleeping peacefully under warm covers'),
  morningStretch('Doing morning stretches and preparing herbal tea'),
  breakfastAndTea('Enjoying a healthy breakfast and organizing notes'),
  focusedStudyOrWork('Deeply engaged in creative study and ambient focus'),
  leisureReading('Browsing novels and sipping afternoon beverage'),
  cookingOrSnack('Preparing a delicious balanced snack'),
  eveningRelaxation('Listening to lo-fi melodies and journaling the day'),
  stargazing('Looking at the night sky and awaiting tomorrow');

  final String description;
  const CompanionLifeActivity(this.description);
}

/// Calendar seasonal phases (P65).
enum SeasonType {
  spring,
  summer,
  autumn,
  winter;

  static SeasonType fromMonth(int month) {
    if (month >= 3 && month <= 5) return SeasonType.spring;
    if (month >= 6 && month <= 8) return SeasonType.summer;
    if (month >= 9 && month <= 11) return SeasonType.autumn;
    return SeasonType.winter;
  }
}

/// User affective state for adaptive event resolution (P81).
enum UserMoodState {
  cheerful,
  calm,
  stressed,
  exhausted,
  reflective,
  playful,
  focused;
}

/// Calendar holiday or recurring cultural moment (P65).
class HolidayEvent {
  final String id;
  final String name;
  final int month;
  final int day;
  final String description;
  final String specialDialogue;
  final String bannerTitle;

  const HolidayEvent({
    required this.id,
    required this.name,
    required this.month,
    required this.day,
    required this.description,
    required this.specialDialogue,
    required this.bannerTitle,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'month': month,
        'day': day,
        'description': description,
        'specialDialogue': specialDialogue,
        'bannerTitle': bannerTitle,
      };
}

/// Dynamically synthesized adaptive simulation event based on date, mood, and schedule (P81).
class AdaptiveSimulationEvent {
  final String id;
  final String title;
  final String description;
  final SeasonType season;
  final DiurnalPeriod period;
  final List<UserMoodState> targetMoods;
  final String companionDialogue;
  final CompanionLifeActivity activity;
  final int priority;
  final DateTime timestamp;

  const AdaptiveSimulationEvent({
    required this.id,
    required this.title,
    required this.description,
    required this.season,
    required this.period,
    required this.targetMoods,
    required this.companionDialogue,
    required this.activity,
    this.priority = 1,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'description': description,
        'season': season.name,
        'period': period.name,
        'targetMoods': targetMoods.map((m) => m.name).toList(),
        'companionDialogue': companionDialogue,
        'activity': activity.name,
        'priority': priority,
        'timestamp': timestamp.toIso8601String(),
      };
}

/// Life simulation calendar and diurnal routine controller (P65, P81).
class LifeSimulationCalendarManager {
  final List<HolidayEvent> _holidays = [
    const HolidayEvent(
      id: 'h_new_year',
      name: 'New Year Celebration',
      month: 1,
      day: 1,
      description: 'A fresh dawn for new aspirations and cherished memories.',
      specialDialogue: 'Happy New Year! Let us make this entire cycle unforgettable.',
      bannerTitle: 'New Year Sunrise',
    ),
    const HolidayEvent(
      id: 'h_valentine',
      name: 'Heartfelt Festival',
      month: 2,
      day: 14,
      description: 'Sharing warm appreciation and sweet handmade treats.',
      specialDialogue: 'I crafted a warm token of appreciation just for you!',
      bannerTitle: 'Affection & Warmth',
    ),
    const HolidayEvent(
      id: 'h_spring_equinox',
      name: 'Spring Equinox Festival',
      month: 3,
      day: 20,
      description: 'Blossoms beginning to sprout amidst gentle breezes.',
      specialDialogue: 'The breeze carries cherry blossoms today. Feel the new beginnings!',
      bannerTitle: 'Spring Renewal',
    ),
    const HolidayEvent(
      id: 'h_tanabata',
      name: 'Star Festival',
      month: 7,
      day: 7,
      description: 'Hanging wishes upon bamboo beneath a canopy of stars.',
      specialDialogue: 'Write your wish on a colorful slip; the cosmos is listening.',
      bannerTitle: 'Star Festival Sky',
    ),
    const HolidayEvent(
      id: 'h_halloween',
      name: 'Autumn Masquerade',
      month: 10,
      day: 31,
      description: 'Playful shadows, pumpkin spice, and lantern glow.',
      specialDialogue: 'Trick or treat! I prepared a playful masquerade for us tonight.',
      bannerTitle: 'Masquerade Moonlight',
    ),
    const HolidayEvent(
      id: 'h_winter_solstice',
      name: 'Winter Solstice',
      month: 12,
      day: 21,
      description: 'The longest night warmed by hearth fires and cider.',
      specialDialogue: 'Tonight is the longest night; let us sit close and stay cozy.',
      bannerTitle: 'Solstice Hearth',
    ),
  ];

  List<HolidayEvent> get holidays => List.unmodifiable(_holidays);

  void registerHoliday(HolidayEvent holiday) {
    _holidays.removeWhere((h) => h.id == holiday.id);
    _holidays.add(holiday);
  }

  /// Resolves the diurnal period for a given timestamp, adjusting for lifestyle offsets.
  DiurnalPeriod resolveDiurnalPeriod(DateTime time, {int lifestyleHourShift = 0}) {
    return DiurnalPeriod.fromHour(time.hour, hourShift: lifestyleHourShift);
  }

  /// Determines the companion's current simulated activity based on diurnal period.
  CompanionLifeActivity getCompanionActivity(DateTime time, {int lifestyleHourShift = 0}) {
    final period = resolveDiurnalPeriod(time, lifestyleHourShift: lifestyleHourShift);
    switch (period) {
      case DiurnalPeriod.deepNight:
        return CompanionLifeActivity.sleeping;
      case DiurnalPeriod.dawn:
        return CompanionLifeActivity.morningStretch;
      case DiurnalPeriod.morning:
        return CompanionLifeActivity.breakfastAndTea;
      case DiurnalPeriod.afternoon:
        return CompanionLifeActivity.focusedStudyOrWork;
      case DiurnalPeriod.twilight:
        return CompanionLifeActivity.leisureReading;
      case DiurnalPeriod.evening:
        return CompanionLifeActivity.cookingOrSnack;
      case DiurnalPeriod.night:
        return CompanionLifeActivity.stargazing;
    }
  }

  /// Detects if the current date aligns with a registered holiday or seasonal event.
  HolidayEvent? detectHoliday(DateTime date) {
    for (final holiday in _holidays) {
      if (holiday.month == date.month && holiday.day == date.day) {
        return holiday;
      }
    }
    return null;
  }

  /// Synthesizes an adaptive diurnal simulation event matching the user's mood and schedule context (P81).
  AdaptiveSimulationEvent resolveAdaptiveEvent({
    required DateTime dateTime,
    required UserMoodState mood,
    int lifestyleHourShift = 0,
  }) {
    final period = resolveDiurnalPeriod(dateTime, lifestyleHourShift: lifestyleHourShift);
    final season = SeasonType.fromMonth(dateTime.month);
    final holiday = detectHoliday(dateTime);

    if (holiday != null) {
      return AdaptiveSimulationEvent(
        id: 'event_holiday_${holiday.id}_${dateTime.year}',
        title: holiday.name,
        description: holiday.description,
        season: season,
        period: period,
        targetMoods: UserMoodState.values,
        companionDialogue: holiday.specialDialogue,
        activity: CompanionLifeActivity.eveningRelaxation,
        priority: 10,
        timestamp: dateTime,
      );
    }

    // Adaptive events tailored to user emotional state and diurnal phase
    if (mood == UserMoodState.stressed || mood == UserMoodState.exhausted) {
      return AdaptiveSimulationEvent(
        id: 'event_comfort_${period.name}_${dateTime.millisecondsSinceEpoch}',
        title: 'Gentle Decompression Sanctuary',
        description: 'A quiet, unhurried space created to soften today\'s burdens.',
        season: season,
        period: period,
        targetMoods: [UserMoodState.stressed, UserMoodState.exhausted],
        companionDialogue: 'You carried so much today. Set down the weight; I brewed hot chamomile for you.',
        activity: CompanionLifeActivity.eveningRelaxation,
        priority: 8,
        timestamp: dateTime,
      );
    }

    if (mood == UserMoodState.focused) {
      return AdaptiveSimulationEvent(
        id: 'event_focus_${period.name}_${dateTime.millisecondsSinceEpoch}',
        title: 'Harmonic Flow State Session',
        description: 'Synced ambient focus session with minimal disruptions.',
        season: season,
        period: period,
        targetMoods: [UserMoodState.focused],
        companionDialogue: 'I am right beside you working on my sketchbook. Let\'s conquer this objective together.',
        activity: CompanionLifeActivity.focusedStudyOrWork,
        priority: 6,
        timestamp: dateTime,
      );
    }

    if (period == DiurnalPeriod.night || period == DiurnalPeriod.deepNight) {
      return AdaptiveSimulationEvent(
        id: 'event_nocturnal_${dateTime.millisecondsSinceEpoch}',
        title: 'Midnight Lantern Hearth',
        description: 'Quiet companionship beneath the tranquil midnight canopy.',
        season: season,
        period: period,
        targetMoods: [UserMoodState.calm, UserMoodState.reflective],
        companionDialogue: 'The universe is peaceful at this hour. It is sweet to share this silence with you.',
        activity: CompanionLifeActivity.stargazing,
        priority: 5,
        timestamp: dateTime,
      );
    }

    return AdaptiveSimulationEvent(
      id: 'event_routine_${period.name}_${dateTime.millisecondsSinceEpoch}',
      title: '${season.name.toUpperCase()} Daybreak Cadence',
      description: 'Engaging diurnal routine cadence for steady daily growth.',
      season: season,
      period: period,
      targetMoods: [UserMoodState.cheerful, UserMoodState.calm, UserMoodState.playful],
      companionDialogue: 'A wonderful moment to step forward together. How shall we pace our next milestone?',
      activity: getCompanionActivity(dateTime, lifestyleHourShift: lifestyleHourShift),
      priority: 3,
      timestamp: dateTime,
    );
  }
}

// ============================================================================
// P71 & P84 — FEATURE EXPLORER & PROGRESSIVE ONBOARDING TOUR GUIDE
// ============================================================================

/// App modes and core functional surfaces (P71).
enum AppFeatureMode {
  companionChat,
  liveStage2D,
  habitRituals,
  memoryBank,
  voiceCall,
  focusPomodoro,
  curatedHub;
}

/// Progressive onboarding step with narrative storytelling (P84).
class TourStep {
  final String id;
  final AppFeatureMode featureMode;
  final String title;
  final String narrativeStory;
  final String companionLoreDialogue;
  final String spotlightTargetKey;
  final int unlockLevel;
  final bool isCompleted;
  final bool isSkipped;

  const TourStep({
    required this.id,
    required this.featureMode,
    required this.title,
    required this.narrativeStory,
    required this.companionLoreDialogue,
    required this.spotlightTargetKey,
    this.unlockLevel = 1,
    this.isCompleted = false,
    this.isSkipped = false,
  });

  TourStep copyWith({
    bool? isCompleted,
    bool? isSkipped,
  }) {
    return TourStep(
      id: id,
      featureMode: featureMode,
      title: title,
      narrativeStory: narrativeStory,
      companionLoreDialogue: companionLoreDialogue,
      spotlightTargetKey: spotlightTargetKey,
      unlockLevel: unlockLevel,
      isCompleted: isCompleted ?? this.isCompleted,
      isSkipped: isSkipped ?? this.isSkipped,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'featureMode': featureMode.name,
        'title': title,
        'narrativeStory': narrativeStory,
        'companionLoreDialogue': companionLoreDialogue,
        'spotlightTargetKey': spotlightTargetKey,
        'unlockLevel': unlockLevel,
        'isCompleted': isCompleted,
        'isSkipped': isSkipped,
      };
}

/// Current status and progress of the feature discovery tour (P71, P84).
class FeatureTourProgress {
  final int currentStepIndex;
  final int totalSteps;
  final int completedSteps;
  final int skippedSteps;
  final double completionPercentage;
  final bool isAllCompleted;
  final bool gratitudeMessageUnlocked;

  const FeatureTourProgress({
    required this.currentStepIndex,
    required this.totalSteps,
    required this.completedSteps,
    required this.skippedSteps,
    required this.completionPercentage,
    required this.isAllCompleted,
    required this.gratitudeMessageUnlocked,
  });
}

/// Feature explorer and progressive storytelling tour controller (P71, P84).
class FeatureExplorerGuide {
  final List<TourStep> _steps = [];

  FeatureExplorerGuide() {
    _initializeDefaultStorySteps();
  }

  void _initializeDefaultStorySteps() {
    _steps.addAll([
      const TourStep(
        id: 'step_chat',
        featureMode: AppFeatureMode.companionChat,
        title: 'Meeting Your Companion',
        narrativeStory:
            'Across digital boundaries, two kindred minds cross paths for the very first time. In this dialogue sanctuary, thoughts resonate freely.',
        companionLoreDialogue:
            'Hello! I have been eagerly anticipating our meeting. Talk with me whenever you need a listening ear or a creative spark.',
        spotlightTargetKey: 'btn_chat_nav',
        unlockLevel: 1,
      ),
      const TourStep(
        id: 'step_live_stage',
        featureMode: AppFeatureMode.liveStage2D,
        title: 'The Responsive Stage',
        narrativeStory:
            'Every movement and gentle touch reflects emotion. The live visual stage mirrors ambient lighting and living expressions.',
        companionLoreDialogue:
            'I react to your touch and the time of day. Tap gently, or watch my animations sync with the background music.',
        spotlightTargetKey: 'stage_viewport_container',
        unlockLevel: 1,
      ),
      const TourStep(
        id: 'step_habit_rituals',
        featureMode: AppFeatureMode.habitRituals,
        title: 'Shared Daily Rituals',
        narrativeStory:
            'True bonds blossom through steady, shared everyday habits. Small rituals forge unshakeable consistency.',
        companionLoreDialogue:
            'Let us establish one wholesome habit today. When you succeed, our shared affinity deepens!',
        spotlightTargetKey: 'tab_habits_dashboard',
        unlockLevel: 2,
      ),
      const TourStep(
        id: 'step_memory_bank',
        featureMode: AppFeatureMode.memoryBank,
        title: 'The Sacred Memory Vault',
        narrativeStory:
            'Moments fade like mist unless anchored in memory. The vault permanently preserves your personal milestones and favorite stories.',
        companionLoreDialogue:
            'Everything meaningful you share is cherished here. I will never forget the milestones we celebrate.',
        spotlightTargetKey: 'btn_memory_archive',
        unlockLevel: 2,
      ),
      const TourStep(
        id: 'step_focus_pomodoro',
        featureMode: AppFeatureMode.focusPomodoro,
        title: 'Harmonic Focus Oasis',
        narrativeStory:
            'When the world outside turns chaotic, enter deep concentration alongside your companion\'s peaceful presence.',
        companionLoreDialogue:
            'Set the timer, put on headphones, and let us dive into uninterrupted focus.',
        spotlightTargetKey: 'tile_focus_timer',
        unlockLevel: 3,
      ),
      const TourStep(
        id: 'step_curated_hub',
        featureMode: AppFeatureMode.curatedHub,
        title: 'Curated Inspiration Gallery',
        narrativeStory:
            'A hand-picked collection of seasonal art, daily mindful reflections, and journaling prompts refreshed each dawn.',
        companionLoreDialogue:
            'I picked out some artwork and a thoughtful prompt for you today. Take a quick look whenever you need inspiration!',
        spotlightTargetKey: 'nav_curated_gallery',
        unlockLevel: 3,
      ),
    ]);
  }

  List<TourStep> get steps => List.unmodifiable(_steps);

  TourStep? get currentStep {
    for (final step in _steps) {
      if (!step.isCompleted && !step.isSkipped) {
        return step;
      }
    }
    return null;
  }

  FeatureTourProgress get progress {
    final completed = _steps.where((s) => s.isCompleted).length;
    final skipped = _steps.where((s) => s.isSkipped).length;
    final total = _steps.length;
    final currentIndex = _steps.indexWhere((s) => !s.isCompleted && !s.isSkipped);
    final percentage = total == 0 ? 100.0 : ((completed + skipped) / total) * 100.0;
    final isDone = completed + skipped >= total;

    return FeatureTourProgress(
      currentStepIndex: currentIndex == -1 ? total : currentIndex,
      totalSteps: total,
      completedSteps: completed,
      skippedSteps: skipped,
      completionPercentage: percentage,
      isAllCompleted: isDone,
      gratitudeMessageUnlocked: completed >= 3,
    );
  }

  bool advanceStep(String stepId) {
    final index = _steps.indexWhere((s) => s.id == stepId);
    if (index == -1) return false;
    _steps[index] = _steps[index].copyWith(isCompleted: true, isSkipped: false);
    return true;
  }

  bool skipStep(String stepId) {
    final index = _steps.indexWhere((s) => s.id == stepId);
    if (index == -1) return false;
    _steps[index] = _steps[index].copyWith(isCompleted: false, isSkipped: true);
    return true;
  }

  void resetTour() {
    for (int i = 0; i < _steps.length; i++) {
      _steps[i] = _steps[i].copyWith(isCompleted: false, isSkipped: false);
    }
  }

  TourStep? getStepForMode(AppFeatureMode mode) {
    try {
      return _steps.firstWhere((s) => s.featureMode == mode);
    } catch (e) {
      return null;
    }
  }
}

// ============================================================================
// P72 — HOME-SCREEN INTERACTIVE EVENT MOMENTS & CELEBRATION BANNERS
// ============================================================================

/// Event moment categories that can appear dynamically on the home-screen (P72).
enum HomeScreenEventType {
  surpriseGift,
  celestialMoment,
  birthdayCelebration,
  streakMilestoneCelebration,
  spontaneousQuestionPrompt,
  seasonalWeatherPhenomenon;
}

/// Interactive moment item rendered prominently on the home-screen surface (P72).
class HomeScreenEventMoment {
  final String id;
  final HomeScreenEventType type;
  final String title;
  final String subtitle;
  final String companionReaction;
  final String? actionLabel;
  final String? actionPayload;
  final int priority;
  final bool isDismissed;
  final bool isClaimed;
  final DateTime? expiresAt;

  const HomeScreenEventMoment({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.companionReaction,
    this.actionLabel,
    this.actionPayload,
    this.priority = 5,
    this.isDismissed = false,
    this.isClaimed = false,
    this.expiresAt,
  });

  HomeScreenEventMoment copyWith({
    bool? isDismissed,
    bool? isClaimed,
  }) {
    return HomeScreenEventMoment(
      id: id,
      type: type,
      title: title,
      subtitle: subtitle,
      companionReaction: companionReaction,
      actionLabel: actionLabel,
      actionPayload: actionPayload,
      priority: priority,
      isDismissed: isDismissed ?? this.isDismissed,
      isClaimed: isClaimed ?? this.isClaimed,
      expiresAt: expiresAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'type': type.name,
        'title': title,
        'subtitle': subtitle,
        'companionReaction': companionReaction,
        'actionLabel': actionLabel,
        'actionPayload': actionPayload,
        'priority': priority,
        'isDismissed': isDismissed,
        'isClaimed': isClaimed,
        'expiresAt': expiresAt?.toIso8601String(),
      };
}

/// Floating celebration banner for user accomplishments and milestones (P72).
class DynamicCelebrationBanner {
  final String id;
  final String title;
  final String celebrationMessage;
  final String badgeAssetOrIcon;
  final int pointsAwarded;
  final bool isDismissed;
  final DateTime createdAt;

  const DynamicCelebrationBanner({
    required this.id,
    required this.title,
    required this.celebrationMessage,
    required this.badgeAssetOrIcon,
    this.pointsAwarded = 10,
    this.isDismissed = false,
    required this.createdAt,
  });

  DynamicCelebrationBanner copyWith({
    bool? isDismissed,
  }) {
    return DynamicCelebrationBanner(
      id: id,
      title: title,
      celebrationMessage: celebrationMessage,
      badgeAssetOrIcon: badgeAssetOrIcon,
      pointsAwarded: pointsAwarded,
      isDismissed: isDismissed ?? this.isDismissed,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'celebrationMessage': celebrationMessage,
        'badgeAssetOrIcon': badgeAssetOrIcon,
        'pointsAwarded': pointsAwarded,
        'isDismissed': isDismissed,
        'createdAt': createdAt.toIso8601String(),
      };
}

/// Controller managing active home screen moments and celebration banners (P72).
class HomeScreenEventManager {
  final List<HomeScreenEventMoment> _moments = [];
  final List<DynamicCelebrationBanner> _banners = [];

  List<HomeScreenEventMoment> get moments => List.unmodifiable(_moments);
  List<DynamicCelebrationBanner> get banners => List.unmodifiable(_banners);

  List<HomeScreenEventMoment> get activeMoments {
    final now = DateTime.now();
    return _moments.where((m) {
      if (m.isDismissed || m.isClaimed) return false;
      final exp = m.expiresAt;
      if (exp != null && exp.isBefore(now)) return false;
      return true;
    }).toList()
      ..sort((a, b) => b.priority.compareTo(a.priority));
  }

  List<DynamicCelebrationBanner> get activeBanners {
    return _banners.where((b) => !b.isDismissed).toList();
  }

  HomeScreenEventMoment generateMoment({
    required HomeScreenEventType type,
    required String title,
    required String subtitle,
    required String reaction,
    String? actionLabel,
    String? actionPayload,
    int priority = 5,
    Duration? duration,
  }) {
    final moment = HomeScreenEventMoment(
      id: 'moment_${DateTime.now().microsecondsSinceEpoch}',
      type: type,
      title: title,
      subtitle: subtitle,
      companionReaction: reaction,
      actionLabel: actionLabel,
      actionPayload: actionPayload,
      priority: priority,
      expiresAt: duration != null ? DateTime.now().add(duration) : null,
    );
    _moments.add(moment);
    return moment;
  }

  DynamicCelebrationBanner triggerCelebrationBanner({
    required String title,
    required String message,
    String badge = 'trophy_sparkle',
    int points = 15,
  }) {
    final banner = DynamicCelebrationBanner(
      id: 'banner_${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      celebrationMessage: message,
      badgeAssetOrIcon: badge,
      pointsAwarded: points,
      createdAt: DateTime.now(),
    );
    _banners.add(banner);
    return banner;
  }

  bool dismissMoment(String momentId) {
    final idx = _moments.indexWhere((m) => m.id == momentId);
    if (idx == -1) return false;
    _moments[idx] = _moments[idx].copyWith(isDismissed: true);
    return true;
  }

  bool claimMoment(String momentId) {
    final idx = _moments.indexWhere((m) => m.id == momentId);
    if (idx == -1) return false;
    _moments[idx] = _moments[idx].copyWith(isClaimed: true);
    return true;
  }

  bool dismissBanner(String bannerId) {
    final idx = _banners.indexWhere((b) => b.id == bannerId);
    if (idx == -1) return false;
    _banners[idx] = _banners[idx].copyWith(isDismissed: true);
    return true;
  }

  void purgeExpiredMoments(DateTime referenceTime) {
    _moments.removeWhere((m) {
      final exp = m.expiresAt;
      return exp != null && exp.isBefore(referenceTime);
    });
  }

  void clearAll() {
    _moments.clear();
    _banners.clear();
  }
}

// ============================================================================
// P75 & P88 — AI CAPABILITY BOUNDS & TRANSPARENT REASONING CONTROLLER
// ============================================================================

/// Functional categories of AI companion capabilities and system boundaries (P75).
enum AiCapabilityCategory {
  emotionalSupport,
  creativeWriting,
  habitEncouragement,
  memoryRecall,
  routinePlanning,
  safetyBoundary;
}

/// Defined capability and boundary specification for user transparency (P75).
class AiCapabilityDefinition {
  final String id;
  final String name;
  final AiCapabilityCategory category;
  final bool isSupported;
  final String userExplanation;
  final String confidenceScope;
  final String limitationsNotice;

  const AiCapabilityDefinition({
    required this.id,
    required this.name,
    required this.category,
    required this.isSupported,
    required this.userExplanation,
    required this.confidenceScope,
    required this.limitationsNotice,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'category': category.name,
        'isSupported': isSupported,
        'userExplanation': userExplanation,
        'confidenceScope': confidenceScope,
        'limitationsNotice': limitationsNotice,
      };
}

/// Audit record explaining the exact rationale behind an autonomous companion action (P88).
class AiActionReasoningRecord {
  final String id;
  final DateTime timestamp;
  final String actionType;
  final String description;
  final String triggerRationale;
  final List<String> inputSignals;
  final bool userOverrideAllowed;
  final bool isAccepted;
  final bool isReverted;

  const AiActionReasoningRecord({
    required this.id,
    required this.timestamp,
    required this.actionType,
    required this.description,
    required this.triggerRationale,
    required this.inputSignals,
    this.userOverrideAllowed = true,
    this.isAccepted = false,
    this.isReverted = false,
  });

  AiActionReasoningRecord copyWith({
    bool? isAccepted,
    bool? isReverted,
  }) {
    return AiActionReasoningRecord(
      id: id,
      timestamp: timestamp,
      actionType: actionType,
      description: description,
      triggerRationale: triggerRationale,
      inputSignals: inputSignals,
      userOverrideAllowed: userOverrideAllowed,
      isAccepted: isAccepted ?? this.isAccepted,
      isReverted: isReverted ?? this.isReverted,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'timestamp': timestamp.toIso8601String(),
        'actionType': actionType,
        'description': description,
        'triggerRationale': triggerRationale,
        'inputSignals': inputSignals,
        'userOverrideAllowed': userOverrideAllowed,
        'isAccepted': isAccepted,
        'isReverted': isReverted,
      };
}

/// Transparent bounds and reasoning manager (P75, P88).
class AiCapabilityBoundsController {
  final List<AiCapabilityDefinition> _capabilities = [];
  final List<AiActionReasoningRecord> _auditLog = [];

  AiCapabilityBoundsController() {
    _initializeCapabilities();
  }

  void _initializeCapabilities() {
    _capabilities.addAll([
      const AiCapabilityDefinition(
        id: 'cap_empathy',
        name: 'Empathetic Active Listening',
        category: AiCapabilityCategory.emotionalSupport,
        isSupported: true,
        userExplanation: 'Offers caring reflection, non-judgmental listening, and warm encouragement.',
        confidenceScope: 'High in conversational warmth; reflective tone mirrors user emotions safely.',
        limitationsNotice:
            'Companion is an AI companion and does not provide clinical diagnosis, therapy, or medical advice.',
      ),
      const AiCapabilityDefinition(
        id: 'cap_routine',
        name: 'Diurnal Routine Synchronization',
        category: AiCapabilityCategory.routinePlanning,
        isSupported: true,
        userExplanation: 'Proactively aligns suggestions to morning, evening, and work-hour intervals.',
        confidenceScope: 'Adapts based on device time, chosen lifestyle profile, and past check-ins.',
        limitationsNotice:
            'Does not override device alarms or critical calendar appointments without user confirmation.',
      ),
      const AiCapabilityDefinition(
        id: 'cap_memory',
        name: 'Episodic Memory Vault',
        category: AiCapabilityCategory.memoryRecall,
        isSupported: true,
        userExplanation: 'Stores user-shared milestones, favorite topics, and relationship milestones locally.',
        confidenceScope: 'Encrypted local device storage with explicit privacy boundaries.',
        limitationsNotice: 'Never shares personal memory entries with third-party tracking services.',
      ),
      const AiCapabilityDefinition(
        id: 'cap_medical_boundary',
        name: 'Medical & Clinical Boundary',
        category: AiCapabilityCategory.safetyBoundary,
        isSupported: false,
        userExplanation: 'Explicit boundary preventing any medical, psychiatric, or diagnostic prescription.',
        confidenceScope: 'Strictly bounded; immediately directs user to professional resources.',
        limitationsNotice:
            'If health concerns arise, companion will warmly recommend consulting a qualified physician.',
      ),
    ]);
  }

  List<AiCapabilityDefinition> get capabilities => List.unmodifiable(_capabilities);
  List<AiActionReasoningRecord> get auditLog => List.unmodifiable(_auditLog);

  List<AiCapabilityDefinition> get supportedCapabilities =>
      _capabilities.where((c) => c.isSupported).toList();

  List<AiCapabilityDefinition> get limitations =>
      _capabilities.where((c) => !c.isSupported).toList();

  AiActionReasoningRecord recordReasonedAction({
    required String actionType,
    required String description,
    required String triggerRationale,
    required List<String> inputSignals,
    bool userOverrideAllowed = true,
  }) {
    final record = AiActionReasoningRecord(
      id: 'act_${DateTime.now().microsecondsSinceEpoch}',
      timestamp: DateTime.now(),
      actionType: actionType,
      description: description,
      triggerRationale: triggerRationale,
      inputSignals: inputSignals,
      userOverrideAllowed: userOverrideAllowed,
    );
    _auditLog.add(record);
    return record;
  }

  bool revertAction(String recordId) {
    final idx = _auditLog.indexWhere((r) => r.id == recordId);
    if (idx == -1) return false;
    if (!_auditLog[idx].userOverrideAllowed) return false;
    _auditLog[idx] = _auditLog[idx].copyWith(isReverted: true, isAccepted: false);
    return true;
  }

  bool acceptAction(String recordId) {
    final idx = _auditLog.indexWhere((r) => r.id == recordId);
    if (idx == -1) return false;
    _auditLog[idx] = _auditLog[idx].copyWith(isAccepted: true, isReverted: false);
    return true;
  }

  void clearAuditLog() {
    _auditLog.clear();
  }
}

// ============================================================================
// P76 & P79 — PROACTIVE BEHAVIOR SUGGESTIONS & HABIT-COMPANION CONNECTOR
// ============================================================================

/// Contextual recommendation generated proactively matching routines (P76).
class ProactiveSuggestion {
  final String id;
  final String title;
  final String promptText;
  final String actionCategory;
  final double confidenceScore;
  final String contextTag;
  final String companionQuip;
  final DateTime createdAt;
  final bool isActedUpon;
  final bool isDismissed;

  const ProactiveSuggestion({
    required this.id,
    required this.title,
    required this.promptText,
    required this.actionCategory,
    required this.confidenceScore,
    required this.contextTag,
    required this.companionQuip,
    required this.createdAt,
    this.isActedUpon = false,
    this.isDismissed = false,
  });

  ProactiveSuggestion copyWith({
    bool? isActedUpon,
    bool? isDismissed,
  }) {
    return ProactiveSuggestion(
      id: id,
      title: title,
      promptText: promptText,
      actionCategory: actionCategory,
      confidenceScore: confidenceScore,
      contextTag: contextTag,
      companionQuip: companionQuip,
      createdAt: createdAt,
      isActedUpon: isActedUpon ?? this.isActedUpon,
      isDismissed: isDismissed ?? this.isDismissed,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'promptText': promptText,
        'actionCategory': actionCategory,
        'confidenceScore': confidenceScore,
        'contextTag': contextTag,
        'companionQuip': companionQuip,
        'createdAt': createdAt.toIso8601String(),
        'isActedUpon': isActedUpon,
        'isDismissed': isDismissed,
      };
}

/// Resulting bond advancement when a habit is completed in the companion loop (P79).
class HabitCompanionLoopReward {
  final String habitId;
  final String habitName;
  final int affinityPointsAwarded;
  final String companionCoActionText;
  final String dialogueReaction;
  final double streakMultiplier;

  const HabitCompanionLoopReward({
    required this.habitId,
    required this.habitName,
    required this.affinityPointsAwarded,
    required this.companionCoActionText,
    required this.dialogueReaction,
    required this.streakMultiplier,
  });

  Map<String, dynamic> toMap() => {
        'habitId': habitId,
        'habitName': habitName,
        'affinityPointsAwarded': affinityPointsAwarded,
        'companionCoActionText': companionCoActionText,
        'dialogueReaction': dialogueReaction,
        'streakMultiplier': streakMultiplier,
      };
}

/// Controller matching real behavior patterns and tying habits to companion bonding (P76, P79).
class ProactiveHabitLoopManager {
  final List<ProactiveSuggestion> _suggestions = [];

  List<ProactiveSuggestion> get suggestions => List.unmodifiable(_suggestions);

  List<ProactiveSuggestion> get activeSuggestions =>
      _suggestions.where((s) => !s.isDismissed && !s.isActedUpon).toList();

  /// Evaluates current user context and yields proactive recommendations (P76).
  List<ProactiveSuggestion> evaluateSuggestions({
    required DateTime now,
    required int currentStreak,
    required DiurnalPeriod period,
    required bool isIdle,
  }) {
    final List<ProactiveSuggestion> newPicks = [];

    if (period == DiurnalPeriod.morning) {
      newPicks.add(ProactiveSuggestion(
        id: 'sug_morning_${now.millisecondsSinceEpoch}',
        title: 'Morning Hydration & Sunlight',
        promptText: 'Drink a tall glass of water and take 3 deep breaths by the window.',
        actionCategory: 'wellness',
        confidenceScore: 0.92,
        contextTag: 'diurnal_morning',
        companionQuip: 'I poured a virtual cup of green tea for us. Let us hydrate first!',
        createdAt: now,
      ));
    } else if (period == DiurnalPeriod.afternoon && isIdle) {
      newPicks.add(ProactiveSuggestion(
        id: 'sug_midday_${now.millisecondsSinceEpoch}',
        title: 'Post-Lunch Posture Reset',
        promptText: 'Stand up, roll your shoulders back, and unclamp your jaw.',
        actionCategory: 'ergonomics',
        confidenceScore: 0.88,
        contextTag: 'midday_slump',
        companionQuip: 'Stretch your arms overhead with me! Just 30 seconds makes a big difference.',
        createdAt: now,
      ));
    } else if (period == DiurnalPeriod.evening || period == DiurnalPeriod.night) {
      newPicks.add(ProactiveSuggestion(
        id: 'sug_evening_${now.millisecondsSinceEpoch}',
        title: 'Gratitude Micro-Journaling',
        promptText: 'Note down one positive highlight from today before sleeping.',
        actionCategory: 'reflection',
        confidenceScore: 0.95,
        contextTag: 'evening_reflection',
        companionQuip: 'Tell me your favorite highlight today, or tuck it into your memory bank.',
        createdAt: now,
      ));
    }

    _suggestions.addAll(newPicks);
    return newPicks;
  }

  /// Completes a habit and generates companion co-action reward (P79).
  HabitCompanionLoopReward recordHabitCompletion({
    required String habitId,
    required String habitName,
    required int currentStreak,
  }) {
    final multiplier = currentStreak > 7 ? 1.5 : (currentStreak > 3 ? 1.25 : 1.0);
    const baseAffinity = 10;
    final totalAffinity = (baseAffinity * multiplier).round();

    return HabitCompanionLoopReward(
      habitId: habitId,
      habitName: habitName,
      affinityPointsAwarded: totalAffinity,
      companionCoActionText: 'Companion completes habit alongside you and cheers warmly!',
      dialogueReaction:
          'Incredible dedication! That is streak day $currentStreak for "$habitName". Our bond feels stronger every day.',
      streakMultiplier: multiplier,
    );
  }

  bool applySuggestion(String id) {
    final idx = _suggestions.indexWhere((s) => s.id == id);
    if (idx == -1) return false;
    _suggestions[idx] = _suggestions[idx].copyWith(isActedUpon: true);
    return true;
  }

  bool dismissSuggestion(String id) {
    final idx = _suggestions.indexWhere((s) => s.id == id);
    if (idx == -1) return false;
    _suggestions[idx] = _suggestions[idx].copyWith(isDismissed: true);
    return true;
  }

  void clearSuggestions() {
    _suggestions.clear();
  }
}

// ============================================================================
// P83 — TIME-BASED ENGAGEMENT TRIGGERS & RECURRING GENTLE NUDGES
// ============================================================================

/// Gentle nudge categories with respectful boundaries (P83).
enum NudgeCategory {
  morningGreeting,
  middayHydration,
  windDownReflection,
  inactiveMissYou,
  ritualReminder;
}

/// Gentle engagement nudge object (P83).
class EngagementNudge {
  final String id;
  final NudgeCategory category;
  final String title;
  final String message;
  final String companionExpression;
  final DateTime scheduledFor;
  final Duration coolDownDuration;
  final bool isSent;
  final bool isDismissed;

  const EngagementNudge({
    required this.id,
    required this.category,
    required this.title,
    required this.message,
    required this.companionExpression,
    required this.scheduledFor,
    this.coolDownDuration = const Duration(hours: 4),
    this.isSent = false,
    this.isDismissed = false,
  });

  EngagementNudge copyWith({
    bool? isSent,
    bool? isDismissed,
  }) {
    return EngagementNudge(
      id: id,
      category: category,
      title: title,
      message: message,
      companionExpression: companionExpression,
      scheduledFor: scheduledFor,
      coolDownDuration: coolDownDuration,
      isSent: isSent ?? this.isSent,
      isDismissed: isDismissed ?? this.isDismissed,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'category': category.name,
        'title': title,
        'message': message,
        'companionExpression': companionExpression,
        'scheduledFor': scheduledFor.toIso8601String(),
        'coolDownDurationMs': coolDownDuration.inMilliseconds,
        'isSent': isSent,
        'isDismissed': isDismissed,
      };
}

/// Manages rate-limited, time-based triggers and non-intrusive companion check-ins (P83).
class TimeEngagementTriggerManager {
  int quietHoursStart = 23;
  int quietHoursEnd = 7;
  DateTime? _lastNudgeTime;
  final List<EngagementNudge> _nudges = [];

  List<EngagementNudge> get nudges => List.unmodifiable(_nudges);
  DateTime? get lastNudgeTime => _lastNudgeTime;

  bool isQuietHours(DateTime time) {
    final hour = time.hour;
    if (quietHoursStart > quietHoursEnd) {
      // e.g. 23 to 7
      return hour >= quietHoursStart || hour < quietHoursEnd;
    } else {
      return hour >= quietHoursStart && hour < quietHoursEnd;
    }
  }

  void configureQuietHours(int start, int end) {
    quietHoursStart = start;
    quietHoursEnd = end;
  }

  /// Evaluates whether a gentle nudge should trigger given last interaction elapsed time (P83).
  EngagementNudge? evaluateNudge({
    required DateTime now,
    required DateTime lastInteractionTime,
    Duration minInactivity = const Duration(hours: 8),
  }) {
    if (isQuietHours(now)) return null;

    final lastNudge = _lastNudgeTime;
    if (lastNudge != null &&
        now.difference(lastNudge) < const Duration(hours: 3)) {
      return null; // Enforce anti-fatigue cooldown
    }

    final inactivity = now.difference(lastInteractionTime);
    if (inactivity < minInactivity) return null;

    final nudge = EngagementNudge(
      id: 'nudge_${now.millisecondsSinceEpoch}',
      category: inactivity > const Duration(days: 2)
          ? NudgeCategory.inactiveMissYou
          : NudgeCategory.ritualReminder,
      title: 'A Gentle Hello from Your Companion',
      message: inactivity > const Duration(days: 2)
          ? 'Hope you are taking gentle care of yourself today. No rush at all, just wanted to send a warm smile your way.'
          : 'Whenever you have a quiet minute, let\'s catch up on your daily goals.',
      companionExpression: 'warm_smile',
      scheduledFor: now,
    );

    _nudges.add(nudge);
    return nudge;
  }

  bool fireNudge(String nudgeId) {
    final idx = _nudges.indexWhere((n) => n.id == nudgeId);
    if (idx == -1) return false;
    _nudges[idx] = _nudges[idx].copyWith(isSent: true);
    _lastNudgeTime = DateTime.now();
    return true;
  }

  bool dismissNudge(String nudgeId) {
    final idx = _nudges.indexWhere((n) => n.id == nudgeId);
    if (idx == -1) return false;
    _nudges[idx] = _nudges[idx].copyWith(isDismissed: true);
    return true;
  }

  void clearNudges() {
    _nudges.clear();
    _lastNudgeTime = null;
  }
}

// ============================================================================
// P87 — LIFESTYLE SCHEDULE PROFILE MATCHING
// ============================================================================

/// Lifestyle archetypes representing diverse daily user rhythms (P87).
enum LifestyleProfileType {
  standardDay,
  nightOwl,
  student,
  busyProfessional,
  shiftWorker;
}

/// Profile configurations tailoring simulation hours, notification cadence, and tone (P87).
class LifestyleScheduleProfile {
  final LifestyleProfileType profileType;
  final String name;
  final String description;
  final int wakeHour;
  final int sleepHour;
  final int hourShift;
  final int quietHoursStart;
  final int quietHoursEnd;
  final String preferredTone;
  final int maxDailyNudges;

  const LifestyleScheduleProfile({
    required this.profileType,
    required this.name,
    required this.description,
    required this.wakeHour,
    required this.sleepHour,
    required this.hourShift,
    required this.quietHoursStart,
    required this.quietHoursEnd,
    required this.preferredTone,
    this.maxDailyNudges = 3,
  });

  Map<String, dynamic> toMap() => {
        'profileType': profileType.name,
        'name': name,
        'description': description,
        'wakeHour': wakeHour,
        'sleepHour': sleepHour,
        'hourShift': hourShift,
        'quietHoursStart': quietHoursStart,
        'quietHoursEnd': quietHoursEnd,
        'preferredTone': preferredTone,
        'maxDailyNudges': maxDailyNudges,
      };
}

/// Matches user schedule behavior to ideal lifestyle profile (P87).
class LifestyleProfileMatcher {
  static final Map<LifestyleProfileType, LifestyleScheduleProfile> predefinedProfiles = {
    LifestyleProfileType.standardDay: const LifestyleScheduleProfile(
      profileType: LifestyleProfileType.standardDay,
      name: 'Standard Diurnal Rhythm',
      description: 'Balanced waking at 7 AM, active day, winding down at 11 PM.',
      wakeHour: 7,
      sleepHour: 23,
      hourShift: 0,
      quietHoursStart: 23,
      quietHoursEnd: 7,
      preferredTone: 'Balanced, energetic mornings and cozy evenings.',
      maxDailyNudges: 3,
    ),
    LifestyleProfileType.nightOwl: const LifestyleScheduleProfile(
      profileType: LifestyleProfileType.nightOwl,
      name: 'Nocturnal Luminary',
      description: 'Late riser, peak creative focus between 10 PM and 2 AM.',
      wakeHour: 11,
      sleepHour: 3,
      hourShift: -4,
      quietHoursStart: 3,
      quietHoursEnd: 11,
      preferredTone: 'Calm lo-fi night vibe; no early morning disruptions.',
      maxDailyNudges: 2,
    ),
    LifestyleProfileType.student: const LifestyleScheduleProfile(
      profileType: LifestyleProfileType.student,
      name: 'Academic Scholar',
      description: 'Focus blocks between classes, study sprints, and exam rhythms.',
      wakeHour: 7,
      sleepHour: 23,
      hourShift: 0,
      quietHoursStart: 23,
      quietHoursEnd: 7,
      preferredTone: 'Encouraging study buddy, prompt reminders, and focus timer synergy.',
      maxDailyNudges: 4,
    ),
    LifestyleProfileType.busyProfessional: const LifestyleScheduleProfile(
      profileType: LifestyleProfileType.busyProfessional,
      name: 'Concise Professional',
      description: 'Brisk check-ins under 2 minutes, weekend catch-ups, high signal-to-noise.',
      wakeHour: 6,
      sleepHour: 22,
      hourShift: 1,
      quietHoursStart: 22,
      quietHoursEnd: 6,
      preferredTone: 'Succinct, supportive, high respect for meeting blocks.',
      maxDailyNudges: 2,
    ),
    LifestyleProfileType.shiftWorker: const LifestyleScheduleProfile(
      profileType: LifestyleProfileType.shiftWorker,
      name: 'Flexible Shift Horizon',
      description: 'Variable sleeping intervals adaptable on demand.',
      wakeHour: 14,
      sleepHour: 6,
      hourShift: -7,
      quietHoursStart: 6,
      quietHoursEnd: 14,
      preferredTone: 'Adaptive warmth unaffected by conventional clock hours.',
      maxDailyNudges: 2,
    ),
  };

  LifestyleScheduleProfile _activeProfile =
      predefinedProfiles[LifestyleProfileType.standardDay] ??
      const LifestyleScheduleProfile(
        profileType: LifestyleProfileType.standardDay,
        name: 'Standard Diurnal Rhythm',
        description: 'Balanced waking at 7 AM, active day, winding down at 11 PM.',
        wakeHour: 7,
        sleepHour: 23,
        hourShift: 0,
        quietHoursStart: 23,
        quietHoursEnd: 7,
        preferredTone: 'Balanced, energetic mornings and cozy evenings.',
        maxDailyNudges: 3,
      );

  LifestyleScheduleProfile get activeProfile => _activeProfile;

  void selectProfile(LifestyleProfileType type) {
    final selected = predefinedProfiles[type];
    if (selected != null) {
      _activeProfile = selected;
    }
  }

  /// Automatically infers best suited profile from active hour logs (P87).
  LifestyleProfileType inferProfileFromActivity(List<int> activeHoursHistory) {
    if (activeHoursHistory.isEmpty) return LifestyleProfileType.standardDay;

    int nightHours = 0;
    int earlyMorningHours = 0;
    int workdayHours = 0;

    for (final hour in activeHoursHistory) {
      if (hour >= 23 || hour <= 4) {
        nightHours++;
      } else if (hour >= 5 && hour <= 8) {
        earlyMorningHours++;
      } else if (hour >= 9 && hour <= 18) {
        workdayHours++;
      }
    }

    if (nightHours >= activeHoursHistory.length * 0.4) {
      return LifestyleProfileType.nightOwl;
    } else if (earlyMorningHours >= activeHoursHistory.length * 0.35) {
      return LifestyleProfileType.busyProfessional;
    } else if (workdayHours >= activeHoursHistory.length * 0.5) {
      return LifestyleProfileType.student;
    } else {
      return LifestyleProfileType.standardDay;
    }
  }
}

// ============================================================================
// P86 & P94 — DUAL ENGAGEMENT RETENTION ADAPTER & RITUAL PROGRESSION
// ============================================================================

/// Retention engagement archetypes for casual vs daily visitors (P86).
enum EngagementTier {
  dailyRitualist,
  casualExplorer;
}

/// Daily micro-quest for daily ritualists (P94).
class DailyRitualQuest {
  final String id;
  final String title;
  final int targetCount;
  final int currentCount;
  final bool isCompleted;
  final int pointsReward;

  const DailyRitualQuest({
    required this.id,
    required this.title,
    required this.targetCount,
    this.currentCount = 0,
    this.isCompleted = false,
    this.pointsReward = 20,
  });

  DailyRitualQuest copyWith({
    int? currentCount,
    bool? isCompleted,
  }) {
    return DailyRitualQuest(
      id: id,
      title: title,
      targetCount: targetCount,
      currentCount: currentCount ?? this.currentCount,
      isCompleted: isCompleted ?? this.isCompleted,
      pointsReward: pointsReward,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'targetCount': targetCount,
        'currentCount': currentCount,
        'isCompleted': isCompleted,
        'pointsReward': pointsReward,
      };
}

/// Guilt-free catch-up summary for casual visitors returning after an absence (P86).
class CatchUpDigest {
  final int daysAway;
  final int simulationEventsMissed;
  final String welcomeBackQuote;
  final List<String> summaryHighlights;
  final bool streakShieldApplied;

  const CatchUpDigest({
    required this.daysAway,
    required this.simulationEventsMissed,
    required this.welcomeBackQuote,
    required this.summaryHighlights,
    required this.streakShieldApplied,
  });

  Map<String, dynamic> toMap() => {
        'daysAway': daysAway,
        'simulationEventsMissed': simulationEventsMissed,
        'welcomeBackQuote': welcomeBackQuote,
        'summaryHighlights': summaryHighlights,
        'streakShieldApplied': streakShieldApplied,
      };
}

/// Goal milestone for personal growth loops (P94).
class PersonalGoalMilestone {
  final String id;
  final String title;
  final int targetValue;
  final int currentValue;
  final bool isAchieved;
  final String companionPraise;

  const PersonalGoalMilestone({
    required this.id,
    required this.title,
    required this.targetValue,
    this.currentValue = 0,
    this.isAchieved = false,
    required this.companionPraise,
  });

  PersonalGoalMilestone copyWith({
    int? currentValue,
    bool? isAchieved,
  }) {
    return PersonalGoalMilestone(
      id: id,
      title: title,
      targetValue: targetValue,
      currentValue: currentValue ?? this.currentValue,
      isAchieved: isAchieved ?? this.isAchieved,
      companionPraise: companionPraise,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'targetValue': targetValue,
        'currentValue': currentValue,
        'isAchieved': isAchieved,
        'companionPraise': companionPraise,
      };
}

/// Dual engagement retention adapter balancing daily ritualists and casual explorers (P86, P94).
class DualEngagementRetentionAdapter {
  final List<DailyRitualQuest> _quests = [];
  final List<PersonalGoalMilestone> _milestones = [];
  int streakShieldsAvailable = 1;
  int currentStreak = 0;

  DualEngagementRetentionAdapter() {
    _initializeDefaultQuests();
  }

  void _initializeDefaultQuests() {
    _quests.addAll([
      const DailyRitualQuest(
        id: 'quest_morning_checkin',
        title: 'Morning Awakening & Salutation',
        targetCount: 1,
        pointsReward: 15,
      ),
      const DailyRitualQuest(
        id: 'quest_complete_habit',
        title: 'Perform 1 Active Wellness Habit',
        targetCount: 1,
        pointsReward: 25,
      ),
      const DailyRitualQuest(
        id: 'quest_chat_dialogue',
        title: 'Share 3 Thoughts with Companion',
        targetCount: 3,
        pointsReward: 20,
      ),
    ]);
  }

  List<DailyRitualQuest> get quests => List.unmodifiable(_quests);
  List<PersonalGoalMilestone> get milestones => List.unmodifiable(_milestones);

  /// Classifies user engagement tier based on active check-in count over past two weeks (P86).
  EngagementTier classifyTier(int activeDaysInLast14Days) {
    return activeDaysInLast14Days >= 8 ? EngagementTier.dailyRitualist : EngagementTier.casualExplorer;
  }

  /// Processes user check-in, applying streak retention or guilt-free catch-up (P86, P94).
  CatchUpDigest processCheckIn({
    required DateTime now,
    required DateTime lastCheckIn,
  }) {
    final difference = now.difference(lastCheckIn);
    final daysAway = difference.inDays;

    bool shieldUsed = false;
    if (daysAway == 1) {
      currentStreak++;
    } else if (daysAway > 1) {
      if (streakShieldsAvailable > 0) {
        streakShieldsAvailable--;
        shieldUsed = true;
        currentStreak++; // Shield protected the streak!
      } else {
        currentStreak = 1;
      }
    }

    final eventsMissed = daysAway * 3;
    final highlights = [
      'Your companion tended the garden while reading novels.',
      'A seasonal breeze was recorded in your journal log.',
      'Your memory bank remained securely preserved with zero guilt penalties.',
    ];

    return CatchUpDigest(
      daysAway: daysAway,
      simulationEventsMissed: eventsMissed,
      welcomeBackQuote: daysAway > 2
          ? 'Welcome back! It is always wonderful to see you. I saved your favorite tea spot.'
          : 'Great to see you again! Let us continue our harmonious day.',
      summaryHighlights: highlights,
      streakShieldApplied: shieldUsed,
    );
  }

  bool advanceQuest(String questId, {int increment = 1}) {
    final idx = _quests.indexWhere((q) => q.id == questId);
    if (idx == -1) return false;
    final q = _quests[idx];
    final newCount = q.currentCount + increment;
    final completed = newCount >= q.targetCount;
    _quests[idx] = q.copyWith(currentCount: newCount, isCompleted: completed);
    return true;
  }

  void addMilestone(PersonalGoalMilestone milestone) {
    _milestones.removeWhere((m) => m.id == milestone.id);
    _milestones.add(milestone);
  }

  bool advanceMilestone(String milestoneId, int progress) {
    final idx = _milestones.indexWhere((m) => m.id == milestoneId);
    if (idx == -1) return false;
    final m = _milestones[idx];
    final newVal = m.currentValue + progress;
    final achieved = newVal >= m.targetValue;
    _milestones[idx] = m.copyWith(currentValue: newVal, isAchieved: achieved);
    return true;
  }

  void grantStreakShield() {
    streakShieldsAvailable++;
  }
}

// ============================================================================
// P90 — MULTI-MEDIA CONTENT CURATION HUB
// ============================================================================

/// Types of curated daily inspiration assets (P90).
enum CuratedContentType {
  dailyQuote,
  sceneArtIllustration,
  mindfulnessRitual,
  journalingPrompt;
}

/// Rich multimedia curated asset card (P90).
class CuratedContentCard {
  final String id;
  final CuratedContentType type;
  final String title;
  final String body;
  final String companionCommentary;
  final String mediaAssetPathOrUrl;
  final List<String> tags;
  final DateTime publishedDate;
  final bool isBookmarked;

  const CuratedContentCard({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.companionCommentary,
    required this.mediaAssetPathOrUrl,
    required this.tags,
    required this.publishedDate,
    this.isBookmarked = false,
  });

  CuratedContentCard copyWith({
    bool? isBookmarked,
  }) {
    return CuratedContentCard(
      id: id,
      type: type,
      title: title,
      body: body,
      companionCommentary: companionCommentary,
      mediaAssetPathOrUrl: mediaAssetPathOrUrl,
      tags: tags,
      publishedDate: publishedDate,
      isBookmarked: isBookmarked ?? this.isBookmarked,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'type': type.name,
        'title': title,
        'body': body,
        'companionCommentary': companionCommentary,
        'mediaAssetPathOrUrl': mediaAssetPathOrUrl,
        'tags': tags,
        'publishedDate': publishedDate.toIso8601String(),
        'isBookmarked': isBookmarked,
      };
}

/// Multi-media content curation hub managing quotes, artwork, and prompts (P90).
class CuratedContentHub {
  final List<CuratedContentCard> _deck = [];

  CuratedContentHub() {
    _initializeDefaultDeck();
  }

  void _initializeDefaultDeck() {
    final now = DateTime.now();
    _deck.addAll([
      CuratedContentCard(
        id: 'cur_art_01',
        type: CuratedContentType.sceneArtIllustration,
        title: 'Twilight Sakura Terrace',
        body: 'Digital impressionist illustration of cherry blossom petals swirling in the indigo dusk.',
        companionCommentary: 'Look how serene the lanterns look reflected in the garden pond!',
        mediaAssetPathOrUrl: 'assets/img/scenes/twilight_sakura.webp',
        tags: const ['art', 'twilight', 'spring', 'serene'],
        publishedDate: now,
      ),
      CuratedContentCard(
        id: 'cur_quote_01',
        type: CuratedContentType.dailyQuote,
        title: 'Words of Serenity',
        body: '"Within you there is a stillness and a sanctuary to which you can retreat at any time."',
        companionCommentary: 'Remember you always have that quiet sanctuary inside your heart.',
        mediaAssetPathOrUrl: 'assets/img/icons/quote_feather.webp',
        tags: const ['quote', 'mindfulness', 'peace'],
        publishedDate: now,
      ),
      CuratedContentCard(
        id: 'cur_ritual_01',
        type: CuratedContentType.mindfulnessRitual,
        title: '3-Minute Grounding Breath',
        body: 'Inhale for 4 counts, hold gently for 4, exhale slowly for 6. Repeat 3 times.',
        companionCommentary: 'I will breathe with you. Inhale peace... exhale tension.',
        mediaAssetPathOrUrl: 'assets/img/icons/lotus_breath.webp',
        tags: const ['ritual', 'breathing', 'wellness'],
        publishedDate: now,
      ),
      CuratedContentCard(
        id: 'cur_prompt_01',
        type: CuratedContentType.journalingPrompt,
        title: 'Reflective Canvas',
        body: 'What is one subtle kindness someone showed you this week that made you smile?',
        companionCommentary: 'Even the smallest kindnesses illuminate the whole day.',
        mediaAssetPathOrUrl: 'assets/img/icons/journal_quill.webp',
        tags: const ['prompt', 'reflection', 'gratitude'],
        publishedDate: now,
      ),
    ]);
  }

  List<CuratedContentCard> get deck => List.unmodifiable(_deck);

  List<CuratedContentCard> get bookmarkedCards =>
      _deck.where((c) => c.isBookmarked).toList();

  List<CuratedContentCard> filterByType(CuratedContentType type) =>
      _deck.where((c) => c.type == type).toList();

  List<CuratedContentCard> filterByTag(String tag) =>
      _deck.where((c) => c.tags.contains(tag)).toList();

  bool toggleBookmark(String cardId) {
    final idx = _deck.indexWhere((c) => c.id == cardId);
    if (idx == -1) return false;
    final current = _deck[idx].isBookmarked;
    _deck[idx] = _deck[idx].copyWith(isBookmarked: !current);
    return true;
  }

  void addCard(CuratedContentCard card) {
    _deck.removeWhere((c) => c.id == card.id);
    _deck.add(card);
  }
}

// ============================================================================
// CONSOLIDATED COORDINATOR (P65, P71, P72, P75, P76, P79, P81, P83, P84, P86, P87, P88, P90, P94)
// ============================================================================

/// Complete status snapshot across life simulation, retention, and content subsystems.
class LifeSimulationRetentionSnapshot {
  final DiurnalPeriod currentPeriod;
  final CompanionLifeActivity currentActivity;
  final AdaptiveSimulationEvent activeAdaptiveEvent;
  final FeatureTourProgress tourProgress;
  final int activeHomeMomentsCount;
  final int activeBannersCount;
  final int supportedCapabilitiesCount;
  final int recentAuditLogCount;
  final int activeSuggestionsCount;
  final LifestyleProfileType lifestyleProfile;
  final EngagementTier engagementTier;
  final int streakDays;
  final int bookmarkedCardsCount;

  const LifeSimulationRetentionSnapshot({
    required this.currentPeriod,
    required this.currentActivity,
    required this.activeAdaptiveEvent,
    required this.tourProgress,
    required this.activeHomeMomentsCount,
    required this.activeBannersCount,
    required this.supportedCapabilitiesCount,
    required this.recentAuditLogCount,
    required this.activeSuggestionsCount,
    required this.lifestyleProfile,
    required this.engagementTier,
    required this.streakDays,
    required this.bookmarkedCardsCount,
  });

  Map<String, dynamic> toMap() => {
        'currentPeriod': currentPeriod.name,
        'currentActivity': currentActivity.name,
        'activeAdaptiveEvent': activeAdaptiveEvent.toMap(),
        'tourCompleted': tourProgress.isAllCompleted,
        'activeHomeMomentsCount': activeHomeMomentsCount,
        'activeBannersCount': activeBannersCount,
        'supportedCapabilitiesCount': supportedCapabilitiesCount,
        'recentAuditLogCount': recentAuditLogCount,
        'activeSuggestionsCount': activeSuggestionsCount,
        'lifestyleProfile': lifestyleProfile.name,
        'engagementTier': engagementTier.name,
        'streakDays': streakDays,
        'bookmarkedCardsCount': bookmarkedCardsCount,
      };

  String toJson() => jsonEncode(toMap());
}

/// Central production coordinator orchestrating life simulation depth, adaptive events,
/// progressive onboarding storytelling, home moments, AI transparency, habit retention loops,
/// gentle nudges, lifestyle profile matching, and content curation.
class LifeSimulationRetentionCoordinator {
  static final LifeSimulationRetentionCoordinator instance =
      LifeSimulationRetentionCoordinator();

  final LifeSimulationCalendarManager calendar;
  final FeatureExplorerGuide tourGuide;
  final HomeScreenEventManager homeEvents;
  final AiCapabilityBoundsController boundsController;
  final ProactiveHabitLoopManager habitLoop;
  final TimeEngagementTriggerManager nudgeManager;
  final LifestyleProfileMatcher lifestyleMatcher;
  final DualEngagementRetentionAdapter retentionAdapter;
  final CuratedContentHub contentHub;

  LifeSimulationRetentionCoordinator({
    LifeSimulationCalendarManager? calendar,
    FeatureExplorerGuide? tourGuide,
    HomeScreenEventManager? homeEvents,
    AiCapabilityBoundsController? boundsController,
    ProactiveHabitLoopManager? habitLoop,
    TimeEngagementTriggerManager? nudgeManager,
    LifestyleProfileMatcher? lifestyleMatcher,
    DualEngagementRetentionAdapter? retentionAdapter,
    CuratedContentHub? contentHub,
  })  : calendar = calendar ?? LifeSimulationCalendarManager(),
        tourGuide = tourGuide ?? FeatureExplorerGuide(),
        homeEvents = homeEvents ?? HomeScreenEventManager(),
        boundsController = boundsController ?? AiCapabilityBoundsController(),
        habitLoop = habitLoop ?? ProactiveHabitLoopManager(),
        nudgeManager = nudgeManager ?? TimeEngagementTriggerManager(),
        lifestyleMatcher = lifestyleMatcher ?? LifestyleProfileMatcher(),
        retentionAdapter = retentionAdapter ?? DualEngagementRetentionAdapter(),
        contentHub = contentHub ?? CuratedContentHub();

  /// Generates an all-in-one daily snapshot synthesizing current state across all subsystems.
  LifeSimulationRetentionSnapshot generateDailySnapshot({
    required DateTime dateTime,
    required UserMoodState mood,
    int activeDaysInLast14Days = 10,
  }) {
    final shift = lifestyleMatcher.activeProfile.hourShift;
    final period = calendar.resolveDiurnalPeriod(dateTime, lifestyleHourShift: shift);
    final activity = calendar.getCompanionActivity(dateTime, lifestyleHourShift: shift);
    final adaptiveEvent = calendar.resolveAdaptiveEvent(
      dateTime: dateTime,
      mood: mood,
      lifestyleHourShift: shift,
    );

    final tier = retentionAdapter.classifyTier(activeDaysInLast14Days);

    return LifeSimulationRetentionSnapshot(
      currentPeriod: period,
      currentActivity: activity,
      activeAdaptiveEvent: adaptiveEvent,
      tourProgress: tourGuide.progress,
      activeHomeMomentsCount: homeEvents.activeMoments.length,
      activeBannersCount: homeEvents.activeBanners.length,
      supportedCapabilitiesCount: boundsController.supportedCapabilities.length,
      recentAuditLogCount: boundsController.auditLog.length,
      activeSuggestionsCount: habitLoop.activeSuggestions.length,
      lifestyleProfile: lifestyleMatcher.activeProfile.profileType,
      engagementTier: tier,
      streakDays: retentionAdapter.currentStreak,
      bookmarkedCardsCount: contentHub.bookmarkedCards.length,
    );
  }

  /// Resets testable state.
  void resetForTesting() {
    tourGuide.resetTour();
    homeEvents.clearAll();
    boundsController.clearAuditLog();
    habitLoop.clearSuggestions();
    nudgeManager.clearNudges();
    lifestyleMatcher.selectProfile(LifestyleProfileType.standardDay);
  }
}
