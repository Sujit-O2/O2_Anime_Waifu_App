import 'package:anime_waifu/services/ai_personalization/personality_evolution_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PersonalityEvolutionService interaction classification', () {
    test('classifies supportive messages before question syntax', () {
      expect(
        PersonalityEvolutionService.classifyInteraction(
          'I feel anxious, what should I do?',
        ),
        InteractionType.supportive,
      );
    });

    test('recognizes gratitude, affection, play, and questions', () {
      expect(
        PersonalityEvolutionService.classifyInteraction('Thank you so much'),
        InteractionType.gratitude,
      );
      expect(
        PersonalityEvolutionService.classifyInteraction('I love you'),
        InteractionType.romantic,
      );
      expect(
        PersonalityEvolutionService.classifyInteraction('That joke was funny'),
        InteractionType.playful,
      );
      expect(
        PersonalityEvolutionService.classifyInteraction('How does this work?'),
        InteractionType.question,
      );
    });

    test('empty or plain messages fall back to casual', () {
      expect(
        PersonalityEvolutionService.classifyInteraction(''),
        InteractionType.casual,
      );
      expect(
        PersonalityEvolutionService.classifyInteraction('Good morning'),
        InteractionType.casual,
      );
    });
  });
}
