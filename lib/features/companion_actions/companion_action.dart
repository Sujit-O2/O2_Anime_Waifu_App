import 'package:flutter/material.dart';

/// Grouping used by the companion quick-action launcher and settings screen.
enum CompanionActionCategory {
  character,
  games,
  surprise,
  voice,
  effects,
  more;

  String get label => switch (this) {
    character => 'Character',
    games => 'Games',
    surprise => 'Surprise',
    voice => 'Voice',
    effects => 'Effects',
    more => 'More',
  };

  IconData get icon => switch (this) {
    character => Icons.favorite_outline_rounded,
    games => Icons.sports_esports_outlined,
    surprise => Icons.bolt_outlined,
    voice => Icons.mic_none_rounded,
    effects => Icons.auto_awesome_outlined,
    more => Icons.apps_outlined,
  };
}

/// Short visual feedback played by the launcher icon when an action runs.
enum CompanionActionFeedback { none, pulse, glow, bounce }

/// Stable identifiers. Persisted preferences reference these, so never rename.
abstract final class CompanionActionIds {
  static const characterHappy = 'character_happy';
  static const characterAngry = 'character_angry';
  static const characterShy = 'character_shy';
  static const characterSad = 'character_sad';
  static const characterSurprised = 'character_surprised';
  static const characterCute = 'character_cute';
  static const characterPose = 'character_pose';
  static const characterRandomMood = 'character_random_mood';
  static const characterRandomReaction = 'character_random_reaction';

  static const gameTwentyQuestions = 'game_20_questions';
  static const gameTruthOrDare = 'game_truth_or_dare';
  static const gameRockPaperScissors = 'game_rps';
  static const gameGuessCharacter = 'game_guess_character';
  static const gameMemory = 'game_memory';
  static const gameQuiz = 'game_quiz';
  static const gameRiddles = 'game_riddles';

  static const galleryAction = 'gallery_action';
  static const cameraAction = 'camera_action';
  static const webSearchAction = 'web_search_action';
  static const appLauncherAction = 'app_launcher_action';

  static const surpriseConversation = 'surprise_conversation';
  static const surpriseFunny = 'surprise_funny';
  static const surpriseRomantic = 'surprise_romantic';
  static const surpriseQuestion = 'surprise_question';
  static const surpriseReaction = 'surprise_reaction';
  static const surpriseEvent = 'surprise_event';

  static const voiceConversation = 'voice_conversation';
  static const voiceReaction = 'voice_reaction';
  static const voiceShortcuts = 'voice_shortcuts';
  static const voiceSpeechAnimation = 'voice_speech_animation';

  static const effectCharacterAnimation = 'effect_character_animation';
  static const effectFacialExpression = 'effect_facial_expression';
  static const effectChatEffects = 'effect_chat_effects';
  static const effectReactionAnimation = 'effect_reaction_animation';
  static const effectPoseTransitions = 'effect_pose_transitions';

  static const moreAllActions = 'more_all_actions';
  static const moreCustomize = 'more_customize';
}

/// Immutable metadata for one launcher shortcut.
@immutable
class CompanionActionDefinition {
  const CompanionActionDefinition({
    required this.id,
    required this.label,
    required this.icon,
    required this.category,
    this.description = '',
    this.feedback = CompanionActionFeedback.pulse,
    this.supported = true,
    this.pendingNote,
    this.enabledByDefault = true,
  });

  final String id;
  final String label;
  final IconData icon;
  final CompanionActionCategory category;
  final String description;
  final CompanionActionFeedback feedback;

  /// False when the underlying feature does not exist yet. Pending actions are
  /// never registered as executable and are shown with a "SOON" badge.
  final bool supported;
  final String? pendingNote;
  final bool enabledByDefault;

  CompanionActionDefinition copyWith({
    String? label,
    bool? supported,
    String? pendingNote,
  }) {
    return CompanionActionDefinition(
      id: id,
      label: label ?? this.label,
      icon: icon,
      category: category,
      description: description,
      feedback: feedback,
      supported: supported ?? this.supported,
      pendingNote: pendingNote ?? this.pendingNote,
      enabledByDefault: enabledByDefault,
    );
  }
}

/// Static catalogue. The chat screen supplies execution handlers at runtime by
/// registering [CompanionAction]s built from these definitions.
abstract final class CompanionActionCatalog {
  static const definitions = <CompanionActionDefinition>[
    CompanionActionDefinition(
      id: CompanionActionIds.characterHappy,
      label: 'Happy',
      icon: Icons.sentiment_satisfied_alt_rounded,
      category: CompanionActionCategory.character,
      description: 'Switch Zero Two to a happy expression',
      feedback: CompanionActionFeedback.bounce,
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.characterAngry,
      label: 'Angry',
      icon: Icons.sentiment_very_dissatisfied_rounded,
      category: CompanionActionCategory.character,
      description: 'Switch Zero Two to a tsundere expression',
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.characterShy,
      label: 'Shy',
      icon: Icons.favorite_border_rounded,
      category: CompanionActionCategory.character,
      description: 'Switch Zero Two to a shy expression',
      feedback: CompanionActionFeedback.glow,
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.characterSad,
      label: 'Sad',
      icon: Icons.sentiment_dissatisfied_rounded,
      category: CompanionActionCategory.character,
      description: 'Switch Zero Two to a sad expression',
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.characterSurprised,
      label: 'Surprised',
      icon: Icons.visibility_outlined,
      category: CompanionActionCategory.character,
      description: 'Switch Zero Two to a surprised expression',
      feedback: CompanionActionFeedback.bounce,
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.characterCute,
      label: 'Cute',
      icon: Icons.auto_awesome_rounded,
      category: CompanionActionCategory.character,
      description: 'A cute gesture from Zero Two',
      feedback: CompanionActionFeedback.bounce,
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.characterPose,
      label: 'Poses',
      icon: Icons.accessibility_new_rounded,
      category: CompanionActionCategory.character,
      description: 'Character pose presets',
      supported: false,
      enabledByDefault: false,
      pendingNote: 'Pose assets are not wired into the avatar yet.',
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.characterRandomMood,
      label: 'Random Mood',
      icon: Icons.shuffle_rounded,
      category: CompanionActionCategory.character,
      description: 'Pick a random supported expression',
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.characterRandomReaction,
      label: 'Random Reaction',
      icon: Icons.emoji_emotions_outlined,
      category: CompanionActionCategory.character,
      description: 'Pick a random companion reaction',
    ),

    CompanionActionDefinition(
      id: CompanionActionIds.gameTwentyQuestions,
      label: '20 Questions',
      icon: Icons.quiz_outlined,
      category: CompanionActionCategory.games,
      description: 'Open the 20 Questions game',
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.gameTruthOrDare,
      label: 'Truth or Dare',
      icon: Icons.flip_rounded,
      category: CompanionActionCategory.games,
      description: 'Open Truth or Dare',
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.gameRockPaperScissors,
      label: 'RPS',
      icon: Icons.front_hand_rounded,
      category: CompanionActionCategory.games,
      description: 'Play Rock Paper Scissors in chat',
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.gameGuessCharacter,
      label: 'Guess Character',
      icon: Icons.theater_comedy_outlined,
      category: CompanionActionCategory.games,
      description: 'Start a guess-the-character round in chat',
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.gameMemory,
      label: 'Memory',
      icon: Icons.view_module_outlined,
      category: CompanionActionCategory.games,
      description: 'Open the memory match game',
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.gameQuiz,
      label: 'Quiz',
      icon: Icons.question_answer_outlined,
      category: CompanionActionCategory.games,
      description: 'Open the anime quiz',
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.gameRiddles,
      label: 'Riddles',
      icon: Icons.lightbulb_outline_rounded,
      category: CompanionActionCategory.games,
      description: 'Ask Zero Two for a riddle in chat',
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.galleryAction,
      label: 'Gallery',
      icon: Icons.photo_library_rounded,
      category: CompanionActionCategory.more,
      description: 'Open the image gallery',
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.cameraAction,
      label: 'Camera',
      icon: Icons.camera_alt_rounded,
      category: CompanionActionCategory.more,
      description: 'Take a photo or video',
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.webSearchAction,
      label: 'Web Search',
      icon: Icons.public_rounded,
      category: CompanionActionCategory.more,
      description: 'Search the web',
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.appLauncherAction,
      label: 'App Launcher',
      icon: Icons.apps_rounded,
      category: CompanionActionCategory.more,
      description: 'Open installed apps',
    ),

    CompanionActionDefinition(
      id: CompanionActionIds.surpriseConversation,
      label: 'Talk',
      icon: Icons.forum_outlined,
      category: CompanionActionCategory.surprise,
      description: 'Start a random conversation',
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.surpriseFunny,
      label: 'Funny',
      icon: Icons.sentiment_very_satisfied_outlined,
      category: CompanionActionCategory.surprise,
      description: 'Ask for a funny interaction',
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.surpriseRomantic,
      label: 'Romantic',
      icon: Icons.favorite_rounded,
      category: CompanionActionCategory.surprise,
      description: 'Ask for a romantic moment',
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.surpriseQuestion,
      label: 'Question',
      icon: Icons.help_outline_rounded,
      category: CompanionActionCategory.surprise,
      description: 'Get an unexpected question',
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.surpriseReaction,
      label: 'Reaction',
      icon: Icons.bolt_rounded,
      category: CompanionActionCategory.surprise,
      description: 'Surprise with a random reaction',
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.surpriseEvent,
      label: 'Event',
      icon: Icons.celebration_outlined,
      category: CompanionActionCategory.surprise,
      description: 'Trigger a special surprise event',
      feedback: CompanionActionFeedback.glow,
    ),

    CompanionActionDefinition(
      id: CompanionActionIds.voiceConversation,
      label: 'Voice Chat',
      icon: Icons.mic_none_rounded,
      category: CompanionActionCategory.voice,
      description: 'Start or stop the live voice conversation loop',
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.voiceReaction,
      label: 'Voice Mood',
      icon: Icons.graphic_eq_rounded,
      category: CompanionActionCategory.voice,
      description: 'Reply with a randomized voice emotion',
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.voiceShortcuts,
      label: 'Shortcuts',
      icon: Icons.keyboard_voice_outlined,
      category: CompanionActionCategory.voice,
      description: 'Filter the launcher to voice actions',
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.voiceSpeechAnimation,
      label: 'Speech',
      icon: Icons.record_voice_over_outlined,
      category: CompanionActionCategory.voice,
      description: 'Replay the last reply with lip sync',
    ),

    CompanionActionDefinition(
      id: CompanionActionIds.effectCharacterAnimation,
      label: 'Animate',
      icon: Icons.directions_run_outlined,
      category: CompanionActionCategory.effects,
      description: 'Play a character animation',
      feedback: CompanionActionFeedback.bounce,
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.effectFacialExpression,
      label: 'Face',
      icon: Icons.face_outlined,
      category: CompanionActionCategory.effects,
      description: 'Cycle a facial expression',
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.effectChatEffects,
      label: 'Effects',
      icon: Icons.auto_awesome_mosaic_outlined,
      category: CompanionActionCategory.effects,
      description: 'Play an animated chat effect',
      feedback: CompanionActionFeedback.glow,
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.effectReactionAnimation,
      label: 'React',
      icon: Icons.favorite_outline_rounded,
      category: CompanionActionCategory.effects,
      description: 'Play a reaction animation',
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.effectPoseTransitions,
      label: 'Transitions',
      icon: Icons.self_improvement_outlined,
      category: CompanionActionCategory.effects,
      description: 'Pose-to-pose transitions',
      supported: false,
      enabledByDefault: false,
      pendingNote: 'Pose transitions are not available in this build.',
    ),

    CompanionActionDefinition(
      id: CompanionActionIds.moreAllActions,
      label: 'All',
      icon: Icons.apps_outlined,
      category: CompanionActionCategory.more,
      description: 'Expand every registered shortcut',
    ),
    CompanionActionDefinition(
      id: CompanionActionIds.moreCustomize,
      label: 'Customize',
      icon: Icons.tune_rounded,
      category: CompanionActionCategory.more,
      description: 'Open Companion Quick Actions settings',
    ),
  ];

  static final Map<String, CompanionActionDefinition> byId = {
    for (final definition in definitions) definition.id: definition,
  };

  static List<String> get defaultEnabledIds => [
    for (final definition in definitions)
      if (definition.enabledByDefault) definition.id,
  ];

  static List<String> get allIds => [
    for (final definition in definitions) definition.id,
  ];

  static CompanionActionDefinition? find(String id) => byId[id];
}
