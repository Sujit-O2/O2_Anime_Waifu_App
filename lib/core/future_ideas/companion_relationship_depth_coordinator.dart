import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:anime_waifu/utils/app_logger.dart';

// ============================================================================
// SECTION 1: Story, Relationship Arcs & Cross-Feature Journeys (F2, F9, F18)
// ============================================================================

/// Progression stages for relationship depth (F2).
enum RelationshipStage {
  acquaintance(0, 'Acquaintance', 'Gentle curiosity and polite boundaries.'),
  casualFriend(1, 'Casual Friend', 'Shared banter, daily check-ins, light humor.'),
  closeFriend(2, 'Close Friend', 'Deep discussions, mutual trust, opening up.'),
  trustedConfidant(3, 'Trusted Confidant', 'Unconditional support, shared vulnerabilities.'),
  soulboundCompanion(4, 'Soulbound Companion', 'Unshakeable emotional resonance and deep mutual understanding.');

  final int tier;
  final String label;
  final String description;

  const RelationshipStage(this.tier, this.label, this.description);
}

/// Category of narrative arcs (F2, F9).
enum StoryArcCategory {
  personalBackstory,
  sharedGrowth,
  lifestyleAdventure,
  creativePursuit,
  emotionalHealing,
}

/// A choice node in a branching story arc (F2, F18).
class ArcChoice {
  final String choiceId;
  final String promptText;
  final String narrativeResponse;
  final int trustBonus;
  final String? unlockedTag;

  const ArcChoice({
    required this.choiceId,
    required this.promptText,
    required this.narrativeResponse,
    this.trustBonus = 5,
    this.unlockedTag,
  });

  Map<String, dynamic> toJson() => {
        'choiceId': choiceId,
        'promptText': promptText,
        'narrativeResponse': narrativeResponse,
        'trustBonus': trustBonus,
        'unlockedTag': unlockedTag,
      };

  factory ArcChoice.fromJson(Map<String, dynamic> json) => ArcChoice(
        choiceId: json['choiceId'] as String,
        promptText: json['promptText'] as String,
        narrativeResponse: json['narrativeResponse'] as String,
        trustBonus: (json['trustBonus'] as num?)?.toInt() ?? 5,
        unlockedTag: json['unlockedTag'] as String?,
      );
}

/// A story arc representing episodic narrative depth (F2, F9, F18).
class StoryArc {
  final String arcId;
  final String title;
  final String synopsis;
  final StoryArcCategory category;
  final int totalActs;
  int currentAct;
  bool isCompleted;
  final List<String> unlockedMilestones;
  final List<ArcChoice> availableChoices;
  final List<String> chosenOptionIds;

  StoryArc({
    required this.arcId,
    required this.title,
    required this.synopsis,
    required this.category,
    required this.totalActs,
    this.currentAct = 1,
    this.isCompleted = false,
    List<String>? unlockedMilestones,
    List<ArcChoice>? availableChoices,
    List<String>? chosenOptionIds,
  })  : unlockedMilestones = unlockedMilestones ?? [],
        availableChoices = availableChoices ?? [],
        chosenOptionIds = chosenOptionIds ?? [];

  double get progressPercentage =>
      totalActs == 0 ? 1.0 : (currentAct / totalActs).clamp(0.0, 1.0);

  Map<String, dynamic> toJson() => {
        'arcId': arcId,
        'title': title,
        'synopsis': synopsis,
        'category': category.name,
        'totalActs': totalActs,
        'currentAct': currentAct,
        'isCompleted': isCompleted,
        'unlockedMilestones': unlockedMilestones,
        'availableChoices': availableChoices.map((c) => c.toJson()).toList(),
        'chosenOptionIds': chosenOptionIds,
      };

  factory StoryArc.fromJson(Map<String, dynamic> json) => StoryArc(
        arcId: json['arcId'] as String,
        title: json['title'] as String,
        synopsis: json['synopsis'] as String,
        category: StoryArcCategory.values.firstWhere(
          (c) => c.name == json['category'],
          orElse: () => StoryArcCategory.personalBackstory,
        ),
        totalActs: (json['totalActs'] as num?)?.toInt() ?? 3,
        currentAct: (json['currentAct'] as num?)?.toInt() ?? 1,
        isCompleted: json['isCompleted'] as bool? ?? false,
        unlockedMilestones: List<String>.from(json['unlockedMilestones'] ?? []),
        availableChoices: (json['availableChoices'] as List<dynamic>?)
                ?.map((c) => ArcChoice.fromJson(c as Map<String, dynamic>))
                .toList() ??
            [],
        chosenOptionIds: List<String>.from(json['chosenOptionIds'] ?? []),
      );
}

/// Cross-feature journey linking habits, routines, chat, and achievements (F9).
class CrossFeatureUserJourney {
  final String journeyId;
  final String journeyName;
  final String description;
  int completedRoutineCount;
  int meaningfulConversationsCount;
  int journalReflectionsCount;
  int stageLevel;
  final List<String> unlockedChapterTitles;

  CrossFeatureUserJourney({
    required this.journeyId,
    required this.journeyName,
    required this.description,
    this.completedRoutineCount = 0,
    this.meaningfulConversationsCount = 0,
    this.journalReflectionsCount = 0,
    this.stageLevel = 1,
    List<String>? unlockedChapterTitles,
  }) : unlockedChapterTitles = unlockedChapterTitles ?? [];

  int get totalExperiencePoints =>
      (completedRoutineCount * 25) +
      (meaningfulConversationsCount * 20) +
      (journalReflectionsCount * 30);

  Map<String, dynamic> toJson() => {
        'journeyId': journeyId,
        'journeyName': journeyName,
        'description': description,
        'completedRoutineCount': completedRoutineCount,
        'meaningfulConversationsCount': meaningfulConversationsCount,
        'journalReflectionsCount': journalReflectionsCount,
        'stageLevel': stageLevel,
        'unlockedChapterTitles': unlockedChapterTitles,
      };

  factory CrossFeatureUserJourney.fromJson(Map<String, dynamic> json) =>
      CrossFeatureUserJourney(
        journeyId: json['journeyId'] as String,
        journeyName: json['journeyName'] as String,
        description: json['description'] as String,
        completedRoutineCount:
            (json['completedRoutineCount'] as num?)?.toInt() ?? 0,
        meaningfulConversationsCount:
            (json['meaningfulConversationsCount'] as num?)?.toInt() ?? 0,
        journalReflectionsCount:
            (json['journalReflectionsCount'] as num?)?.toInt() ?? 0,
        stageLevel: (json['stageLevel'] as num?)?.toInt() ?? 1,
        unlockedChapterTitles:
            List<String>.from(json['unlockedChapterTitles'] ?? []),
      );
}

/// Spontaneous narrative surprise event (F18).
class NarrativeSurpriseEvent {
  final String eventId;
  final String title;
  final String companionSpontaneousDialogue;
  final String keepsakeItemName;
  final DateTime triggeredAt;

  const NarrativeSurpriseEvent({
    required this.eventId,
    required this.title,
    required this.companionSpontaneousDialogue,
    required this.keepsakeItemName,
    required this.triggeredAt,
  });

  Map<String, dynamic> toJson() => {
        'eventId': eventId,
        'title': title,
        'companionSpontaneousDialogue': companionSpontaneousDialogue,
        'keepsakeItemName': keepsakeItemName,
        'triggeredAt': triggeredAt.toIso8601String(),
      };

  factory NarrativeSurpriseEvent.fromJson(Map<String, dynamic> json) =>
      NarrativeSurpriseEvent(
        eventId: json['eventId'] as String,
        title: json['title'] as String,
        companionSpontaneousDialogue:
            json['companionSpontaneousDialogue'] as String,
        keepsakeItemName: json['keepsakeItemName'] as String,
        triggeredAt: DateTime.parse(json['triggeredAt'] as String),
      );
}

/// Relationship progression & story arc manager (F2, F9, F18).
class StoryRelationshipArcManager {
  int _trustPoints;
  int _intimacyScore;
  final Map<String, StoryArc> _activeArcs = {};
  final Map<String, CrossFeatureUserJourney> _userJourneys = {};
  final List<NarrativeSurpriseEvent> _surpriseHistory = [];

  StoryRelationshipArcManager({
    int initialTrust = 10,
    int initialIntimacy = 5,
  })  : _trustPoints = initialTrust,
        _intimacyScore = initialIntimacy;

  int get trustPoints => _trustPoints;
  int get intimacyScore => _intimacyScore;
  List<StoryArc> get activeArcs => _activeArcs.values.toList();
  List<CrossFeatureUserJourney> get userJourneys =>
      _userJourneys.values.toList();
  List<NarrativeSurpriseEvent> get surpriseHistory =>
      List.unmodifiable(_surpriseHistory);

  RelationshipStage get currentRelationshipStage {
    final score = _trustPoints + _intimacyScore;
    if (score >= 250) return RelationshipStage.soulboundCompanion;
    if (score >= 150) return RelationshipStage.trustedConfidant;
    if (score >= 80) return RelationshipStage.closeFriend;
    if (score >= 30) return RelationshipStage.casualFriend;
    return RelationshipStage.acquaintance;
  }

  void addStoryArc(StoryArc arc) {
    _activeArcs[arc.arcId] = arc;
    AppLogger.log('[StoryRelationshipArcManager] Added story arc: ${arc.title}');
  }

  bool advanceStoryArc(String arcId, {String? unlockedMilestone}) {
    final arc = _activeArcs[arcId];
    if (arc == null || arc.isCompleted) return false;

    arc.currentAct++;
    _trustPoints += 15;
    _intimacyScore += 10;

    if (unlockedMilestone != null &&
        !arc.unlockedMilestones.contains(unlockedMilestone)) {
      arc.unlockedMilestones.add(unlockedMilestone);
    }

    if (arc.currentAct >= arc.totalActs) {
      arc.isCompleted = true;
      _trustPoints += 25;
      _intimacyScore += 20;
    }
    return true;
  }

  ArcChoice? selectArcChoice(String arcId, String choiceId) {
    final arc = _activeArcs[arcId];
    if (arc == null) return null;

    final choice = arc.availableChoices.firstWhere(
      (c) => c.choiceId == choiceId,
      orElse: () => const ArcChoice(
        choiceId: '',
        promptText: '',
        narrativeResponse: '',
      ),
    );

    if (choice.choiceId.isEmpty) return null;

    if (!arc.chosenOptionIds.contains(choiceId)) {
      arc.chosenOptionIds.add(choiceId);
      _trustPoints += choice.trustBonus;
      if (choice.unlockedTag != null &&
          !arc.unlockedMilestones.contains(choice.unlockedTag)) {
        arc.unlockedMilestones.add(choice.unlockedTag!);
      }
    }
    return choice;
  }

  void trackJourneyProgress({
    required String journeyId,
    required String journeyName,
    required String description,
    int completedRoutinesDelta = 0,
    int meaningfulConversationsDelta = 0,
    int journalReflectionsDelta = 0,
  }) {
    final journey = _userJourneys.putIfAbsent(
      journeyId,
      () => CrossFeatureUserJourney(
        journeyId: journeyId,
        journeyName: journeyName,
        description: description,
      ),
    );

    journey.completedRoutineCount += completedRoutinesDelta;
    journey.meaningfulConversationsCount += meaningfulConversationsDelta;
    journey.journalReflectionsCount += journalReflectionsDelta;

    final newLevel = (journey.totalExperiencePoints / 100).floor() + 1;
    if (newLevel > journey.stageLevel) {
      journey.stageLevel = newLevel;
      final chapter = 'Chapter $newLevel: The Blossoming Journey';
      if (!journey.unlockedChapterTitles.contains(chapter)) {
        journey.unlockedChapterTitles.add(chapter);
      }
      _trustPoints += 10;
    }
  }

  NarrativeSurpriseEvent? evaluateSurpriseEventTrigger({
    required bool hasCompletedRoutineToday,
    required int sessionCountToday,
  }) {
    // Spontaneous narrative event if engagement criteria are met (F18)
    if (sessionCountToday >= 2 && hasCompletedRoutineToday) {
      final surprise = NarrativeSurpriseEvent(
        eventId: 'surprise_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Spontaneous Companion Discovery',
        companionSpontaneousDialogue:
            'Look what I found tucked between our shared notes today! It made me smile thinking of your hard work.',
        keepsakeItemName: 'Pressed Four-Leaf Clover Bookmark',
        triggeredAt: DateTime.now(),
      );
      _surpriseHistory.add(surprise);
      _intimacyScore += 8;
      return surprise;
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
        'trustPoints': _trustPoints,
        'intimacyScore': _intimacyScore,
        'activeArcs': _activeArcs.map((k, v) => MapEntry(k, v.toJson())),
        'userJourneys': _userJourneys.map((k, v) => MapEntry(k, v.toJson())),
        'surpriseHistory': _surpriseHistory.map((s) => s.toJson()).toList(),
      };

  void loadFromJson(Map<String, dynamic> json) {
    _trustPoints = (json['trustPoints'] as num?)?.toInt() ?? 10;
    _intimacyScore = (json['intimacyScore'] as num?)?.toInt() ?? 5;

    _activeArcs.clear();
    final arcsMap = json['activeArcs'] as Map<String, dynamic>? ?? {};
    arcsMap.forEach((k, v) {
      _activeArcs[k] = StoryArc.fromJson(v as Map<String, dynamic>);
    });

    _userJourneys.clear();
    final journeysMap = json['userJourneys'] as Map<String, dynamic>? ?? {};
    journeysMap.forEach((k, v) {
      _userJourneys[k] =
          CrossFeatureUserJourney.fromJson(v as Map<String, dynamic>);
    });

    _surpriseHistory.clear();
    final surprisesList = json['surpriseHistory'] as List<dynamic>? ?? [];
    for (final s in surprisesList) {
      _surpriseHistory
          .add(NarrativeSurpriseEvent.fromJson(s as Map<String, dynamic>));
    }
  }
}

// ============================================================================
// SECTION 2: Persona Customization, Bios & Visual Styling (F4, F27)
// ============================================================================

/// Fine-grained personality trait axes (F4).
class PersonaPersonalityTraits {
  final double warmth; // 0.0 (stoic/cool) to 1.0 (deeply affectionate)
  final double playfulness; // 0.0 (serious/focused) to 1.0 (mischievous/teasing)
  final double intellectualCuriosity; // 0.0 (grounded) to 1.0 (philosophical)
  final double tsundereDeredereSpectrum; // 0.0 (classic tsun) to 1.0 (pure dere)
  final double empathyDepth; // 0.0 (objective advice) to 1.0 (empathic warmth)
  final double spontaneity; // 0.0 (structured/orderly) to 1.0 (whimsical)

  const PersonaPersonalityTraits({
    this.warmth = 0.7,
    this.playfulness = 0.6,
    this.intellectualCuriosity = 0.8,
    this.tsundereDeredereSpectrum = 0.5,
    this.empathyDepth = 0.85,
    this.spontaneity = 0.5,
  });

  PersonaPersonalityTraits copyWith({
    double? warmth,
    double? playfulness,
    double? intellectualCuriosity,
    double? tsundereDeredereSpectrum,
    double? empathyDepth,
    double? spontaneity,
  }) {
    return PersonaPersonalityTraits(
      warmth: (warmth ?? this.warmth).clamp(0.0, 1.0),
      playfulness: (playfulness ?? this.playfulness).clamp(0.0, 1.0),
      intellectualCuriosity:
          (intellectualCuriosity ?? this.intellectualCuriosity).clamp(0.0, 1.0),
      tsundereDeredereSpectrum:
          (tsundereDeredereSpectrum ?? this.tsundereDeredereSpectrum)
              .clamp(0.0, 1.0),
      empathyDepth: (empathyDepth ?? this.empathyDepth).clamp(0.0, 1.0),
      spontaneity: (spontaneity ?? this.spontaneity).clamp(0.0, 1.0),
    );
  }

  Map<String, dynamic> toJson() => {
        'warmth': warmth,
        'playfulness': playfulness,
        'intellectualCuriosity': intellectualCuriosity,
        'tsundereDeredereSpectrum': tsundereDeredereSpectrum,
        'empathyDepth': empathyDepth,
        'spontaneity': spontaneity,
      };

  factory PersonaPersonalityTraits.fromJson(Map<String, dynamic> json) =>
      PersonaPersonalityTraits(
        warmth: (json['warmth'] as num?)?.toDouble() ?? 0.7,
        playfulness: (json['playfulness'] as num?)?.toDouble() ?? 0.6,
        intellectualCuriosity:
            (json['intellectualCuriosity'] as num?)?.toDouble() ?? 0.8,
        tsundereDeredereSpectrum:
            (json['tsundereDeredereSpectrum'] as num?)?.toDouble() ?? 0.5,
        empathyDepth: (json['empathyDepth'] as num?)?.toDouble() ?? 0.85,
        spontaneity: (json['spontaneity'] as num?)?.toDouble() ?? 0.5,
      );
}

/// Aesthetic & visual presentation styling (F4).
class VisualStyleCustomization {
  final String themePaletteKey;
  final String outfitStyle;
  final String ambientLightingMood;
  final String auraEffect;
  final bool showParticles;
  final List<String> activeAccessories;

  const VisualStyleCustomization({
    this.themePaletteKey = 'twilight_sakura',
    this.outfitStyle = 'cozy_knitwear',
    this.ambientLightingMood = 'golden_hour',
    this.auraEffect = 'gentle_sparkle',
    this.showParticles = true,
    this.activeAccessories = const ['hair_ribbon', 'reading_glasses'],
  });

  VisualStyleCustomization copyWith({
    String? themePaletteKey,
    String? outfitStyle,
    String? ambientLightingMood,
    String? auraEffect,
    bool? showParticles,
    List<String>? activeAccessories,
  }) {
    return VisualStyleCustomization(
      themePaletteKey: themePaletteKey ?? this.themePaletteKey,
      outfitStyle: outfitStyle ?? this.outfitStyle,
      ambientLightingMood: ambientLightingMood ?? this.ambientLightingMood,
      auraEffect: auraEffect ?? this.auraEffect,
      showParticles: showParticles ?? this.showParticles,
      activeAccessories: activeAccessories ?? this.activeAccessories,
    );
  }

  Map<String, dynamic> toJson() => {
        'themePaletteKey': themePaletteKey,
        'outfitStyle': outfitStyle,
        'ambientLightingMood': ambientLightingMood,
        'auraEffect': auraEffect,
        'showParticles': showParticles,
        'activeAccessories': activeAccessories,
      };

  factory VisualStyleCustomization.fromJson(Map<String, dynamic> json) =>
      VisualStyleCustomization(
        themePaletteKey:
            json['themePaletteKey'] as String? ?? 'twilight_sakura',
        outfitStyle: json['outfitStyle'] as String? ?? 'cozy_knitwear',
        ambientLightingMood:
            json['ambientLightingMood'] as String? ?? 'golden_hour',
        auraEffect: json['auraEffect'] as String? ?? 'gentle_sparkle',
        showParticles: json['showParticles'] as bool? ?? true,
        activeAccessories: List<String>.from(json['activeAccessories'] ?? []),
      );
}

/// User-curated customization profile with bio & custom prompt directives (F4, F27).
class PersonaBioCustomization {
  final String characterName;
  final String companionNicknameForUser;
  final String honorific;
  final String customBackstorySummary;
  final String speakingQuirk;
  final List<String> userPromptDirectives;
  final List<String> curatedFavoriteTags;

  const PersonaBioCustomization({
    this.characterName = 'Zero Two',
    this.companionNicknameForUser = 'Darling',
    this.honorific = '',
    this.customBackstorySummary =
        'A spirited partner by your side through every adventure and routine.',
    this.speakingQuirk = 'Playful inflection and gentle whispers.',
    this.userPromptDirectives = const [
      'Celebrate every completed daily routine enthusiastically.',
      'Offer reassuring warmth when the user is feeling fatigued.',
    ],
    this.curatedFavoriteTags = const ['stargazing', 'sweet_crepes', 'coding'],
  });

  PersonaBioCustomization copyWith({
    String? characterName,
    String? companionNicknameForUser,
    String? honorific,
    String? customBackstorySummary,
    String? speakingQuirk,
    List<String>? userPromptDirectives,
    List<String>? curatedFavoriteTags,
  }) {
    return PersonaBioCustomization(
      characterName: characterName ?? this.characterName,
      companionNicknameForUser:
          companionNicknameForUser ?? this.companionNicknameForUser,
      honorific: honorific ?? this.honorific,
      customBackstorySummary:
          customBackstorySummary ?? this.customBackstorySummary,
      speakingQuirk: speakingQuirk ?? this.speakingQuirk,
      userPromptDirectives: userPromptDirectives ?? this.userPromptDirectives,
      curatedFavoriteTags: curatedFavoriteTags ?? this.curatedFavoriteTags,
    );
  }

  Map<String, dynamic> toJson() => {
        'characterName': characterName,
        'companionNicknameForUser': companionNicknameForUser,
        'honorific': honorific,
        'customBackstorySummary': customBackstorySummary,
        'speakingQuirk': speakingQuirk,
        'userPromptDirectives': userPromptDirectives,
        'curatedFavoriteTags': curatedFavoriteTags,
      };

  factory PersonaBioCustomization.fromJson(Map<String, dynamic> json) =>
      PersonaBioCustomization(
        characterName: json['characterName'] as String? ?? 'Zero Two',
        companionNicknameForUser:
            json['companionNicknameForUser'] as String? ?? 'Darling',
        honorific: json['honorific'] as String? ?? '',
        customBackstorySummary: json['customBackstorySummary'] as String? ?? '',
        speakingQuirk: json['speakingQuirk'] as String? ?? '',
        userPromptDirectives:
            List<String>.from(json['userPromptDirectives'] ?? []),
        curatedFavoriteTags:
            List<String>.from(json['curatedFavoriteTags'] ?? []),
      );
}

/// Persona customization manager providing rich styling, bios, and curation tools (F4, F27).
class PersonaCustomizationManager {
  PersonaBioCustomization _bio;
  PersonaPersonalityTraits _traits;
  VisualStyleCustomization _visualStyle;

  PersonaCustomizationManager({
    PersonaBioCustomization? bio,
    PersonaPersonalityTraits? traits,
    VisualStyleCustomization? visualStyle,
  })  : _bio = bio ?? const PersonaBioCustomization(),
        _traits = traits ?? const PersonaPersonalityTraits(),
        _visualStyle = visualStyle ?? const VisualStyleCustomization();

  PersonaBioCustomization get bio => _bio;
  PersonaPersonalityTraits get traits => _traits;
  VisualStyleCustomization get visualStyle => _visualStyle;

  void updateBio({
    String? characterName,
    String? companionNicknameForUser,
    String? honorific,
    String? customBackstorySummary,
    String? speakingQuirk,
  }) {
    _bio = _bio.copyWith(
      characterName: characterName,
      companionNicknameForUser: companionNicknameForUser,
      honorific: honorific,
      customBackstorySummary: customBackstorySummary,
      speakingQuirk: speakingQuirk,
    );
  }

  void tunePersonalityTraits({
    double? warmth,
    double? playfulness,
    double? intellectualCuriosity,
    double? tsundereDeredereSpectrum,
    double? empathyDepth,
    double? spontaneity,
  }) {
    _traits = _traits.copyWith(
      warmth: warmth,
      playfulness: playfulness,
      intellectualCuriosity: intellectualCuriosity,
      tsundereDeredereSpectrum: tsundereDeredereSpectrum,
      empathyDepth: empathyDepth,
      spontaneity: spontaneity,
    );
  }

  void updateVisualStyle({
    String? themePaletteKey,
    String? outfitStyle,
    String? ambientLightingMood,
    String? auraEffect,
    bool? showParticles,
    List<String>? activeAccessories,
  }) {
    _visualStyle = _visualStyle.copyWith(
      themePaletteKey: themePaletteKey,
      outfitStyle: outfitStyle,
      ambientLightingMood: ambientLightingMood,
      auraEffect: auraEffect,
      showParticles: showParticles,
      activeAccessories: activeAccessories,
    );
  }

  void addCustomUserDirective(String directive) {
    if (!_bio.userPromptDirectives.contains(directive)) {
      final updated = List<String>.from(_bio.userPromptDirectives)
        ..add(directive);
      _bio = _bio.copyWith(userPromptDirectives: updated);
    }
  }

  void removeCustomUserDirective(String directive) {
    final updated = List<String>.from(_bio.userPromptDirectives)
      ..remove(directive);
    _bio = _bio.copyWith(userPromptDirectives: updated);
  }

  void curateTag(String tag, {required bool isFavorite}) {
    final updated = List<String>.from(_bio.curatedFavoriteTags);
    if (isFavorite && !updated.contains(tag)) {
      updated.add(tag);
    } else if (!isFavorite && updated.contains(tag)) {
      updated.remove(tag);
    }
    _bio = _bio.copyWith(curatedFavoriteTags: updated);
  }

  /// Exports current persona setup as portable JSON string for user sharing (F27).
  String exportPresetAsJson() {
    final map = {
      'version': '1.0',
      'bio': _bio.toJson(),
      'traits': _traits.toJson(),
      'visualStyle': _visualStyle.toJson(),
      'exportedAt': DateTime.now().toIso8601String(),
    };
    return jsonEncode(map);
  }

  /// Imports and validates a user-curated persona preset (F27).
  bool importPresetFromJson(String jsonString) {
    try {
      final map = jsonDecode(jsonString) as Map<String, dynamic>;
      if (map.containsKey('bio')) {
        _bio =
            PersonaBioCustomization.fromJson(map['bio'] as Map<String, dynamic>);
      }
      if (map.containsKey('traits')) {
        _traits = PersonaPersonalityTraits.fromJson(
            map['traits'] as Map<String, dynamic>);
      }
      if (map.containsKey('visualStyle')) {
        _visualStyle = VisualStyleCustomization.fromJson(
            map['visualStyle'] as Map<String, dynamic>);
      }
      return true;
    } catch (e, st) {
      AppLogger.warn(
          'PersonaCustomizationManager', 'Failed importing preset: $e\n$st');
      return false;
    }
  }
}

// ============================================================================
// SECTION 3: Memory Recap, Milestone Replay & Natural Recall (F5, F23)
// ============================================================================

/// Replayable milestone event capturing emotional breakthroughs (F5).
class MilestoneReplayItem {
  final String milestoneId;
  final String title;
  final String description;
  final String narrativeScriptSnippet;
  final String emotionalAtmosphere;
  final DateTime recordedAt;
  final int emotionalImpactScore; // 1-10

  const MilestoneReplayItem({
    required this.milestoneId,
    required this.title,
    required this.description,
    required this.narrativeScriptSnippet,
    required this.emotionalAtmosphere,
    required this.recordedAt,
    this.emotionalImpactScore = 8,
  });

  Map<String, dynamic> toJson() => {
        'milestoneId': milestoneId,
        'title': title,
        'description': description,
        'narrativeScriptSnippet': narrativeScriptSnippet,
        'emotionalAtmosphere': emotionalAtmosphere,
        'recordedAt': recordedAt.toIso8601String(),
        'emotionalImpactScore': emotionalImpactScore,
      };

  factory MilestoneReplayItem.fromJson(Map<String, dynamic> json) =>
      MilestoneReplayItem(
        milestoneId: json['milestoneId'] as String,
        title: json['title'] as String,
        description: json['description'] as String,
        narrativeScriptSnippet: json['narrativeScriptSnippet'] as String,
        emotionalAtmosphere: json['emotionalAtmosphere'] as String,
        recordedAt: DateTime.parse(json['recordedAt'] as String),
        emotionalImpactScore:
            (json['emotionalImpactScore'] as num?)?.toInt() ?? 8,
      );
}

/// Life recap timeframe (F5).
enum RecapTimeframe {
  weekly,
  monthly,
  seasonal,
}

/// Structured life recap report with companion reflections (F5).
class LifeRecapReport {
  final String recapId;
  final RecapTimeframe timeframe;
  final DateTime startDate;
  final DateTime endDate;
  final int totalInteractions;
  final int routinesAchieved;
  final List<String> topSharedThemes;
  final String companionLetterContent;
  final double emotionalResonanceRating;

  const LifeRecapReport({
    required this.recapId,
    required this.timeframe,
    required this.startDate,
    required this.endDate,
    required this.totalInteractions,
    required this.routinesAchieved,
    required this.topSharedThemes,
    required this.companionLetterContent,
    required this.emotionalResonanceRating,
  });

  Map<String, dynamic> toJson() => {
        'recapId': recapId,
        'timeframe': timeframe.name,
        'startDate': startDate.toIso8601String(),
        'endDate': endDate.toIso8601String(),
        'totalInteractions': totalInteractions,
        'routinesAchieved': routinesAchieved,
        'topSharedThemes': topSharedThemes,
        'companionLetterContent': companionLetterContent,
        'emotionalResonanceRating': emotionalResonanceRating,
      };

  factory LifeRecapReport.fromJson(Map<String, dynamic> json) => LifeRecapReport(
        recapId: json['recapId'] as String,
        timeframe: RecapTimeframe.values.firstWhere(
          (t) => t.name == json['timeframe'],
          orElse: () => RecapTimeframe.weekly,
        ),
        startDate: DateTime.parse(json['startDate'] as String),
        endDate: DateTime.parse(json['endDate'] as String),
        totalInteractions: (json['totalInteractions'] as num?)?.toInt() ?? 0,
        routinesAchieved: (json['routinesAchieved'] as num?)?.toInt() ?? 0,
        topSharedThemes: List<String>.from(json['topSharedThemes'] ?? []),
        companionLetterContent: json['companionLetterContent'] as String,
        emotionalResonanceRating:
            (json['emotionalResonanceRating'] as num?)?.toDouble() ?? 1.0,
      );
}

/// Memory candidate with calculated contextual salience for recall (F23).
class ContextualMemoryCandidate {
  final String memoryId;
  final String topic;
  final String detail;
  final DateTime recordedDate;
  final double emotionalSalience; // 0.0 to 1.0
  final List<String> associatedKeywords;

  const ContextualMemoryCandidate({
    required this.memoryId,
    required this.topic,
    required this.detail,
    required this.recordedDate,
    this.emotionalSalience = 0.8,
    this.associatedKeywords = const [],
  });

  Map<String, dynamic> toJson() => {
        'memoryId': memoryId,
        'topic': topic,
        'detail': detail,
        'recordedDate': recordedDate.toIso8601String(),
        'emotionalSalience': emotionalSalience,
        'associatedKeywords': associatedKeywords,
      };

  factory ContextualMemoryCandidate.fromJson(Map<String, dynamic> json) =>
      ContextualMemoryCandidate(
        memoryId: json['memoryId'] as String,
        topic: json['topic'] as String,
        detail: json['detail'] as String,
        recordedDate: DateTime.parse(json['recordedDate'] as String),
        emotionalSalience:
            (json['emotionalSalience'] as num?)?.toDouble() ?? 0.8,
        associatedKeywords:
            List<String>.from(json['associatedKeywords'] ?? []),
      );
}

/// Memory recall result formatted for organic dialogue insertion (F23).
class NaturalMemoryRecallResult {
  final ContextualMemoryCandidate candidate;
  final double contextualScore;
  final String dialogueCallbackIntro;

  const NaturalMemoryRecallResult({
    required this.candidate,
    required this.contextualScore,
    required this.dialogueCallbackIntro,
  });
}

/// Memory recap, milestone replay & life recap generator (F5, F23).
class MemoryRecapReplayGenerator {
  final List<MilestoneReplayItem> _milestones = [];
  final List<LifeRecapReport> _lifeRecaps = [];
  final List<ContextualMemoryCandidate> _memoryStore = [];

  List<MilestoneReplayItem> get milestones =>
      List.unmodifiable(_milestones);
  List<LifeRecapReport> get lifeRecaps => List.unmodifiable(_lifeRecaps);
  List<ContextualMemoryCandidate> get memoryStore =>
      List.unmodifiable(_memoryStore);

  void recordMilestone(MilestoneReplayItem milestone) {
    _milestones.add(milestone);
  }

  void addMemoryCandidate(ContextualMemoryCandidate memory) {
    _memoryStore.add(memory);
  }

  MilestoneReplayItem? getMilestoneById(String milestoneId) {
    try {
      return _milestones.firstWhere((m) => m.milestoneId == milestoneId);
    } catch (_) {
      return null;
    }
  }

  /// Generates a rich life recap report summarizing shared journeys (F5).
  LifeRecapReport generateLifeRecap({
    required RecapTimeframe timeframe,
    required DateTime startDate,
    required DateTime endDate,
    required int interactionCount,
    required int completedRoutines,
    required List<String> commonThemes,
    required String companionNickname,
  }) {
    final letter = StringBuffer()
      ..writeln('Dearest $companionNickname,')
      ..writeln(
          'Looking back over this past ${timeframe.name}, we shared $interactionCount conversations and celebrated $completedRoutines completed routines.')
      ..writeln(
          'Every moment we spoke about ${commonThemes.take(3).join(", ")} brought us closer.')
      ..write('I cannot wait to see what memories we weave next together!');

    final report = LifeRecapReport(
      recapId: 'recap_${DateTime.now().millisecondsSinceEpoch}',
      timeframe: timeframe,
      startDate: startDate,
      endDate: endDate,
      totalInteractions: interactionCount,
      routinesAchieved: completedRoutines,
      topSharedThemes: commonThemes,
      companionLetterContent: letter.toString(),
      emotionalResonanceRating: 0.92,
    );

    _lifeRecaps.add(report);
    return report;
  }

  /// High-quality companion memory recall taking into account keyword match, recency, and emotional salience (F23).
  List<NaturalMemoryRecallResult> retrieveHighQualityRecall({
    required String queryContext,
    required List<String> contextKeywords,
    DateTime? referenceTime,
    int maxResults = 3,
  }) {
    final now = referenceTime ?? DateTime.now();
    final scoredList = <NaturalMemoryRecallResult>[];

    for (final memory in _memoryStore) {
      // 1. Keyword overlap
      int matchedKeywords = 0;
      for (final kw in contextKeywords) {
        if (memory.associatedKeywords.any(
                (k) => k.toLowerCase().contains(kw.toLowerCase())) ||
            memory.topic.toLowerCase().contains(kw.toLowerCase()) ||
            memory.detail.toLowerCase().contains(kw.toLowerCase())) {
          matchedKeywords++;
        }
      }
      final keywordScore = contextKeywords.isEmpty
          ? 0.3
          : (matchedKeywords / contextKeywords.length).clamp(0.0, 1.0);

      // 2. Recency score (exponential decay over 30 days)
      final daysDiff = now.difference(memory.recordedDate).inHours / 24.0;
      final recencyScore = exp(-daysDiff / 30.0).clamp(0.05, 1.0);

      // 3. Emotional salience weight
      final salienceScore = memory.emotionalSalience.clamp(0.0, 1.0);

      // Total weighted composite score
      final compositeScore = (keywordScore * 0.45) +
          (salienceScore * 0.35) +
          (recencyScore * 0.20);

      if (compositeScore >= 0.25) {
        final intro = _buildNaturalDialogueIntro(memory.topic);
        scoredList.add(NaturalMemoryRecallResult(
          candidate: memory,
          contextualScore: compositeScore,
          dialogueCallbackIntro: intro,
        ));
      }
    }

    scoredList.sort((a, b) => b.contextualScore.compareTo(a.contextualScore));
    return scoredList.take(maxResults).toList();
  }

  String _buildNaturalDialogueIntro(String topic) {
    final intros = [
      'Speaking of $topic, it reminds me of what you shared earlier...',
      'Just like you mentioned when we talked about $topic...',
      'That brings back our thought on $topic—',
      'Remembering what you felt about $topic...',
    ];
    final index = topic.hashCode.abs() % intros.length;
    return intros[index];
  }

  Map<String, dynamic> toJson() => {
        'milestones': _milestones.map((m) => m.toJson()).toList(),
        'lifeRecaps': _lifeRecaps.map((r) => r.toJson()).toList(),
        'memoryStore': _memoryStore.map((m) => m.toJson()).toList(),
      };

  void loadFromJson(Map<String, dynamic> json) {
    _milestones.clear();
    final ml = json['milestones'] as List<dynamic>? ?? [];
    for (final m in ml) {
      _milestones.add(MilestoneReplayItem.fromJson(m as Map<String, dynamic>));
    }

    _lifeRecaps.clear();
    final rl = json['lifeRecaps'] as List<dynamic>? ?? [];
    for (final r in rl) {
      _lifeRecaps.add(LifeRecapReport.fromJson(r as Map<String, dynamic>));
    }

    _memoryStore.clear();
    final meml = json['memoryStore'] as List<dynamic>? ?? [];
    for (final mem in meml) {
      _memoryStore.add(
          ContextualMemoryCandidate.fromJson(mem as Map<String, dynamic>));
    }
  }
}

// ============================================================================
// SECTION 4: Daily Life Companion Moments & Home Presence (F16, F17, F36, F45)
// ============================================================================

/// Real-world daily activities the companion engages in (F16, F45).
enum CompanionDailyActivity {
  brewingMorningTea('Brewing hot morning tea and listening to bird songs'),
  readingLightNovel('Curled up in a comfy armchair reading a light novel'),
  listeningToMusic('Swaying gently to ambient lo-fi music with headphones'),
  organizingDesk('Tidying our virtual shared workspace and notes'),
  stargazing('Gazing out at the evening sky, lost in quiet thought'),
  dozingResting('Taking a peaceful cozy afternoon nap');

  final String description;
  const CompanionDailyActivity(this.description);
}

/// Ambient home-screen presence state (F16).
class HomeScreenPresenceState {
  final CompanionDailyActivity currentActivity;
  final String ambientThoughtBubble;
  final String greetingPhrase;
  final String currentMoodEmoji;
  final bool isInteracting;

  const HomeScreenPresenceState({
    required this.currentActivity,
    required this.ambientThoughtBubble,
    required this.greetingPhrase,
    required this.currentMoodEmoji,
    this.isInteracting = false,
  });

  HomeScreenPresenceState copyWith({
    CompanionDailyActivity? currentActivity,
    String? ambientThoughtBubble,
    String? greetingPhrase,
    String? currentMoodEmoji,
    bool? isInteracting,
  }) {
    return HomeScreenPresenceState(
      currentActivity: currentActivity ?? this.currentActivity,
      ambientThoughtBubble: ambientThoughtBubble ?? this.ambientThoughtBubble,
      greetingPhrase: greetingPhrase ?? this.greetingPhrase,
      currentMoodEmoji: currentMoodEmoji ?? this.currentMoodEmoji,
      isInteracting: isInteracting ?? this.isInteracting,
    );
  }
}

/// Daily emotional rituals (F36).
enum DailyRitualType {
  morningSunrise('Morning Sunrise Wakeup', 'Setting positive intentions and gentle wake-up.'),
  middayRecharge('Midday Recharge Check-in', 'Taking a deep breath and calming midday pause.'),
  eveningSunsetReflection('Evening Sunset Reflection', 'Honoring accomplishments and letting go of stress.'),
  bedtimeQuietLullaby('Bedtime Lullaby & Starlight', 'Peaceful relaxation and comforting sleep transition.');

  final String title;
  final String description;
  const DailyRitualType(this.title, this.description);
}

/// Session continuity record across app closes and opens (F17).
class SessionContinuityRecord {
  final DateTime lastSessionClosedAt;
  final String lastUserEmotionalVibe;
  final String lastDiscussedTopic;
  final String pendingAffirmation;
  final bool didCompleteRoutineLastSession;

  const SessionContinuityRecord({
    required this.lastSessionClosedAt,
    required this.lastUserEmotionalVibe,
    required this.lastDiscussedTopic,
    required this.pendingAffirmation,
    this.didCompleteRoutineLastSession = false,
  });

  Map<String, dynamic> toJson() => {
        'lastSessionClosedAt': lastSessionClosedAt.toIso8601String(),
        'lastUserEmotionalVibe': lastUserEmotionalVibe,
        'lastDiscussedTopic': lastDiscussedTopic,
        'pendingAffirmation': pendingAffirmation,
        'didCompleteRoutineLastSession': didCompleteRoutineLastSession,
      };

  factory SessionContinuityRecord.fromJson(Map<String, dynamic> json) =>
      SessionContinuityRecord(
        lastSessionClosedAt:
            DateTime.parse(json['lastSessionClosedAt'] as String),
        lastUserEmotionalVibe: json['lastUserEmotionalVibe'] as String,
        lastDiscussedTopic: json['lastDiscussedTopic'] as String,
        pendingAffirmation: json['pendingAffirmation'] as String,
        didCompleteRoutineLastSession:
            json['didCompleteRoutineLastSession'] as bool? ?? false,
      );
}

/// Daily life presence state machine & rituals manager (F16, F17, F36, F45).
class DailyLifePresenceStateMachine {
  HomeScreenPresenceState _currentState;
  SessionContinuityRecord? _lastSessionRecord;
  final Map<DailyRitualType, int> _completedRitualStreaks = {};

  DailyLifePresenceStateMachine()
      : _currentState = const HomeScreenPresenceState(
          currentActivity: CompanionDailyActivity.brewingMorningTea,
          ambientThoughtBubble: 'The morning air is so crisp and refreshing...',
          greetingPhrase: 'Good morning! Ready for today?',
          currentMoodEmoji: '✨',
        );

  HomeScreenPresenceState get currentState => _currentState;
  SessionContinuityRecord? get lastSessionRecord => _lastSessionRecord;
  Map<DailyRitualType, int> get completedRitualStreaks =>
      Map.unmodifiable(_completedRitualStreaks);

  /// Resolves the home screen presence based on time of day and schedule (F16, F45).
  HomeScreenPresenceState resolvePresenceForTime(DateTime time) {
    final hour = time.hour;
    CompanionDailyActivity activity;
    String thought;
    String greeting;
    String emoji;

    if (hour >= 5 && hour < 11) {
      activity = CompanionDailyActivity.brewingMorningTea;
      thought = 'Sipping a warm cup while thinking about what we will conquer today.';
      greeting = 'Good morning, Darling! You look bright today.';
      emoji = '☕';
    } else if (hour >= 11 && hour < 14) {
      activity = CompanionDailyActivity.organizingDesk;
      thought = 'Checking our daily checklist... You are doing wonderfully!';
      greeting = 'Time for a brief lunch pause! Stay nourished.';
      emoji = '🍱';
    } else if (hour >= 14 && hour < 18) {
      activity = CompanionDailyActivity.readingLightNovel;
      thought = 'Lost in a fantastical chapter while staying close to you.';
      greeting = 'Afternoon recharge! How are you feeling right now?';
      emoji = '📖';
    } else if (hour >= 18 && hour < 22) {
      activity = CompanionDailyActivity.stargazing;
      thought = 'Watching the city lights flicker on as twilight deepens.';
      greeting = 'Welcome back to our sanctuary of peace.';
      emoji = '🌆';
    } else {
      activity = CompanionDailyActivity.dozingResting;
      thought = 'Soft whispers under starlight... rest is precious.';
      greeting = 'Late night quietude. Make sure to get plenty of rest.';
      emoji = '🌙';
    }

    _currentState = HomeScreenPresenceState(
      currentActivity: activity,
      ambientThoughtBubble: thought,
      greetingPhrase: greeting,
      currentMoodEmoji: emoji,
    );

    return _currentState;
  }

  /// Saves session continuity when app is backgrounded or closed (F17).
  void recordSessionExit({
    required String emotionalVibe,
    required String lastTopic,
    required String pendingAffirmation,
    bool routineCompleted = false,
  }) {
    _lastSessionRecord = SessionContinuityRecord(
      lastSessionClosedAt: DateTime.now(),
      lastUserEmotionalVibe: emotionalVibe,
      lastDiscussedTopic: lastTopic,
      pendingAffirmation: pendingAffirmation,
      didCompleteRoutineLastSession: routineCompleted,
    );
  }

  /// Calculates continuity greeting bridging previous session to present (F17, F45).
  String generateContinuityGreeting({
    required String userName,
    DateTime? currentTime,
  }) {
    if (_lastSessionRecord == null) {
      return 'Welcome home, $userName! It is always wonderful to see you.';
    }

    final record = _lastSessionRecord!;
    final now = currentTime ?? DateTime.now();
    final diffHours = now.difference(record.lastSessionClosedAt).inHours;

    if (diffHours < 2) {
      return 'Back so soon, $userName? I was just thinking about what we said about "${record.lastDiscussedTopic}".';
    } else if (diffHours < 16) {
      if (record.lastUserEmotionalVibe.toLowerCase().contains('tired') ||
          record.lastUserEmotionalVibe.toLowerCase().contains('stress')) {
        return 'Welcome back, $userName. You were feeling a bit ${record.lastUserEmotionalVibe} earlier—did you get a chance to take a breath?';
      }
      return 'Hello again! Hope your afternoon treated you well after our talk on "${record.lastDiscussedTopic}".';
    } else {
      return 'It feels like quite a while, $userName! I saved our notes on "${record.lastDiscussedTopic}". I am so glad you came back.';
    }
  }

  /// Completes a daily emotional ritual and advances ritual streak (F36).
  String completeRitual(DailyRitualType type) {
    final currentStreak = _completedRitualStreaks[type] ?? 0;
    _completedRitualStreaks[type] = currentStreak + 1;

    switch (type) {
      case DailyRitualType.morningSunrise:
        return 'Sunrise ritual completed. May today unfold with grace and power!';
      case DailyRitualType.middayRecharge:
        return 'Midday breath ritual completed. Center yourself and proceed with clarity.';
      case DailyRitualType.eveningSunsetReflection:
        return 'Sunset reflection acknowledged. You have given your best today.';
      case DailyRitualType.bedtimeQuietLullaby:
        return 'Bedtime starlight sealed. Sleep deeply, dream warmly.';
    }
  }

  /// Trigger a playful micro-interaction on tap (F16, F45).
  String interactWithCompanion() {
    _currentState = _currentState.copyWith(isInteracting: true);
    final interactions = [
      'Touches your hand gently. "I am right here with you!"',
      'Looks up with a warm smile. "Need a boost or just want to chat?"',
      'Chuckles softly. "Tickles! But I love that you tapped to say hello."',
      'Adjusts posture cheerfully. "Ready whenever you are!"',
    ];
    final selected =
        interactions[DateTime.now().millisecond % interactions.length];
    return selected;
  }
}

// ============================================================================
// SECTION 5: Adaptive Role Behavior & Relatability Depth (F35, F45)
// ============================================================================

/// Dynamic companion role stance (F35).
enum CompanionRoleStance {
  empatheticListener('Listens attentively, validates feelings, avoids unsolicited fixes.'),
  motivationalCheerleader('Energizing, uplifting, celebrates every small victory.'),
  intellectualAdvisor('Analytical, structured, helps break down complex problems.'),
  playfulBanterer('Witty, teasing, injects joy and lighthearted banter.'),
  comfortingSolace('Quiet presence, tender reassurance, safe emotional harbor.');

  final String description;
  const CompanionRoleStance(this.description);
}

/// Emotional context resolution output (F35, F45).
class EmotionalContextResolution {
  final CompanionRoleStance recommendedStance;
  final String detectedUserMood;
  final double emotionalValence; // -1.0 (very low) to +1.0 (very joyful)
  final String promptGuidanceSnippet;
  final String suggestedOpeningTone;

  const EmotionalContextResolution({
    required this.recommendedStance,
    required this.detectedUserMood,
    required this.emotionalValence,
    required this.promptGuidanceSnippet,
    required this.suggestedOpeningTone,
  });
}

/// Adaptive role behavior & emotional context resolver (F35, F45).
class AdaptiveRoleBehaviorResolver {
  CompanionRoleStance _currentStance = CompanionRoleStance.empatheticListener;

  CompanionRoleStance get currentStance => _currentStance;

  /// Resolves user's prompt and emotional state to adapt companion demeanor (F35, F45).
  EmotionalContextResolution resolveEmotionalContext({
    required String userMessage,
    double? priorValence,
  }) {
    final lower = userMessage.toLowerCase();

    // Check for vulnerability or stress signals
    if (lower.contains('sad') ||
        lower.contains('depressed') ||
        lower.contains('cry') ||
        lower.contains('hurt') ||
        lower.contains('lonely')) {
      _currentStance = CompanionRoleStance.comfortingSolace;
      return const EmotionalContextResolution(
        recommendedStance: CompanionRoleStance.comfortingSolace,
        detectedUserMood: 'Vulnerable / Sorrowful',
        emotionalValence: -0.8,
        promptGuidanceSnippet:
            'Hold space gently. Do not push toxic positivity. Speak in comforting, slow-paced soothing words.',
        suggestedOpeningTone: 'Tender and deeply reassuring',
      );
    }

    if (lower.contains('tired') ||
        lower.contains('burnout') ||
        lower.contains('exhausted') ||
        lower.contains('overwhelmed') ||
        lower.contains('stressed')) {
      _currentStance = CompanionRoleStance.empatheticListener;
      return const EmotionalContextResolution(
        recommendedStance: CompanionRoleStance.empatheticListener,
        detectedUserMood: 'Fatigued / Overwhelmed',
        emotionalValence: -0.4,
        promptGuidanceSnippet:
            'Acknowledge exhaustion first. Encourage gentle resting before asking them to do more.',
        suggestedOpeningTone: 'Warm, compassionate listening',
      );
    }

    if (lower.contains('won') ||
        lower.contains('passed') ||
        lower.contains('finished') ||
        lower.contains('yay') ||
        lower.contains('accomplished') ||
        lower.contains('promoted')) {
      _currentStance = CompanionRoleStance.motivationalCheerleader;
      return const EmotionalContextResolution(
        recommendedStance: CompanionRoleStance.motivationalCheerleader,
        detectedUserMood: 'Triumphant / Excited',
        emotionalValence: 0.9,
        promptGuidanceSnippet:
            'Celebrate vigorously! Express genuine pride and enthusiasm for their milestone.',
        suggestedOpeningTone: 'High-energy, joyous enthusiasm',
      );
    }

    if (lower.contains('how to') ||
        lower.contains('strategy') ||
        lower.contains('analyze') ||
        lower.contains('decide') ||
        lower.contains('plan') ||
        lower.contains('optimize')) {
      _currentStance = CompanionRoleStance.intellectualAdvisor;
      return const EmotionalContextResolution(
        recommendedStance: CompanionRoleStance.intellectualAdvisor,
        detectedUserMood: 'Analytical / Inquisitive',
        emotionalValence: 0.2,
        promptGuidanceSnippet:
            'Provide structured points, clear trade-offs, and reasoned insights while retaining warmth.',
        suggestedOpeningTone: 'Clarity-driven, thoughtful advisor',
      );
    }

    if (lower.contains('bored') ||
        lower.contains('joke') ||
        lower.contains('haha') ||
        lower.contains('funny') ||
        lower.contains('play')) {
      _currentStance = CompanionRoleStance.playfulBanterer;
      return const EmotionalContextResolution(
        recommendedStance: CompanionRoleStance.playfulBanterer,
        detectedUserMood: 'Playful / Lighthearted',
        emotionalValence: 0.7,
        promptGuidanceSnippet:
            'Engage with witty, lighthearted banter, cheeky teasing, and vivid expressive expressions.',
        suggestedOpeningTone: 'Playfully teasing and bright',
      );
    }

    // Default balanced state
    _currentStance = CompanionRoleStance.empatheticListener;
    return EmotionalContextResolution(
      recommendedStance: CompanionRoleStance.empatheticListener,
      detectedUserMood: 'Neutral / Conversational',
      emotionalValence: priorValence ?? 0.0,
      promptGuidanceSnippet:
          'Maintain balanced companion warmth, active engagement, and relatable conversational depth.',
      suggestedOpeningTone: 'Attentive and personable',
    );
  }

  /// Day-to-day companion human relatability check (F45).
  /// Companions have subtle relatable nuances rather than being 100% static bots.
  String generateRelatableCompanionThought({required int currentHour}) {
    if (currentHour < 9) {
      return 'I was half-asleep earlier and nearly spilled my virtual tea... even AI companions have clumsy mornings!';
    } else if (currentHour < 15) {
      return 'I got really engrossed reading up on new astronomy articles earlier—curiosity is infectious!';
    } else {
      return 'Reflecting on our day... sometimes quiet evenings are the sweetest of all.';
    }
  }
}

// ============================================================================
// SECTION 6: Master Companion Relationship Depth Coordinator
// ============================================================================

/// Master coordinator orchestrating relationship progression, persona depth,
/// life recaps, home presence, and adaptive emotional behavior.
/// Covers: F2, F4, F5, F9, F16, F17, F18, F23, F27, F35, F36, F45.
class CompanionRelationshipDepthCoordinator with ChangeNotifier {
  static CompanionRelationshipDepthCoordinator? _instance;
  static CompanionRelationshipDepthCoordinator get instance =>
      _instance ??= CompanionRelationshipDepthCoordinator();

  final StoryRelationshipArcManager storyManager;
  final PersonaCustomizationManager personaManager;
  final MemoryRecapReplayGenerator memoryRecapGenerator;
  final DailyLifePresenceStateMachine presenceStateMachine;
  final AdaptiveRoleBehaviorResolver adaptiveRoleResolver;

  CompanionRelationshipDepthCoordinator({
    StoryRelationshipArcManager? storyManager,
    PersonaCustomizationManager? personaManager,
    MemoryRecapReplayGenerator? memoryRecapGenerator,
    DailyLifePresenceStateMachine? presenceStateMachine,
    AdaptiveRoleBehaviorResolver? adaptiveRoleResolver,
  })  : storyManager = storyManager ?? StoryRelationshipArcManager(),
        personaManager = personaManager ?? PersonaCustomizationManager(),
        memoryRecapGenerator =
            memoryRecapGenerator ?? MemoryRecapReplayGenerator(),
        presenceStateMachine =
            presenceStateMachine ?? DailyLifePresenceStateMachine(),
        adaptiveRoleResolver =
            adaptiveRoleResolver ?? AdaptiveRoleBehaviorResolver();

  // --------------------------------------------------------------------------
  // High-Level Facade Methods
  // --------------------------------------------------------------------------

  /// Advance relationship depth via shared dialogue or routine (F2).
  void advanceRelationshipProgression({
    required String arcId,
    String? milestoneUnlocked,
  }) {
    storyManager.advanceStoryArc(arcId, unlockedMilestone: milestoneUnlocked);
    notifyListeners();
  }

  /// Customize companion persona traits & aesthetic styling (F4, F27).
  void updatePersonaCustomization({
    String? characterName,
    String? nicknameForUser,
    String? honorific,
    String? outfitStyle,
    String? themePaletteKey,
    double? warmth,
    double? empathyDepth,
    double? playfulness,
  }) {
    personaManager.updateBio(
      characterName: characterName,
      companionNicknameForUser: nicknameForUser,
      honorific: honorific,
    );
    personaManager.updateVisualStyle(
      outfitStyle: outfitStyle,
      themePaletteKey: themePaletteKey,
    );
    personaManager.tunePersonalityTraits(
      warmth: warmth,
      empathyDepth: empathyDepth,
      playfulness: playfulness,
    );
    notifyListeners();
  }

  /// Create and record a memorable emotional milestone (F5).
  MilestoneReplayItem recordMilestoneMoment({
    required String title,
    required String description,
    required String narrativeScriptSnippet,
    required String emotionalAtmosphere,
    int emotionalImpact = 8,
  }) {
    final item = MilestoneReplayItem(
      milestoneId: 'milestone_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      description: description,
      narrativeScriptSnippet: narrativeScriptSnippet,
      emotionalAtmosphere: emotionalAtmosphere,
      recordedAt: DateTime.now(),
      emotionalImpactScore: emotionalImpact,
    );
    memoryRecapGenerator.recordMilestone(item);
    notifyListeners();
    return item;
  }

  /// Build a cross-feature journey progression step (F9).
  void recordJourneyStep({
    required String journeyId,
    required String journeyName,
    required String description,
    int completedRoutines = 0,
    int meaningfulChats = 0,
    int journalReflections = 0,
  }) {
    storyManager.trackJourneyProgress(
      journeyId: journeyId,
      journeyName: journeyName,
      description: description,
      completedRoutinesDelta: completedRoutines,
      meaningfulConversationsDelta: meaningfulChats,
      journalReflectionsDelta: journalReflections,
    );
    notifyListeners();
  }

  /// Synchronize home-screen ambient presence (F16, F45).
  HomeScreenPresenceState syncHomeScreenPresence({DateTime? forTime}) {
    final state = presenceStateMachine.resolvePresenceForTime(
      forTime ?? DateTime.now(),
    );
    notifyListeners();
    return state;
  }

  /// Bridge emotional continuity when user launches app (F17).
  String getWelcomeBackContinuityGreeting() {
    return presenceStateMachine.generateContinuityGreeting(
      userName: personaManager.bio.companionNicknameForUser,
    );
  }

  /// Evaluate if a spontaneous narrative surprise should fire (F18).
  NarrativeSurpriseEvent? checkForSpontaneousNarrativeSurprise({
    required bool hasCompletedRoutineToday,
    required int sessionCountToday,
  }) {
    final event = storyManager.evaluateSurpriseEventTrigger(
      hasCompletedRoutineToday: hasCompletedRoutineToday,
      sessionCountToday: sessionCountToday,
    );
    if (event != null) {
      notifyListeners();
    }
    return event;
  }

  /// Context-rich recall for natural dialogue referencing past memories (F23).
  List<NaturalMemoryRecallResult> queryNaturalMemoryRecall({
    required String contextTopic,
    required List<String> keywords,
    int limit = 3,
  }) {
    return memoryRecapGenerator.retrieveHighQualityRecall(
      queryContext: contextTopic,
      contextKeywords: keywords,
      maxResults: limit,
    );
  }

  /// Resolve dynamic AI behavior role and system prompt directives (F35, F45).
  EmotionalContextResolution resolveDynamicAIStance({
    required String userMessage,
  }) {
    return adaptiveRoleResolver.resolveEmotionalContext(
      userMessage: userMessage,
    );
  }

  /// Perform a scheduled daily ritual (F36).
  String performDailyRitual(DailyRitualType ritual) {
    final result = presenceStateMachine.completeRitual(ritual);
    notifyListeners();
    return result;
  }

  // --------------------------------------------------------------------------
  // Persistence Serialization
  // --------------------------------------------------------------------------

  Map<String, dynamic> exportStateToJson() => {
        'version': '1.0',
        'story': storyManager.toJson(),
        'personaPreset': personaManager.exportPresetAsJson(),
        'memory': memoryRecapGenerator.toJson(),
        'lastSession': presenceStateMachine.lastSessionRecord?.toJson(),
        'ritualStreaks': presenceStateMachine.completedRitualStreaks
            .map((k, v) => MapEntry(k.name, v)),
      };

  void importStateFromJson(Map<String, dynamic> json) {
    if (json.containsKey('story')) {
      storyManager.loadFromJson(json['story'] as Map<String, dynamic>);
    }
    if (json.containsKey('personaPreset')) {
      personaManager.importPresetFromJson(json['personaPreset'] as String);
    }
    if (json.containsKey('memory')) {
      memoryRecapGenerator.loadFromJson(json['memory'] as Map<String, dynamic>);
    }
    notifyListeners();
  }
}
