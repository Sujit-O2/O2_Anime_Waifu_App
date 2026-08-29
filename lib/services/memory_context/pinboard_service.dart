// TODO(#133): Widget code in services — PinboardWidget is a StatelessWidget.
// Move to lib/widgets/pinboard_widget.dart. Keep service pure.
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:anime_waifu/services/prefs_cache.dart';

class PinboardService {
  static const String _pinboardKey = 'conversation_pinboard_v1';

  static Future<List<PinnedMoment>> loadPinnedMoments() async {
    final prefs = PrefsCache.instance;
    final raw = prefs.getString(_pinboardKey) ?? '[]';
    try {
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.map((e) => PinnedMoment.fromJson(e as Map<String, dynamic>)).toList();
    } catch (e) {
      return [];
    }
  }

  static Future<void> savePinnedMoment(PinnedMoment moment) async {
    final moments = await loadPinnedMoments();
    moments.add(moment);
    final prefs = PrefsCache.instance;
    await prefs.setString(_pinboardKey, jsonEncode(moments.map((m) => m.toJson()).toList()));
  }

  static Future<void> removePinnedMoment(String id) async {
    final moments = await loadPinnedMoments();
    moments.removeWhere((m) => m.id == id);
    final prefs = PrefsCache.instance;
    await prefs.setString(_pinboardKey, jsonEncode(moments.map((m) => m.toJson()).toList()));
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

// TODO(#133): Move to lib/widgets/ — see file header.
class PinboardWidget extends StatelessWidget {
  final List<PinnedMoment> moments;
  const PinboardWidget({super.key, required this.moments});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.8,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: moments.length,
      itemBuilder: (context, index) {
        final moment = moments[index];
        return GestureDetector(
          onTap: () => _showMomentDialog(context, moment),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                colors: [
                  Colors.pink.withAlpha(50),
                  Colors.purple.withAlpha(30),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border.all(color: Colors.white.withAlpha(30)),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: moment.imageUrl != null
                        ? Image.network(moment.imageUrl!, fit: BoxFit.cover)
                        : Container(color: Colors.transparent),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.black87, Colors.transparent],
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                      ),
                    ),
                    child: Text(
                      moment.content,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showMomentDialog(BuildContext context, PinnedMoment moment) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('${moment.sender} • ${moment.timestamp.toString().split(' ')[0]}'),
        content: Text(moment.content),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }
}