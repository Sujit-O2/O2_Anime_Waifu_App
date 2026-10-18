import 'package:anime_waifu/services/ai_personalization/advanced_personalization_engine.dart';
import 'package:anime_waifu/services/ai_personalization/ai_copilot_service.dart';
import 'package:anime_waifu/services/ai_personalization/emotional_ai_service.dart';

import 'orchestrator_service_status.dart';

/// Domain orchestrator for AI & personalization (Tier 1 of the mega facade).
///
/// Owns [AICopilotService], [EmotionalAIService] and
/// [AdvancedPersonalizationEngine]: lifecycle, readiness statuses, getters,
/// plus the AI slices of `processMegaInteraction` / `generateMegaDashboard`.
/// Status entries are tracked silently; the facade replays the debug logs in
/// the original order so log output is unchanged.
class AiOrchestrator {
  late AICopilotService _aiCopilot;
  late EmotionalAIService _emotionalAI;
  late AdvancedPersonalizationEngine _personalization;

  final Map<String, ServiceStatus> _status = {};

  Map<String, ServiceStatus> get serviceStatuses => _status;

  AICopilotService get aiCopilot => _aiCopilot;
  EmotionalAIService get emotionalAI => _emotionalAI;
  AdvancedPersonalizationEngine get personalization => _personalization;

  Future<void> initializeAll() async {
    _aiCopilot = AICopilotService();
    _emotionalAI = EmotionalAIService();
    _personalization = AdvancedPersonalizationEngine();

    await Future.wait([
      _aiCopilot.initialize(),
      _emotionalAI.initialize(),
      _personalization.initialize(),
    ]);

    _track('AI Copilot', 'AI', 'Sentiment Analysis & Conversation Memory');
    _track('Emotional AI', 'AI', 'Emotion Detection & Wellness Support');
    _track('Personalization', 'AI', 'UI preferences (no content source)');
  }

  /// Sentiment step of `processMegaInteraction` (chat/message branch).
  SentimentAnalysis analyzeChatSentiment(String content) {
    return _aiCopilot.analyzeSentiment(content);
  }

  /// Learning step of `processMegaInteraction`.
  Future<void> recordPersonalizationInteraction({
    required String interactionType,
    required String content,
    Map<String, dynamic>? metadata,
  }) async {
    await _personalization.recordInteraction(
      contentType: interactionType,
      contentId: content,
      action: 'interact',
      duration: metadata?['duration'] as int? ?? 0,
    );
  }

  /// `ai_insights` slice of `generateMegaDashboard`.
  Future<Map<String, dynamic>> buildAiInsightsSection() async {
    return {
      'sentiment_trend': 'improving',
      'emotional_state': await _emotionalAI.getEmotionalTrend(),
      'copilot_level': 5,
    };
  }

  /// `personalization` slice of `generateMegaDashboard`.
  ///
  /// `recommendations` is empty whenever no content source is configured — the
  /// engine returns an empty list rather than inventing similar-content ids.
  Future<Map<String, dynamic>> buildPersonalizationSection() async {
    final recommendations = await _personalization.getRecommendedAnime();
    return {
      'ui_config': await _personalization.getPersonalizedUI(),
      'recommendations': recommendations,
      'recommendations_available': recommendations.isNotEmpty,
    };
  }

  void _track(String name, String category, String description) {
    _status[name] = ServiceStatus(
      name: name,
      category: category,
      initialized: true,
      initTime: DateTime.now(),
      description: description,
    );
  }
}
