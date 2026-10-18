import 'package:anime_waifu/models/chat_message.dart';

class ConversationSearchService {
  static List<ChatMessage> searchMessages({
    required List<ChatMessage> messages,
    required String query,
  }) {
    if (query.isEmpty) return messages;

    final lowerQuery = query.toLowerCase();
    return messages
        .where(
          (m) =>
              m.content.toLowerCase().contains(lowerQuery) ||
              m.role.toLowerCase().contains(lowerQuery),
        )
        .toList();
  }

  static List<ChatMessage> searchByDateRange({
    required List<ChatMessage> messages,
    required DateTime start,
    required DateTime end,
  }) {
    return messages
        .where((m) => m.timestamp.isAfter(start) && m.timestamp.isBefore(end))
        .toList();
  }

  static List<String> extractUniqueTerms(List<ChatMessage> messages) {
    final terms = <String>{};
    for (final msg in messages) {
      final words = msg.content.split(RegExp(r'\s+'));
      for (final word in words) {
        if (word.length > 3) {
          terms.add(word.toLowerCase());
        }
      }
    }
    return terms.toList()..sort();
  }
}
