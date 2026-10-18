import 'package:anime_waifu/services/ai_personalization/emotional_memory_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('EmotionalMemoryService response guidance', () {
    test('neutral text adds no inferred tone instruction', () {
      expect(
        EmotionalMemoryService.buildResponseGuidance('What time is it?'),
        isEmpty,
      );
    });

    test(
      'possible distress cue asks for supportive, non-diagnostic response',
      () {
        final guidance = EmotionalMemoryService.buildResponseGuidance(
          'I feel anxious about tomorrow',
        );

        expect(guidance, contains('possible worry or fear cue'));
        expect(guidance, contains('without amplifying it'));
        expect(guidance, isNot(contains('you are anxious')));
      },
    );

    test('positive cue mirrors lightly without pressure', () {
      final guidance = EmotionalMemoryService.buildResponseGuidance(
        'I am so excited, this is amazing!',
      );

      expect(guidance, contains('positive cue'));
      expect(guidance, contains('stay connected to what they said'));
    });
  });
}
