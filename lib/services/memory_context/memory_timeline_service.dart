import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

import 'dart:convert';

enum TimelineEventType { confession, topicPeak, milestone, firstMessage }

class TimelineEvent {
  final String id;
  final TimelineEventType type;
  final String title;
  final String detail;
  final double emotionalWeight;
  final DateTime timestamp;

  TimelineEvent({
    required this.id,
    required this.type,
    required this.title,
    this.detail = '',
    this.emotionalWeight = 0.5,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'title': title,
    'detail': detail,
    'emotionalWeight': emotionalWeight,
    'timestamp': timestamp.toIso8601String(),
  };

  factory TimelineEvent.fromJson(Map<String, dynamic> json) => TimelineEvent(
    id: json['id'] as String,
    type: TimelineEventType.values.firstWhere((e) => e.name == json['type']),
    title: json['title'] as String,
    detail: json['detail'] as String? ?? '',
    emotionalWeight: (json['emotionalWeight'] as num?)?.toDouble() ?? 0.5,
    timestamp: DateTime.tryParse(json['timestamp'] as String? ?? ''),
  );
}

class MemoryTimelineService {
  static final MemoryTimelineService _instance = MemoryTimelineService._();
  factory MemoryTimelineService() => _instance;
  static MemoryTimelineService get instance => _instance;
  MemoryTimelineService._();

  static const String _timelineKey = 'relationship_timeline_v1';
  static const String _eventsKey = 'timeline_events_v1';

  List<TimelineEvent> _events = [];

  /// Clock seam so tests can supply a fixed timestamp instead of racing the
  /// wall clock. Production leaves it null and gets `DateTime.now()`.
  static DateTime Function()? _nowOverride;

  @visibleForTesting
  static void debugSetNowOverride(DateTime Function()? fn) {
    _nowOverride = fn;
  }

  static DateTime _now() => _nowOverride?.call() ?? DateTime.now();

  Future<void> load() async {
    // Null-safe accessor: when PrefsCache has not been initialised yet this
    // yields null instead of throwing StateError, so the timeline starts
    // empty rather than taking down the caller.
    final raw = PrefsCache.getString(_eventsKey) ?? '[]';
    try {
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      _events = decoded
          .map((e) => TimelineEvent.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      _events = [];
    }
  }

  Future<void> _saveEvents() async {
    await PrefsCache.setString(
      _eventsKey,
      jsonEncode(_events.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> recordFirstMessageIfNeeded() async {
    if (_events.any((e) => e.type == TimelineEventType.firstMessage)) return;
    await addEvent(
      type: TimelineEventType.firstMessage,
      title: 'First conversation',
      detail: 'The journey began',
      emotionalWeight: 0.3,
    );
  }

  Future<void> addEvent({
    required TimelineEventType type,
    required String title,
    String detail = '',
    double emotionalWeight = 0.5,
  }) async {
    _events.add(
      TimelineEvent(
        id: _now().millisecondsSinceEpoch.toString(),
        type: type,
        title: title,
        detail: detail,
        emotionalWeight: emotionalWeight,
      ),
    );
    await _saveEvents();
  }

  String getTimelineContextBlock() {
    if (_events.isEmpty) return '';
    final recent = _events.reversed.take(5).toList();
    return recent.map((e) => '- ${e.title}').join('\n');
  }

  static Future<List<RelationshipMilestone>> loadMilestones() async {
    final raw = PrefsCache.getString(_timelineKey) ?? '[]';
    try {
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => RelationshipMilestone.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => a.date.compareTo(b.date));
    } catch (e) {
      return [];
    }
  }

  static Future<void> addMilestone(RelationshipMilestone milestone) async {
    final milestones = await loadMilestones();
    milestones.add(milestone);
    await PrefsCache.setString(
      _timelineKey,
      jsonEncode(milestones.map((m) => m.toJson()).toList()),
    );
  }

  static Future<void> clearMilestones() async {
    await PrefsCache.remove(_timelineKey);
  }

  static List<BarChartGroupData> generateBarGroups(
    List<RelationshipMilestone> milestones,
  ) {
    final groups = <BarChartGroupData>[];
    for (var i = 0; i < milestones.length; i++) {
      groups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: milestones[i].importance.toDouble(),
              color: milestones[i].color,
              width: 12,
              borderRadius: BorderRadius.circular(4),
            ),
          ],
        ),
      );
    }
    return groups;
  }
}

class RelationshipMilestone {
  final String id;
  final String title;
  final String description;
  final DateTime date;
  final double importance;
  final Color color;

  RelationshipMilestone({
    required this.id,
    required this.title,
    required this.description,
    required this.date,
    this.importance = 1.0,
    this.color = Colors.pink,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'date': date.toIso8601String(),
    'importance': importance,
    'color': color.value,
  };

  factory RelationshipMilestone.fromJson(Map<String, dynamic> json) =>
      RelationshipMilestone(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String,
        date: DateTime.parse(json['date'] as String),
        importance: (json['importance'] as num?)?.toDouble() ?? 1.0,
        color: Color((json['color'] as int?) ?? Colors.pink.value),
      );
}
