import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:convert';
import 'dart:ui' show Color;

import 'package:anime_waifu/utils/app_logger.dart';

export 'package:anime_waifu/widgets/pinboard_widget.dart' show PinboardWidget;

class PinboardService {
  static const String _pinboardKey = 'conversation_pinboard_v1';

  static Future<List<PinnedMoment>> loadPinnedMoments() async {
    final prefs = PrefsCache.instance;
    final raw = prefs.getString(_pinboardKey) ?? '[]';
    try {
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => PinnedMoment.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e, st) {
      AppLogger.error(
        'PinboardService',
        'Failed to load pinned moments',
        e,
        st,
      );
      return [];
    }
  }

  static Future<void> savePinnedMoment(PinnedMoment moment) async {
    final moments = await loadPinnedMoments();
    moments.add(moment);
    final prefs = PrefsCache.instance;
    await prefs.setString(
      _pinboardKey,
      jsonEncode(moments.map((m) => m.toJson()).toList()),
    );
  }

  static Future<void> removePinnedMoment(String id) async {
    final moments = await loadPinnedMoments();
    moments.removeWhere((m) => m.id == id);
    final prefs = PrefsCache.instance;
    await prefs.setString(
      _pinboardKey,
      jsonEncode(moments.map((m) => m.toJson()).toList()),
    );
  }
}

class PinnedMoment {
  final String id;
  final String content;
  final String sender;
  final DateTime timestamp;
  final String? imageUrl;
  final Color? tagColor;

  PinnedMoment({
    required this.id,
    required this.content,
    required this.sender,
    required this.timestamp,
    this.imageUrl,
    this.tagColor,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'content': content,
    'sender': sender,
    'timestamp': timestamp.toIso8601String(),
    'imageUrl': imageUrl,
    'tagColor': tagColor?.value,
  };

  factory PinnedMoment.fromJson(Map<String, dynamic> json) {
    final int? colorValue = json['tagColor'] as int?;
    return PinnedMoment(
      id: json['id'] as String,
      content: json['content'] as String,
      sender: json['sender'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      imageUrl: json['imageUrl'] as String?,
      tagColor: colorValue != null ? Color(colorValue) : null,
    );
  }
}
