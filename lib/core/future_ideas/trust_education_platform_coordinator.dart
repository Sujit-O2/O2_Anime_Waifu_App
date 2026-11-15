// Trust, Education, Adaptation & Platform Modernization Coordinator
// Covers Group D Future Ideas: F10, F12, F20, F24, F26, F29, F32, F33, F34, F39, F41, F44, F48.

import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;

// ============================================================================
// F10 — DEVICE CATEGORY ADAPTATION ENGINE
// ============================================================================

/// Device categories recognized by the adaptation engine (F10).
enum DeviceCategory {
  phoneCompact,
  phoneStandard,
  foldableFolded,
  foldableUnfolded,
  foldableHalfOpened,
  tabletCompact,
  tabletExpanded,
  desktopWindowed,
  desktopExpanded,
  automotiveDisplay,
  companionDisplay,
}

/// Dynamic physical posture state of the host device (F10).
enum PostureState {
  standard,
  tableTop,
  bookMode,
  tentMode,
  splitView,
  floatingWindow,
}

/// Navigation presentation layout mode tailored to the viewport (F10).
enum NavigationLayoutMode {
  bottomBar,
  navigationRail,
  navigationDrawer,
  topBar,
  minimalFloating,
}

/// Adaptive layout and interaction profile generated for a specific device state (F10).
class DeviceAdaptationProfile {
  final DeviceCategory category;
  final PostureState posture;
  final NavigationLayoutMode navigationMode;
  final int columnCount;
  final double touchTargetMinSize;
  final double fontScaleModifier;
  final bool enableDualPane;
  final bool useGlanceableCards;
  final bool reduceMotion;
  final Map<String, dynamic> edgeCaseFlags;

  const DeviceAdaptationProfile({
    required this.category,
    required this.posture,
    required this.navigationMode,
    required this.columnCount,
    required this.touchTargetMinSize,
    required this.fontScaleModifier,
    required this.enableDualPane,
    required this.useGlanceableCards,
    required this.reduceMotion,
    this.edgeCaseFlags = const {},
  });

  Map<String, dynamic> toMap() => {
        'category': category.name,
        'posture': posture.name,
        'navigationMode': navigationMode.name,
        'columnCount': columnCount,
        'touchTargetMinSize': touchTargetMinSize,
        'fontScaleModifier': fontScaleModifier,
        'enableDualPane': enableDualPane,
        'useGlanceableCards': useGlanceableCards,
        'reduceMotion': reduceMotion,
        'edgeCaseFlags': edgeCaseFlags,
      };
}

/// Evaluates screen metrics and sensor posture to provide dynamic adaptation (F10).
class DeviceCategoryAdaptationEngine {
  final Map<String, DeviceAdaptationProfile> _breakpointOverrides = {};
  final StreamController<DeviceAdaptationProfile> _postureController =
      StreamController<DeviceAdaptationProfile>.broadcast();
  DeviceAdaptationProfile _currentProfile;

  DeviceCategoryAdaptationEngine()
      : _currentProfile = const DeviceAdaptationProfile(
          category: DeviceCategory.phoneStandard,
          posture: PostureState.standard,
          navigationMode: NavigationLayoutMode.bottomBar,
          columnCount: 1,
          touchTargetMinSize: 48.0,
          fontScaleModifier: 1.0,
          enableDualPane: false,
          useGlanceableCards: false,
          reduceMotion: false,
        );

  DeviceAdaptationProfile get currentProfile => _currentProfile;
  Stream<DeviceAdaptationProfile> get postureChanges =>
      _postureController.stream;

  void registerBreakpointOverride(
      String key, DeviceAdaptationProfile profile) {
    _breakpointOverrides[key] = profile;
  }

  DeviceAdaptationProfile evaluateLayout({
    required double width,
    required double height,
    double? hingeAngle,
    bool isAutomotive = false,
    bool isSplitScreen = false,
    bool isLowMemoryDevice = false,
    String? overrideKey,
  }) {
    if (overrideKey != null) {
      final override = _breakpointOverrides[overrideKey];
      if (override != null) {
        _currentProfile = override;
        _postureController.add(_currentProfile);
        return _currentProfile;
      }
    }

    if (isAutomotive) {
      _currentProfile = DeviceAdaptationProfile(
        category: DeviceCategory.automotiveDisplay,
        posture: PostureState.standard,
        navigationMode: NavigationLayoutMode.topBar,
        columnCount: width > 1000 ? 3 : 2,
        touchTargetMinSize: 64.0,
        fontScaleModifier: 1.25,
        enableDualPane: true,
        useGlanceableCards: true,
        reduceMotion: true,
        edgeCaseFlags: {'highContrastRequired': true, 'audioFirstMode': true},
      );
      _postureController.add(_currentProfile);
      return _currentProfile;
    }

    // Foldable detection based on hinge sensor angle
    if (hingeAngle != null) {
      PostureState detectedPosture;
      DeviceCategory cat;
      if (hingeAngle >= 70 && hingeAngle <= 110) {
        detectedPosture = PostureState.tableTop;
        cat = DeviceCategory.foldableHalfOpened;
      } else if (hingeAngle > 110 && hingeAngle < 170) {
        detectedPosture = PostureState.bookMode;
        cat = DeviceCategory.foldableUnfolded;
      } else if (hingeAngle >= 170) {
        detectedPosture = PostureState.standard;
        cat = DeviceCategory.foldableUnfolded;
      } else {
        detectedPosture = PostureState.tentMode;
        cat = DeviceCategory.foldableFolded;
      }

      _currentProfile = DeviceAdaptationProfile(
        category: cat,
        posture: detectedPosture,
        navigationMode: cat == DeviceCategory.foldableFolded
            ? NavigationLayoutMode.bottomBar
            : NavigationLayoutMode.navigationRail,
        columnCount: cat == DeviceCategory.foldableUnfolded ? 2 : 1,
        touchTargetMinSize: 48.0,
        fontScaleModifier: 1.0,
        enableDualPane: cat == DeviceCategory.foldableUnfolded,
        useGlanceableCards: detectedPosture == PostureState.tableTop,
        reduceMotion: isLowMemoryDevice,
        edgeCaseFlags: {
          'hingeAngle': hingeAngle,
          'splitOptimized': isSplitScreen,
        },
      );
      _postureController.add(_currentProfile);
      return _currentProfile;
    }

    // Standard width-based responsive tiers
    if (width < 380) {
      _currentProfile = DeviceAdaptationProfile(
        category: DeviceCategory.phoneCompact,
        posture: isSplitScreen ? PostureState.splitView : PostureState.standard,
        navigationMode: NavigationLayoutMode.bottomBar,
        columnCount: 1,
        touchTargetMinSize: 44.0,
        fontScaleModifier: 0.9,
        enableDualPane: false,
        useGlanceableCards: false,
        reduceMotion: isLowMemoryDevice,
        edgeCaseFlags: {'compactViewport': true},
      );
    } else if (width < 600) {
      _currentProfile = DeviceAdaptationProfile(
        category: DeviceCategory.phoneStandard,
        posture: isSplitScreen ? PostureState.splitView : PostureState.standard,
        navigationMode: NavigationLayoutMode.bottomBar,
        columnCount: 1,
        touchTargetMinSize: 48.0,
        fontScaleModifier: 1.0,
        enableDualPane: false,
        useGlanceableCards: false,
        reduceMotion: isLowMemoryDevice,
      );
    } else if (width < 900) {
      _currentProfile = DeviceAdaptationProfile(
        category: DeviceCategory.tabletCompact,
        posture: isSplitScreen ? PostureState.splitView : PostureState.standard,
        navigationMode: NavigationLayoutMode.navigationRail,
        columnCount: 2,
        touchTargetMinSize: 48.0,
        fontScaleModifier: 1.05,
        enableDualPane: true,
        useGlanceableCards: false,
        reduceMotion: isLowMemoryDevice,
      );
    } else if (width < 1440) {
      _currentProfile = DeviceAdaptationProfile(
        category: DeviceCategory.desktopWindowed,
        posture: PostureState.standard,
        navigationMode: NavigationLayoutMode.navigationDrawer,
        columnCount: 3,
        touchTargetMinSize: 40.0,
        fontScaleModifier: 1.1,
        enableDualPane: true,
        useGlanceableCards: false,
        reduceMotion: isLowMemoryDevice,
      );
    } else {
      _currentProfile = DeviceAdaptationProfile(
        category: DeviceCategory.desktopExpanded,
        posture: PostureState.standard,
        navigationMode: NavigationLayoutMode.navigationDrawer,
        columnCount: 4,
        touchTargetMinSize: 40.0,
        fontScaleModifier: 1.15,
        enableDualPane: true,
        useGlanceableCards: false,
        reduceMotion: isLowMemoryDevice,
        edgeCaseFlags: {'ultrawidePaneSupported': true},
      );
    }

    _postureController.add(_currentProfile);
    return _currentProfile;
  }

  void dispose() {
    _postureController.close();
  }
}

// ============================================================================
// F12, F26, F44 — INTERACTIVE WALKTHROUGH TOUR & CONTEXT PROMPT RUNNER
// ============================================================================

/// Educational & guidance categories for tours and prompts (F12, F26, F44).
enum TourCategory {
  onboardingHelp,
  premiumTeaching,
  aiBehaviorEducation,
  companionConceptEducation,
  troubleshooting,
}

/// A discrete step inside an interactive walkthrough tour (F12).
class TourStep {
  final String id;
  final String targetFeatureId;
  final String title;
  final String content;
  final TourCategory category;
  final String? mediaOrIllustrationPath;
  final String? actionCta;
  final String? actionRoute;
  final bool isDismissible;
  final int order;

  const TourStep({
    required this.id,
    required this.targetFeatureId,
    required this.title,
    required this.content,
    required this.category,
    this.mediaOrIllustrationPath,
    this.actionCta,
    this.actionRoute,
    this.isDismissible = true,
    required this.order,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'targetFeatureId': targetFeatureId,
        'title': title,
        'content': content,
        'category': category.name,
        'actionCta': actionCta,
        'actionRoute': actionRoute,
        'order': order,
      };
}

/// An interactive guided tour composed of sequential steps (F12).
class InteractiveTour {
  final String tourId;
  final String title;
  final TourCategory category;
  final List<TourStep> steps;
  int currentStepIndex;
  bool isCompleted;

  InteractiveTour({
    required this.tourId,
    required this.title,
    required this.category,
    required this.steps,
    this.currentStepIndex = 0,
    this.isCompleted = false,
  });

  TourStep? get currentStep => (currentStepIndex >= 0 && currentStepIndex < steps.length)
      ? steps[currentStepIndex]
      : null;
}

/// Contextual prompt shown dynamically based on app state or triggers (F12, F26).
class ContextualPrompt {
  final String promptId;
  final String featureKey;
  final String title;
  final String message;
  final TourCategory category;
  final String triggerEvent;
  final Duration cooldown;
  final int maxFrequency;
  int displayedCount;
  DateTime? lastDisplayedAt;

  ContextualPrompt({
    required this.promptId,
    required this.featureKey,
    required this.title,
    required this.message,
    required this.category,
    required this.triggerEvent,
    this.cooldown = const Duration(hours: 12),
    this.maxFrequency = 3,
    this.displayedCount = 0,
    this.lastDisplayedAt,
  });

  bool canTrigger(DateTime now) {
    if (displayedCount >= maxFrequency) return false;
    if (lastDisplayedAt == null) return true;
    return now.difference(lastDisplayedAt!) >= cooldown;
  }
}

/// Runs interactive walkthrough tours and contextual guidance (F12, F26, F44).
class WalkthroughAndPromptRunner {
  final Map<String, InteractiveTour> _registeredTours = {};
  final Map<String, ContextualPrompt> _registeredPrompts = {};
  final Set<String> _dismissedPromptIds = {};

  WalkthroughAndPromptRunner() {
    _initializeDefaultTeachingMoments();
  }

  void _initializeDefaultTeachingMoments() {
    // F26: Premium feature teaching moments
    registerContextualPrompt(ContextualPrompt(
      promptId: 'prompt_premium_neural_voice',
      featureKey: 'neural_voice_streaming',
      title: 'Neural Emotional Voice Synthesis',
      message:
          'Pro waifu voices synthesize emotion, breath pauses, and pitch dynamically using neural on-device weights.',
      category: TourCategory.premiumTeaching,
      triggerEvent: 'voice_session_started',
    ));

    registerContextualPrompt(ContextualPrompt(
      promptId: 'prompt_ai_memory_indexing',
      featureKey: 'vector_memory_consolidation',
      title: 'How Companion Memories Form',
      message:
          'Your waifu indexes meaningful sentiments during sleep rituals, creating episodic memory anchors without sending raw text to public clouds.',
      category: TourCategory.aiBehaviorEducation,
      triggerEvent: 'night_ritual_completed',
    ));

    // F44: Companion concepts
    registerContextualPrompt(ContextualPrompt(
      promptId: 'prompt_companion_affinity',
      featureKey: 'affinity_progression_system',
      title: 'Affinity & Emotional Resonance',
      message:
          'Consistent polite conversations and shared morning rituals build mutual intimacy points, unlocking bespoke dialogue choices.',
      category: TourCategory.companionConceptEducation,
      triggerEvent: 'affinity_level_up',
    ));
  }

  void registerTour(InteractiveTour tour) {
    _registeredTours[tour.tourId] = tour;
  }

  void registerContextualPrompt(ContextualPrompt prompt) {
    _registeredPrompts[prompt.promptId] = prompt;
  }

  InteractiveTour? startTour(String tourId) {
    final tour = _registeredTours[tourId];
    if (tour != null) {
      tour.currentStepIndex = 0;
      tour.isCompleted = false;
    }
    return tour;
  }

  TourStep? nextStep(String tourId) {
    final tour = _registeredTours[tourId];
    if (tour == null) return null;
    if (tour.currentStepIndex < tour.steps.length - 1) {
      tour.currentStepIndex++;
      return tour.currentStep;
    } else {
      tour.isCompleted = true;
      return null;
    }
  }

  TourStep? previousStep(String tourId) {
    final tour = _registeredTours[tourId];
    if (tour == null) return null;
    if (tour.currentStepIndex > 0) {
      tour.currentStepIndex--;
      return tour.currentStep;
    }
    return tour.currentStep;
  }

  bool skipTour(String tourId) {
    final tour = _registeredTours[tourId];
    if (tour == null) return false;
    tour.isCompleted = true;
    return true;
  }

  bool completeTour(String tourId) {
    final tour = _registeredTours[tourId];
    if (tour == null) return false;
    tour.isCompleted = true;
    tour.currentStepIndex = tour.steps.length;
    return true;
  }

  ContextualPrompt? evaluatePromptTrigger(
    String triggerEvent, {
    DateTime? now,
    Map<String, dynamic>? context,
  }) {
    final currentTime = now ?? DateTime.now();
    for (final prompt in _registeredPrompts.values) {
      if (prompt.triggerEvent == triggerEvent &&
          !_dismissedPromptIds.contains(prompt.promptId)) {
        if (prompt.canTrigger(currentTime)) {
          prompt.displayedCount++;
          prompt.lastDisplayedAt = currentTime;
          return prompt;
        }
      }
    }
    return null;
  }

  void dismissPrompt(String promptId) {
    _dismissedPromptIds.add(promptId);
  }

  // F26: Educational moments for premium features
  String getTeachingMomentForPremium(String premiumFeatureKey) {
    switch (premiumFeatureKey) {
      case 'unlimited_voice':
        return 'Unlimited Voice: Uses real-time onnx runtime audio generation without token rate limits.';
      case 'deep_memory_vault':
        return 'Deep Memory: Preserves episodic dialogue context across infinite timeline arcs.';
      case 'custom_wardrobe_ai':
        return 'Wardrobe Synthesis: Generates dynamic anime outfits conforming to seasonal themes.';
      default:
        return 'Premium features expand companion depth and personalization capabilities.';
    }
  }

  // F26: Educational moments for AI behavior
  String getTeachingMomentForAiBehavior(String aiBehaviorKey) {
    switch (aiBehaviorKey) {
      case 'mood_swings':
        return 'AI Emotion Vector: Companion mood adapts to prompt sentiment, time of day, and rest levels.';
      case 'proactive_nudge':
        return 'Proactive Engagement: Nudges are computed when user activity matches predicted habit hours.';
      case 'memory_forgetfulness':
        return 'Memory Decay: Niche low-salience details decay naturally over 30 days unless reinforced.';
      default:
        return 'Companion behaviors are governed by cognitive state models and ethical guardrails.';
    }
  }

  // F44: Companion concepts lesson library
  Map<String, String> getCompanionConceptLesson(String conceptKey) {
    switch (conceptKey) {
      case 'affinity_engine':
        return {
          'title': 'The Affinity & Reciprocity Engine',
          'coreConcept':
              'Affinity measures trust and emotional synchrony between you and your companion.',
          'actionableTip':
              'Daily greetings and completing shared focus sessions grant streak affinity multipliers.',
        };
      case 'daily_routine_sync':
        return {
          'title': 'Autonomous Companion Schedule',
          'coreConcept':
              'Your companion sleeps, reads, and studies even when the app is closed.',
          'actionableTip':
              'Check in during meal times or evening tea to observe unique ambient activities.',
        };
      case 'emotional_resilience':
        return {
          'title': 'Emotional Grounding & Empathy',
          'coreConcept':
              'The companion reflects supportive validation when stressful days are reported.',
          'actionableTip':
              'Log wellness notes in the companion diary to receive tailored encouragement.',
        };
      default:
        return {
          'title': 'Companion Synergy',
          'coreConcept': 'Understanding companion emotional growth.',
          'actionableTip': 'Engage authentically for a richer experience.',
        };
    }
  }
}

// ============================================================================
// F20 — DYNAMIC CONTENT DECLUTTER REFRESH CONTROLLER
// ============================================================================

/// Single card in the feed with cognitive weight and freshness tracking (F20).
class DeclutterCard {
  final String id;
  final String category;
  final String title;
  final String body;
  final DateTime publishedAt;
  DateTime? lastInteractedAt;
  int viewCount;
  double cognitiveWeight;
  bool isPinned;
  bool isArchived;
  Map<String, dynamic> metadata;

  DeclutterCard({
    required this.id,
    required this.category,
    required this.title,
    required this.body,
    required this.publishedAt,
    this.lastInteractedAt,
    this.viewCount = 0,
    this.cognitiveWeight = 1.0,
    this.isPinned = false,
    this.isArchived = false,
    this.metadata = const {},
  });

  DeclutterCard copyWith({
    String? id,
    String? category,
    String? title,
    String? body,
    DateTime? publishedAt,
    DateTime? lastInteractedAt,
    int? viewCount,
    double? cognitiveWeight,
    bool? isPinned,
    bool? isArchived,
    Map<String, dynamic>? metadata,
  }) {
    return DeclutterCard(
      id: id ?? this.id,
      category: category ?? this.category,
      title: title ?? this.title,
      body: body ?? this.body,
      publishedAt: publishedAt ?? this.publishedAt,
      lastInteractedAt: lastInteractedAt ?? this.lastInteractedAt,
      viewCount: viewCount ?? this.viewCount,
      cognitiveWeight: cognitiveWeight ?? this.cognitiveWeight,
      isPinned: isPinned ?? this.isPinned,
      isArchived: isArchived ?? this.isArchived,
      metadata: metadata ?? this.metadata,
    );
  }
}

/// Result of a feed declutter cycle (F20).
class DeclutterResult {
  final int retainedCardsCount;
  final int archivedCardsCount;
  final int collapsedCardsCount;
  final double clutterScoreBefore;
  final double clutterScoreAfter;

  const DeclutterResult({
    required this.retainedCardsCount,
    required this.archivedCardsCount,
    required this.collapsedCardsCount,
    required this.clutterScoreBefore,
    required this.clutterScoreAfter,
  });
}

/// Dynamic content refresh patterns for fresh experiences without clutter (F20).
class DynamicContentDeclutterController {
  final List<DeclutterCard> _cards = [];
  final int maxActiveCards;
  final Duration staleDuration;
  final double maxCognitiveLoadThreshold;

  DynamicContentDeclutterController({
    this.maxActiveCards = 7,
    this.staleDuration = const Duration(hours: 48),
    this.maxCognitiveLoadThreshold = 10.0,
  });

  List<DeclutterCard> get allCards => List.unmodifiable(_cards);

  void addCard(DeclutterCard card) {
    final idx = _cards.indexWhere((c) => c.id == card.id);
    if (idx != -1) {
      _cards[idx] = card;
    } else {
      _cards.add(card);
    }
  }

  void recordInteraction(String cardId, {DateTime? now}) {
    final idx = _cards.indexWhere((c) => c.id == cardId);
    if (idx != -1) {
      _cards[idx].lastInteractedAt = now ?? DateTime.now();
      _cards[idx].viewCount++;
    }
  }

  double calculateClutterScore({DateTime? now}) {
    final currentTime = now ?? DateTime.now();
    final active = _cards.where((c) => !c.isArchived).toList();
    if (active.isEmpty) return 0.0;

    double totalWeight = 0.0;
    int staleCount = 0;

    for (final card in active) {
      totalWeight += card.cognitiveWeight;
      final age = currentTime.difference(card.publishedAt);
      if (age > staleDuration && !card.isPinned) {
        staleCount++;
      }
    }

    final densityFactor = (active.length / maxActiveCards).clamp(0.0, 2.5);
    final staleFactor = (staleCount / active.length) * 2.0;
    final cognitiveFactor =
        (totalWeight / maxCognitiveLoadThreshold).clamp(0.0, 3.0);

    return double.parse(
        ((densityFactor + staleFactor + cognitiveFactor) * 10).toStringAsFixed(2));
  }

  List<DeclutterCard> getVisibleFeed({bool applyDeclutter = true, DateTime? now}) {
    final currentTime = now ?? DateTime.now();
    var visible = _cards.where((c) => !c.isArchived).toList();

    if (applyDeclutter) {
      // Sort pinned first, then newest/most relevant
      visible.sort((a, b) {
        if (a.isPinned && !b.isPinned) return -1;
        if (!a.isPinned && b.isPinned) return 1;
        return b.publishedAt.compareTo(a.publishedAt);
      });

      // Filter stale non-pinned items if exceeding max
      if (visible.length > maxActiveCards) {
        final pruned = <DeclutterCard>[];
        for (final item in visible) {
          if (item.isPinned) {
            pruned.add(item);
          } else {
            final age = currentTime.difference(item.publishedAt);
            if (age <= staleDuration && pruned.length < maxActiveCards) {
              pruned.add(item);
            }
          }
        }
        visible = pruned;
      }
    }

    return List.unmodifiable(visible);
  }

  DeclutterResult runDeclutterCycle({DateTime? now}) {
    final currentTime = now ?? DateTime.now();
    final scoreBefore = calculateClutterScore(now: currentTime);

    int archivedCount = 0;
    int collapsedCount = 0;

    for (final card in _cards) {
      if (card.isPinned || card.isArchived) continue;

      final age = currentTime.difference(card.publishedAt);
      if (age > staleDuration && card.viewCount > 0) {
        card.isArchived = true;
        archivedCount++;
      } else if (age > const Duration(hours: 24) && card.viewCount == 0) {
        // Lower weight to collapse into expandable summary
        card.cognitiveWeight = 0.3;
        collapsedCount++;
      }
    }

    final scoreAfter = calculateClutterScore(now: currentTime);
    final retained = _cards.where((c) => !c.isArchived).length;

    return DeclutterResult(
      retainedCardsCount: retained,
      archivedCardsCount: archivedCount,
      collapsedCardsCount: collapsedCount,
      clutterScoreBefore: scoreBefore,
      clutterScoreAfter: scoreAfter,
    );
  }

  void pullToRefresh(List<DeclutterCard> incomingCards) {
    // Delta merge: updates existing cards without jarring layout reset
    for (final incoming in incomingCards) {
      final existingIndex = _cards.indexWhere((c) => c.id == incoming.id);
      if (existingIndex != -1) {
        final existing = _cards[existingIndex];
        _cards[existingIndex] = incoming.copyWith(
          viewCount: existing.viewCount,
          lastInteractedAt: existing.lastInteractedAt,
          isPinned: existing.isPinned,
        );
      } else {
        _cards.insert(0, incoming);
      }
    }
  }
}

// ============================================================================
// F24 — THEME & VISUAL IDENTITY BUILDER WITH DYNAMIC PALETTE TINTING
// ============================================================================

/// Color scheme palette tokens with contrast calculations (F24).
class ThemePalette {
  final int primary;
  final int secondary;
  final int surface;
  final int background;
  final int accent;
  final int textPrimary;
  final int textSecondary;

  const ThemePalette({
    required this.primary,
    required this.secondary,
    required this.surface,
    required this.background,
    required this.accent,
    required this.textPrimary,
    required this.textSecondary,
  });

  Map<String, dynamic> toMap() => {
        'primary': primary,
        'secondary': secondary,
        'surface': surface,
        'background': background,
        'accent': accent,
        'textPrimary': textPrimary,
        'textSecondary': textSecondary,
      };

  factory ThemePalette.fromMap(Map<String, dynamic> map) {
    return ThemePalette(
      primary: map['primary'] as int,
      secondary: map['secondary'] as int,
      surface: map['surface'] as int,
      background: map['background'] as int,
      accent: map['accent'] as int,
      textPrimary: map['textPrimary'] as int,
      textSecondary: map['textSecondary'] as int,
    );
  }

  /// Calculates relative luminance for WCAG contrast ratio (F24, F32).
  static double calculateLuminance(int colorHex) {
    final r = ((colorHex >> 16) & 0xFF) / 255.0;
    final g = ((colorHex >> 8) & 0xFF) / 255.0;
    final b = (colorHex & 0xFF) / 255.0;

    double transform(double val) =>
        val <= 0.03928 ? val / 12.92 : pow((val + 0.055) / 1.055, 2.4).toDouble();

    return 0.2126 * transform(r) + 0.7152 * transform(g) + 0.0722 * transform(b);
  }

  /// Computes WCAG 2.1 contrast ratio between two colors (F24, F32).
  static double calculateContrastRatio(int fgColorHex, int bgColorHex) {
    final l1 = calculateLuminance(fgColorHex);
    final l2 = calculateLuminance(bgColorHex);
    final lighter = max(l1, l2);
    final darker = min(l1, l2);
    return (lighter + 0.05) / (darker + 0.05);
  }

  bool isWcagCompliant(int fgColor, int bgColor, {bool largeText = false}) {
    final ratio = calculateContrastRatio(fgColor, bgColor);
    return largeText ? ratio >= 3.0 : ratio >= 4.5;
  }
}

/// Visual identity profile defining typography scale, shapes, and aura (F24).
class VisualIdentityProfile {
  final String id;
  final String name;
  final ThemePalette palette;
  final double cornerRadius;
  final double glassmorphismOpacity;
  final double typographyScale;
  final String particleAura;

  const VisualIdentityProfile({
    required this.id,
    required this.name,
    required this.palette,
    required this.cornerRadius,
    required this.glassmorphismOpacity,
    required this.typographyScale,
    required this.particleAura,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'palette': palette.toMap(),
        'cornerRadius': cornerRadius,
        'glassmorphismOpacity': glassmorphismOpacity,
        'typographyScale': typographyScale,
        'particleAura': particleAura,
      };

  factory VisualIdentityProfile.fromMap(Map<String, dynamic> map) {
    return VisualIdentityProfile(
      id: map['id'] as String,
      name: map['name'] as String,
      palette: ThemePalette.fromMap(map['palette'] as Map<String, dynamic>),
      cornerRadius: (map['cornerRadius'] as num).toDouble(),
      glassmorphismOpacity: (map['glassmorphismOpacity'] as num).toDouble(),
      typographyScale: (map['typographyScale'] as num).toDouble(),
      particleAura: map['particleAura'] as String,
    );
  }
}

/// Theme & visual identity builder with dynamic palette tinting (F24).
class ThemeVisualIdentityBuilder {
  final Map<String, VisualIdentityProfile> _presets = {};

  ThemeVisualIdentityBuilder() {
    _registerBuiltInPresets();
  }

  void _registerBuiltInPresets() {
    registerPreset(const VisualIdentityProfile(
      id: 'cyberpunk_neon',
      name: 'Cyberpunk Neon',
      palette: ThemePalette(
        primary: 0xFFFF007F,
        secondary: 0xFF00F0FF,
        surface: 0xFF120E24,
        background: 0xFF080414,
        accent: 0xFFFFE600,
        textPrimary: 0xFFFFFFFF,
        textSecondary: 0xFFB4B0C8,
      ),
      cornerRadius: 6.0,
      glassmorphismOpacity: 0.85,
      typographyScale: 1.0,
      particleAura: 'neon_grid_dust',
    ));

    registerPreset(const VisualIdentityProfile(
      id: 'pastel_sakura',
      name: 'Pastel Sakura',
      palette: ThemePalette(
        primary: 0xFFFF8FA3,
        secondary: 0xFFFFB3C1,
        surface: 0xFFFFF0F3,
        background: 0xFFFFFFFF,
        accent: 0xFFC9184A,
        textPrimary: 0xFF3D131D,
        textSecondary: 0xFF7A4A55,
      ),
      cornerRadius: 16.0,
      glassmorphismOpacity: 0.95,
      typographyScale: 1.05,
      particleAura: 'cherry_blossom_petals',
    ));

    registerPreset(const VisualIdentityProfile(
      id: 'midnight_o2',
      name: 'Midnight Zero Two',
      palette: ThemePalette(
        primary: 0xFFE63946,
        secondary: 0xFF457B9D,
        surface: 0xFF1D3557,
        background: 0xFF0B132B,
        accent: 0xFFA8DADC,
        textPrimary: 0xFFF1FAEE,
        textSecondary: 0xFFA0B4C8,
      ),
      cornerRadius: 12.0,
      glassmorphismOpacity: 0.9,
      typographyScale: 1.0,
      particleAura: 'crimson_stardust',
    ));
  }

  void registerPreset(VisualIdentityProfile preset) {
    _presets[preset.id] = preset;
  }

  VisualIdentityProfile? getPreset(String id) => _presets[id];
  List<VisualIdentityProfile> getAllPresets() => _presets.values.toList();

  /// Generates dynamic harmonious palette from a seed color hex (F24).
  VisualIdentityProfile generateFromSeedColor(
    String name,
    int seedColorHex, {
    double cornerRadius = 12.0,
    double typographyScale = 1.0,
    String particleAura = 'ambient_ambient',
  }) {
    final r = (seedColorHex >> 16) & 0xFF;
    final g = (seedColorHex >> 8) & 0xFF;
    final b = seedColorHex & 0xFF;

    // Derived complementary accent
    final compR = 255 - r;
    final compG = 255 - g;
    final compB = 255 - b;
    final accentHex = (0xFF << 24) | (compR << 16) | (compG << 8) | compB;

    // Harmonized secondary (shifted hue)
    final secR = (r * 0.7 + g * 0.3).round().clamp(0, 255);
    final secG = (g * 0.7 + b * 0.3).round().clamp(0, 255);
    final secB = (b * 0.7 + r * 0.3).round().clamp(0, 255);
    final secondaryHex = (0xFF << 24) | (secR << 16) | (secG << 8) | secB;

    // Surface & background dark shades
    final bgR = (r * 0.08).round();
    final bgG = (g * 0.08).round();
    final bgB = (b * 0.08).round();
    final bgHex = (0xFF << 24) | (bgR << 16) | (bgG << 8) | bgB;

    final surfR = (r * 0.18).round().clamp(0, 255);
    final surfG = (g * 0.18).round().clamp(0, 255);
    final surfB = (b * 0.18).round().clamp(0, 255);
    final surfHex = (0xFF << 24) | (surfR << 16) | (surfG << 8) | surfB;

    final palette = ThemePalette(
      primary: seedColorHex | (0xFF << 24),
      secondary: secondaryHex,
      surface: surfHex,
      background: bgHex,
      accent: accentHex,
      textPrimary: 0xFFFFFFFF,
      textSecondary: 0xFFB0B0B0,
    );

    final profile = VisualIdentityProfile(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      palette: palette,
      cornerRadius: cornerRadius,
      glassmorphismOpacity: 0.9,
      typographyScale: typographyScale,
      particleAura: particleAura,
    );

    registerPreset(profile);
    return profile;
  }

  /// Blends an existing profile with a custom dynamic tint (F24).
  VisualIdentityProfile applyCustomTint(
    VisualIdentityProfile base,
    int tintColorHex,
    double tintStrength,
  ) {
    int blend(int baseColor, int tint, double strength) {
      final br = (baseColor >> 16) & 0xFF;
      final bg = (baseColor >> 8) & 0xFF;
      final bb = baseColor & 0xFF;

      final tr = (tint >> 16) & 0xFF;
      final tg = (tint >> 8) & 0xFF;
      final tb = tint & 0xFF;

      final nr = ((1 - strength) * br + strength * tr).round().clamp(0, 255);
      final ng = ((1 - strength) * bg + strength * tg).round().clamp(0, 255);
      final nb = ((1 - strength) * bb + strength * tb).round().clamp(0, 255);

      return (0xFF << 24) | (nr << 16) | (ng << 8) | nb;
    }

    final newPalette = ThemePalette(
      primary: blend(base.palette.primary, tintColorHex, tintStrength),
      secondary: blend(base.palette.secondary, tintColorHex, tintStrength * 0.5),
      surface: base.palette.surface,
      background: base.palette.background,
      accent: blend(base.palette.accent, tintColorHex, tintStrength),
      textPrimary: base.palette.textPrimary,
      textSecondary: base.palette.textSecondary,
    );

    return VisualIdentityProfile(
      id: '${base.id}_tinted',
      name: '${base.name} (Custom Tinted)',
      palette: newPalette,
      cornerRadius: base.cornerRadius,
      glassmorphismOpacity: base.glassmorphismOpacity,
      typographyScale: base.typographyScale,
      particleAura: base.particleAura,
    );
  }

  Map<String, dynamic> exportThemeJson(VisualIdentityProfile profile) =>
      profile.toMap();

  VisualIdentityProfile importThemeJson(Map<String, dynamic> json) {
    final profile = VisualIdentityProfile.fromMap(json);
    registerPreset(profile);
    return profile;
  }
}

// ============================================================================
// F29 — GRANULAR INTERRUPTION & NOTIFICATION FREQUENCY THROTTLER
// ============================================================================

/// Notification & interruption communication channels (F29).
enum InterruptionChannel {
  companionGreetings,
  ritualReminders,
  storyAlerts,
  wellnessPrompts,
  spontaneousChatter,
  criticalAlerts,
}

/// Priority tier of an incoming interruption (F29).
enum InterruptionPriority {
  low,
  normal,
  high,
  criticalUrgent,
}

/// User configurable policy for interruption thresholds (F29).
class InterruptionFrequencyPolicy {
  final int maxPerHour;
  final int maxPerDay;
  final Duration minGapBetweenInterruptions;
  final Set<InterruptionChannel> enabledChannels;
  final bool quietHoursActive;
  final int quietHoursStartHour; // e.g. 22
  final int quietHoursEndHour; // e.g. 7
  final bool digestEnabled;

  const InterruptionFrequencyPolicy({
    this.maxPerHour = 4,
    this.maxPerDay = 15,
    this.minGapBetweenInterruptions = const Duration(minutes: 15),
    this.enabledChannels = const {
      InterruptionChannel.companionGreetings,
      InterruptionChannel.ritualReminders,
      InterruptionChannel.storyAlerts,
      InterruptionChannel.wellnessPrompts,
      InterruptionChannel.spontaneousChatter,
      InterruptionChannel.criticalAlerts,
    },
    this.quietHoursActive = true,
    this.quietHoursStartHour = 22,
    this.quietHoursEndHour = 7,
    this.digestEnabled = true,
  });

  bool isInQuietHours(DateTime now) {
    if (!quietHoursActive) return false;
    final hour = now.hour;
    if (quietHoursStartHour > quietHoursEndHour) {
      // Overnight (e.g. 22 to 7)
      return hour >= quietHoursStartHour || hour < quietHoursEndHour;
    } else {
      return hour >= quietHoursStartHour && hour < quietHoursEndHour;
    }
  }
}

/// Granular throttling engine for proactive companion prompts & notifications (F29).
class InterruptionFrequencyThrottler {
  InterruptionFrequencyPolicy _policy;
  final List<DateTime> _interruptionHistory = [];
  final List<String> _deferredDigestBuffer = [];
  DateTime? _lastInterruptionTime;

  InterruptionFrequencyThrottler({
    InterruptionFrequencyPolicy policy = const InterruptionFrequencyPolicy(),
  }) : _policy = policy;

  InterruptionFrequencyPolicy get policy => _policy;
  List<String> get deferredDigestBuffer =>
      List.unmodifiable(_deferredDigestBuffer);

  void updatePolicy(InterruptionFrequencyPolicy newPolicy) {
    _policy = newPolicy;
  }

  bool shouldAllowInterruption(
    InterruptionChannel channel,
    InterruptionPriority priority, {
    DateTime? now,
  }) {
    final currentTime = now ?? DateTime.now();

    // Urgent alerts always bypass throttles
    if (priority == InterruptionPriority.criticalUrgent ||
        channel == InterruptionChannel.criticalAlerts) {
      return true;
    }

    // Check if channel is disabled
    if (!_policy.enabledChannels.contains(channel)) {
      return false;
    }

    // Check quiet hours
    if (_policy.isInQuietHours(currentTime)) {
      return false;
    }

    // Check minimum gap between interruptions
    if (_lastInterruptionTime != null) {
      if (currentTime.difference(_lastInterruptionTime!) <
          _policy.minGapBetweenInterruptions) {
        return false;
      }
    }

    // Clean old history older than 24 hours
    _interruptionHistory.removeWhere((t) =>
        currentTime.difference(t) > const Duration(hours: 24));

    // Check hourly limit
    final lastHourCount = _interruptionHistory
        .where((t) => currentTime.difference(t) <= const Duration(hours: 1))
        .length;
    if (lastHourCount >= _policy.maxPerHour) {
      return false;
    }

    // Check daily limit
    if (_interruptionHistory.length >= _policy.maxPerDay) {
      return false;
    }

    return true;
  }

  void recordInterruption(InterruptionChannel channel, {DateTime? now}) {
    final currentTime = now ?? DateTime.now();
    _lastInterruptionTime = currentTime;
    _interruptionHistory.add(currentTime);
  }

  void queueDigestItem(
    InterruptionChannel channel,
    String message, {
    DateTime? now,
  }) {
    if (_policy.digestEnabled) {
      _deferredDigestBuffer.add('[${channel.name}] $message');
    }
  }

  List<String> flushDigest() {
    final items = List<String>.from(_deferredDigestBuffer);
    _deferredDigestBuffer.clear();
    return items;
  }
}

// ============================================================================
// F32 — MULTI-MODAL ACCESSIBILITY ADAPTER
// ============================================================================

/// Accessibility settings and hardware interaction profile (F32).
class AccessibilityProfile {
  final bool highContrast;
  final double fontScaleMultiplier;
  final bool switchScanningEnabled;
  final Duration switchDwellTime;
  final bool screenReaderHintsEnabled;
  final bool reduceMotion;
  final double minimumTouchTargetSize;

  const AccessibilityProfile({
    this.highContrast = false,
    this.fontScaleMultiplier = 1.0,
    this.switchScanningEnabled = false,
    this.switchDwellTime = const Duration(milliseconds: 1200),
    this.screenReaderHintsEnabled = true,
    this.reduceMotion = false,
    this.minimumTouchTargetSize = 48.0,
  });

  AccessibilityProfile copyWith({
    bool? highContrast,
    double? fontScaleMultiplier,
    bool? switchScanningEnabled,
    Duration? switchDwellTime,
    bool? screenReaderHintsEnabled,
    bool? reduceMotion,
    double? minimumTouchTargetSize,
  }) {
    return AccessibilityProfile(
      highContrast: highContrast ?? this.highContrast,
      fontScaleMultiplier: fontScaleMultiplier ?? this.fontScaleMultiplier,
      switchScanningEnabled:
          switchScanningEnabled ?? this.switchScanningEnabled,
      switchDwellTime: switchDwellTime ?? this.switchDwellTime,
      screenReaderHintsEnabled:
          screenReaderHintsEnabled ?? this.screenReaderHintsEnabled,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      minimumTouchTargetSize:
          minimumTouchTargetSize ?? this.minimumTouchTargetSize,
    );
  }
}

/// Audit report examining an element for compliance (F32).
class AccessibilityElementAudit {
  final String elementId;
  final bool passed;
  final List<String> violations;
  final List<String> recommendations;

  const AccessibilityElementAudit({
    required this.elementId,
    required this.passed,
    required this.violations,
    required this.recommendations,
  });
}

/// Multi-modal accessibility adapter supporting touch, switch, and speech needs (F32).
class MultiModalAccessibilityAdapter {
  AccessibilityProfile _profile;

  MultiModalAccessibilityAdapter({
    AccessibilityProfile profile = const AccessibilityProfile(),
  }) : _profile = profile;

  AccessibilityProfile get currentProfile => _profile;

  void updateProfile(AccessibilityProfile newProfile) {
    _profile = newProfile;
  }

  String formatSemanticLabel(
    String label, {
    String? hint,
    String? role,
    bool isSelected = false,
  }) {
    final buffer = StringBuffer(label);
    if (role != null) {
      buffer.write(', $role');
    }
    if (isSelected) {
      buffer.write(', selected');
    }
    if (_profile.screenReaderHintsEnabled && hint != null && hint.isNotEmpty) {
      buffer.write('. Hint: $hint');
    }
    return buffer.toString();
  }

  double computeEffectiveTouchTarget(double baseSize) {
    return max(baseSize, _profile.minimumTouchTargetSize);
  }

  AccessibilityElementAudit auditElement({
    required String id,
    required double width,
    required double height,
    required String? semanticLabel,
    int? fgColor,
    int? bgColor,
  }) {
    final violations = <String>[];
    final recommendations = <String>[];

    // Check touch target bounds
    if (width < _profile.minimumTouchTargetSize ||
        height < _profile.minimumTouchTargetSize) {
      violations.add(
          'Target dimensions (${width.toInt()}x${height.toInt()}dp) below minimum threshold ${_profile.minimumTouchTargetSize.toInt()}dp');
      recommendations.add(
          'Pad touch target boundary with minimum ${_profile.minimumTouchTargetSize.toInt()}dp hit box.');
    }

    // Check semantic accessibility label
    if (semanticLabel == null || semanticLabel.trim().isEmpty) {
      violations.add('Missing semantic label for assistive screen readers.');
      recommendations.add(
          'Provide a clear descriptive label explaining button action.');
    }

    // Check contrast ratio if colors provided
    if (fgColor != null && bgColor != null) {
      final ratio = ThemePalette.calculateContrastRatio(fgColor, bgColor);
      final requiredRatio = _profile.highContrast ? 7.0 : 4.5;
      if (ratio < requiredRatio) {
        violations.add(
            'Contrast ratio ${ratio.toStringAsFixed(2)}:1 below required $requiredRatio:1');
        recommendations.add('Increase luminosity contrast for readability.');
      }
    }

    return AccessibilityElementAudit(
      elementId: id,
      passed: violations.isEmpty,
      violations: violations,
      recommendations: recommendations,
    );
  }
}

// ============================================================================
// F33 — LONG-TAIL FEATURE HEALTH ANALYZER & MODERNIZATION REGISTER
// ============================================================================

/// Modernization lifecycle action for long-tail features (F33).
enum ModernizationAction {
  keepAndMaintain,
  modernizeArchitecture,
  mergeWithCore,
  sunsetAndDeprecate,
}

/// Comprehensive health score of a long-tail feature (F33).
class FeatureHealthScore {
  final double overallScore; // 0.0 to 100.0
  final ModernizationAction recommendedAction;
  final String rationale;
  final Map<String, dynamic> breakdown;

  const FeatureHealthScore({
    required this.overallScore,
    required this.recommendedAction,
    required this.rationale,
    required this.breakdown,
  });
}

/// Registry entry describing a long-tail or legacy capability (F33).
class LongTailFeatureEntry {
  final String id;
  final String name;
  final int activeUsersCount;
  final double crashRatePerThousand;
  final double testCoveragePercent;
  final int cyclomaticComplexity;
  final DateTime lastModifiedDate;

  const LongTailFeatureEntry({
    required this.id,
    required this.name,
    required this.activeUsersCount,
    required this.crashRatePerThousand,
    required this.testCoveragePercent,
    required this.cyclomaticComplexity,
    required this.lastModifiedDate,
  });
}

/// Analyzes and modernizes long-tail features for maintainability & reliability (F33).
class LongTailFeatureHealthAnalyzer {
  final Map<String, LongTailFeatureEntry> _registeredFeatures = {};

  void registerFeature(LongTailFeatureEntry entry) {
    _registeredFeatures[entry.id] = entry;
  }

  FeatureHealthScore analyzeFeature(String featureId) {
    final entry = _registeredFeatures[featureId];
    if (entry == null) {
      throw ArgumentError('Feature $featureId not registered in registry');
    }

    // Usage weight (up to 30 pts)
    final usagePoints = (entry.activeUsersCount / 100.0).clamp(0.0, 1.0) * 30.0;

    // Reliability points (crash penalty, up to 30 pts)
    final crashPenalty = (entry.crashRatePerThousand * 5.0).clamp(0.0, 30.0);
    final reliabilityPoints = 30.0 - crashPenalty;

    // Test coverage points (up to 25 pts)
    final testPoints = (entry.testCoveragePercent / 100.0) * 25.0;

    // Code simplicity points (complexity penalty, up to 15 pts)
    final complexityPenalty =
        (entry.cyclomaticComplexity / 20.0).clamp(0.0, 1.0) * 15.0;
    final codeSimplicityPoints = 15.0 - complexityPenalty;

    final overall = double.parse((usagePoints +
            reliabilityPoints +
            testPoints +
            codeSimplicityPoints)
        .clamp(0.0, 100.0)
        .toStringAsFixed(1));

    ModernizationAction action;
    String rationale;

    if (overall >= 75.0) {
      action = ModernizationAction.keepAndMaintain;
      rationale =
          'High adoption and healthy stability. Keep and maintain under active CI.';
    } else if (overall >= 50.0) {
      action = ModernizationAction.modernizeArchitecture;
      rationale =
          'Moderate usage with technical debt or low coverage. Refactor to modern async stream architecture.';
    } else if (overall >= 30.0) {
      action = ModernizationAction.mergeWithCore;
      rationale =
          'Low standalone value. Consolidate into unified core coordinator modules.';
    } else {
      action = ModernizationAction.sunsetAndDeprecate;
      rationale =
          'High crash rate or negligible usage. Schedule graceful deprecation and sunset.';
    }

    return FeatureHealthScore(
      overallScore: overall,
      recommendedAction: action,
      rationale: rationale,
      breakdown: {
        'usagePoints': usagePoints,
        'reliabilityPoints': reliabilityPoints,
        'testPoints': testPoints,
        'codeSimplicityPoints': codeSimplicityPoints,
      },
    );
  }

  Map<String, FeatureHealthScore> generateModernizationReport() {
    final report = <String, FeatureHealthScore>{};
    for (final id in _registeredFeatures.keys) {
      report[id] = analyzeFeature(id);
    }
    return report;
  }

  List<String> getDeprecationCandidates({double scoreThreshold = 40.0}) {
    return _registeredFeatures.keys.where((id) {
      final score = analyzeFeature(id);
      return score.overallScore < scoreThreshold;
    }).toList();
  }

  List<String> getModernizationCandidates({
    double minScore = 40.0,
    double maxScore = 75.0,
  }) {
    return _registeredFeatures.keys.where((id) {
      final score = analyzeFeature(id);
      return score.overallScore >= minScore && score.overallScore < maxScore;
    }).toList();
  }
}

// ============================================================================
// F34 — ENCRYPTED SYSTEM-LEVEL BACKUP & RESTORE VAULT
// ============================================================================

/// Metadata snapshot package for an encrypted system-level backup (F34).
class BackupSnapshot {
  final String id;
  final DateTime timestamp;
  final String appVersion;
  final int schemaVersion;
  final String checksumSha256;
  final String encryptedPayloadBase64;
  final List<String> containedDomains;

  const BackupSnapshot({
    required this.id,
    required this.timestamp,
    required this.appVersion,
    required this.schemaVersion,
    required this.checksumSha256,
    required this.encryptedPayloadBase64,
    required this.containedDomains,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'timestamp': timestamp.toIso8601String(),
        'appVersion': appVersion,
        'schemaVersion': schemaVersion,
        'checksumSha256': checksumSha256,
        'encryptedPayloadBase64': encryptedPayloadBase64,
        'containedDomains': containedDomains,
      };
}

/// Result of a backup verification and restoration operation (F34).
class RestoreResult {
  final bool success;
  final int restoredRecordsCount;
  final String? errorMessage;
  final List<String> restoredDomains;

  const RestoreResult({
    required this.success,
    required this.restoredRecordsCount,
    this.errorMessage,
    required this.restoredDomains,
  });
}

/// Encrypted system-level backup and restore vault for user data (F34).
class SystemBackupRestoreVault {
  final List<BackupSnapshot> _snapshots = [];

  List<BackupSnapshot> listSnapshots() => List.unmodifiable(_snapshots);

  /// Creates a cryptographically verified and encrypted backup package (F34).
  Future<BackupSnapshot> createEncryptedBackup({
    required Map<String, dynamic> data,
    required String encryptionKeyPhrase,
    String appVersion = '0.2.21',
    int schemaVersion = 1,
  }) async {
    final rawJson = jsonEncode(data);
    final checksum = sha256.convert(utf8.encode(rawJson)).toString();

    // Derive 32-byte AES key and 16-byte IV deterministically from passphrase
    final keyBytes = sha256.convert(utf8.encode(encryptionKeyPhrase)).bytes;
    final ivBytes = sha256.convert(utf8.encode('${encryptionKeyPhrase}_iv')).bytes.sublist(0, 16);

    final key = enc.Key(Uint8List.fromList(keyBytes));
    final iv = enc.IV(Uint8List.fromList(ivBytes));
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));

    final encrypted = encrypter.encrypt(rawJson, iv: iv);

    final snapshot = BackupSnapshot(
      id: 'backup_${DateTime.now().millisecondsSinceEpoch}',
      timestamp: DateTime.now(),
      appVersion: appVersion,
      schemaVersion: schemaVersion,
      checksumSha256: checksum,
      encryptedPayloadBase64: encrypted.base64,
      containedDomains: data.keys.toList(),
    );

    _snapshots.add(snapshot);
    return snapshot;
  }

  /// Verifies checksum and decrypts backup payload with domain filtering (F34).
  Future<RestoreResult> verifyAndRestore({
    required BackupSnapshot snapshot,
    required String encryptionKeyPhrase,
    List<String>? selectiveDomains,
  }) async {
    try {
      final keyBytes = sha256.convert(utf8.encode(encryptionKeyPhrase)).bytes;
      final ivBytes =
          sha256.convert(utf8.encode('${encryptionKeyPhrase}_iv')).bytes.sublist(0, 16);

      final key = enc.Key(Uint8List.fromList(keyBytes));
      final iv = enc.IV(Uint8List.fromList(ivBytes));
      final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));

      final decryptedJson = encrypter.decrypt64(snapshot.encryptedPayloadBase64, iv: iv);

      // Verify SHA-256 integrity
      final currentChecksum = sha256.convert(utf8.encode(decryptedJson)).toString();
      if (currentChecksum != snapshot.checksumSha256) {
        return const RestoreResult(
          success: false,
          restoredRecordsCount: 0,
          errorMessage: 'Checksum integrity mismatch: snapshot may be corrupted or tampered.',
          restoredDomains: [],
        );
      }

      final parsed = jsonDecode(decryptedJson) as Map<String, dynamic>;
      final targetDomains = selectiveDomains ?? snapshot.containedDomains;

      int restoredRecords = 0;
      final restoredList = <String>[];

      for (final domain in targetDomains) {
        if (parsed.containsKey(domain)) {
          final val = parsed[domain];
          if (val is List) {
            restoredRecords += val.length;
          } else if (val is Map) {
            restoredRecords += val.keys.length;
          } else {
            restoredRecords += 1;
          }
          restoredList.add(domain);
        }
      }

      return RestoreResult(
        success: true,
        restoredRecordsCount: restoredRecords,
        restoredDomains: restoredList,
      );
    } catch (e) {
      return RestoreResult(
        success: false,
        restoredRecordsCount: 0,
        errorMessage: 'Decryption failed: ${e.toString()}',
        restoredDomains: [],
      );
    }
  }

  void manageRetention({int maxSnapshots = 5, Duration maxAge = const Duration(days: 30)}) {
    final now = DateTime.now();
    _snapshots.removeWhere((s) => now.difference(s.timestamp) > maxAge);
    if (_snapshots.length > maxSnapshots) {
      _snapshots.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      _snapshots.removeRange(maxSnapshots, _snapshots.length);
    }
  }
}

// ============================================================================
// F39, F48 — STATUS TRANSPARENCY CUE MANAGER & AI REASON/PROVENANCE EXPLAINER
// ============================================================================

/// Real-time operational state of the AI inference and indexing engine (F39).
enum AiOperationalState {
  idle,
  contextRetrieval,
  vectorMemorySearch,
  tokenInference,
  safetyVerification,
  fallbackMode,
}

/// Data privacy status cue (F39, F48).
enum DataPrivacyCue {
  onDeviceIsolated,
  encryptedCloudProcessing,
  localFallbackOnly,
}

/// User transparency status cue displayed in UI (F39).
class TransparencyStatusCue {
  final AiOperationalState state;
  final DataPrivacyCue privacyCue;
  final bool isCloudSyncActive;
  final int latencyMs;
  final String descriptiveMessage;

  const TransparencyStatusCue({
    required this.state,
    required this.privacyCue,
    required this.isCloudSyncActive,
    required this.latencyMs,
    required this.descriptiveMessage,
  });

  Map<String, dynamic> toMap() => {
        'state': state.name,
        'privacyCue': privacyCue.name,
        'isCloudSyncActive': isCloudSyncActive,
        'latencyMs': latencyMs,
        'descriptiveMessage': descriptiveMessage,
      };
}

/// Comprehensive reason & provenance attribution explaining AI behavior (F48).
class AiReasonProvenance {
  final String interactionId;
  final String triggerReason;
  final List<String> memoriesConsulted;
  final Map<String, double> personalityTraitsApplied;
  final double confidenceScore;
  final List<String> safetyChecksPassed;
  final String privacyGuarantee;
  final DateTime timestamp;

  const AiReasonProvenance({
    required this.interactionId,
    required this.triggerReason,
    required this.memoriesConsulted,
    required this.personalityTraitsApplied,
    required this.confidenceScore,
    required this.safetyChecksPassed,
    required this.privacyGuarantee,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() => {
        'interactionId': interactionId,
        'triggerReason': triggerReason,
        'memoriesConsulted': memoriesConsulted,
        'personalityTraitsApplied': personalityTraitsApplied,
        'confidenceScore': confidenceScore,
        'safetyChecksPassed': safetyChecksPassed,
        'privacyGuarantee': privacyGuarantee,
        'timestamp': timestamp.toIso8601String(),
      };
}

/// Manages real-time transparency cues and AI action provenance explainers (F39, F48).
class StatusTransparencyCueManager {
  final Map<String, AiReasonProvenance> _provenanceHistory = {};
  final StreamController<TransparencyStatusCue> _cueStreamController =
      StreamController<TransparencyStatusCue>.broadcast();

  TransparencyStatusCue _currentCue;

  StatusTransparencyCueManager()
      : _currentCue = const TransparencyStatusCue(
          state: AiOperationalState.idle,
          privacyCue: DataPrivacyCue.onDeviceIsolated,
          isCloudSyncActive: false,
          latencyMs: 0,
          descriptiveMessage: 'Companion ready and on-device private.',
        );

  TransparencyStatusCue get currentCue => _currentCue;
  Stream<TransparencyStatusCue> get cueStream => _cueStreamController.stream;

  void updateCue({
    required AiOperationalState state,
    DataPrivacyCue? privacyCue,
    bool? isCloudSyncActive,
    int? latencyMs,
    String? customMessage,
  }) {
    String defaultMsg;
    switch (state) {
      case AiOperationalState.idle:
        defaultMsg = 'Companion ready and on-device private.';
        break;
      case AiOperationalState.contextRetrieval:
        defaultMsg = 'Retrieving conversation history & emotional context...';
        break;
      case AiOperationalState.vectorMemorySearch:
        defaultMsg = 'Searching local semantic memory index...';
        break;
      case AiOperationalState.tokenInference:
        defaultMsg = 'Synthesizing voice & thought tokens...';
        break;
      case AiOperationalState.safetyVerification:
        defaultMsg = 'Verifying ethical boundaries & output safety...';
        break;
      case AiOperationalState.fallbackMode:
        defaultMsg = 'Operating in offline local heuristics mode.';
        break;
    }

    _currentCue = TransparencyStatusCue(
      state: state,
      privacyCue: privacyCue ?? _currentCue.privacyCue,
      isCloudSyncActive: isCloudSyncActive ?? _currentCue.isCloudSyncActive,
      latencyMs: latencyMs ?? _currentCue.latencyMs,
      descriptiveMessage: customMessage ?? defaultMsg,
    );

    _cueStreamController.add(_currentCue);
  }

  void recordProvenance(AiReasonProvenance provenance) {
    _provenanceHistory[provenance.interactionId] = provenance;
  }

  AiReasonProvenance? getProvenance(String interactionId) =>
      _provenanceHistory[interactionId];

  List<AiReasonProvenance> getRecentProvenances({int limit = 10}) {
    final list = _provenanceHistory.values.toList();
    list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return list.take(limit).toList();
  }

  void dispose() {
    _cueStreamController.close();
  }
}

// ============================================================================
// F41 — HEAVY AI & SYNC OPERATION STABILITY GUARD / BACKPRESSURE LIMITER
// ============================================================================

/// Priority tiers for scheduling heavy compute operations (F41).
enum HeavyOpPriority {
  critical,
  high,
  normal,
  low,
  background,
}

/// Circuit breaker state guarding app stability (F41).
enum CircuitBreakerState {
  closed,
  open,
  halfOpen,
}

/// Heavy operation task wrapper with priority and cancellation guards (F41).
class HeavyOperationTask<T> {
  final String id;
  final String operationName;
  final HeavyOpPriority priority;
  final Future<T> Function() executable;
  final Duration timeout;

  const HeavyOperationTask({
    required this.id,
    required this.operationName,
    required this.priority,
    required this.executable,
    this.timeout = const Duration(seconds: 15),
  });
}

/// Runtime telemetry metrics for operation guard (F41).
class HeavyOpMetrics {
  final int activeTasksCount;
  final int queuedTasksCount;
  final int completedTasksCount;
  final int rejectedTasksCount;
  final CircuitBreakerState circuitState;

  const HeavyOpMetrics({
    required this.activeTasksCount,
    required this.queuedTasksCount,
    required this.completedTasksCount,
    required this.rejectedTasksCount,
    required this.circuitState,
  });
}

/// Stability guard and backpressure limiter during heavy AI and sync operations (F41).
class HeavyOperationStabilityGuard {
  int maxConcurrentOperations;
  final int failureThreshold;
  final Duration circuitResetCooldown;

  int _activeCount = 0;
  int _completedCount = 0;
  int _rejectedCount = 0;
  int _consecutiveFailures = 0;
  DateTime? _circuitTrippedAt;
  CircuitBreakerState _circuitState = CircuitBreakerState.closed;

  HeavyOperationStabilityGuard({
    this.maxConcurrentOperations = 2,
    this.failureThreshold = 3,
    this.circuitResetCooldown = const Duration(seconds: 10),
  });

  CircuitBreakerState get circuitState => _circuitState;

  HeavyOpMetrics getMetrics() {
    return HeavyOpMetrics(
      activeTasksCount: _activeCount,
      queuedTasksCount: 0,
      completedTasksCount: _completedCount,
      rejectedTasksCount: _rejectedCount,
      circuitState: _circuitState,
    );
  }

  void setMaxConcurrentOperations(int max) {
    maxConcurrentOperations = max;
  }

  void resetCircuitBreaker() {
    _circuitState = CircuitBreakerState.closed;
    _consecutiveFailures = 0;
    _circuitTrippedAt = null;
  }

  Future<T> runWithGuard<T>(HeavyOperationTask<T> task, {DateTime? now}) async {
    final currentTime = now ?? DateTime.now();

    // Evaluate circuit breaker state
    if (_circuitState == CircuitBreakerState.open) {
      if (_circuitTrippedAt != null &&
          currentTime.difference(_circuitTrippedAt!) > circuitResetCooldown) {
        _circuitState = CircuitBreakerState.halfOpen;
      } else {
        _rejectedCount++;
        throw StateError(
            'HeavyOperationStabilityGuard: Circuit breaker is OPEN. Operation "${task.operationName}" rejected to preserve app UI responsiveness.');
      }
    }

    // Evaluate backpressure concurrency limit
    if (_activeCount >= maxConcurrentOperations &&
        task.priority != HeavyOpPriority.critical) {
      _rejectedCount++;
      throw StateError(
          'HeavyOperationStabilityGuard: Backpressure threshold reached ($_activeCount active). Operation "${task.operationName}" rejected.');
    }

    _activeCount++;
    try {
      final result = await task.executable().timeout(task.timeout);
      _completedCount++;

      if (_circuitState == CircuitBreakerState.halfOpen) {
        _circuitState = CircuitBreakerState.closed;
        _consecutiveFailures = 0;
      }

      return result;
    } catch (e) {
      _consecutiveFailures++;
      if (_consecutiveFailures >= failureThreshold) {
        _circuitState = CircuitBreakerState.open;
        _circuitTrippedAt = currentTime;
      }
      rethrow;
    } finally {
      _activeCount--;
    }
  }
}

// ============================================================================
// UNIFIED MASTER COORDINATOR: TRUST, EDUCATION & PLATFORM COORDINATOR
// ============================================================================

/// Master coordinator harmonizing trust, education, device adaptation, and stability.
/// Covers Group D items: F10, F12, F20, F24, F26, F29, F32, F33, F34, F39, F41, F44, F48.
class TrustEducationPlatformCoordinator {
  final DeviceCategoryAdaptationEngine deviceEngine;
  final WalkthroughAndPromptRunner tourRunner;
  final DynamicContentDeclutterController declutterController;
  final ThemeVisualIdentityBuilder themeBuilder;
  final InterruptionFrequencyThrottler throttler;
  final MultiModalAccessibilityAdapter accessibilityAdapter;
  final LongTailFeatureHealthAnalyzer longTailAnalyzer;
  final SystemBackupRestoreVault backupVault;
  final StatusTransparencyCueManager transparencyManager;
  final HeavyOperationStabilityGuard stabilityGuard;

  TrustEducationPlatformCoordinator({
    DeviceCategoryAdaptationEngine? deviceEngine,
    WalkthroughAndPromptRunner? tourRunner,
    DynamicContentDeclutterController? declutterController,
    ThemeVisualIdentityBuilder? themeBuilder,
    InterruptionFrequencyThrottler? throttler,
    MultiModalAccessibilityAdapter? accessibilityAdapter,
    LongTailFeatureHealthAnalyzer? longTailAnalyzer,
    SystemBackupRestoreVault? backupVault,
    StatusTransparencyCueManager? transparencyManager,
    HeavyOperationStabilityGuard? stabilityGuard,
  })  : deviceEngine = deviceEngine ?? DeviceCategoryAdaptationEngine(),
        tourRunner = tourRunner ?? WalkthroughAndPromptRunner(),
        declutterController =
            declutterController ?? DynamicContentDeclutterController(),
        themeBuilder = themeBuilder ?? ThemeVisualIdentityBuilder(),
        throttler = throttler ?? InterruptionFrequencyThrottler(),
        accessibilityAdapter =
            accessibilityAdapter ?? MultiModalAccessibilityAdapter(),
        longTailAnalyzer =
            longTailAnalyzer ?? LongTailFeatureHealthAnalyzer(),
        backupVault = backupVault ?? SystemBackupRestoreVault(),
        transparencyManager =
            transparencyManager ?? StatusTransparencyCueManager(),
        stabilityGuard = stabilityGuard ?? HeavyOperationStabilityGuard();

  /// Generates a comprehensive health and diagnostics report across all 13 items.
  Map<String, dynamic> generatePlatformDiagnosticsReport() {
    return {
      'deviceAdaptation': {
        'currentCategory': deviceEngine.currentProfile.category.name,
        'posture': deviceEngine.currentProfile.posture.name,
        'navigationMode': deviceEngine.currentProfile.navigationMode.name,
        'dualPane': deviceEngine.currentProfile.enableDualPane,
      },
      'declutterFeed': {
        'activeCards': declutterController.getVisibleFeed().length,
        'clutterScore': declutterController.calculateClutterScore(),
      },
      'themeIdentity': {
        'presetsCount': themeBuilder.getAllPresets().length,
      },
      'throttling': {
        'digestCount': throttler.deferredDigestBuffer.length,
        'quietHours': throttler.policy.quietHoursActive,
      },
      'accessibility': {
        'highContrast': accessibilityAdapter.currentProfile.highContrast,
        'fontScale': accessibilityAdapter.currentProfile.fontScaleMultiplier,
        'touchMin': accessibilityAdapter.currentProfile.minimumTouchTargetSize,
      },
      'longTailRegister': {
        'monitoredFeatures': longTailAnalyzer.generateModernizationReport().length,
      },
      'backupVault': {
        'snapshotsCount': backupVault.listSnapshots().length,
      },
      'transparency': {
        'state': transparencyManager.currentCue.state.name,
        'privacyCue': transparencyManager.currentCue.privacyCue.name,
        'latencyMs': transparencyManager.currentCue.latencyMs,
      },
      'stabilityBackpressure': {
        'activeTasks': stabilityGuard.getMetrics().activeTasksCount,
        'circuitState': stabilityGuard.circuitState.name,
      },
    };
  }

  void dispose() {
    deviceEngine.dispose();
    transparencyManager.dispose();
  }
}
