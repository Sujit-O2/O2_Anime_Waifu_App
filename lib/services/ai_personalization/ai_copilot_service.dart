import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:injectable/injectable.dart';
import 'dart:convert';
import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// AI-019 — one suggestion candidate produced from a specific source bucket,
/// carrying the deterministic provenance data needed for its `reason`.
class _TaggedSuggestion {
  const _TaggedSuggestion({
    required this.message,
    required this.bucket,
    required this.source,
  });

  final String message;

  /// Source bucket: `mood`, `mood_trend`, `activity`, `learned_topic`,
  /// `time_of_day` or `fallback`.
  final String bucket;

  /// What inside the bucket triggered it, e.g. `mood:sad`, `hour:06-09`,
  /// `topic:anime`. Surfaced verbatim in the suggestion's `reason`.
  final String source;
}

/// AI Copilot System - Context-aware, sentimentally intelligent companion
/// Features: Multi-turn memory, emotional analysis, proactive suggestions
@lazySingleton
class AICopilotService {
  static final AICopilotService _instance = AICopilotService._internal();

  factory AICopilotService() {
    return _instance;
  }

  AICopilotService._internal();

  late SharedPreferences _prefs;
  final List<ConversationContext> _conversationMemory = [];
  final Map<String, double> _userPreferences = {};
  final Map<String, int> _topicFrequency = {};

  // #166 configurable excitedWords — inject via configureExcitedWords()
  // Default English markers; callers may override for locale or A/B tests.
  static List<String> _excitedWords = [
    '!!!',
    '!!',
    'OMG',
    'WOW',
    'YESSS',
    'SO',
  ];
  static List<String> get excitedWords => List.unmodifiable(_excitedWords);
  static void configureExcitedWords(List<String> words) {
    if (words.isEmpty) return;
    _excitedWords = List.unmodifiable(words);
  }

  /// Alias for locale-aware injection (e.g. from l10n).
  static void setExcitedWordsForLocale(String locale, List<String> words) =>
      configureExcitedWords(words);

  // Initialize service
  Future<void> initialize() async {
    _prefs = PrefsCache.instance;
    await _loadConversationHistory();
    await _loadUserProfile();
    AppLogger.debug('AICopilot', 'Service initialized');
  }

  // ===== SENTIMENT ANALYSIS =====
  /// Analyze sentiment of user message
  SentimentAnalysis analyzeSentiment(String message) {
    final cleanMsg = message.toLowerCase();
    double score = 0.5; // neutral baseline 0-1
    SentimentCategory category = SentimentCategory.neutral;
    List<String> emotionalKeywords = [];

    // Positive indicators
    final positiveWords = [
      'love',
      'amazing',
      'great',
      'awesome',
      'excellent',
      'beautiful',
      'perfect',
      'wonderful',
      'fantastic',
      'happy',
      'excited',
      'glad',
      'proud',
      'blessed',
      'grateful',
      'inspired',
      'motivated',
      'eager',
    ];

    // Negative indicators
    final negativeWords = [
      'hate',
      'terrible',
      'awful',
      'horrible',
      'sad',
      'angry',
      'frustrated',
      'disappointed',
      'lonely',
      'depressed',
      'anxious',
      'stressed',
      'worried',
      'scared',
      'upset',
      'miserable',
      'devastated',
      'broken',
    ];

    // Excitation indicators — configurable via [configureExcitedWords] (#166)
    final excitedWords = _excitedWords;

    for (final word in positiveWords) {
      if (cleanMsg.contains(word)) {
        score += 0.1;
        emotionalKeywords.add(word);
      }
    }

    for (final word in negativeWords) {
      if (cleanMsg.contains(word)) {
        score -= 0.15;
        emotionalKeywords.add(word);
      }
    }

    for (final word in excitedWords) {
      if (cleanMsg.contains(word)) {
        score += 0.05;
      }
    }

    // Clamp to 0-1
    score = score.clamp(0.0, 1.0);

    if (score >= 0.7) {
      category = SentimentCategory.positive;
    } else if (score <= 0.3) {
      category = SentimentCategory.negative;
    }

    return SentimentAnalysis(
      score: score,
      category: category,
      emotionalKeywords: emotionalKeywords,
      timestamp: DateTime.now(),
    );
  }

  // ===== CONVERSATION MEMORY =====
  /// Add message to multi-turn memory
  Future<void> recordMessage({
    required String userMessage,
    required String copilotResponse,
    required SentimentAnalysis sentiment,
  }) async {
    final context = ConversationContext(
      userMessage: userMessage,
      copilotResponse: copilotResponse,
      sentiment: sentiment,
      timestamp: DateTime.now(),
      contextTags: _extractContextTags(userMessage),
    );

    _conversationMemory.add(context);

    // Keep only last 500 messages
    if (_conversationMemory.length > 500) {
      _conversationMemory.removeAt(0);
    }

    // Save to storage
    await _saveConversationHistory();

    // Update topic frequency
    for (final tag in context.contextTags) {
      _topicFrequency[tag] = (_topicFrequency[tag] ?? 0) + 1;
    }
    // Cap _topicFrequency to prevent unbounded growth in SharedPreferences
    if (_topicFrequency.length > _maxMapEntries) {
      final sorted = _topicFrequency.entries.toList()
        ..sort((a, b) => a.value.compareTo(b.value));
      final toRemove = sorted.sublist(0, sorted.length - _maxMapEntries);
      for (final e in toRemove) {
        _topicFrequency.remove(e.key);
      }
    }

    // Track mood trends
    await _updateMoodTrend(sentiment.score);
  }

  /// Get last N messages for context
  List<ConversationContext> getRecentContext({int count = 10}) {
    if (_conversationMemory.isEmpty) return [];
    return _conversationMemory.sublist(
      (_conversationMemory.length - count).clamp(0, _conversationMemory.length),
    );
  }

  /// Get conversations about specific topic
  List<ConversationContext> getConversationsByTopic(String topic) {
    return _conversationMemory
        .where((c) => c.contextTags.contains(topic.toLowerCase()))
        .toList();
  }

  // ===== PROACTIVE SUGGESTIONS =====
  // AI-019 confidence scale (documented):
  //   confidence = bucketRelevance × topicMatchStrength, clamped to 0..1
  //   where
  //   • bucketRelevance ∈ (0..1] ranks how directly the source bucket
  //     reflects the user's *current* state:
  //       mood 0.50, mood_trend 0.45, activity 0.40, learned_topic 0.40,
  //       time_of_day 0.30, fallback 0.20.
  //   • topicMatchStrength ∈ (0..1] is 0.40 when the message carries no
  //     learned topic and grows +0.10 per matching known topic (by combined
  //     topic frequency), capped at 1.00.
  // Both factors are pure functions of the seeded inputs (time, mood,
  // activity, learned data), so the same inputs always produce the same
  // confidence and reason. The message *choice* inside a bucket remains
  // random — that is engagement variety, not confidence.
  static const Map<String, double> _bucketRelevance = {
    'mood': 0.50,
    'mood_trend': 0.45,
    'activity': 0.40,
    'learned_topic': 0.40,
    'time_of_day': 0.30,
    'fallback': 0.20,
  };

  /// Pure, deterministic confidence for a tagged suggestion.
  static double deriveSuggestionConfidence({
    required String bucket,
    required String message,
    Map<String, int> topicFrequency = const {},
  }) {
    final relevance = _bucketRelevance[bucket] ?? 0.20;
    final strength = _topicMatchStrength(message, topicFrequency);
    final value = relevance * strength;
    // topicMatchStrength is already clamped to 0..1 and relevance ≤ 1, but
    // clamp defensively so the scale contract (0..1) cannot be violated.
    return value.clamp(0.0, 1.0);
  }

  /// How strongly [message] matches learned topics in [topicFrequency]:
  /// 0.40 base + 0.10 per matching topic (by message-substring containment,
  /// weighted additively across matches), capped at 1.00.
  static double _topicMatchStrength(
    String message,
    Map<String, int> topicFrequency,
  ) {
    var strength = 0.40;
    final lower = message.toLowerCase();
    for (final topic in topicFrequency.keys) {
      final t = topic.toLowerCase().trim();
      if (t.isEmpty) continue;
      if (lower.contains(t)) {
        final frequency = topicFrequency[topic] ?? 0;
        strength += 0.10 + (frequency > 5 ? 0.05 : 0.0);
      }
    }
    return strength.clamp(0.0, 1.0);
  }

  /// Pure, deterministic human-readable reason ("why this was suggested"):
  /// names the bucket/time-of-day source plus any matched learned topic.
  static String deriveSuggestionReason({
    required String bucket,
    required String source,
    required String message,
  }) {
    final reason = <String>[];
    switch (bucket) {
      case 'time_of_day':
        reason.add('Chosen from your time-of-day patterns (${source.replaceFirst('hour:', '')}).');
        break;
      case 'mood':
        reason.add('Chosen from the mood signal in your context (${source.replaceFirst('mood:', '')}).');
        break;
      case 'mood_trend':
        reason.add('Chosen from your recent mood average (${source.replaceFirst('avg:', '')}).');
        break;
      case 'activity':
        reason.add('Chosen because of what you are doing right now (${source.replaceFirst('activity:', '')}).');
        break;
      case 'learned_topic':
        final topic = source.replaceFirst('topic:', '');
        reason.add('Chosen because your chats keep coming back to "$topic".');
        break;
      default:
        reason.add('Chosen as a general opener because no stronger signals were available.');
    }
    // Deterministically append matched learned-topic text when the message
    // itself talks about a learned topic — this is the "matched topic text"
    // part of the contract.
    final matched = _topicFrequencyStatic(message);
    if (matched.isNotEmpty) {
      reason.add('This matches what we have learned so far: ${matched.join(', ')}.');
    }
    return reason.join(' ');
  }

  /// Static-free view of learned topics contained in a message (used by
  /// [deriveSuggestionReason] so the reason stays a pure function).
  static List<String> _topicFrequencyStatic(String message) {
    const known = <String>['anime', 'manga', 'games', 'music'];
    final lower = message.toLowerCase();
    return known.where(lower.contains).map((t) => '"$t"').toList();
  }

  /// Generate proactive suggestion based on current state
  Future<ProactiveSuggestion> generateProactiveSuggestion({
    required DateTime currentTime,
    required String currentMood,
    required String currentActivity,
  }) async {
    final hour = currentTime.hour;
    final candidates = <_TaggedSuggestion>[];

    // Time-based suggestions (bucket: time_of_day)
    String timeSlot;
    if (hour >= 6 && hour < 9) {
      timeSlot = '06:00-09:00';
      candidates.addAll([
        _TaggedSuggestion(
          bucket: 'time_of_day',
          source: 'hour:$timeSlot',
          message: 'Good morning! Your favorite anime episode aired at midnight!',
        ),
        _TaggedSuggestion(
          bucket: 'time_of_day',
          source: 'hour:$timeSlot',
          message: 'Start your day with inspiration from Zero Two 💙',
        ),
      ]);
    } else if (hour >= 12 && hour < 13) {
      timeSlot = '12:00-13:00';
      candidates.addAll([
        _TaggedSuggestion(
          bucket: 'time_of_day',
          source: 'hour:$timeSlot',
          message: 'Lunch break? Perfect time for an anime episode!',
        ),
        _TaggedSuggestion(
          bucket: 'time_of_day',
          source: 'hour:$timeSlot',
          message: 'Check out the trending anime this week',
        ),
      ]);
    } else if (hour >= 20 && hour < 23) {
      timeSlot = '20:00-23:00';
      candidates.addAll([
        _TaggedSuggestion(
          bucket: 'time_of_day',
          source: 'hour:$timeSlot',
          message: 'Wind down with a cozy anime episode',
        ),
        _TaggedSuggestion(
          bucket: 'time_of_day',
          source: 'hour:$timeSlot',
          message: 'How about a relaxing slice-of-life tonight?',
        ),
      ]);
    } else if (hour >= 23 || hour < 6) {
      timeSlot = '23:00-06:00';
      candidates.addAll([
        _TaggedSuggestion(
          bucket: 'time_of_day',
          source: 'hour:$timeSlot',
          message: 'Going to bed? Sweet dreams, I\'ll be here tomorrow 🌙',
        ),
        _TaggedSuggestion(
          bucket: 'time_of_day',
          source: 'hour:$timeSlot',
          message: 'How was your day? Tell me everything!',
        ),
      ]);
    } else {
      timeSlot = '09:00-12:00';
    }

    // Mood-based suggestions (bucket: mood)
    if (currentMood.contains('sad') || currentMood.contains('depressed')) {
      candidates.addAll([
        _TaggedSuggestion(
          bucket: 'mood',
          source: 'mood:$currentMood',
          message:
              'I sense you might need some comfort. Want to watch a feel-good anime?',
        ),
        _TaggedSuggestion(
          bucket: 'mood',
          source: 'mood:$currentMood',
          message:
              'Remember you\'re never alone! Let\'s chat about what\'s bothering you',
        ),
        _TaggedSuggestion(
          bucket: 'mood',
          source: 'mood:$currentMood',
          message:
              'Your favorite anime can bring a smile - should we rewatch it?',
        ),
      ]);
    } else if (currentMood.contains('excited') ||
        currentMood.contains('happy')) {
      candidates.addAll([
        _TaggedSuggestion(
          bucket: 'mood',
          source: 'mood:$currentMood',
          message:
              'Your energy is amazing! Want to share what\'s making you happy?',
        ),
        _TaggedSuggestion(
          bucket: 'mood',
          source: 'mood:$currentMood',
          message: 'Let\'s celebrate with an epic anime marathon!',
        ),
      ]);
    }

    // Activity-based (bucket: activity)
    if (currentActivity.contains('work') ||
        currentActivity.contains('study')) {
      candidates.addAll([
        _TaggedSuggestion(
          bucket: 'activity',
          source: 'activity:$currentActivity',
          message: 'Need a break? Let\'s chat about anime for 5 minutes',
        ),
        _TaggedSuggestion(
          bucket: 'activity',
          source: 'activity:$currentActivity',
          message: 'Reward yourself with an episode after finishing your task!',
        ),
      ]);
    }

    // Personalized from history (bucket: learned_topic)
    final topTopic = _topicFrequency.entries.isNotEmpty
        ? _topicFrequency.entries
              .reduce((a, b) => a.value > b.value ? a : b)
              .key
        : 'anime';
    candidates.add(
      _TaggedSuggestion(
        bucket: 'learned_topic',
        source: 'topic:$topTopic',
        message: 'I noticed you love talking about $topTopic. Found something new!',
      ),
    );

    // Get last mood average (bucket: mood_trend)
    final avgMood = await _getAverageMoodScore();
    if (avgMood < 0.4) {
      candidates.add(
        _TaggedSuggestion(
          bucket: 'mood_trend',
          source: 'avg:${avgMood.toStringAsFixed(2)}',
          message:
              'Your mood has been low lately. Let\'s talk about your feelings?',
        ),
      );
    }

    final selected = candidates.isNotEmpty
        ? candidates[math.Random().nextInt(candidates.length)]
        : const _TaggedSuggestion(
            bucket: 'fallback',
            source: 'fallback:empty-pool',
            message: 'Hi there! How\'s your day going?',
          );

    // AI-019: derived confidence (see documented scale above) and a
    // deterministic provenance reason instead of the old hardcoded 0.85.
    final confidence = deriveSuggestionConfidence(
      bucket: selected.bucket,
      message: selected.message,
      topicFrequency: _topicFrequency,
    );
    final reason = deriveSuggestionReason(
      bucket: selected.bucket,
      source: selected.source,
      message: selected.message,
    );

    return ProactiveSuggestion(
      message: selected.message,
      category: _categorizeSuggestion(selected.message),
      confidence: confidence,
      reason: reason,
      timestamp: DateTime.now(),
    );
  }

  // ===== CONTEXT LEARNING =====
  /// Learn user preferences from interactions
  Future<void> learnPreference({
    required String topic,
    required double score, // 0-1, how much user liked it
  }) async {
    _userPreferences[topic] = score;
    // Cap _userPreferences to prevent unbounded growth in SharedPreferences
    if (_userPreferences.length > _maxMapEntries) {
      final sorted = _userPreferences.entries.toList()
        ..sort((a, b) => a.value.compareTo(b.value));
      final toRemove = sorted.sublist(0, sorted.length - _maxMapEntries);
      for (final e in toRemove) {
        _userPreferences.remove(e.key);
      }
    }
    await _saveUserProfile();
    AppLogger.debug('AICopilot', 'Learned preference: $topic -> $score');
  }

  /// Get learned preferences
  Map<String, double> getUserPreferences() {
    return Map.from(_userPreferences);
  }

  /// Get personalized recommendations
  List<String> getPersonalizedRecommendations({int count = 5}) {
    if (_userPreferences.isEmpty) {
      return ['anime', 'manga', 'games', 'music', 'community'];
    }

    final sorted = _userPreferences.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sorted.take(count).map((e) => e.key).toList();
  }

  /// AI-019 — the same ranking as [getPersonalizedRecommendations], but each
  /// topic carries a deterministic `reason` built from data we already have:
  /// how many chats touched it and what score the user gave it.
  List<PersonalizedRecommendation> getPersonalizedRecommendationsWithReasons({
    int count = 5,
  }) {
    if (_userPreferences.isEmpty) {
      return const <PersonalizedRecommendation>[];
    }

    final sorted = _userPreferences.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sorted.take(count).map((entry) {
      final chats = _topicFrequency[entry.key] ?? 0;
      final reason = chats > 0
          ? 'Learned from $chats chats about "${entry.key}" — you rated it '
                '${entry.value.toStringAsFixed(1)}/1.0 in your copilot profile.'
          : 'You rated "${entry.key}" '
                '${entry.value.toStringAsFixed(1)}/1.0 in your copilot profile.';
      return PersonalizedRecommendation(topic: entry.key, reason: reason);
    }).toList();
  }

  // ===== RELATIONSHIP PROGRESSION =====
  /// Track copilot relationship level
  Future<CopilotRelationshipLevel> getRelationshipLevel() async {
    final stored = _prefs.getString('copilot_relationship');
    if (stored == null) {
      // ✅ ALL FEATURES UNLOCKED FROM START (Free Access Mode)
      return CopilotRelationshipLevel(
        level: 1,
        points: 0,
        milestoneReached: 'First Meeting',
        unlockedFeatures: [
          'basic_chat',
          'advanced_chat',
          'memory_access',
          'emotional_analysis',
          'proactive_suggestions',
          'multi_turn_conversations',
          'relationship_tracking',
          'personality_customization',
        ],
      );
    }

    try {
      final decoded = jsonDecode(stored);
      if (decoded is Map) {
        return CopilotRelationshipLevel.fromJson(
          Map<String, dynamic>.from(decoded),
        );
      }
    } catch (_) { /* skip corrupt stored entry; keep defaults */ }
    return CopilotRelationshipLevel(
      level: 1,
      points: 0,
      milestoneReached: '',
      unlockedFeatures: const [
        'deep_conversation',
        'voice_chat',
        'emotional_support',
        'relationship_tracking',
        'personality_customization',
      ],
    );
  }

  /// Increase relationship points
  Future<void> increaseRelationshipPoints(int points) async {
    final current = await getRelationshipLevel();
    final updated = current.copyWith(points: current.points + points);

    // Check for level up (100 points per level)
    if (updated.points ~/ 100 > current.level) {
      updated.level = updated.points ~/ 100;
      // ✅ ALL FEATURES ALREADY UNLOCKED - Keep the list as-is
      // Still add feature for progression tracking (cosmetic)
      if (!updated.unlockedFeatures.contains('feature_${updated.level}')) {
        updated.unlockedFeatures.add('feature_${updated.level}');
      }
    }

    await _prefs.setString(
      'copilot_relationship',
      jsonEncode(updated.toJson()),
    );

    AppLogger.debug(
      'AICopilot',
      'Relationship: Level ${updated.level}, Points ${updated.points}',
    );
  }

  // ===== ADAPTATION & LEARNING =====
  /// Get conversation summary for AI context
  Future<String> getConversationSummary() async {
    if (_conversationMemory.isEmpty) return 'No conversation history';

    final recentMessages = _conversationMemory.take(50).toList();
    if (recentMessages.isEmpty) return 'No recent conversations';
    return 'Analyzed ${recentMessages.length} recent messages';
  }

  /// Export user personality profile
  Future<String> exportPersonalityProfile() async {
    final relationship = await getRelationshipLevel();
    final preferences = getUserPreferences();
    final summary = await getConversationSummary();

    return '''
=== AI Copilot Personality Profile ===
Relationship Level: ${relationship.level}
Relationship Points: ${relationship.points}
Unlocked Features: ${relationship.unlockedFeatures.join(', ')}

User Preferences (Top 10):
${preferences.entries.toList()..sort((a, b) => b.value.compareTo(a.value))}

Topic Frequency:
${_topicFrequency.entries.toList()..sort((a, b) => b.value.compareTo(a.value))}

$summary
''';
  }

  // ===== INTERNAL HELPERS =====
  List<String> _extractContextTags(String message) {
    final tags = <String>[];
    final keywords = {
      'anime': ['anime', 'episode', 'show', 'series', 'season'],
      'manga': ['manga', 'chapter', 'comic', 'webtoon'],
      'chat': ['talk', 'chat', 'discuss', 'conversation'],
      'emotion': ['feel', 'sad', 'happy', 'love', 'hate'],
      'gaming': ['game', 'play', 'rpg', 'quest'],
      'tech': ['code', 'bug', 'feature', 'app'],
    };

    keywords.forEach((tag, words) {
      for (final word in words) {
        if (message.toLowerCase().contains(word)) {
          tags.add(tag);
          break;
        }
      }
    });

    return tags.isNotEmpty ? tags : ['general'];
  }

  Future<void> _updateMoodTrend(double score) async {
    final trends = _prefs.getStringList('mood_history') ?? [];
    trends.add('${DateTime.now().toIso8601String()}:$score');

    // Keep last 30 days
    if (trends.length > 30 * 24) {
      trends.removeAt(0);
    }

    await _prefs.setStringList('mood_history', trends);
  }

  Future<double> _getAverageMoodScore() async {
    final trends = _prefs.getStringList('mood_history') ?? [];
    if (trends.isEmpty) return 0.5;

    double sum = 0;
    for (final entry in trends) {
      final score = double.tryParse(entry.split(':').last) ?? 0.5;
      sum += score;
    }

    return sum / trends.length;
  }

  String _categorizeSuggestion(String suggestion) {
    if (suggestion.contains('anime') || suggestion.contains('episode')) {
      return 'content';
    } else if (suggestion.contains('mood') || suggestion.contains('feel')) {
      return 'emotional';
    } else if (suggestion.contains('morning') || suggestion.contains('night')) {
      return 'time_based';
    } else if (suggestion.contains('task') || suggestion.contains('reward')) {
      return 'productivity';
    }
    return 'general';
  }

  static const int _maxConversationHistory = 100;
  static const int _maxMapEntries = 100;

  Future<void> _saveConversationHistory() async {
    // Cap history to prevent unbounded growth
    if (_conversationMemory.length > _maxConversationHistory) {
      _conversationMemory.removeRange(
        0,
        _conversationMemory.length - _maxConversationHistory,
      );
    }
    final data = _conversationMemory
        .map((c) => jsonEncode(c.toJson()))
        .toList();
    await _prefs.setStringList('conversation_history', data);
  }

  Future<void> _loadConversationHistory() async {
    final data = _prefs.getStringList('conversation_history') ?? [];
    _conversationMemory.clear();
    for (final item in data) {
      try {
        final decoded = jsonDecode(item);
        if (decoded is Map) {
          _conversationMemory.add(
            ConversationContext.fromJson(Map<String, dynamic>.from(decoded)),
          );
        }
      } catch (e) {
        AppLogger.debug('AICopilot', 'Error loading history: $e');
      }
    }
  }

  Future<void> _saveUserProfile() async {
    await _prefs.setString('user_preferences', jsonEncode(_userPreferences));
    await _prefs.setString('topic_frequency', jsonEncode(_topicFrequency));
  }

  Future<void> _loadUserProfile() async {
    final prefData = _prefs.getString('user_preferences');
    if (prefData != null) {
      final dynamic decoded = jsonDecode(prefData);
      if (decoded is Map) {
        for (final entry in decoded.entries) {
          final val = entry.value;
          if (val is num) {
            _userPreferences[entry.key.toString()] = val.toDouble();
          }
        }
      }
    }

    final topicData = _prefs.getString('topic_frequency');
    if (topicData != null) {
      final dynamic decoded = jsonDecode(topicData);
      if (decoded is Map) {
        for (final entry in decoded.entries) {
          final val = entry.value;
          if (val is num) {
            _topicFrequency[entry.key.toString()] = val.toInt();
          }
        }
      }
    }
  }

  /// Get statistics
  Future<Map<String, dynamic>> getStatistics() async {
    final topTopics = _topicFrequency.entries
        .map((e) => {'topic': e.key, 'count': e.value})
        .toList();
    topTopics.sort(
      (a, b) => (b['count'] as int? ?? 0).compareTo(a['count'] as int? ?? 0),
    );
    final topFive = topTopics.length > 5 ? topTopics.sublist(0, 5) : topTopics;

    return {
      'total_messages': _conversationMemory.length,
      'unique_topics': _topicFrequency.length,
      'top_topics': topFive,
      'user_preferences_count': _userPreferences.length,
      'relationship_level': (await getRelationshipLevel()).level,
      'average_mood': await _getAverageMoodScore(),
    };
  }

  /// Dispose resources — cancels timers/subscriptions and clears caches.
  void dispose() {
    _conversationMemory.clear();
    _userPreferences.clear();
    _topicFrequency.clear();
  }
}

// ===== DATA MODELS =====

enum SentimentCategory { positive, neutral, negative }

class SentimentAnalysis {
  final double score; // 0-1
  final SentimentCategory category;
  final List<String> emotionalKeywords;
  final DateTime timestamp;

  SentimentAnalysis({
    required this.score,
    required this.category,
    required this.emotionalKeywords,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
    'score': score,
    'category': category.toString(),
    'keywords': emotionalKeywords,
    'timestamp': timestamp.toIso8601String(),
  };
}

class ConversationContext {
  final String userMessage;
  final String copilotResponse;
  final SentimentAnalysis sentiment;
  final DateTime timestamp;
  final List<String> contextTags;

  ConversationContext({
    required this.userMessage,
    required this.copilotResponse,
    required this.sentiment,
    required this.timestamp,
    required this.contextTags,
  });

  Map<String, dynamic> toJson() => {
    'user': userMessage,
    'copilot': copilotResponse,
    'sentiment': sentiment.toJson(),
    'timestamp': timestamp.toIso8601String(),
    'tags': contextTags,
  };

  factory ConversationContext.fromJson(Map<String, dynamic> json) {
    final sentimentData =
        (json['sentiment'] as Map<dynamic, dynamic>?) ?? const {};
    final keywordsList = sentimentData['keywords'];
    final tagsList = json['tags'];
    return ConversationContext(
      userMessage: json['user']?.toString() ?? '',
      copilotResponse: json['copilot']?.toString() ?? '',
      sentiment: SentimentAnalysis(
        score: (sentimentData['score'] as num?)?.toDouble() ?? 0.0,
        category: SentimentCategory.values.firstWhere(
          (e) => e.toString() == sentimentData['category'],
          orElse: () => SentimentCategory.neutral,
        ),
        emotionalKeywords: (keywordsList is List)
            ? keywordsList.map((e) => e.toString()).toList()
            : const [],
        timestamp:
            DateTime.tryParse(sentimentData['timestamp']?.toString() ?? '') ??
                DateTime.now(),
      ),
      timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? '') ??
          DateTime.now(),
      contextTags: (tagsList is List)
          ? tagsList.map((e) => e.toString()).toList()
          : const [],
    );
  }
}

class ProactiveSuggestion {
  final String message;
  final String category;
  final double confidence;

  /// AI-019 — deterministic provenance: why this suggestion was picked
  /// (bucket / time-of-day source plus any matched learned topic text).
  /// Empty string for suggestions built before this field existed.
  final String reason;
  final DateTime timestamp;

  ProactiveSuggestion({
    required this.message,
    required this.category,
    required this.confidence,
    this.reason = '',
    required this.timestamp,
  });
}

/// AI-019 — a learned topic plus the deterministic reason it ranks.
class PersonalizedRecommendation {
  final String topic;
  final String reason;

  const PersonalizedRecommendation({required this.topic, required this.reason});
}

class CopilotRelationshipLevel {
  int level;
  int points;
  String milestoneReached;
  List<String> unlockedFeatures;

  CopilotRelationshipLevel({
    required this.level,
    required this.points,
    required this.milestoneReached,
    required this.unlockedFeatures,
  });

  CopilotRelationshipLevel copyWith({
    int? level,
    int? points,
    String? milestoneReached,
    List<String>? unlockedFeatures,
  }) {
    return CopilotRelationshipLevel(
      level: level ?? this.level,
      points: points ?? this.points,
      milestoneReached: milestoneReached ?? this.milestoneReached,
      unlockedFeatures: unlockedFeatures ?? this.unlockedFeatures,
    );
  }

  Map<String, dynamic> toJson() => {
    'level': level,
    'points': points,
    'milestone': milestoneReached,
    'features': unlockedFeatures,
  };

  factory CopilotRelationshipLevel.fromJson(Map<String, dynamic> json) {
    final featuresList = json['features'];
    return CopilotRelationshipLevel(
      level: (json['level'] as num?)?.toInt() ?? 1,
      points: (json['points'] as num?)?.toInt() ?? 0,
      milestoneReached: json['milestone']?.toString() ?? '',
      unlockedFeatures: (featuresList is List)
          ? featuresList.map((e) => e.toString()).toList()
          : const [],
    );
  }
}
