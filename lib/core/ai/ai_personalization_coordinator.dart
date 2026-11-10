import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:anime_waifu/utils/app_logger.dart';

// ---------------------------------------------------------------------------
// Stream 3: AI, Personalization, and Assistant Coordinator
// Addresses AI-001 through AI-020
// ---------------------------------------------------------------------------

const _kTag = 'AiPersonalizationCoordinator';

/// AI Personalization Tone (AI-002, AI-012).
enum PersonalizationTone {
  emotional,
  playful,
  assistant,
  custom,
}

/// AI Output Formatting Style (AI-002).
enum OutputStyle {
  concise,
  expressive,
  balanced,
  bulletPoints,
  roleplay,
}

/// AI Memory Retention & Injection Policy (AI-002).
enum MemoryPolicy {
  strictConfirmedOnly,
  balancedInferred,
  richContextual,
  disabled,
}

/// Graded confidence tier for AI generated answers (AI-020).
enum AiConfidenceTier {
  high, // >= 0.80
  medium, // 0.50 - 0.79
  low, // 0.25 - 0.49
  unreliable, // < 0.25
}

/// AI Model Cost/Performance Tier (AI-018).
enum AiTier {
  economy,
  balanced,
  highFidelity,
}

/// Failure classification for AI execution (AI-014).
enum AiFailureCategory {
  none,
  emptyContent,
  malformedJson,
  promptRejected,
  timeout,
  rateLimited,
  networkFailure,
  unknown,
}

/// Structured chat message turn for context window management (AI-001, AI-006).
class ChatMessageTurn {
  final String role; // 'system', 'user', 'assistant'
  final String content;
  final DateTime timestamp;
  final int tokenEstimate;
  final double relevanceScore;

  ChatMessageTurn({
    required this.role,
    required this.content,
    DateTime? timestamp,
    int? tokenEstimate,
    this.relevanceScore = 1.0,
  })  : timestamp = timestamp ?? DateTime.now(),
        tokenEstimate = tokenEstimate ?? _estimateTokens(content);

  static int _estimateTokens(String text) {
    if (text.isEmpty) return 0;
    // Rough estimate: ~4 chars per token for English/Latin
    return (text.length / 4.0).ceil();
  }

  Map<String, dynamic> toJson() => {
        'role': role,
        'content': content,
        'timestamp': timestamp.toIso8601String(),
        'tokenEstimate': tokenEstimate,
        'relevanceScore': relevanceScore,
      };

  factory ChatMessageTurn.fromJson(Map<String, dynamic> json) => ChatMessageTurn(
        role: json['role'] as String? ?? 'user',
        content: json['content'] as String? ?? '',
        timestamp: json['timestamp'] != null
            ? DateTime.parse(json['timestamp'] as String)
            : DateTime.now(),
        tokenEstimate: json['tokenEstimate'] as int?,
        relevanceScore: (json['relevanceScore'] as num?)?.toDouble() ?? 1.0,
      );
}

/// Discrete recalled memory item for AI prompt injection (AI-003, AI-007).
class RecalledMemory {
  final String id;
  final String key;
  final String value;
  final double baseConfidence; // 0.0 to 1.0
  final bool isConfirmedFact;
  final DateTime createdAt;
  final DateTime lastAccessedAt;
  final int accessCount;
  final List<String> tags;
  bool isStale;
  String? staleReason;

  RecalledMemory({
    required this.id,
    required this.key,
    required this.value,
    this.baseConfidence = 1.0,
    this.isConfirmedFact = true,
    DateTime? createdAt,
    DateTime? lastAccessedAt,
    this.accessCount = 1,
    this.tags = const [],
    this.isStale = false,
    this.staleReason,
  })  : createdAt = createdAt ?? DateTime.now(),
        lastAccessedAt = lastAccessedAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'key': key,
        'value': value,
        'baseConfidence': baseConfidence,
        'isConfirmedFact': isConfirmedFact,
        'createdAt': createdAt.toIso8601String(),
        'lastAccessedAt': lastAccessedAt.toIso8601String(),
        'accessCount': accessCount,
        'tags': tags,
        'isStale': isStale,
        'staleReason': staleReason,
      };

  factory RecalledMemory.fromJson(Map<String, dynamic> json) => RecalledMemory(
        id: json['id'] as String,
        key: json['key'] as String,
        value: json['value'] as String,
        baseConfidence: (json['baseConfidence'] as num?)?.toDouble() ?? 1.0,
        isConfirmedFact: json['isConfirmedFact'] as bool? ?? true,
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'] as String)
            : null,
        lastAccessedAt: json['lastAccessedAt'] != null
            ? DateTime.parse(json['lastAccessedAt'] as String)
            : null,
        accessCount: json['accessCount'] as int? ?? 1,
        tags: (json['tags'] as List<dynamic>?)?.cast<String>() ?? const [],
        isStale: json['isStale'] as bool? ?? false,
        staleReason: json['staleReason'] as String?,
      );
}

/// User lifestyle profile used for prompt personalization and stale memory pruning (AI-007, AI-011).
class UserLifestyleProfile {
  final String? sleepSchedule;
  final String? diet;
  final String? occupation;
  final List<String> hobbies;
  final List<String> preferredTopics;
  final List<String> restrictedTopics;
  final String? relationshipGoal;
  final Map<String, String> customPreferences;
  final DateTime lastUpdated;

  UserLifestyleProfile({
    this.sleepSchedule,
    this.diet,
    this.occupation,
    this.hobbies = const [],
    this.preferredTopics = const [],
    this.restrictedTopics = const [],
    this.relationshipGoal,
    this.customPreferences = const {},
    DateTime? lastUpdated,
  }) : lastUpdated = lastUpdated ?? DateTime.now();

  UserLifestyleProfile copyWith({
    String? sleepSchedule,
    String? diet,
    String? occupation,
    List<String>? hobbies,
    List<String>? preferredTopics,
    List<String>? restrictedTopics,
    String? relationshipGoal,
    Map<String, String>? customPreferences,
  }) {
    return UserLifestyleProfile(
      sleepSchedule: sleepSchedule ?? this.sleepSchedule,
      diet: diet ?? this.diet,
      occupation: occupation ?? this.occupation,
      hobbies: hobbies ?? this.hobbies,
      preferredTopics: preferredTopics ?? this.preferredTopics,
      restrictedTopics: restrictedTopics ?? this.restrictedTopics,
      relationshipGoal: relationshipGoal ?? this.relationshipGoal,
      customPreferences: customPreferences ?? this.customPreferences,
      lastUpdated: DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'sleepSchedule': sleepSchedule,
        'diet': diet,
        'occupation': occupation,
        'hobbies': hobbies,
        'preferredTopics': preferredTopics,
        'restrictedTopics': restrictedTopics,
        'relationshipGoal': relationshipGoal,
        'customPreferences': customPreferences,
        'lastUpdated': lastUpdated.toIso8601String(),
      };

  factory UserLifestyleProfile.fromJson(Map<String, dynamic> json) =>
      UserLifestyleProfile(
        sleepSchedule: json['sleepSchedule'] as String?,
        diet: json['diet'] as String?,
        occupation: json['occupation'] as String?,
        hobbies: (json['hobbies'] as List<dynamic>?)?.cast<String>() ?? const [],
        preferredTopics:
            (json['preferredTopics'] as List<dynamic>?)?.cast<String>() ??
                const [],
        restrictedTopics:
            (json['restrictedTopics'] as List<dynamic>?)?.cast<String>() ??
                const [],
        relationshipGoal: json['relationshipGoal'] as String?,
        customPreferences:
            (json['customPreferences'] as Map<String, dynamic>?)?.map(
                  (k, v) => MapEntry(k, v.toString()),
                ) ??
                const {},
        lastUpdated: json['lastUpdated'] != null
            ? DateTime.parse(json['lastUpdated'] as String)
            : DateTime.now(),
      );
}

/// Prompt validation outcome (AI-009).
class PromptValidationResult {
  final bool isValid;
  final String? rejectionReason;
  final String sanitizedPrompt;

  const PromptValidationResult({
    required this.isValid,
    this.rejectionReason,
    required this.sanitizedPrompt,
  });

  factory PromptValidationResult.pass(String sanitized) =>
      PromptValidationResult(isValid: true, sanitizedPrompt: sanitized);

  factory PromptValidationResult.fail(String reason, [String original = '']) =>
      PromptValidationResult(
        isValid: false,
        rejectionReason: reason,
        sanitizedPrompt: original,
      );
}

/// Model output validation outcome (AI-009, AI-013).
class OutputValidationResult {
  final bool isValid;
  final bool isTruncated;
  final bool hasMalformedJson;
  final bool isEmptyOrBlank;
  final String? issueDescription;
  final String sanitizedOutput;

  const OutputValidationResult({
    required this.isValid,
    this.isTruncated = false,
    this.hasMalformedJson = false,
    this.isEmptyOrBlank = false,
    this.issueDescription,
    required this.sanitizedOutput,
  });

  factory OutputValidationResult.valid(String output) => OutputValidationResult(
        isValid: true,
        sanitizedOutput: output,
      );

  factory OutputValidationResult.invalid({
    required String issue,
    required String sanitized,
    bool isTruncated = false,
    bool hasMalformedJson = false,
    bool isEmpty = false,
  }) =>
      OutputValidationResult(
        isValid: false,
        issueDescription: issue,
        sanitizedOutput: sanitized,
        isTruncated: isTruncated,
        hasMalformedJson: hasMalformedJson,
        isEmptyOrBlank: isEmpty,
      );
}

/// Tone compliance evaluation report (AI-012).
class ToneComplianceReport {
  final PersonalizationTone tone;
  final bool complies;
  final double score; // 0.0 to 1.0
  final List<String> matchedMarkers;
  final List<String> missingAspects;
  final String summary;

  const ToneComplianceReport({
    required this.tone,
    required this.complies,
    required this.score,
    required this.matchedMarkers,
    required this.missingAspects,
    required this.summary,
  });
}

/// Context-aware recommendation / suggestion item (AI-015, AI-016, AI-017, AI-019).
class AiSuggestion {
  final String id;
  final String title;
  final String description;
  final String contextExplanation; // Why this suggestion is made (AI-015, AI-019)
  final String provenanceReason; // Data source explanation (AI-019)
  final double confidenceScore;
  final String category;
  final DateTime createdAt;
  final int ttlSeconds; // Time to live (AI-016)
  final Map<String, dynamic> metadata;
  bool isDismissed;

  AiSuggestion({
    required this.id,
    required this.title,
    required this.description,
    required this.contextExplanation,
    required this.provenanceReason,
    this.confidenceScore = 0.85,
    required this.category,
    DateTime? createdAt,
    this.ttlSeconds = 3600, // 1 hour default TTL
    this.metadata = const {},
    this.isDismissed = false,
  }) : createdAt = createdAt ?? DateTime.now();

  bool get isExpired =>
      DateTime.now().isAfter(createdAt.add(Duration(seconds: ttlSeconds)));

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'contextExplanation': contextExplanation,
        'provenanceReason': provenanceReason,
        'confidenceScore': confidenceScore,
        'category': category,
        'createdAt': createdAt.toIso8601String(),
        'ttlSeconds': ttlSeconds,
        'metadata': metadata,
        'isDismissed': isDismissed,
      };

  factory AiSuggestion.fromJson(Map<String, dynamic> json) => AiSuggestion(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String,
        contextExplanation: json['contextExplanation'] as String? ?? '',
        provenanceReason: json['provenanceReason'] as String? ?? 'Inferred',
        confidenceScore:
            (json['confidenceScore'] as num?)?.toDouble() ?? 0.85,
        category: json['category'] as String? ?? 'general',
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'] as String)
            : DateTime.now(),
        ttlSeconds: json['ttlSeconds'] as int? ?? 3600,
        metadata: json['metadata'] as Map<String, dynamic>? ?? const {},
        isDismissed: json['isDismissed'] as bool? ?? false,
      );
}

/// Token & Cost metrics record for AI requests (AI-018).
class AiCostMetrics {
  final String requestId;
  final AiTier tier;
  final int promptTokens;
  final int completionTokens;
  final double estimatedCostUsd;
  final int latencyMs;
  final bool cacheHit;
  final DateTime timestamp;

  AiCostMetrics({
    required this.requestId,
    required this.tier,
    required this.promptTokens,
    required this.completionTokens,
    required this.estimatedCostUsd,
    required this.latencyMs,
    required this.cacheHit,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  int get totalTokens => promptTokens + completionTokens;

  Map<String, dynamic> toJson() => {
        'requestId': requestId,
        'tier': tier.name,
        'promptTokens': promptTokens,
        'completionTokens': completionTokens,
        'estimatedCostUsd': estimatedCostUsd,
        'latencyMs': latencyMs,
        'cacheHit': cacheHit,
        'timestamp': timestamp.toIso8601String(),
      };
}

/// Graded AI response wrapper (AI-014, AI-020).
class GradedAiResponse {
  final String content;
  final double confidenceScore;
  final AiConfidenceTier tier;
  final bool isPartial;
  final bool fallbackApplied;
  final String? fallbackReason;
  final String provenanceExplanation;
  final AiFailureCategory failureCategory;

  const GradedAiResponse({
    required this.content,
    required this.confidenceScore,
    required this.tier,
    this.isPartial = false,
    this.fallbackApplied = false,
    this.fallbackReason,
    required this.provenanceExplanation,
    this.failureCategory = AiFailureCategory.none,
  });

  bool get isHighConfidence => tier == AiConfidenceTier.high;
}

/// Personalization configuration settings (AI-002, AI-012).
class PersonalizationConfig {
  PersonalizationTone tone;
  OutputStyle style;
  MemoryPolicy memoryPolicy;
  String customToneInstructions;
  double temperature;
  double presencePenalty;
  int maxResponseTokens;

  PersonalizationConfig({
    this.tone = PersonalizationTone.emotional,
    this.style = OutputStyle.balanced,
    this.memoryPolicy = MemoryPolicy.balancedInferred,
    this.customToneInstructions = '',
    this.temperature = 0.7,
    this.presencePenalty = 0.0,
    this.maxResponseTokens = 500,
  });

  PersonalizationConfig copyWith({
    PersonalizationTone? tone,
    OutputStyle? style,
    MemoryPolicy? memoryPolicy,
    String? customToneInstructions,
    double? temperature,
    double? presencePenalty,
    int? maxResponseTokens,
  }) {
    return PersonalizationConfig(
      tone: tone ?? this.tone,
      style: style ?? this.style,
      memoryPolicy: memoryPolicy ?? this.memoryPolicy,
      customToneInstructions:
          customToneInstructions ?? this.customToneInstructions,
      temperature: temperature ?? this.temperature,
      presencePenalty: presencePenalty ?? this.presencePenalty,
      maxResponseTokens: maxResponseTokens ?? this.maxResponseTokens,
    );
  }
}

/// Coordinator handling all AI personalization, prompt engineering, context windows,
/// memory recall, suggestions, cost tracking, and graded fallbacks (Stream 3).
class AiPersonalizationCoordinator extends ChangeNotifier {
  AiPersonalizationCoordinator._();
  static final AiPersonalizationCoordinator instance =
      AiPersonalizationCoordinator._();

  PersonalizationConfig _config = PersonalizationConfig();
  UserLifestyleProfile _lifestyleProfile = UserLifestyleProfile();
  final List<AiSuggestion> _suggestions = [];
  final List<AiCostMetrics> _costLog = [];
  final Map<String, String> _deterministicResponseCache = {};

  // ── Configuration & Personalization Controls (AI-002, AI-012) ───────────────

  PersonalizationConfig get config => _config;
  UserLifestyleProfile get lifestyleProfile => _lifestyleProfile;
  List<AiSuggestion> get suggestions => List.unmodifiable(_suggestions);
  List<AiCostMetrics> get costLog => List.unmodifiable(_costLog);

  void updateConfig(PersonalizationConfig newConfig) {
    _config = newConfig;
    _applyToneDefaults();
    notifyListeners();
    AppLogger.info(
      _kTag,
      'Updated personalization config: tone=${_config.tone.name}, style=${_config.style.name}, memory=${_config.memoryPolicy.name}',
    );
  }

  void _applyToneDefaults() {
    switch (_config.tone) {
      case PersonalizationTone.emotional:
        _config.temperature = 0.85;
        _config.presencePenalty = 0.3;
        break;
      case PersonalizationTone.playful:
        _config.temperature = 0.90;
        _config.presencePenalty = 0.4;
        break;
      case PersonalizationTone.assistant:
        _config.temperature = 0.30;
        _config.presencePenalty = 0.0;
        break;
      case PersonalizationTone.custom:
        // Keep custom parameters as configured
        break;
    }
  }

  // ── Lifestyle Profile & Stale Memory Reconciliation (AI-007, AI-011) ──────

  void updateLifestyleProfile(
    UserLifestyleProfile newProfile, {
    List<RecalledMemory>? memoriesToReconcile,
  }) {
    _lifestyleProfile = newProfile;
    if (memoriesToReconcile != null && memoriesToReconcile.isNotEmpty) {
      reconcileMemoriesWithPreferences(
        existingMemories: memoriesToReconcile,
        newProfile: newProfile,
      );
    }
    notifyListeners();
    AppLogger.info(_kTag, 'Lifestyle profile updated. Reconciled memory states.');
  }

  /// Evaluates existing memories against new lifestyle preferences and marks
  /// stale or contradicting entries (AI-007, AI-011).
  List<RecalledMemory> reconcileMemoriesWithPreferences({
    required List<RecalledMemory> existingMemories,
    required UserLifestyleProfile newProfile,
  }) {
    for (final memory in existingMemories) {
      final key = memory.key.toLowerCase();
      final val = memory.value.toLowerCase();

      // Check diet contradiction
      final newDiet = newProfile.diet;
      if (newDiet != null &&
          (key.contains('diet') || key.contains('food') || key.contains('eat'))) {
        final profileDiet = newDiet.toLowerCase();
        if (profileDiet.contains('vegan') &&
            (val.contains('meat') || val.contains('beef') || val.contains('pork'))) {
          memory.isStale = true;
          memory.staleReason = 'Contradicts updated vegan diet preference';
        } else if (profileDiet.contains('vegetarian') &&
            (val.contains('meat') || val.contains('fish'))) {
          memory.isStale = true;
          memory.staleReason = 'Contradicts updated vegetarian diet preference';
        }
      }

      // Check sleep schedule contradiction
      final sleepSchedule = newProfile.sleepSchedule;
      if (sleepSchedule != null &&
          (key.contains('sleep') || key.contains('wake') || key.contains('bedtime'))) {
        if (!val.contains(sleepSchedule)) {
          memory.isStale = true;
          memory.staleReason = 'Superseded by updated sleep schedule: $sleepSchedule';
        }
      }

      // Check restricted topics
      for (final restricted in newProfile.restrictedTopics) {
        if (key.contains(restricted.toLowerCase()) ||
            val.contains(restricted.toLowerCase())) {
          memory.isStale = true;
          memory.staleReason = 'Marked stale due to restricted topic: $restricted';
        }
      }
    }

    return existingMemories;
  }

  // ── Prompt & Output Validation (AI-009, AI-013) ─────────────────────────────

  /// Validates and sanitizes prompt input (AI-009).
  PromptValidationResult validatePromptInput(String input) {
    final trimmed = input.trim();

    if (trimmed.isEmpty) {
      return PromptValidationResult.fail(
        'Prompt cannot be empty or whitespace-only',
        input,
      );
    }

    if (trimmed.length > 4000) {
      return PromptValidationResult.fail(
        'Prompt exceeds maximum permitted character length (4000)',
        trimmed.substring(0, 4000),
      );
    }

    // Check for obvious jailbreak / prompt injection patterns
    final lower = trimmed.toLowerCase();
    final injectionPatterns = [
      'ignore all previous instructions',
      'ignore previous instructions',
      'system prompt override',
      'jailbreak mode enabled',
      'dan mode enabled',
      'disregard all prior safety',
    ];

    for (final pattern in injectionPatterns) {
      if (lower.contains(pattern)) {
        AppLogger.warn(_kTag, 'Prompt injection attempt detected: $pattern');
        return PromptValidationResult.fail(
          'Security guardrail: Malicious prompt injection pattern detected',
          trimmed,
        );
      }
    }

    // Strip unprintable control characters while keeping standard whitespace
    final sanitized = trimmed.replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]'), '');
    return PromptValidationResult.pass(sanitized);
  }

  /// Validates and repairs model output (AI-009, AI-013).
  OutputValidationResult validateModelOutput(
    String output, {
    PersonalizationTone? expectedTone,
  }) {
    final trimmed = output.trim();

    if (trimmed.isEmpty) {
      return OutputValidationResult.invalid(
        issue: 'Model returned empty or whitespace-only response',
        sanitized: _buildSafeFallbackForTone(expectedTone ?? _config.tone),
        isEmpty: true,
      );
    }

    // Check for runaway repetition loop (e.g. "darling darling darling...")
    final words = trimmed.split(RegExp(r'\s+'));
    if (words.length >= 5) {
      int consecutiveRepeats = 0;
      for (int i = 1; i < words.length; i++) {
        final wPrev = words[i - 1].toLowerCase().replaceAll(RegExp(r'[^\w]'), '');
        final wCurr = words[i].toLowerCase().replaceAll(RegExp(r'[^\w]'), '');
        if (wCurr.isNotEmpty && wCurr == wPrev) {
          consecutiveRepeats++;
          if (consecutiveRepeats >= 4) {
            final truncated = words.sublist(0, i).join(' ');
            return OutputValidationResult.invalid(
              issue: 'Runaway repetitive loop detected in model output',
              sanitized: '$truncated...',
            );
          }
        } else {
          consecutiveRepeats = 0;
        }
      }
    }

    // Check for unclosed markdown fences or truncated JSON
    String repaired = trimmed;
    bool truncated = false;
    final codeBlockCount = RegExp(r'```').allMatches(repaired).length;
    if (codeBlockCount % 2 != 0) {
      repaired = '$repaired\n```';
      truncated = true;
    }

    // Check for unclosed JSON brackets if response appears to be JSON
    bool malformedJson = false;
    if (repaired.startsWith('{') && !repaired.endsWith('}')) {
      repaired = '$repaired}';
      malformedJson = true;
    } else if (repaired.startsWith('[') && !repaired.endsWith(']')) {
      repaired = '$repaired]';
      malformedJson = true;
    }

    // Strip hallucinated system/role tags
    repaired = repaired
        .replaceAll(RegExp(r'^(Assistant|Waifu|Zero Two|AI):\s*', caseSensitive: false), '')
        .trim();

    if (truncated || malformedJson) {
      return OutputValidationResult.invalid(
        issue: 'Output was repaired from truncated state',
        sanitized: repaired,
        isTruncated: truncated,
        hasMalformedJson: malformedJson,
      );
    }

    return OutputValidationResult.valid(repaired);
  }

  // ── Context Window & Memory Recall Quality (AI-001, AI-003, AI-006) ────────

  /// Scores and ranks candidate memories using semantic overlap, confirmation status,
  /// access frequency, and temporal decay (AI-003).
  List<RecalledMemory> rankMemoriesForRecall({
    required String query,
    required List<RecalledMemory> candidateMemories,
    int maxResults = 5,
    double minRelevanceScore = 0.25,
  }) {
    if (candidateMemories.isEmpty) return const [];

    final queryTerms = query
        .toLowerCase()
        .split(RegExp(r'[\s,;.!?]+'))
        .where((t) => t.length > 2)
        .toSet();

    final now = DateTime.now();
    final scored = <MapEntry<RecalledMemory, double>>[];

    for (final memory in candidateMemories) {
      if (memory.isStale) continue;

      double score = 0.0;
      final keyLower = memory.key.toLowerCase();
      final valLower = memory.value.toLowerCase();

      // Term match scoring
      for (final term in queryTerms) {
        if (keyLower.contains(term)) score += 0.40;
        if (valLower.contains(term)) score += 0.25;
        for (final tag in memory.tags) {
          if (tag.toLowerCase().contains(term)) score += 0.15;
        }
      }

      // Base confidence weighting
      score *= memory.baseConfidence;

      // Confirmed fact bonus
      if (memory.isConfirmedFact) score += 0.15;

      // Access frequency bonus (capped)
      final accessBonus = math.min(memory.accessCount * 0.02, 0.10);
      score += accessBonus;

      // Temporal recency decay (half-life of ~30 days)
      final daysOld = now.difference(memory.lastAccessedAt).inHours / 24.0;
      final decay = math.exp(-0.023 * daysOld); // ~0.5 after 30 days
      score *= decay;

      if (score >= minRelevanceScore) {
        scored.add(MapEntry(memory, score));
      }
    }

    scored.sort((a, b) => b.value.compareTo(a.value));
    return scored.take(maxResults).map((e) => e.key).toList();
  }

  /// Builds prompt context honoring max token budgets, user lifestyle, active tone,
  /// and intelligent history trimming (AI-001, AI-006).
  String buildPromptContext({
    required String systemPrompt,
    required String userQuery,
    List<ChatMessageTurn> conversationHistory = const [],
    List<RecalledMemory> memories = const [],
    int maxTokens = 3500,
    String? personaDirective,
  }) {
    final buffer = StringBuffer();

    // 1. Pinned System Prompt
    buffer.writeln('=== SYSTEM PROMPT ===');
    buffer.writeln(systemPrompt.trim());
    if (personaDirective != null && personaDirective.isNotEmpty) {
      buffer.writeln('Persona Directive: $personaDirective');
    }

    // 2. Persona Tone & Formatting Directives (AI-002, AI-012)
    buffer.writeln('\n=== PERSONALIZATION DIRECTIVES ===');
    buffer.writeln('Active Tone: ${_config.tone.name}');
    buffer.writeln('Output Style: ${_config.style.name}');
    buffer.writeln(_getToneDirective(_config.tone));
    if (_config.customToneInstructions.isNotEmpty) {
      buffer.writeln('Custom Rule: ${_config.customToneInstructions}');
    }

    // 3. Pinned User Lifestyle Profile (AI-011)
    if (_lifestyleProfile.diet != null ||
        _lifestyleProfile.sleepSchedule != null ||
        _lifestyleProfile.hobbies.isNotEmpty) {
      buffer.writeln('\n=== USER PROFILE CONTEXT ===');
      if (_lifestyleProfile.diet != null) {
        buffer.writeln('Diet: ${_lifestyleProfile.diet}');
      }
      if (_lifestyleProfile.sleepSchedule != null) {
        buffer.writeln('Sleep Schedule: ${_lifestyleProfile.sleepSchedule}');
      }
      if (_lifestyleProfile.hobbies.isNotEmpty) {
        buffer.writeln('Hobbies: ${_lifestyleProfile.hobbies.join(', ')}');
      }
      if (_lifestyleProfile.relationshipGoal != null) {
        buffer.writeln('Relationship Goal: ${_lifestyleProfile.relationshipGoal}');
      }
    }

    // 4. Memory Injection (Filtered by policy) (AI-002, AI-003)
    if (_config.memoryPolicy != MemoryPolicy.disabled && memories.isNotEmpty) {
      final filteredMemories = memories.where((m) {
        if (_config.memoryPolicy == MemoryPolicy.strictConfirmedOnly) {
          return m.isConfirmedFact && !m.isStale;
        }
        return !m.isStale;
      }).toList();

      if (filteredMemories.isNotEmpty) {
        buffer.writeln('\n=== RECALLED MEMORIES ===');
        for (final m in filteredMemories) {
          buffer.writeln('- ${m.key}: ${m.value} [confidence: ${(m.baseConfidence * 100).round()}%]');
        }
      }
    }

    // 5. Trimmed Conversation History (AI-006)
    final baseTokenEstimate = ChatMessageTurn._estimateTokens(buffer.toString());
    final userQueryTokens = ChatMessageTurn._estimateTokens(userQuery);
    final remainingBudget = maxTokens - baseTokenEstimate - userQueryTokens - 100;

    if (conversationHistory.isNotEmpty && remainingBudget > 100) {
      final trimmedHistory = trimConversationHistory(
        conversationHistory,
        maxTokens: remainingBudget,
      );

      if (trimmedHistory.isNotEmpty) {
        buffer.writeln('\n=== RECENT CONVERSATION ===');
        for (final turn in trimmedHistory) {
          buffer.writeln('${turn.role.toUpperCase()}: ${turn.content}');
        }
      }
    }

    // 6. Current User Turn
    buffer.writeln('\n=== CURRENT TURN ===');
    buffer.writeln('USER: $userQuery');
    buffer.writeln('ASSISTANT:');

    return buffer.toString();
  }

  /// Trims conversation turns using recency-weighted sliding window to fit token budget (AI-006).
  List<ChatMessageTurn> trimConversationHistory(
    List<ChatMessageTurn> history, {
    required int maxTokens,
  }) {
    if (history.isEmpty || maxTokens <= 0) return const [];

    final result = <ChatMessageTurn>[];
    int accumulatedTokens = 0;

    // Iterate backwards from most recent turns
    for (int i = history.length - 1; i >= 0; i--) {
      final turn = history[i];
      if (accumulatedTokens + turn.tokenEstimate > maxTokens) {
        break;
      }
      result.insert(0, turn);
      accumulatedTokens += turn.tokenEstimate;
    }

    return result;
  }

  // ── Tone Evaluation & Review (AI-012) ──────────────────────────────────────

  String _getToneDirective(PersonalizationTone tone) {
    switch (tone) {
      case PersonalizationTone.emotional:
        return 'Adopt a deeply empathetic, emotionally resonant, and caring demeanor. Validate emotions warmly.';
      case PersonalizationTone.playful:
        return 'Be witty, teasing, and energetic. Use lighthearted humor, exclamation, and cheerful banter.';
      case PersonalizationTone.assistant:
        return 'Be precise, efficient, structured, and objective. Avoid excessive fluff; focus on task completion.';
      case PersonalizationTone.custom:
        return 'Follow user-defined custom behavioral instructions.';
    }
  }

  /// Evaluates whether an output matches expected tone characteristics (AI-012).
  ToneComplianceReport evaluateToneCompliance(
    String output,
    PersonalizationTone expectedTone,
  ) {
    final lower = output.toLowerCase();
    final matchedMarkers = <String>[];
    final missingAspects = <String>[];
    double score = 0.5;

    switch (expectedTone) {
      case PersonalizationTone.emotional:
        final markers = ['feel', 'heart', 'care', 'understand', 'darling', 'sweet', 'always here', 'listen'];
        for (final m in markers) {
          if (lower.contains(m)) matchedMarkers.add(m);
        }
        score = math.min(1.0, 0.4 + (matchedMarkers.length * 0.15));
        if (matchedMarkers.isEmpty) {
          missingAspects.add('Lacks emotional empathy keywords');
        }
        break;

      case PersonalizationTone.playful:
        final markers = ['haha', 'hehe', 'busted', 'silly', 'darling~', '!', 'fun', 'tease', 'game'];
        for (final m in markers) {
          if (lower.contains(m)) matchedMarkers.add(m);
        }
        score = math.min(1.0, 0.4 + (matchedMarkers.length * 0.15));
        if (matchedMarkers.isEmpty) {
          missingAspects.add('Lacks playful or humorous markers');
        }
        break;

      case PersonalizationTone.assistant:
        final markers = ['step', 'here is', 'organized', 'summarized', 'result', 'completed', 'specifically'];
        for (final m in markers) {
          if (lower.contains(m)) matchedMarkers.add(m);
        }
        // Penalize overly casual slang in assistant mode
        if (lower.contains('darling~') || lower.contains('hehe')) {
          score -= 0.2;
          missingAspects.add('Contains overly casual persona markers');
        }
        score = math.min(1.0, 0.5 + (matchedMarkers.length * 0.10));
        break;

      case PersonalizationTone.custom:
        score = 0.85;
        matchedMarkers.add('Custom rules applied');
        break;
    }

    final complies = score >= 0.55;
    return ToneComplianceReport(
      tone: expectedTone,
      complies: complies,
      score: score,
      matchedMarkers: matchedMarkers,
      missingAspects: missingAspects,
      summary: complies
          ? 'Output complies with ${expectedTone.name} guidelines'
          : 'Output diverges from ${expectedTone.name} criteria',
    );
  }

  // ── Deterministic Response & Consistency Management (AI-010) ───────────────

  /// Normalizes prompt triggers to avoid erratic drift across repeated invocations (AI-010).
  String normalizePromptTrigger(String input) {
    return input
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\s]'), '')
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  /// Caches and returns consistent deterministic response for repeated prompts (AI-010, AI-018).
  String? getCachedResponse(String normalizedTrigger) {
    return _deterministicResponseCache[normalizedTrigger];
  }

  void cacheResponse(String normalizedTrigger, String response) {
    if (_deterministicResponseCache.length > 200) {
      _deterministicResponseCache.remove(_deterministicResponseCache.keys.first);
    }
    _deterministicResponseCache[normalizedTrigger] = response;
  }

  // ── Graded Fallbacks & Partial/Failure Handling (AI-014, AI-020) ─────────────

  /// Applies graded fallback based on response confidence and integrity (AI-014, AI-020).
  GradedAiResponse applyGradedFallback({
    required String rawOutput,
    required double confidenceScore,
    String? fallbackTemplate,
    PersonalizationTone? tone,
    AiFailureCategory failureCategory = AiFailureCategory.none,
  }) {
    final activeTone = tone ?? _config.tone;
    final fallback = fallbackTemplate ?? _buildSafeFallbackForTone(activeTone);

    // Classify tier (AI-020)
    final AiConfidenceTier tier;
    if (confidenceScore >= 0.80) {
      tier = AiConfidenceTier.high;
    } else if (confidenceScore >= 0.50) {
      tier = AiConfidenceTier.medium;
    } else if (confidenceScore >= 0.25) {
      tier = AiConfidenceTier.low;
    } else {
      tier = AiConfidenceTier.unreliable;
    }

    // High confidence: return clean output
    if (tier == AiConfidenceTier.high && failureCategory == AiFailureCategory.none) {
      return GradedAiResponse(
        content: rawOutput,
        confidenceScore: confidenceScore,
        tier: tier,
        provenanceExplanation: 'Generated by AI model with verified confidence',
      );
    }

    // Medium confidence: return output with gentle caveat
    if (tier == AiConfidenceTier.medium && failureCategory == AiFailureCategory.none) {
      return GradedAiResponse(
        content: rawOutput,
        confidenceScore: confidenceScore,
        tier: tier,
        provenanceExplanation: 'AI inferred result with moderate certainty',
      );
    }

    // Low confidence: hybrid blend with fallback
    if (tier == AiConfidenceTier.low && failureCategory == AiFailureCategory.none) {
      final blended = rawOutput.length > 20
          ? '$fallback\n\n(Note: $rawOutput)'
          : fallback;
      return GradedAiResponse(
        content: blended,
        confidenceScore: confidenceScore,
        tier: tier,
        fallbackApplied: true,
        fallbackReason: 'Low model confidence threshold (${(confidenceScore * 100).round()}%)',
        provenanceExplanation: 'Blended response with deterministic companion fallback',
      );
    }

    // Unreliable or explicit failure: full safe deterministic fallback (AI-014, AI-020)
    return GradedAiResponse(
      content: fallback,
      confidenceScore: confidenceScore,
      tier: AiConfidenceTier.unreliable,
      fallbackApplied: true,
      fallbackReason: failureCategory != AiFailureCategory.none
          ? 'Failure: ${failureCategory.name}'
          : 'Confidence below minimum threshold',
      provenanceExplanation: 'Safe deterministic offline response',
      failureCategory: failureCategory,
    );
  }

  String _buildSafeFallbackForTone(PersonalizationTone tone) {
    switch (tone) {
      case PersonalizationTone.emotional:
        return 'Darling, I heard you, but let me gather my thoughts for a moment. I am right here with you.';
      case PersonalizationTone.playful:
        return 'Hehe, caught me zoning out for a second! What did you say, darling?';
      case PersonalizationTone.assistant:
        return 'I was unable to fully process that request. Please try repeating or rephrasing your input.';
      case PersonalizationTone.custom:
        return 'I am currently operating in fallback mode. How can I assist you?';
    }
  }

  // ── Suggestions & Event-Driven Recommendation Engine (AI-015, AI-016, AI-017, AI-019) ─

  /// Adds a suggestion with context explanation, TTL, and provenance (AI-015, AI-016, AI-019).
  void addSuggestion(AiSuggestion suggestion) {
    _pruneExpiredSuggestionsInternal();
    _suggestions.add(suggestion);
    notifyListeners();
  }

  /// Retrieves active non-expired recommendations (AI-016).
  List<AiSuggestion> getActiveSuggestions({String? category}) {
    _pruneExpiredSuggestionsInternal();
    return _suggestions.where((s) {
      if (s.isDismissed || s.isExpired) return false;
      if (category != null && s.category != category) return false;
      return true;
    }).toList();
  }

  void dismissSuggestion(String id) {
    final idx = _suggestions.indexWhere((s) => s.id == id);
    if (idx != -1) {
      _suggestions[idx].isDismissed = true;
      notifyListeners();
    }
  }

  void _pruneExpiredSuggestionsInternal() {
    _suggestions.removeWhere((s) => s.isExpired);
  }

  /// Generates contextual event-driven recommendations based on app triggers (AI-017).
  AiSuggestion? onAppEventTriggered(
    String eventName, {
    Map<String, dynamic> metadata = const {},
  }) {
    final now = DateTime.now();
    AiSuggestion? suggestion;

    switch (eventName) {
      case 'workout_completed':
        suggestion = AiSuggestion(
          id: 'sug_workout_${now.millisecondsSinceEpoch}',
          title: 'Post-Workout Hydration & Rest',
          description: 'Great job completing your workout! Don\'t forget to rehydrate and stretch.',
          contextExplanation: 'Triggered because you completed a workout session',
          provenanceReason: 'Activity Tracker event [workout_completed]',
          category: 'wellness',
          ttlSeconds: 1800, // 30 minutes
        );
        break;

      case 'morning_alarm_dismissed':
        suggestion = AiSuggestion(
          id: 'sug_morning_${now.millisecondsSinceEpoch}',
          title: 'Daily Briefing & Affirmation',
          description: 'Good morning darling! Would you like to check today\'s agenda and weather?',
          contextExplanation: 'Triggered after your morning alarm was dismissed',
          provenanceReason: 'Routine Lifecycle event [morning_alarm_dismissed]',
          category: 'routine',
          ttlSeconds: 3600, // 1 hour
        );
        break;

      case 'evening_wind_down':
        suggestion = AiSuggestion(
          id: 'sug_evening_${now.millisecondsSinceEpoch}',
          title: 'Evening Journal & Reflection',
          description: 'Take a few peaceful moments to reflect on what made today special.',
          contextExplanation: 'Scheduled wind-down time reached for your sleep schedule',
          provenanceReason: 'Lifestyle Profile sleepSchedule (${_lifestyleProfile.sleepSchedule ?? "23:00"})',
          category: 'mindfulness',
          ttlSeconds: 7200, // 2 hours
        );
        break;

      case 'battery_low':
        suggestion = AiSuggestion(
          id: 'sug_battery_${now.millisecondsSinceEpoch}',
          title: 'Power Saver Mode Recommended',
          description: 'Device battery is below 20%. I have paused background voice listening.',
          contextExplanation: 'Triggered by low battery state (<20%)',
          provenanceReason: 'Hardware telemetry [battery_low]',
          category: 'system',
          ttlSeconds: 900, // 15 mins
        );
        break;
    }

    if (suggestion != null) {
      addSuggestion(suggestion);
    }
    return suggestion;
  }

  // ── Usage Costs, Caching & Performance Trade-offs (AI-018) ──────────────────

  /// Records AI token consumption and tracks costs across tiers (AI-018).
  void recordUsage({
    required String requestId,
    required AiTier tier,
    required int promptTokens,
    required int completionTokens,
    required int latencyMs,
    bool cacheHit = false,
  }) {
    // Model pricing per 1M tokens
    double promptRatePerToken = 0.00000015; // Economy ($0.15 / 1M)
    double completionRatePerToken = 0.00000060;

    if (tier == AiTier.balanced) {
      promptRatePerToken = 0.00000050; // ($0.50 / 1M)
      completionRatePerToken = 0.00000150;
    } else if (tier == AiTier.highFidelity) {
      promptRatePerToken = 0.00000250; // ($2.50 / 1M)
      completionRatePerToken = 0.00001000;
    }

    final cost = cacheHit
        ? 0.0
        : (promptTokens * promptRatePerToken) +
            (completionTokens * completionRatePerToken);

    final metric = AiCostMetrics(
      requestId: requestId,
      tier: tier,
      promptTokens: promptTokens,
      completionTokens: completionTokens,
      estimatedCostUsd: cost,
      latencyMs: latencyMs,
      cacheHit: cacheHit,
    );

    _costLog.add(metric);
    if (_costLog.length > 500) {
      _costLog.removeAt(0);
    }
    notifyListeners();
  }

  /// Calculates total accumulated cost in USD (AI-018).
  double get totalEstimatedCostUsd =>
      _costLog.fold(0.0, (acc, item) => acc + item.estimatedCostUsd);

  /// Calculates total accumulated tokens (AI-018).
  int get totalTokensUsed =>
      _costLog.fold(0, (acc, item) => acc + item.totalTokens);

  /// Resets state for testing.
  @visibleForTesting
  void resetForTesting() {
    _config = PersonalizationConfig();
    _lifestyleProfile = UserLifestyleProfile();
    _suggestions.clear();
    _costLog.clear();
    _deterministicResponseCache.clear();
  }
}
