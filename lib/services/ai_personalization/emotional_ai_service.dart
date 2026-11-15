import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Emotional AI Service
/// Detects user emotional state and generates comfort/motivation
class EmotionalAIService {
  static final EmotionalAIService _instance = EmotionalAIService._internal();

  factory EmotionalAIService() {
    return _instance;
  }

  EmotionalAIService._internal();

  late SharedPreferences _prefs;
  // NOTE: DateTime keys can collide if two states are recorded in the same millisecond.
  // This is acceptable here as emotional states are non-critical and collisions are rare.
  final Map<DateTime, EmotionalState> _emotionalHistory = {};
  final Map<String, ComfortResponse> _comfortResponses = {};

  Future<void> initialize() async {
    _prefs = PrefsCache.instance;
    await _loadEmotionalHistory();
    await _initializeComfortResponses();
    AppLogger.debug('EmotionalAI', 'Service initialized');
  }

  // Locale-aware emotion keyword config (#160)
  // Default English keywords; callers can override via setEmotionKeywordsForLocale
  // or inject l10n strings. Locale codes: 'en','ja','hi','ar'.
  static const Map<String, Map<String, List<String>>>
  _emotionKeywordsByLocale = {
    'en': {
      'sad': [
        'sad',
        'depressed',
        'lonely',
        'empty',
        'worthless',
        'cry',
        'painful',
        'hurt',
        'grief',
        'miserable',
      ],
      'happy': [
        'happy',
        'excited',
        'joyful',
        'blessed',
        'grateful',
        'amazing',
        'wonderful',
        'love',
        'smile',
      ],
      'anxious': [
        'anxious',
        'worried',
        'scared',
        'nervous',
        'panic',
        'stress',
        'overwhelmed',
        'unsure',
      ],
      'angry': [
        'angry',
        'furious',
        'hate',
        'annoyed',
        'irritated',
        'frustrated',
      ],
      'calm': ['relax', 'calm', 'peace', 'serene', 'quiet', 'rest'],
    },
    'ja': {
      'sad': ['sad', 'depressed', 'lonely', '悲しい', '寂しい', '泣く', 'つらい'],
      'happy': ['happy', 'excited', 'joyful', '嬉しい', '楽しい', '幸せ', '笑顔'],
      'anxious': ['anxious', 'worried', 'scared', '不安', '心配', '怖い', '緊張'],
      'angry': ['angry', 'furious', '怒り', 'イライラ', 'むかつく', '嫌い'],
      'calm': ['relax', 'calm', 'peace', '穏やか', '落ち着く', '静か', '安らぎ'],
    },
    'hi': {
      'sad': ['sad', 'depressed', 'lonely', 'उदास', 'अकेला', 'दुखी', 'रोना'],
      'happy': [
        'happy',
        'excited',
        'joyful',
        'खुश',
        'प्रसन्न',
        'आनंद',
        'मुस्कान',
      ],
      'anxious': [
        'anxious',
        'worried',
        'scared',
        'चिंतित',
        'घबराया',
        'डरा',
        'तनाव',
      ],
      'angry': ['angry', 'furious', 'गुस्सा', 'नाराज', 'क्रोध', 'नफरत'],
      'calm': ['relax', 'calm', 'peace', 'शांत', 'आराम', 'सुकून', 'स्थिर'],
    },
    'ar': {
      'sad': ['sad', 'depressed', 'lonely', 'حزين', 'وحيد', 'يبكي', 'ألم'],
      'happy': [
        'happy',
        'excited',
        'joyful',
        'سعيد',
        'فرح',
        'مبهج',
        'حب',
        'ابتسامة',
      ],
      'anxious': ['anxious', 'worried', 'scared', 'قلق', 'خائف', 'توتر', 'ذعر'],
      'angry': ['angry', 'furious', 'غاضب', 'يكره', 'منزعج', 'محبط'],
      'calm': ['relax', 'calm', 'peace', 'هادئ', 'سلام', 'استرخاء', 'سكون'],
    },
  };
  static final Map<String, Map<String, List<String>>> _customKeywordsByLocale =
      {};

  /// Override keywords for a given locale (e.g. from l10n arb or remote config).
  static void setEmotionKeywordsForLocale(
    String locale,
    Map<String, List<String>> keywords,
  ) {
    _customKeywordsByLocale[locale] = keywords;
  }

  static List<String> _keywordsFor(String emotion, String locale) {
    final custom = _customKeywordsByLocale[locale]?[emotion];
    if (custom != null) return custom;
    return _emotionKeywordsByLocale[locale]?[emotion] ??
        _emotionKeywordsByLocale['en']?[emotion] ??
        const [];
  }

  // ===== EMOTION DETECTION =====
  /// Detect emotional state from user input. Locale-aware via config/l10n (#160).
  Future<DetectedEmotion> detectEmotion(
    String userInput, {
    String locale = 'en',
  }) async {
    final cleanInput = userInput.toLowerCase();

    // Analyze text for emotional markers — locale-aware lookup
    double sadness = 0, happiness = 0, anxiety = 0, anger = 0, calm = 0;

    // Sad indicators
    final sadWords = _keywordsFor('sad', locale);
    for (final word in sadWords) {
      if (cleanInput.contains(word.toLowerCase())) sadness += 0.3;
    }

    // Happy indicators
    final happyWords = _keywordsFor('happy', locale);
    for (final word in happyWords) {
      if (cleanInput.contains(word.toLowerCase())) happiness += 0.3;
    }

    // Anxious indicators
    final anxiousWords = _keywordsFor('anxious', locale);
    for (final word in anxiousWords) {
      if (cleanInput.contains(word.toLowerCase())) anxiety += 0.3;
    }

    // Angry indicators
    final angryWords = _keywordsFor('angry', locale);
    for (final word in angryWords) {
      if (cleanInput.contains(word.toLowerCase())) anger += 0.3;
    }

    // Calm indicators
    final calmWords = _keywordsFor('calm', locale);
    for (final word in calmWords) {
      if (cleanInput.contains(word.toLowerCase())) calm += 0.3;
    }

    // Normalize
    final total = sadness + happiness + anxiety + anger + calm;
    if (total > 0) {
      sadness /= total;
      happiness /= total;
      anxiety /= total;
      anger /= total;
      calm /= total;
    }

    // Determine primary emotion
    final emotions = {
      'sadness': sadness,
      'happiness': happiness,
      'anxiety': anxiety,
      'anger': anger,
      'calm': calm,
    };

    final primaryEmotion = emotions.entries
        .reduce((a, b) => a.value > b.value ? a : b)
        .key;

    // Store in history
    final state = EmotionalState(
      timestamp: DateTime.now(),
      primaryEmotion: primaryEmotion,
      emotionScores: emotions,
      intensity: total.clamp(0.0, 1.0),
      trigger: _extractTrigger(userInput),
    );

    _emotionalHistory[DateTime.now()] = state;
    await _saveEmotionalHistory();

    return DetectedEmotion(
      primaryEmotion: primaryEmotion,
      emotionScores: emotions,
      intensity: total.clamp(0.0, 1.0),
      confidence: total > 0 ? 0.8 : 0.5,
      recommendation: await _generateRecommendation(primaryEmotion, total),
    );
  }

  // ===== MOOD SUPPORT =====
  /// Get comfort response for detected emotion
  Future<String> getComfortResponse(String emotion) async {
    final response = _comfortResponses[emotion];
    if (response != null) {
      // Rotate through responses
      return response.responses[DateTime.now().millisecond %
          response.responses.length];
    }
    return 'I\'m here for you. Tell me what\'s on your mind.';
  }

  /// Get anime recommendation for current mood
  Future<List<String>> getAnimeRecommendationForMood(String emotion) async {
    switch (emotion) {
      case 'sadness':
        return [
          'A Place Further Than the Universe (inspiring)',
          'Your Name (emotional journey)',
          'Clannad: After Story (cathartic)',
          'Violet Evergarden (healing)',
        ];
      case 'anxiety':
        return [
          'Haikyu!! (motivational)',
          'My Hero Academia (empowering)',
          'Demon Slayer (action-focused)',
          'Jujutsu Kaisen (engaging)',
        ];
      case 'anger':
        return [
          'Demon Slayer (action)',
          'One Punch Man (humorous)',
          'Kill la Kill (cathartic)',
          'Trigun (philosophical)',
        ];
      case 'happiness':
        return [
          'K-On! (relaxing)',
          'Nichijou (comedy)',
          'Love is War (entertainment)',
          'Tonikawa (wholesome)',
        ];
      default:
        return [
          'Steins;Gate (engaging)',
          'Death Note (thought-provoking)',
          'Attack on Titan (gripping)',
          'Demon Slayer (captivating)',
        ];
    }
  }

  /// Get wellness activity recommendation
  Future<String> getWellnessActivity(String emotion) async {
    switch (emotion) {
      case 'sadness':
        return 'Try a breathing exercise or take a walk in nature 🌳';
      case 'anxiety':
        return 'Let\'s do some progressive muscle relaxation 🧘';
      case 'anger':
        return 'Channel that energy into a workout or sport 💪';
      case 'happiness':
        return 'Spread the joy - share your favorite anime with someone! 🌟';
      default:
        return 'How about some mindfulness meditation? 🎧';
    }
  }

  /// Get mental health tip
  Future<String> getMentalHealthTip(String emotion) async {
    switch (emotion) {
      case 'sadness':
        return 'Remember: This feeling is temporary. You are stronger than you think.';
      case 'anxiety':
        return 'Focus on what you can control. Take it one moment at a time.';
      case 'anger':
        return 'Take a pause. Deep breaths can help regulate your emotions.';
      case 'happiness':
        return 'Gratitude amplifies joy. What are you most thankful for today?';
      default:
        return 'Be kind to yourself. You deserve compassion.';
    }
  }

  // ===== EMOTIONAL TRENDS =====
  /// Get emotional trend
  Future<EmotionalTrend> getEmotionalTrend({int daysBack = 7}) async {
    final cutoffDate = DateTime.now().subtract(Duration(days: daysBack));
    final relevant = _emotionalHistory.values
        .where((e) => e.timestamp.isAfter(cutoffDate))
        .toList();

    if (relevant.isEmpty) {
      return EmotionalTrend(
        averageIntensity: 0.5,
        dominantEmotion: 'neutral',
        trend: 'insufficient_data',
        emotionalStability: 0.5,
      );
    }

    final avgIntensity =
        relevant.fold<double>(0, (a, b) => a + b.intensity) / relevant.length;

    final emotionCounts = <String, int>{};
    for (final state in relevant) {
      emotionCounts[state.primaryEmotion] =
          (emotionCounts[state.primaryEmotion] ?? 0) + 1;
    }

    final dominantEmotion = emotionCounts.entries
        .reduce((a, b) => a.value > b.value ? a : b)
        .key;

    // Calculate emotional stability (lower variance = more stable)
    final variance =
        relevant.fold<double>(
          0,
          (sum, e) =>
              sum + (e.intensity - avgIntensity) * (e.intensity - avgIntensity),
        ) /
        relevant.length;
    final stability = 1.0 - (variance.clamp(0.0, 1.0));

    return EmotionalTrend(
      averageIntensity: avgIntensity,
      dominantEmotion: dominantEmotion,
      trend: _calculateEmotionalTrend(relevant),
      emotionalStability: stability,
    );
  }

  /// Get emotional breakdown
  Future<Map<String, double>> getEmotionalBreakdown({int daysBack = 30}) async {
    final cutoffDate = DateTime.now().subtract(Duration(days: daysBack));
    final relevant = _emotionalHistory.values
        .where((e) => e.timestamp.isAfter(cutoffDate))
        .toList();

    final breakdown = <String, double>{};
    for (final state in relevant) {
      breakdown[state.primaryEmotion] =
          (breakdown[state.primaryEmotion] ?? 0) + 1;
    }

    if (breakdown.isEmpty) return {};

    final total = breakdown.values.fold<double>(0, (a, b) => a + b);
    breakdown.forEach((k, v) {
      breakdown[k] = v / total;
    });

    return breakdown;
  }

  /// Get emotional insights
  Future<String> getEmotionalInsights() async {
    final trend = await getEmotionalTrend(daysBack: 7);
    final breakdown = await getEmotionalBreakdown(daysBack: 30);

    return '''
=== EMOTIONAL INSIGHTS ===
Last 7 Days:
- Average Intensity: ${(trend.averageIntensity * 100).toStringAsFixed(1)}%
- Dominant Emotion: ${trend.dominantEmotion}
- Emotional Stability: ${(trend.emotionalStability * 100).toStringAsFixed(1)}%
- Trend: ${trend.trend}

Last 30 Days Breakdown:
${breakdown.entries.map((e) => '- ${e.key}: ${(e.value * 100).toStringAsFixed(1)}%').join('\n')}

${trend.emotionalStability > 0.7 ? '✓ Your emotional state is stable and healthy!' : '⚠ Consider taking time for self-care and reflection.'}
''';
  }

  // ===== COPING STRATEGIES =====
  /// Get personalized coping strategies
  Future<List<CopingStrategy>> getCopingStrategies(String emotion) async {
    switch (emotion) {
      case 'sadness':
        return [
          CopingStrategy(
            name: 'Gratitude Practice',
            description: 'List 3 things you\'re grateful for',
            difficulty: 'easy',
            duration: 10,
          ),
          CopingStrategy(
            name: 'Anime Comfort Watch',
            description: 'Rewatch your favorite feel-good anime',
            difficulty: 'easy',
            duration: 30,
          ),
          CopingStrategy(
            name: 'Journal Your Feelings',
            description: 'Write about what\'s troubling you',
            difficulty: 'medium',
            duration: 20,
          ),
        ];
      case 'anxiety':
        return [
          CopingStrategy(
            name: 'Box Breathing',
            description: '4-4-4-4 pattern breathing exercise',
            difficulty: 'easy',
            duration: 5,
          ),
          CopingStrategy(
            name: 'Progressive Relaxation',
            description: 'Tense and release muscle groups',
            difficulty: 'medium',
            duration: 15,
          ),
          CopingStrategy(
            name: 'Grounding Technique',
            description: '5-4-3-2-1 sensory awareness',
            difficulty: 'easy',
            duration: 10,
          ),
        ];
      default:
        return [
          CopingStrategy(
            name: 'Mindfulness Meditation',
            description: 'Guided meditation session',
            difficulty: 'medium',
            duration: 15,
          ),
          CopingStrategy(
            name: 'Physical Activity',
            description: 'Light exercise or yoga',
            difficulty: 'medium',
            duration: 20,
          ),
        ];
    }
  }

  // ===== INTERNAL HELPERS =====
  String _extractTrigger(String input) {
    if (input.contains('anime')) return 'anime';
    if (input.contains('work') || input.contains('job')) return 'work';
    if (input.contains('friend') || input.contains('family'))
      return 'relationship';
    if (input.contains('sleep') || input.contains('tired')) return 'fatigue';
    return 'unknown';
  }

  Future<String> _generateRecommendation(
    String emotion,
    double intensity,
  ) async {
    if (intensity < 0.3) {
      return 'You seem to be doing well. Want to chat or watch your favorite anime?';
    }

    if (emotion == 'sadness' && intensity > 0.5) {
      final recs = await getAnimeRecommendationForMood('sadness');
      if (recs.isEmpty) {
        return 'I sense you might need some comfort. I\'m here for you.';
      }
      return 'I sense you might need some comfort. How about watching ${recs.first}?';
    }

    if (emotion == 'anxiety') {
      return 'Let\'s take some deep breaths together. You\'ll get through this.';
    }

    return 'I\'m here to listen. Tell me more about how you\'re feeling.';
  }

  String _calculateEmotionalTrend(List<EmotionalState> states) {
    if (states.length < 2) return 'insufficient_data';

    final recent = states.sublist((states.length * 0.7).toInt());
    final older = states.sublist(0, (states.length * 0.3).toInt());

    final avgRecent =
        recent.fold<double>(0, (a, b) => a + b.intensity) / recent.length;
    final avgOlder =
        older.fold<double>(0, (a, b) => a + b.intensity) / older.length;

    if (avgRecent > avgOlder + 0.1) return 'worsening';
    if (avgRecent < avgOlder - 0.1) return 'improving';
    return 'stable';
  }

  Future<void> _initializeComfortResponses() async {
    _comfortResponses['sadness'] = ComfortResponse(
      emotion: 'sadness',
      responses: [
        'I can sense you\'re going through a tough time. That\'s okay. I\'m here for you 💙',
        'Your feelings are valid. Let\'s talk about what\'s troubling you.',
        'Remember, storms pass. You\'re stronger than you think.',
        'It\'s okay to not be okay sometimes. What can I do to help?',
      ],
    );

    _comfortResponses['anxiety'] = ComfortResponse(
      emotion: 'anxiety',
      responses: [
        'I can feel your worry. Let\'s take this one step at a time.',
        'You\'re safe. Your anxiety is just your mind trying to protect you.',
        'Breathe with me - in for 4, hold for 4, out for 4.',
        'What\'s the worst that could happen? And could you handle it?',
      ],
    );

    _comfortResponses['happiness'] = ComfortResponse(
      emotion: 'happiness',
      responses: [
        'Your joy is contagious! I\'m happy for you! 🌟',
        'This energy is amazing! Let\'s celebrate this moment!',
        'You\'re radiating happiness. Keep shining! ✨',
        'I love seeing you this happy. What\'s making you feel so good?',
      ],
    );
  }

  static const int _maxHistoryEntries = 500;

  Future<void> _saveEmotionalHistory() async {
    // Cap history to prevent unbounded growth
    if (_emotionalHistory.length > _maxHistoryEntries) {
      final sortedKeys = _emotionalHistory.keys.toList()..sort();
      final keysToRemove = sortedKeys.sublist(
        0,
        _emotionalHistory.length - _maxHistoryEntries,
      );
      for (final key in keysToRemove) {
        _emotionalHistory.remove(key);
      }
    }
    final data = _emotionalHistory.entries
        .map(
          (e) => jsonEncode({
            'date': e.key.toIso8601String(),
            'state': e.value.toJson(),
          }),
        )
        .toList();
    await _prefs.setStringList('emotional_history', data);
  }

  Future<void> _loadEmotionalHistory() async {
    final data = _prefs.getStringList('emotional_history') ?? [];
    for (final item in data) {
      try {
        final raw = jsonDecode(item);
        if (raw is! Map) continue;
        final decoded = Map<String, dynamic>.from(raw);
        final dateStr = decoded['date']?.toString();
        if (dateStr == null) continue;
        final date = DateTime.tryParse(dateStr);
        if (date == null) continue;
        final stateRaw = decoded['state'];
        if (stateRaw is! Map) continue;
        final state = EmotionalState.fromJson(
          Map<String, dynamic>.from(stateRaw),
        );
        _emotionalHistory[date] = state;
      } catch (e) {
        AppLogger.debug('EmotionalAI', 'Error loading state: $e');
      }
    }
  }

  /// Dispose resources — clears in-memory caches and releases subscriptions.
  /// Cancels any pending timers/subscriptions if added in future.
  void dispose() {
    _emotionalHistory.clear();
    _comfortResponses.clear();
  }
}

// ===== DATA MODELS =====

class DetectedEmotion {
  final String primaryEmotion;
  final Map<String, double> emotionScores;
  final double intensity;
  final double confidence;
  final String recommendation;

  DetectedEmotion({
    required this.primaryEmotion,
    required this.emotionScores,
    required this.intensity,
    required this.confidence,
    required this.recommendation,
  });
}

class EmotionalState {
  final DateTime timestamp;
  final String primaryEmotion;
  final Map<String, double> emotionScores;
  final double intensity;
  final String trigger;

  EmotionalState({
    required this.timestamp,
    required this.primaryEmotion,
    required this.emotionScores,
    required this.intensity,
    required this.trigger,
  });

  Map<String, dynamic> toJson() => {
    'timestamp': timestamp.toIso8601String(),
    'primaryEmotion': primaryEmotion,
    'emotionScores': emotionScores,
    'intensity': intensity,
    'trigger': trigger,
  };

  factory EmotionalState.fromJson(Map<String, dynamic> json) {
    final rawScores = json['emotionScores'];
    final scores = <String, double>{};
    if (rawScores is Map) {
      for (final entry in rawScores.entries) {
        if (entry.key != null && entry.value is num) {
          scores[entry.key.toString()] = (entry.value as num).toDouble();
        }
      }
    }
    return EmotionalState(
      timestamp: json['timestamp'] != null
          ? DateTime.tryParse(json['timestamp'].toString()) ?? DateTime.now()
          : DateTime.now(),
      primaryEmotion: json['primaryEmotion']?.toString() ?? 'neutral',
      emotionScores: scores,
      intensity: (json['intensity'] as num?)?.toDouble() ?? 0.0,
      trigger: json['trigger']?.toString() ?? 'unknown',
    );
  }
}

class EmotionalTrend {
  final double averageIntensity;
  final String dominantEmotion;
  final String trend;
  final double emotionalStability;

  EmotionalTrend({
    required this.averageIntensity,
    required this.dominantEmotion,
    required this.trend,
    required this.emotionalStability,
  });
}

class CopingStrategy {
  final String name;
  final String description;
  final String difficulty;
  final int duration;

  CopingStrategy({
    required this.name,
    required this.description,
    required this.difficulty,
    required this.duration,
  });
}

class ComfortResponse {
  final String emotion;
  final List<String> responses;

  ComfortResponse({required this.emotion, required this.responses});
}
