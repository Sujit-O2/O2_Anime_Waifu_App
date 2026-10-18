import 'dart:convert';
import 'dart:math' as math;

import 'package:anime_waifu/utils/app_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ---------------------------------------------------------------------------
// C58 — Memory Timeline & Context Recall
// MemoryRecallService scores and retrieves memory entries relevant to a given
// conversational topic, then summarises them for LLM injection.
// ---------------------------------------------------------------------------

const _kTag = 'MemoryRecallService';
const _kPrefsKey = 'memory_recall_entries';

/// A single memory entry with emotional weight and topic tags.
class MemoryEntry {
  final String id;
  final String content;
  final DateTime timestamp;
  final double emotionalWeight; // 0.0–1.0
  final List<String> tags;

  const MemoryEntry({
    required this.id,
    required this.content,
    required this.timestamp,
    this.emotionalWeight = 0.5,
    this.tags = const [],
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'content': content,
    'timestamp': timestamp.toIso8601String(),
    'emotionalWeight': emotionalWeight,
    'tags': tags,
  };

  factory MemoryEntry.fromJson(Map<String, dynamic> json) => MemoryEntry(
    id: json['id'] as String,
    content: json['content'] as String,
    timestamp: DateTime.parse(json['timestamp'] as String),
    emotionalWeight: (json['emotionalWeight'] as num).toDouble(),
    tags: List<String>.from(json['tags'] as List<dynamic>? ?? []),
  );
}

/// C58 — Singleton that stores, scores, recalls, and summarises memories
/// relevant to the current conversational topic.
class MemoryRecallService {
  MemoryRecallService._();
  static final MemoryRecallService instance = MemoryRecallService._();

  List<MemoryEntry> _entries = [];
  bool _loaded = false;

  // ── Initialisation ──────────────────────────────────────────────────────────

  Future<void> init() async {
    if (_loaded) return;
    await _load();
    _loaded = true;
    AppLogger.debug(_kTag, 'Loaded ${_entries.length} memory entries');
  }

  // ── Storage ──────────────────────────────────────────────────────────────────

  /// Adds a new [MemoryEntry] and persists.
  Future<void> addEntry(MemoryEntry entry) async {
    await init();
    _entries.add(entry);
    await _persist();
  }

  // ── Recall ───────────────────────────────────────────────────────────────────

  /// Returns the top-scored memory entries relevant to [currentTopic].
  ///
  /// Scoring: recency (40%) + emotional weight (40%) + topic match (20%).
  Future<List<MemoryEntry>> recallForContext(String currentTopic) async {
    await init();
    if (_entries.isEmpty) return [];

    final now = DateTime.now();
    final topicWords = currentTopic.toLowerCase().split(RegExp(r'\W+'));

    final scored = _entries.map((entry) {
      // 1. Recency score: decays exponentially over 30 days.
      final ageDays = now.difference(entry.timestamp).inHours / 24.0;
      final recency = math.exp(-ageDays / 30.0);

      // 2. Emotional weight (already 0.0–1.0).
      final emotional = entry.emotionalWeight;

      // 3. Topic similarity: proportion of topic words found in tags+content.
      final entryWords = [
        ...entry.tags.map((t) => t.toLowerCase()),
        ...entry.content.toLowerCase().split(RegExp(r'\W+')),
      ];
      final matched = topicWords
          .where((w) => w.isNotEmpty && entryWords.contains(w))
          .length;
      final similarity = topicWords.isEmpty
          ? 0.0
          : matched / topicWords.length;

      final score = 0.4 * recency + 0.4 * emotional + 0.2 * similarity;
      return (entry: entry, score: score);
    }).toList()
      ..sort((a, b) => b.score.compareTo(a.score));

    // Return top 5.
    final results = scored.take(5).map((s) => s.entry).toList();
    AppLogger.debug(_kTag, 'Recalled ${results.length} entries for "$currentTopic"');
    return results;
  }

  // ── Summary ──────────────────────────────────────────────────────────────────

  /// Builds a concise paragraph summarising [entries] for LLM injection.
  String buildContextSummary(List<MemoryEntry> entries) {
    if (entries.isEmpty) return '';
    final buffer = StringBuffer();
    buffer.writeln('=== Relevant Memory Context ===');
    for (final e in entries) {
      final weight = (e.emotionalWeight * 10).round();
      final tagStr = e.tags.isNotEmpty ? '[${e.tags.join(', ')}]' : '';
      buffer.writeln('• $tagStr (weight: $weight/10): ${e.content}');
    }
    return buffer.toString().trim();
  }

  // ── Pruning ───────────────────────────────────────────────────────────────────

  /// Removes low-weight old entries, keeping the top [keepTop] by score.
  Future<void> pruneOldMemories({int keepTop = 500}) async {
    await init();
    if (_entries.length <= keepTop) return;

    final now = DateTime.now();
    _entries.sort((a, b) {
      final scoreA = _entryScore(a, now);
      final scoreB = _entryScore(b, now);
      return scoreB.compareTo(scoreA);
    });
    final removed = _entries.length - keepTop;
    _entries = _entries.take(keepTop).toList();
    await _persist();
    AppLogger.debug(_kTag, 'Pruned $removed memory entries, kept $keepTop');
  }

  // ── Persistence ──────────────────────────────────────────────────────────────

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(_entries.map((e) => e.toJson()).toList());
      await prefs.setString(_kPrefsKey, encoded);
    } catch (e, st) {
      AppLogger.error(_kTag, 'Failed to persist memories', e, st);
    }
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kPrefsKey);
      if (raw == null) return;
      final list = jsonDecode(raw) as List<dynamic>;
      _entries = list
          .cast<Map<String, dynamic>>()
          .map(MemoryEntry.fromJson)
          .toList();
    } catch (e, st) {
      AppLogger.error(_kTag, 'Failed to load memories', e, st);
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────────

  double _entryScore(MemoryEntry e, DateTime now) {
    final ageDays = now.difference(e.timestamp).inHours / 24.0;
    final recency = math.exp(-ageDays / 30.0);
    return 0.5 * recency + 0.5 * e.emotionalWeight;
  }
}
