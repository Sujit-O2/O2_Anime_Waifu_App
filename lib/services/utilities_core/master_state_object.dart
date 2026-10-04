import 'package:anime_waifu/services/ai_personalization/attention_strategy.dart';
import 'package:anime_waifu/services/ai_personalization/attention_focus_system.dart';
import 'package:anime_waifu/services/ai_personalization/context_awareness_service.dart';
import 'package:anime_waifu/services/ai_personalization/emotional_moment_engine.dart';
import 'package:anime_waifu/services/ai_personalization/personal_world_builder.dart';
import 'package:anime_waifu/services/ai_personalization/personality_engine.dart';
import 'package:anime_waifu/services/ai_personalization/real_world_presence_engine.dart';
import 'package:anime_waifu/services/ai_personalization/self_initiated_topics.dart';
import 'package:anime_waifu/services/ai_personalization/self_reflection_service.dart';
import 'package:anime_waifu/services/ai_personalization/simulated_life_loop.dart';
import 'package:anime_waifu/services/memory_context/conversation_thread_memory.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/services/user_profile/habit_life_service.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// MasterStateObject
///
/// THE central brain of the entire AI presence system.
///
/// Aggregates signals from all sub-engines into a single coherent snapshot
/// that drives EVERYTHING:
/// • System prompt construction
/// • Response behavior
/// • Proactive message routing
/// • World state updates
///
/// This is what the user specified as the "master state object."
/// ─────────────────────────────────────────────────────────────────────────────
class MasterStateObject {
  final PersonalityEngine _pe;
  final AffectionService _affSvc;
  final SimulatedLifeLoop _lifeSvc;
  final AttentionFocusSystem _attn;
  final RealWorldPresenceEngine _presence;
  final PersonalWorldBuilder _world;
  final HabitLifeService _habit;
  final EmotionalMomentEngine _emotion;
  final ConversationThreadMemory _threads;
  final SelfReflectionService _selfReflection;
  final ConversationPresenceService _presenceSvc;
  final SelfInitiatedTopicsService _initiatedTopics;
  final AttentionStrategy _attentionStrategy;

  MasterStateObject({
    PersonalityEngine? pe,
    AffectionService? affSvc,
    SimulatedLifeLoop? lifeSvc,
    AttentionFocusSystem? attn,
    RealWorldPresenceEngine? presence,
    PersonalWorldBuilder? world,
    HabitLifeService? habit,
    EmotionalMomentEngine? emotion,
    ConversationThreadMemory? threads,
    SelfReflectionService? selfReflection,
    ConversationPresenceService? presenceSvc,
    SelfInitiatedTopicsService? initiatedTopics,
    AttentionStrategy? attentionStrategy,
  })  : _pe = pe ?? PersonalityEngine.instance,
        _affSvc = affSvc ?? AffectionService.instance,
        _lifeSvc = lifeSvc ?? SimulatedLifeLoop.instance,
        _attn = attn ?? AttentionFocusSystem.instance,
        _presence = presence ?? RealWorldPresenceEngine.instance,
        _world = world ?? PersonalWorldBuilder.instance,
        _habit = habit ?? HabitLifeService.instance,
        _emotion = emotion ?? EmotionalMomentEngine.instance,
        _threads = threads ?? ConversationThreadMemory.instance,
        _selfReflection = selfReflection ?? SelfReflectionService.instance,
        _presenceSvc = presenceSvc ?? ConversationPresenceService.instance,
        _initiatedTopics = initiatedTopics ?? SelfInitiatedTopicsService.instance,
        _attentionStrategy = attentionStrategy ?? AttentionStrategy();

  // ── Cached snapshot ────────────────────────────────────────────────────────
  MasterSnapshot? _lastSnapshot;

  /// Get the latest snapshot (builds fresh if null)
  Future<MasterSnapshot> getSnapshot() async {
    final snap = await _buildSnapshot();
    _lastSnapshot = snap;
    return snap;
  }

  MasterSnapshot? get lastSnapshot => _lastSnapshot;

  // ── Snapshot Builder ───────────────────────────────────────────────────────
  Future<MasterSnapshot> _buildSnapshot() async {
    final pe = _pe;
    final affSvc = _affSvc;
    final lifeSvc = _lifeSvc;
    final attn = _attn;
    final presence = _presence;
    final world = _world;
    final habit = _habit;
    final emotion = _emotion;

    // Collect active conversation thread topics
    final threads = // TODO(Architecture): Migrate _threads to DI
_threads.allThreads;
    final activeTopics = threads.entries
        .where(
            (e) => DateTime.now().difference(e.value.lastUpdated).inHours < 24)
        .map((e) => e.key)
        .take(3)
        .toList();

    return MasterSnapshot(
      // ── Personality & Emotion ─────────────────────────────────────────────
      personalityAffection: pe.affection,
      personalityJealousy: pe.jealousy,
      personalityTrust: pe.trust,
      personalityPlayfulness: pe.playfulness,
      personalityDependency: pe.dependency,
      mood: pe.mood.name,
      moodLabel: pe.mood.label,

      // ── Attention & Engagement ─────────────────────────────────────────────
      attentionLevel: attn.level,
      avgReplySpeedSeconds: attn.avgReplySpeedSeconds,
      silenceDuration: emotion.silenceDuration,

      // ── Life State ────────────────────────────────────────────────────────
      lifeState: lifeSvc.current,
      lifeEnergy: lifeSvc.energy,
      isAiSleeping: lifeSvc.isSleeping,

      // ── Real World Context ──────────────────────────────────────────────
      deviceContext: presence.current,

      // ── Relationship Progress ─────────────────────────────────────────────
      affectionPoints: affSvc.points,
      streakDays: affSvc.streakDays,
      worldLevel: world.world.level,
      worldTheme: world.world.theme,

      // ── Conversation State ────────────────────────────────────────────────
      activeThreadTopics: activeTopics,
      timeOfDay: ContextAwarenessService.getTimePeriod(),
      isWeekend: ContextAwarenessService.isWeekend,

      // ── Habit ──────────────────────────────────────────────────────────────
      routineHour: habit.model.routineHour,
      snapshotAt: DateTime.now(),
    );
  }

  // ── Master System Prompt Builder ───────────────────────────────────────────
  /// Aggregates all context blocks from all engines into one complete block.
  /// This replaces the per-engine calls with a single unified injection.
  Future<String> buildMasterContextBlock() async {
    final snap = await getSnapshot();
    final buf = StringBuffer();

    // Life state
    buf.write(// TODO(Architecture): Migrate _lifeSvc to DI
_lifeSvc.getLifeStateContextBlock());

    // Attention calibration
    buf.write(// TODO(Architecture): Migrate _attn to DI
_attn.getAttentionContextBlock());

    // Conversation threads (same-topic history)
    final currentTopic = snap.activeThreadTopics.firstOrNull ?? 'general';
    buf.write(_threads
        .getRelevantThreadsBlock(currentTopic));

    // World state
    buf.write(// TODO(Architecture): Migrate _world to DI
_world.getWorldContextBlock());

    // Real-world presence (app/music/motion)
    buf.write(// TODO(Architecture): Migrate _presence to DI
_presence.getPresenceContextBlock());

    // Habit pattern
    buf.write(// TODO(Architecture): Migrate _habit to DI
_habit.getHabitContextBlock());

    // Behaviour self-reflection
    buf.write(// TODO(Architecture): Migrate _selfReflection to DI
_selfReflection.getBehaviourContextBlock());

    // Attention-based instruction
    final instruction = _attentionStrategy.getInstruction(snap.attentionLevel);
    if (instruction.isNotEmpty) {
      buf.writeln(instruction);
    }

    // Silence state
    final silenceMins = snap.silenceDuration.inMinutes;
    const kSilenceThresholdMinutes = 5;
    if (silenceMins > kSilenceThresholdMinutes) {
      buf.writeln(
          '// User has been quiet for $silenceMins minute(s). React to this naturally.');
    }

    // World-based atmosphere hint
    buf.writeln(
        '// Shared world: Level ${snap.worldLevel} — ${snap.worldTheme.displayName}');

    return buf.toString();
  }

  // ── Proactive Router ───────────────────────────────────────────────────────
  /// Single entry point for ALL proactive/autonomous messages.
  /// Returns the highest-priority message to send, or null.
  Future<String?> checkForAutonomousMessage(
      {required String personaName}) async {
    final snap = await getSnapshot();

    // 1. Life state message (morning wake-up, late night, etc.)
    final lifMsg = await // TODO(Architecture): Migrate _lifeSvc to DI
_lifeSvc.checkForLifeStateMessage();
    if (lifMsg != null) return lifMsg;

    // 2. Real-world presence reaction (app, music, battery)
    final presenceMsg =
        await // TODO(Architecture): Migrate _presence to DI
_presence.checkForAutonomousReaction(
      personaName: personaName,
      silenceSince: snap.silenceDuration,
    );
    if (presenceMsg != null) return presenceMsg;

    // 3. Ignore reaction (no reply after AI spoke)
    final ignoreMsg = // TODO(Architecture): Migrate _presenceSvc to DI
_presenceSvc.checkIgnoreReaction(
      isBusy: false,
    );
    if (ignoreMsg != null) return ignoreMsg;

    // 4. Low attention nudge
    if (snap.attentionLevel == AttentionLevel.low) {
      final attnMsg = // TODO(Architecture): Migrate _attn to DI
_attn.getLowAttentionReaction();
      if (attnMsg != null) return attnMsg;
    }

    // 5. Self-initiated topic / absence message
    final initiatedMsg =
        await // TODO(Architecture): Migrate _initiatedTopics to DI
_initiatedTopics.checkForInitiation(
      silenceDuration: snap.silenceDuration,
      personaName: personaName,
    );
    if (initiatedMsg != null) return initiatedMsg;

    return null;
  }

  // ── World interaction update ────────────────────────────────────────────────
  Future<WorldUpdateResult?> onExchangeComplete({required String topic}) async {
    final affSvc = _affSvc;
    return // TODO(Architecture): Migrate _world to DI
_world.onInteraction(
      messageTopic: topic,
      affection: affSvc.points,
      streakDays: affSvc.streakDays,
    );
  }
}

// ── Master Snapshot Data Class ────────────────────────────────────────────────
class MasterSnapshot {
  // Personality
  final double personalityAffection;
  final double personalityJealousy;
  final double personalityTrust;
  final double personalityPlayfulness;
  final double personalityDependency;
  final String mood;
  final String moodLabel;

  // Attention
  final AttentionLevel attentionLevel;
  final double avgReplySpeedSeconds;
  final Duration silenceDuration;

  // Life state
  final LifeState lifeState;
  final int lifeEnergy;
  final bool isAiSleeping;

  // Real world
  final DeviceContext deviceContext;

  // Relationship
  final int affectionPoints;
  final int streakDays;
  final int worldLevel;
  final WorldTheme worldTheme;

  // Conversation
  final List<String> activeThreadTopics;
  final TimeOfDayPeriod timeOfDay;
  final bool isWeekend;
  final int? routineHour;
  final DateTime snapshotAt;

  const MasterSnapshot({
    required this.personalityAffection,
    required this.personalityJealousy,
    required this.personalityTrust,
    required this.personalityPlayfulness,
    required this.personalityDependency,
    required this.mood,
    required this.moodLabel,
    required this.attentionLevel,
    required this.avgReplySpeedSeconds,
    required this.silenceDuration,
    required this.lifeState,
    required this.lifeEnergy,
    required this.isAiSleeping,
    required this.deviceContext,
    required this.affectionPoints,
    required this.streakDays,
    required this.worldLevel,
    required this.worldTheme,
    required this.activeThreadTopics,
    required this.timeOfDay,
    required this.isWeekend,
    required this.routineHour,
    required this.snapshotAt,
  });
}
