import 'package:anime_waifu/screens/chat/chat_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ChatController.canSendNow (L18 debounce)', () {
    final t0 = DateTime(2026, 1, 1, 12);

    test('first send of the session is always allowed', () {
      expect(
        ChatController.canSendNow(lastSendAt: null, now: t0),
        isTrue,
      );
    });

    test('double tap inside the cooldown window is rejected', () {
      expect(
        ChatController.canSendNow(
          lastSendAt: t0,
          now: t0.add(const Duration(milliseconds: 40)),
        ),
        isFalse,
      );
    });

    test('a send after the cooldown window is allowed', () {
      expect(
        ChatController.canSendNow(
          lastSendAt: t0,
          now: t0.add(ChatController.minimumSendInterval),
        ),
        isTrue,
      );
      expect(
        ChatController.canSendNow(
          lastSendAt: t0,
          now: t0.add(const Duration(seconds: 2)),
        ),
        isTrue,
      );
    });

    test('a backwards clock jump does not lock the composer', () {
      expect(
        ChatController.canSendNow(
          lastSendAt: t0,
          now: t0.subtract(const Duration(minutes: 5)),
        ),
        isTrue,
      );
    });

    test('remainingSendCooldownMs reports the wait and then clears', () {
      expect(
        ChatController.remainingSendCooldownMs(
          lastSendAt: t0,
          now: t0.add(const Duration(milliseconds: 100)),
        ),
        ChatController.minimumSendInterval.inMilliseconds - 100,
      );
      expect(
        ChatController.remainingSendCooldownMs(
          lastSendAt: t0,
          now: t0.add(const Duration(seconds: 1)),
        ),
        isNull,
      );
    });
  });

  group('ChatController optimistic send markers (L15)', () {
    test('failure content round-trips back to the original text', () {
      final failed = ChatController.optimisticFailureContent('hello there');
      expect(failed, startsWith(ChatController.optimisticFailurePrefix));
      expect(ChatController.recoverFailedContent(failed), 'hello there');
    });

    test('recoverFailedContent ignores normal messages', () {
      expect(ChatController.recoverFailedContent('just chatting'), isNull);
      expect(ChatController.recoverFailedContent(''), isNull);
    });

    test('whitespace-only sends get a generic failure body', () {
      final failed = ChatController.optimisticFailureContent('   ');
      expect(ChatController.recoverFailedContent(failed), isNull);
      expect(failed, isNotEmpty);
    });

    test('confirmedIdFor strips the pending prefix exactly once', () {
      expect(
        ChatController.confirmedIdFor('pending_12345'),
        '12345',
      );
      // A plain id (e.g. an already-committed message) is returned untouched.
      expect(ChatController.confirmedIdFor('12345'), '12345');
    });

    test('isPendingOptimistic recognises the temp-id prefix', () {
      expect(ChatController.isPendingOptimistic('pending_1'), isTrue);
      expect(ChatController.isPendingOptimistic('1'), isFalse);
    });
  });
}
