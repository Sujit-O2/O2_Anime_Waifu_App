import 'package:anime_waifu/utils/chat_input_controls.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ChatInputControls', () {
    test('allows manual mic start when chat is idle', () {
      expect(
        ChatInputControls.canStartManualMic(
          isBusy: false,
          isSpeaking: false,
          isListening: false,
          isManualMicSession: false,
        ),
        isTrue,
      );
    });

    test('blocks manual mic start while busy, listening, or already active', () {
      expect(
        ChatInputControls.canStartManualMic(
          isBusy: true,
          isSpeaking: false,
          isListening: false,
          isManualMicSession: false,
        ),
        isFalse,
      );

      expect(
        ChatInputControls.canStartManualMic(
          isBusy: false,
          isSpeaking: false,
          isListening: true,
          isManualMicSession: false,
        ),
        isFalse,
      );

      expect(
        ChatInputControls.canStartManualMic(
          isBusy: false,
          isSpeaking: false,
          isListening: false,
          isManualMicSession: true,
        ),
        isFalse,
      );
    });

    test('suppresses proactive in-app messages while the chat screen is visible', () {
      expect(
        ChatInputControls.canShowProactiveInAppMessage(
          proactiveEnabled: true,
          isChatScreenVisible: true,
          isAppForeground: true,
          isBusy: false,
        ),
        isFalse,
      );

      expect(
        ChatInputControls.canShowProactiveInAppMessage(
          proactiveEnabled: true,
          isChatScreenVisible: false,
          isAppForeground: true,
          isBusy: false,
        ),
        isTrue,
      );
    });

    test('uses a lightweight reply path for short simple greetings', () {
      expect(
        ChatInputControls.shouldUseLightweightResponse('hi'),
        isTrue,
      );
      expect(
        ChatInputControls.shouldUseLightweightResponse('hello there'),
        isTrue,
      );
      expect(
        ChatInputControls.shouldUseLightweightResponse('can you help me with my homework?'),
        isFalse,
      );
    });

    test('allows send only when there is text and chat is idle', () {
      expect(
        ChatInputControls.canSend(
          hasText: true,
          isListening: false,
          isBusy: false,
        ),
        isTrue,
      );

      expect(
        ChatInputControls.canSend(
          hasText: false,
          isListening: false,
          isBusy: false,
        ),
        isFalse,
      );

      expect(
        ChatInputControls.canSend(
          hasText: true,
          isListening: true,
          isBusy: false,
        ),
        isFalse,
      );

      expect(
        ChatInputControls.canSend(
          hasText: true,
          isListening: false,
          isBusy: false,
          isSubmitting: true,
        ),
        isFalse,
      );
    });
  });
}
