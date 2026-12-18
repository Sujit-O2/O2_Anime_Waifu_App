import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/database_storage/chat_history_compatibility.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ChatHistoryCompatibility', () {
    setUp(WaifuProfiles.resetForTest);
    tearDown(WaifuProfiles.resetForTest);

    test('finds legacy aliases for built-in waifu histories', () {
      expect(
        ChatHistoryCompatibility.personaAliases('Default'),
        containsAll(['Default', 'zero_two']),
      );
      expect(
        ChatHistoryCompatibility.personaAliases('Rem'),
        containsAll(['Rem', 'rem']),
      );
    });

    test('does not alias custom persona keys to a built-in waifu', () {
      expect(ChatHistoryCompatibility.personaAliases('my_custom_companion'), [
        'my_custom_companion',
      ]);
    });

    test('merges histories by message id and keeps chronological order', () {
      final first = ChatMessage(
        id: 'first',
        role: 'user',
        content: 'old message',
        timestamp: DateTime.utc(2025, 1, 1),
      );
      final duplicated = ChatMessage(
        id: 'first',
        role: 'user',
        content: 'duplicate copy',
        timestamp: DateTime.utc(2025, 1, 1),
      );
      final second = ChatMessage(
        id: 'second',
        role: 'assistant',
        content: 'reply',
        timestamp: DateTime.utc(2025, 1, 2),
      );

      final merged = ChatHistoryCompatibility.mergeMessages([
        [first, second],
        [duplicated],
      ]);

      expect(merged.map((message) => message.id), ['first', 'second']);
      expect(merged.first.content, 'old message');
    });
  });
}
