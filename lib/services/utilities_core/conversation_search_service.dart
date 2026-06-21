import 'package:anime_waifu/models/chat_message.dart';

/// Conversation Search Service
/// Full-text search across chat history
class ConversationSearchService {
  /// Search messages by query string
  static List<ChatMessage> searchMessages(
    List<ChatMessage> messages,
    String query,
  ) {
    if (query.trim().isEmpty) return messages;
    
    final lowerQuery = query.toLowerCase().trim();
    final results = <ChatMessage>[];
    
    for (final message in messages) {
      final content = message.content.toLowerCase();
      
      // Exact phrase match
      if (content.contains(lowerQuery)) {
        results.add(message);
        continue;
      }
      
      // Word match (any word)
      final queryWords = lowerQuery.split(' ');
      final contentWords = content.split(' ');
      
      if (queryWords.any((qw) => contentWords.any((cw) => cw.contains(qw)))) {
        results.add(message);
      }
    }
    
    return results;
  }

  /// Get search suggestions based on frequent words
  static List<String> getSearchSuggestions(List<ChatMessage> messages) {
    final wordFrequency = <String, int>{};
    
    for (final message in messages) {
      final words = message.content
          .toLowerCase()
          .replaceAll(RegExp(r'[^\w\s]'), '')
          .split(' ')
          .where((w) => w.length > 3)
          .toList();
      
      for (final word in words) {
        wordFrequency[word] = (wordFrequency[word] ?? 0) + 1;
      }
    }
    
    // Sort by frequency and take top 10
    final sorted = wordFrequency.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    return sorted.take(10).map((e) => e.key).toList();
  }

  /// Highlight query matches in text
  static String highlightMatches(String text, String query) {
    if (query.trim().isEmpty) return text;
    
    final pattern = RegExp(RegExp.escape(query), caseSensitive: false);
    return text.replaceAllMapped(
      pattern,
      (match) => '**${match.group(0)}**',
    );
  }
}
