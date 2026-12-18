import 'package:anime_waifu/models/chat_message.dart';

/// Selects the recent persisted conversation messages sent with a chat request.
abstract final class ChatRequestContextBuilder {
  static List<ChatMessage> recentMessagesForModel({
    required Iterable<ChatMessage> messages,
    required int limit,
    required String excludedContentPrefix,
  }) {
    if (limit <= 0) return const <ChatMessage>[];

    final eligible = messages
        .where(
          (message) =>
              excludedContentPrefix.isEmpty ||
              !message.content.startsWith(excludedContentPrefix),
        )
        .toList(growable: false);
    if (eligible.length <= limit) return eligible;
    return eligible.sublist(eligible.length - limit);
  }
}
