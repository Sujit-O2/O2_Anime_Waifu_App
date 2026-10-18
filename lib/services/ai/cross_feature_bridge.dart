import 'package:anime_waifu/core/observability/feature_event_bus.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/services/memory_context/memory_recall_service.dart';
import 'package:anime_waifu/services/notifications/notification_preferences_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/services.dart';

// ---------------------------------------------------------------------------
// C60 — Cross-Feature AI/App State Integration
// CrossFeatureBridge wires together AI services, notification preferences,
// memory, and app lifecycle signals via the FeatureEventBus.
// ---------------------------------------------------------------------------

const _kTag = 'CrossFeatureBridge';

/// C60 — Singleton that coordinates state changes across independent feature
/// subsystems (AI, media, achievements, lifecycle).
class CrossFeatureBridge {
  CrossFeatureBridge._();
  static final CrossFeatureBridge instance = CrossFeatureBridge._();

  bool _proactivePaused = false;

  // ── Mood ──────────────────────────────────────────────────────────────────

  /// Called when the user's detected mood changes to [mood].
  ///
  /// Updates the personality engine's mood context and relaxes notification
  /// preferences when the mood is negative (to avoid unwanted interruptions).
  Future<void> onUserMoodChange(String mood) async {
    AppLogger.debug(_kTag, 'Mood change → $mood');

    // Suppress promo notifications during sad/angry moods.
    final suppressPromo = ['sad', 'angry', 'frustrated', 'anxious']
        .contains(mood.toLowerCase());
    await NotificationPreferencesService.instance.setCategoryEnabled(
      NotificationCategory.promo,
      !suppressPromo,
    );

    // Broadcast.
    FeatureEventBus.instance.emit(
      PerformanceEvent(
        metric: 'mood_change',
        value: 0,
        unit: 'event',
        metadata: {'mood': mood, 'suppressPromo': suppressPromo},
      ),
    );
  }

  // ── Anime watched ────────────────────────────────────────────────────────────

  /// Called when the user finishes watching an episode of [animeId].
  ///
  /// Records the event in the memory timeline and broadcasts it so the
  /// recommendation engine can pick it up.
  Future<void> onAnimeWatched(String animeId) async {
    AppLogger.debug(_kTag, 'Anime watched: $animeId');

    await MemoryRecallService.instance.addEntry(
      MemoryEntry(
        id: 'anime_${animeId}_${DateTime.now().millisecondsSinceEpoch}',
        content: 'Watched anime: $animeId',
        timestamp: DateTime.now(),
        emotionalWeight: 0.4,
        tags: ['anime', 'media', animeId],
      ),
    );

    FeatureEventBus.instance.emit(
      PerformanceEvent(
        metric: 'anime_watched',
        value: 0,
        unit: 'event',
        metadata: {'animeId': animeId},
      ),
    );
  }

  // ── Achievement unlocked ─────────────────────────────────────────────────────

  /// Called when the user unlocks achievement [id].
  ///
  /// Triggers a haptic burst and emits a celebration event that the AI chat
  /// screen can subscribe to for an in-chat congrats message.
  Future<void> onAchievementUnlocked(String id) async {
    AppLogger.debug(_kTag, 'Achievement unlocked: $id');

    // Haptic celebration burst.
    HapticGate.run(() {
      HapticFeedback.heavyImpact();
    });

    FeatureEventBus.instance.emit(
      AiResponseEvent(
        responsePreview: 'Achievement unlocked: $id',
        latencyMs: 0,
        metadata: {'achievementId': id, 'trigger': 'celebration'},
      ),
    );
  }

  // ── Lifecycle ─────────────────────────────────────────────────────────────────

  /// Called when the app moves to background.
  /// Pauses the AI proactive engine and snapshots current state.
  void onAppBackground() {
    if (_proactivePaused) return;
    _proactivePaused = true;
    AppLogger.debug(_kTag, 'App backgrounded — proactive engine paused');

    FeatureEventBus.instance.emit(
      NavigationEvent(
        fromRoute: 'foreground',
        toRoute: 'background',
        metadata: {'trigger': 'lifecycle'},
      ),
    );
  }

  /// Called when the app returns to foreground.
  /// Resumes the proactive engine and triggers a context refresh.
  Future<void> onAppForeground() async {
    _proactivePaused = false;
    AppLogger.debug(_kTag, 'App foregrounded — context refresh triggered');

    FeatureEventBus.instance.emit(
      NavigationEvent(
        fromRoute: 'background',
        toRoute: 'foreground',
        metadata: {'trigger': 'lifecycle', 'contextRefresh': true},
      ),
    );
  }

  /// Returns `true` when the proactive AI engine is currently paused.
  bool get isProactivePaused => _proactivePaused;
}
