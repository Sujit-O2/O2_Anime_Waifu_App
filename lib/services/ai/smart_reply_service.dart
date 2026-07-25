import 'package:flutter/material.dart';

class SmartReplyService {
  static const List<List<String>> _replyTemplates = [
    ["I'm fine, thanks!", 'How about you?', 'Nice to hear from you!'],
    ["What's on your mind?", 'Tell me more about that.', "I'm listening."],
    ['That sounds great!', "I'd love to hear more.", 'Thanks for sharing.'],
    ['I understand.', 'That means a lot.', "You're amazing."],
  ];

  static Future<List<String>> generateSmartReplies({
    required String lastMessageText,
    required String apiKey,
  }) async {
    if (apiKey.isEmpty) {
      return _getFallbackReplies(lastMessageText);
    }
    
    return await _generateWithAI(lastMessageText, apiKey);
  }

  static List<String> _getFallbackReplies(String messageText) {
    final lowerText = messageText.toLowerCase();
    
    if (lowerText.contains('hello') || lowerText.contains('hi')) {
      return _replyTemplates[0];
    }
    if (lowerText.contains('how') || lowerText.contains('doing')) {
      return _replyTemplates[1];
    }
    if (lowerText.contains('great') || lowerText.contains('good') || lowerText.contains('nice')) {
      return _replyTemplates[2];
    }
    return _replyTemplates[3];
  }

  // TODO(#155): Implement actual AI-based smart reply generation using the apiKey.
  // Currently returns fallback replies without calling any AI API.
  static Future<List<String>> _generateWithAI(String text, String apiKey) async {
    try {
      return _getFallbackReplies(text);
    } catch (e) {
      return _getFallbackReplies(text);
    }
  }

  static Widget buildReplyChips({
    required List<String> replies,
    required Function(String) onSelected,
  }) {
    return SizedBox(
      height: 50,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: replies.length,
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: ActionChip(
              label: Text(replies[index]),
              onPressed: () => onSelected(replies[index]),
            ),
          );
        },
      ),
    );
  }
}