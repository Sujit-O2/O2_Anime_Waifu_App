import 'dart:async';
import 'dart:convert';

import 'package:anime_waifu/utils/app_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ---------------------------------------------------------------------------
// C49 — AI Personalization Pipeline
// ContextRetentionService maintains a rolling window of the last 20 significant
// user interactions and builds personalization context for LLM injection.
// ---------------------------------------------------------------------------

const _kTag = 'ContextRetentionService';
const _kPrefsKey = 'context_retention_interactions';
const _kMaxWindow = 20;

/// A single recorded user interaction for LLM context.
class UserInteraction {
  final String type;
  final String content;
  final String? sentiment;
  final DateTime timestamp;

  UserInteraction({
    required this.type,
    required this.content,
    this.sentiment,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'type': type,
    'content': content,
    if (sentiment != null) 'sentiment': sentiment,
    'timestamp': timestamp.toIso8601String(),
  };

  factory UserInteraction.fromJson(Map<String, dynamic> json) =>
      UserInteraction(
        type: json['type']?.toString() ?? '',
        content: json['content']?.toString() ?? '',
        sentiment: json['sentiment']?.toString(),
        timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? '') ??
            DateTime.now(),
      );
}

/// C49 — Maintains a rolling window of last [_kMaxWindow] significant user
/// interactions and provides formatted context blocks for LLM injection.
class ContextRetentionService {
  ContextRetentionService._();
  static final ContextRetentionService instance = ContextRetentionService._();

  final List<UserInteraction> _window = [];
  bool _loaded = false;

  // ── Initialisation ─────────────────────────────────────────────────────────

  Future<void> init() async {
    if (_loaded) return;
    await _load();
    _loaded = true;
    AppLogger.debug(_kTag, 'Loaded ${_window.length} interactions from prefs');
  }

  // ── Public API ──────────────────────────────────────────────────────────────

  /// Record a new interaction into the rolling window.
  Future<void> recordInteraction(
    String type,
    String content, {
    String? sentiment,
  }) async {
    await init();
    final interaction = UserInteraction(
      type: type,
      content: content,
      sentiment: sentiment,
    );
    _window.add(interaction);
    // Keep only the last [_kMaxWindow] entries.
    if (_window.length > _kMaxWindow) {
      _window.removeRange(0, _window.length - _kMaxWindow);
    }
    await _persist();
    AppLogger.debug(
      _kTag,
      'Recorded interaction type=$type sentiment=$sentiment',
    );
  }

  /// Returns the last [limit] interactions as a human-readable string for LLM.
  Future<String> getRecentContext(int limit) async {
    await init();
    final slice = _window.length > limit
        ? _window.sublist(_window.length - limit)
        : List<UserInteraction>.from(_window);

    if (slice.isEmpty) return '';

    final buffer = StringBuffer();
    buffer.writeln('=== Recent User Interactions ===');
    for (final i in slice) {
      final ts = _formatTimestamp(i.timestamp);
      final sentimentPart =
          i.sentiment != null ? ' [${i.sentiment}]' : '';
      buffer.writeln('[$ts] ${i.type}$sentimentPart: ${i.content}');
    }
    return buffer.toString().trim();
  }

  /// Builds a structured JSON block suitable for injection into an LLM system
  /// prompt to provide personalisation context.
  Future<Map<String, dynamic>> buildPersonalizationBlock() async {
    await init();
    final recent = _window.length > 10
        ? _window.sublist(_window.length - 10)
        : List<UserInteraction>.from(_window);

    // Aggregate sentiment distribution.
    final sentimentCounts = <String, int>{};
    final typeCounts = <String, int>{};
    for (final i in recent) {
      final s = i.sentiment;
      if (s != null) {
        sentimentCounts[s] = (sentimentCounts[s] ?? 0) + 1;
      }
      typeCounts[i.type] = (typeCounts[i.type] ?? 0) + 1;
    }

    String? dominantSentiment;
    if (sentimentCounts.isNotEmpty) {
      dominantSentiment = sentimentCounts.entries
          .reduce((a, b) => a.value >= b.value ? a : b)
          .key;
    }

    return {
      'personalization': {
        'interactionWindowSize': recent.length,
        'dominantSentiment': dominantSentiment,
        'interactionTypeDistribution': typeCounts,
        'recentInteractions': recent.map((i) => i.toJson()).toList(),
      },
    };
  }

  // ── Persistence ─────────────────────────────────────────────────────────────

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(_window.map((i) => i.toJson()).toList());
      await prefs.setString(_kPrefsKey, encoded);
    } catch (e, st) {
      AppLogger.error(_kTag, 'Failed to persist interactions', e, st);
    }
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kPrefsKey);
      if (raw == null) return;
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        _window
          ..clear()
          ..addAll(
            decoded
                .whereType<Map<dynamic, dynamic>>()
                .map((m) => UserInteraction.fromJson(Map<String, dynamic>.from(m))),
          );
      }
    } catch (e, st) {
      AppLogger.error(_kTag, 'Failed to load interactions', e, st);
    }
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────

  static String _formatTimestamp(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}
