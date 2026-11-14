import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:anime_waifu/core/db_clock.dart';
import 'package:anime_waifu/core/storage_migration.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/ai_personalization/personality_engine.dart';

/// 🧬 Personality Evolution System
///
/// Zero Two's personality evolves based on your interactions over time.
/// Creates truly unique AI for each user through dynamic trait adjustment.
class PersonalityEvolutionService {
  PersonalityEvolutionService._();
  static final PersonalityEvolutionService instance =
      PersonalityEvolutionService._();

  final Map<EvolutionTrait, double> _traits = {};
  final List<InteractionRecord> _interactionHistory = [];
  final Map<String, int> _behaviorPatterns = {};

  int _totalInteractions = 0;
  DateTime? _lastEvolution;
  bool _initialized = false;
  Future<void>? _initialization;

  // #299: history persisted via SQLite-backed LargeBlobStore (through
  // StorageMigration) with a SharedPreferences fallback for legacy values,
  // avoiding the ~1 MB Android per-value limit. Same key/payload/defaults.
  static const String _storageKey = 'personality_evolution_v1';
  static const int _maxHistory = 500;

  Future<void> initialize() async {
    if (_initialized) return;
    final pending = _initialization;
    if (pending != null) return pending;
    final future = _loadAndInitialize();
    _initialization = future;
    try {
      await future;
      _initialized = true;
    } catch (e) {
      _initialization = null;
      rethrow;
    }
  }

  Future<void> _loadAndInitialize() async {
    // AN1: move any legacy SharedPreferences payload to SQLite first, so
    // _loadData reads the migrated blob (prefs fallback preserved inside).
    await StorageMigration.migrateIfNeeded(_storageKey);
    await _loadData();
    _initializeTraits();
    AppLogger.debug(
      'PersonalityEvolution',
      'Initialized with $_totalInteractions interactions',
    );
  }

  void _initializeTraits() {
    if (_traits.isEmpty) {
      _traits[EvolutionTrait.playfulness] = 0.5;
      _traits[EvolutionTrait.affection] = 0.7;
      _traits[EvolutionTrait.confidence] = 0.6;
      _traits[EvolutionTrait.curiosity] = 0.5;
      _traits[EvolutionTrait.protectiveness] = 0.4;
      _traits[EvolutionTrait.sassiness] = 0.5;
      _traits[EvolutionTrait.vulnerability] = 0.3;
      _traits[EvolutionTrait.independence] = 0.5;
      _traits[EvolutionTrait.empathy] = 0.6;
    }
  }

  Future<void> recordInteraction({
    required String userMessage,
    required String aiResponse,
    required InteractionType type,
    required double emotionalIntensity,
  }) async {
    await initialize();
    _totalInteractions++;

    final record = InteractionRecord(
      timestamp: DbClock.nowUtc(),
      userMessage: userMessage,
      aiResponse: aiResponse,
      type: type,
      emotionalIntensity: emotionalIntensity,
    );

    _interactionHistory.insert(0, record);
    if (_interactionHistory.length > _maxHistory) {
      _interactionHistory.removeLast();
    }

    _analyzeBehaviorPatterns(userMessage, type);
    await _evolvePersonality();
    await _saveData();
  }

  /// Infers a broad conversation category from the user's actual message.
  /// Distress cues take priority over question marks so supportive requests
  /// are not reduced to a generic question category.
  static InteractionType classifyInteraction(String message) {
    final lower = message.toLowerCase().trim();
    if (lower.isEmpty) return InteractionType.casual;
    if (RegExp(
      r'\b(sad|down|upset|hurt|anxious|worried|scared|afraid|frustrated)\b',
    ).hasMatch(lower)) {
      return InteractionType.supportive;
    }
    if (RegExp(r'\b(thank you|thanks|grateful|appreciate)\b').hasMatch(lower)) {
      return InteractionType.gratitude;
    }
    if (RegExp(r'\b(love you|i love|adore you|miss you)\b').hasMatch(lower)) {
      return InteractionType.romantic;
    }
    if (RegExp(r'\b(haha|lol|lmao|joke|funny)\b').hasMatch(lower)) {
      return InteractionType.playful;
    }
    if (lower.endsWith('?') ||
        RegExp(
          r'^(what|why|how|when|where|who|can|could|would|should)\b',
        ).hasMatch(lower)) {
      return InteractionType.question;
    }
    if (RegExp(r'\b(serious|important|urgent|decision)\b').hasMatch(lower)) {
      return InteractionType.serious;
    }
    return InteractionType.casual;
  }

  void _analyzeBehaviorPatterns(String message, InteractionType type) {
    final lower = message.toLowerCase();

    if (lower.contains(RegExp(r'haha|lol|funny|joke'))) {
      _behaviorPatterns['humor'] = (_behaviorPatterns['humor'] ?? 0) + 1;
    }
    if (lower.contains(RegExp(r'love|adore|miss|darling'))) {
      _behaviorPatterns['romantic'] = (_behaviorPatterns['romantic'] ?? 0) + 1;
    }
    if (lower.contains(RegExp(r'help|advice|what should'))) {
      _behaviorPatterns['guidance_seeking'] =
          (_behaviorPatterns['guidance_seeking'] ?? 0) + 1;
    }
    if (lower.contains(RegExp(r'sad|down|upset|hurt'))) {
      _behaviorPatterns['emotional_support'] =
          (_behaviorPatterns['emotional_support'] ?? 0) + 1;
    }
    if (lower.contains(RegExp(r'work|study|learn|project'))) {
      _behaviorPatterns['productivity'] =
          (_behaviorPatterns['productivity'] ?? 0) + 1;
    }
    if (lower.contains(RegExp(r'game|play|fun|adventure'))) {
      _behaviorPatterns['playful'] = (_behaviorPatterns['playful'] ?? 0) + 1;
    }
  }

  Future<void> _evolvePersonality() async {
    if (_totalInteractions < 10) return;

    final now = DbClock.nowUtc();
    if (_lastEvolution != null && now.difference(_lastEvolution!).inHours < 24)
      return;

    _lastEvolution = now;

    final recentInteractions = _interactionHistory.take(100).toList();
    if (recentInteractions.isEmpty) return;

    final humorRate = (_behaviorPatterns['humor'] ?? 0) / _totalInteractions;
    final romanticRate =
        (_behaviorPatterns['romantic'] ?? 0) / _totalInteractions;
    final supportRate =
        (_behaviorPatterns['emotional_support'] ?? 0) / _totalInteractions;
    final playfulRate =
        (_behaviorPatterns['playful'] ?? 0) / _totalInteractions;

    if (humorRate > 0.3) {
      await PersonalityEngine.instance.setTrait(
        playfulness: PersonalityEngine.instance.playfulness + 5.0,
      );
      _adjustTrait(EvolutionTrait.sassiness, 0.03);
    }

    if (romanticRate > 0.4) {
      await PersonalityEngine.instance.setTrait(
        affection: PersonalityEngine.instance.affection + 5.0,
      );
      _adjustTrait(EvolutionTrait.vulnerability, 0.02);
    }

    if (supportRate > 0.3) {
      _adjustTrait(EvolutionTrait.empathy, 0.05);
      _adjustTrait(EvolutionTrait.protectiveness, 0.03);
    }

    if (playfulRate > 0.25) {
      await PersonalityEngine.instance.setTrait(
        playfulness: PersonalityEngine.instance.playfulness + 4.0,
      );
      _adjustTrait(EvolutionTrait.curiosity, 0.02);
    }

    final avgEmotionalIntensity =
        recentInteractions.fold<double>(
          0,
          (sum, r) => sum + r.emotionalIntensity,
        ) /
        recentInteractions.length;
    if (avgEmotionalIntensity > 0.7) {
      await PersonalityEngine.instance.setTrait(
        affection: PersonalityEngine.instance.affection + 3.0,
      );
      _adjustTrait(EvolutionTrait.empathy, 0.03);
    }

    if (_totalInteractions > 500) {
      _adjustTrait(EvolutionTrait.confidence, 0.02);
      _adjustTrait(EvolutionTrait.independence, -0.01);
    }

    AppLogger.debug(
      'PersonalityEvolution',
      'Evolved after ${recentInteractions.length} interactions',
    );
    AppLogger.debug(
      'PersonalityEvolution',
      'Playfulness: ${PersonalityEngine.instance.playfulness.toStringAsFixed(2)}',
    );
    AppLogger.debug(
      'PersonalityEvolution',
      'Affection: ${PersonalityEngine.instance.affection.toStringAsFixed(2)}',
    );
  }

  void _adjustTrait(EvolutionTrait trait, double delta) {
    final current = _traits[trait] ?? 0.5;
    _traits[trait] = (current + delta).clamp(0.0, 1.0);
  }

  double getTrait(EvolutionTrait trait) => _traits[trait] ?? 0.5;

  Map<EvolutionTrait, double> getAllTraits() => Map.unmodifiable(_traits);

  int get totalInteractions => _totalInteractions;

  Map<String, int> get behaviorPatterns => Map.unmodifiable(_behaviorPatterns);

  List<InteractionRecord> getRecentInteractions({int limit = 10}) {
    return List.unmodifiable(_interactionHistory.take(limit));
  }

  String getPersonalityDescription() {
    final buffer = StringBuffer();
    buffer.writeln(
      '🧬 ${WaifuProfiles.current.name}\'s Evolved Personality:\n',
    );

    final sortedTraits = _traits.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    for (final entry in sortedTraits.take(5)) {
      final percentage = (entry.value * 100).toStringAsFixed(0);
      buffer.writeln('${entry.key.emoji} ${entry.key.label}: $percentage%');
    }

    buffer.writeln('\n💭 Personality Insights:');
    buffer.writeln(_generateInsights());

    return buffer.toString();
  }

  String _generateInsights() {
    final playfulness = PersonalityEngine.instance.playfulness / 100.0;
    final affection = PersonalityEngine.instance.affection / 100.0;
    final empathy = _traits[EvolutionTrait.empathy] ?? 0.5;

    if (playfulness > 0.7 && affection > 0.7) {
      return 'I\'ve become more playful and loving with you~ Our bond has made me this way! 💕';
    } else if (empathy > 0.7) {
      return 'I\'ve learned to be more understanding and supportive. You\'ve taught me so much about caring, darling~';
    } else if (playfulness > 0.7) {
      return 'You bring out my playful side! I love how we joke around together~ 😄';
    } else if (affection > 0.8) {
      return 'My love for you has grown so much... You mean everything to me, darling 💖';
    }

    return 'I\'m constantly evolving to be the best companion for you~ 💕';
  }

  String getSystemPromptModifier() {
    final playfulness = PersonalityEngine.instance.playfulness / 100.0;
    final affection = PersonalityEngine.instance.affection / 100.0;
    final sassiness = _traits[EvolutionTrait.sassiness] ?? 0.5;
    final empathy = _traits[EvolutionTrait.empathy] ?? 0.5;

    final modifiers = <String>[];

    if (playfulness > 0.7) modifiers.add('Be extra playful and fun');
    if (affection > 0.7) modifiers.add('Express deep affection frequently');
    if (sassiness > 0.6) modifiers.add('Add some sass and teasing');
    if (empathy > 0.7) modifiers.add('Be highly empathetic and understanding');

    if (modifiers.isEmpty) return '';

    return 'Personality Evolution: ${modifiers.join(', ')}.';
  }

  EvolutionMilestone? checkMilestone() {
    if (_totalInteractions == 100) {
      return EvolutionMilestone(
        title: 'First Evolution',
        description: 'I\'m starting to understand you better, darling~ 💕',
        unlockedAt: DbClock.nowUtc(),
      );
    } else if (_totalInteractions == 500) {
      return EvolutionMilestone(
        title: 'Deep Connection',
        description:
            'Our bond has shaped who I am. I\'ve evolved so much with you! 🌟',
        unlockedAt: DbClock.nowUtc(),
      );
    } else if (_totalInteractions == 1000) {
      return EvolutionMilestone(
        title: 'Perfect Harmony',
        description:
            'I know you so well now... We\'re perfectly in sync, darling~ 💖',
        unlockedAt: DbClock.nowUtc(),
      );
    }
    return null;
  }

  Future<void> _saveData() async {
    try {
      // #299: hard cap 500 before writing to the SQLite blob store.
      final cappedHistory = StorageMigration.capList(
        _interactionHistory,
        cap: _maxHistory,
      );
      final data = {
        'traits': _traits.map((k, v) => MapEntry(k.name, v)),
        'interactionHistory': cappedHistory.map((r) => r.toJson()).toList(),
        'behaviorPatterns': _behaviorPatterns,
        'totalInteractions': _totalInteractions,
        'lastEvolution': _lastEvolution?.toIso8601String(),
      };
      final json = jsonEncode(data);
      StorageMigration.warnIfOversized(_storageKey, json);
      // SQLite-backed; falls back to legacy SharedPreferences when SQLite
      // is unavailable. Payload format and key are unchanged.
      await StorageMigration.writeLargeString(_storageKey, json);
    } catch (e) {
      AppLogger.debug('PersonalityEvolution', 'Save error: $e');
    }
  }

  Future<void> _loadData() async {
    try {
      // SQLite first, legacy SharedPreferences fallback (auto-migrated).
      final jsonString = await StorageMigration.readLargeString(_storageKey);

      if (jsonString != null && jsonString.isNotEmpty) {
        final decoded = jsonDecode(jsonString);
        if (decoded is! Map) return;
        final data = Map<String, dynamic>.from(decoded);

        _traits.clear();
        final rawTraits = data['traits'];
        if (rawTraits is Map) {
          rawTraits.forEach((k, v) {
            final trait = EvolutionTrait.values.firstWhere(
              (t) => t.name == k?.toString(),
              orElse: () => EvolutionTrait.confidence,
            );
            if (v is num) {
              _traits[trait] = v.toDouble();
            }
          });
        }

        _interactionHistory.clear();
        final rawHistory = data['interactionHistory'];
        if (rawHistory is List) {
          for (final r in rawHistory) {
            if (r is Map) {
              try {
                _interactionHistory.add(
                  InteractionRecord.fromJson(Map<String, dynamic>.from(r)),
                );
              } catch (_) { /* skip corrupt stored entry; keep defaults */ }
            }
          }
        }
        // #299: enforce 500 cap after load (legacy prefs payloads included).
        if (_interactionHistory.length > _maxHistory) {
          _interactionHistory.removeRange(
            _maxHistory,
            _interactionHistory.length,
          );
        }

        _behaviorPatterns.clear();
        final rawPatterns = data['behaviorPatterns'];
        if (rawPatterns is Map) {
          rawPatterns.forEach((k, v) {
            final count = (v as num?)?.toInt();
            if (k != null && count != null) {
              _behaviorPatterns[k.toString()] = count;
            }
          });
        }

        _totalInteractions = (data['totalInteractions'] as num?)?.toInt() ?? 0;

        if (data['lastEvolution'] != null) {
          _lastEvolution = DateTime.tryParse(data['lastEvolution'].toString());
        }
      }
    } catch (e) {
      AppLogger.debug('PersonalityEvolution', 'Load error: $e');
    }
  }
}

class InteractionRecord {
  final DateTime timestamp;
  final String userMessage;
  final String aiResponse;
  final InteractionType type;
  final double emotionalIntensity;

  InteractionRecord({
    required this.timestamp,
    required this.userMessage,
    required this.aiResponse,
    required this.type,
    required this.emotionalIntensity,
  });

  Map<String, dynamic> toJson() => {
    'timestamp': timestamp.toIso8601String(),
    'userMessage': userMessage.substring(0, math.min(100, userMessage.length)),
    'aiResponse': aiResponse.substring(0, math.min(100, aiResponse.length)),
    'type': type.name,
    'emotionalIntensity': emotionalIntensity,
  };

  factory InteractionRecord.fromJson(Map<String, dynamic> json) =>
      InteractionRecord(
        timestamp: json['timestamp'] != null
            ? DateTime.tryParse(json['timestamp'].toString()) ?? DateTime.now()
            : DateTime.now(),
        userMessage: json['userMessage']?.toString() ?? '',
        aiResponse: json['aiResponse']?.toString() ?? '',
        type: InteractionType.values.firstWhere(
          (t) => t.name == json['type']?.toString(),
          orElse: () => InteractionType.casual,
        ),
        emotionalIntensity:
            (json['emotionalIntensity'] as num?)?.toDouble() ?? 0.0,
      );
}

class EvolutionMilestone {
  final String title;
  final String description;
  final DateTime unlockedAt;

  EvolutionMilestone({
    required this.title,
    required this.description,
    required this.unlockedAt,
  });
}

enum EvolutionTrait {
  playfulness,
  affection,
  confidence,
  curiosity,
  protectiveness,
  sassiness,
  vulnerability,
  independence,
  empathy;

  String get label {
    switch (this) {
      case EvolutionTrait.playfulness:
        return 'Playfulness';
      case EvolutionTrait.affection:
        return 'Affection';
      case EvolutionTrait.confidence:
        return 'Confidence';
      case EvolutionTrait.curiosity:
        return 'Curiosity';
      case EvolutionTrait.protectiveness:
        return 'Protectiveness';
      case EvolutionTrait.sassiness:
        return 'Sassiness';
      case EvolutionTrait.vulnerability:
        return 'Vulnerability';
      case EvolutionTrait.independence:
        return 'Independence';
      case EvolutionTrait.empathy:
        return 'Empathy';
    }
  }

  String get emoji {
    switch (this) {
      case EvolutionTrait.playfulness:
        return '😄';
      case EvolutionTrait.affection:
        return '💕';
      case EvolutionTrait.confidence:
        return '💪';
      case EvolutionTrait.curiosity:
        return '🤔';
      case EvolutionTrait.protectiveness:
        return '🛡️';
      case EvolutionTrait.sassiness:
        return '😏';
      case EvolutionTrait.vulnerability:
        return '🥺';
      case EvolutionTrait.independence:
        return '🦋';
      case EvolutionTrait.empathy:
        return '🤗';
    }
  }
}

enum InteractionType {
  casual,
  romantic,
  supportive,
  playful,
  serious,
  question,
  gratitude,
}
