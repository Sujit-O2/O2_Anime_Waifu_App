import 'package:anime_waifu/models/chat_message.dart';

/// Chat Pagination Helper
/// Manages efficient loading of large message lists
class ChatPaginationHelper {
  static const int messagesPerPage = 50;
  static const int initialLoadCount = 50;

  /// Load initial messages (most recent)
  static List<ChatMessage> loadInitialMessages(List<ChatMessage> allMessages) {
    if (allMessages.length <= initialLoadCount) return List.from(allMessages);
    return allMessages.sublist(allMessages.length - initialLoadCount);
  }

  /// Load more messages when scrolling up
  static List<ChatMessage> loadMoreMessages(
    List<ChatMessage> currentMessages,
    List<ChatMessage> allMessages,
  ) {
    final currentCount = currentMessages.length;
    if (currentCount >= allMessages.length) return currentMessages;

    final newCount = (currentCount + messagesPerPage).clamp(
      0,
      allMessages.length,
    );
    return allMessages.sublist(allMessages.length - newCount);
  }

  /// Check if more messages available
  static bool hasMore(int currentCount, int totalCount) {
    return currentCount < totalCount;
  }
}
