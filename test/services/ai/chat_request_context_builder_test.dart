import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/services/ai/chat_request_context_builder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'keeps prior requests and replies in order without mutating history',
    () {
      const failurePrefix = '[failed] ';
      final history = <ChatMessage>[
        ChatMessage(id: 'u1', role: 'user', content: 'First request'),
        ChatMessage(id: 'a1', role: 'assistant', content: 'First reply'),
        ChatMessage(
          id: 'failed',
          role: 'user',
          content: '${failurePrefix}Retry failed',
        ),
        ChatMessage(id: 'u2', role: 'user', content: 'Second request'),
        ChatMessage(id: 'a2', role: 'assistant', content: 'Second reply'),
        ChatMessage(id: 'u3', role: 'user', content: 'Current request'),
      ];

      final context = ChatRequestContextBuilder.recentMessagesForModel(
        messages: history,
        limit: 20,
        excludedContentPrefix: failurePrefix,
      );

      expect(context.map((message) => message.id), [
        'u1',
        'a1',
        'u2',
        'a2',
        'u3',
      ]);
      expect(history, hasLength(6));
      expect(history.map((message) => message.id), [
        'u1',
        'a1',
        'failed',
        'u2',
        'a2',
        'u3',
      ]);
    },
  );
}
