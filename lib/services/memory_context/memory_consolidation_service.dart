import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:convert';

import 'package:anime_waifu/models/chat_message.dart';

class MemoryConsolidationService {
  static final MemoryConsolidationService _instance =
      MemoryConsolidationService._();
  factory MemoryConsolidationService() => _instance;
  MemoryConsolidationService._();

  /// Explicit singleton accessor for #19
  static MemoryConsolidationService get instance => _instance;

  static const String _memoryKey = 'consolidated_memories_v1';
  static const int _maxMessagesPerSummary = 50;

  Future<void> consolidateMessages(List<ChatMessage> messages) async {
    if (messages.length < _maxMessagesPerSummary) return;

    final summaries = await loadSummaries();
    final recent = messages.length > _maxMessagesPerSummary
        ? messages.sublist(messages.length - _maxMessagesPerSummary)
        : messages;
    final summary = _generateSummary(recent);

    summaries.add(
      MemorySummary(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        summary: summary,
        dateRange: '${recent.first.timestamp} - ${recent.last.timestamp}',
        messageCount: recent.length,
      ),
    );

    await _saveSummaries(summaries);
  }

  String _generateSummary(List<ChatMessage> messages) {
    final userMessages = messages.where((m) => m.role == 'user').length;
    final aiMessages = messages.where((m) => m.role == 'assistant').length;
    final topics = <String>{};

    for (final msg in messages) {
      final text = msg.content.toLowerCase();
      if (text.contains('love') || text.contains('like'))
        topics.add('affection');
      if (text.contains('work') || text.contains('job')) topics.add('work');
      if (text.contains('food') || text.contains('eat')) topics.add('food');
      if (text.contains('game') || text.contains('play')) topics.add('gaming');
    }

    return 'Conversations: $userMessages user, $aiMessages AI. Topics: ${topics.join(", ")}.';
  }

  Future<List<MemorySummary>> loadSummaries() async {
    final prefs = PrefsCache.instance;
    final raw = prefs.getString(_memoryKey) ?? '[]';
    try {
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => MemorySummary.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e, st) {
      return [];
    }
  }

  Future<void> _saveSummaries(List<MemorySummary> summaries) async {
    final prefs = PrefsCache.instance;
    await prefs.setString(
      _memoryKey,
      jsonEncode(summaries.map((s) => s.toJson()).toList()),
    );
  }

  Future<String> getMemoryContext() async {
    final summaries = await loadSummaries();
    return summaries.map((s) => s.summary).join('\n');
  }
}

class MemorySummary {
  final String id;
  final String summary;
  final String dateRange;
  final int messageCount;

  MemorySummary({
    required this.id,
    required this.summary,
    required this.dateRange,
    required this.messageCount,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'summary': summary,
    'dateRange': dateRange,
    'messageCount': messageCount,
  };

  factory MemorySummary.fromJson(Map<String, dynamic> json) => MemorySummary(
    id: json['id'] as String,
    summary: json['summary'] as String,
    dateRange: json['dateRange'] as String,
    messageCount: json['messageCount'] as int,
  );
}
