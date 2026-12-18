import 'package:anime_waifu/services/ai/ai_request_context_limiter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('drops oldest conversation messages to keep text within 5000 chars', () {
    final messages = <Map<String, dynamic>>[
      {'role': 'system', 'content': 'Keep these system instructions.'},
      {'role': 'user', 'content': 'O' * 3500},
      {'role': 'assistant', 'content': 'R' * 2000},
      {'role': 'user', 'content': 'Current request'},
    ];

    final limited = AiRequestContextLimiter.limitConversationText(messages);
    final conversation = limited
        .where((message) => message['role'] != 'system')
        .toList(growable: false);
    final textChars = conversation.fold<int>(
      0,
      (total, message) => total + (message['content'] as String).length,
    );

    expect(limited.first['content'], 'Keep these system instructions.');
    expect(textChars, lessThanOrEqualTo(5000));
    expect(conversation.map((message) => message['role']), [
      'assistant',
      'user',
    ]);
    expect(conversation.last['content'], 'Current request');
    expect(messages, hasLength(4));
  });

  test(
    'truncates an oversized current request without mutating the source',
    () {
      final request = 'x' * 5200;
      final messages = <Map<String, dynamic>>[
        {'role': 'system', 'content': 'System instructions'},
        {'role': 'user', 'content': request},
      ];

      final limited = AiRequestContextLimiter.limitConversationText(messages);

      expect((limited.last['content'] as String).length, 5000);
      expect(messages.last['content'], request);
    },
  );
}
