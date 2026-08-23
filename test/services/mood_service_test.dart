import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/services/ai_personalization/mood_service.dart';

void main() {
  group('MoodService', () {
    test('factory returns singleton', () {
      expect(MoodService(), same(MoodService()));
    });

    test('initial mood is happy', () {
      final service = MoodService();
      expect(service.currentMood.value, WaifuMood.happy);
    });

    test('updateMoodFromMessage sets correct mood', () {
      final service = MoodService();

      service.updateMoodFromMessage('I love you');
      expect(service.currentMood.value, WaifuMood.happy);

      service.updateMoodFromMessage("I'm sad");
      expect(service.currentMood.value, WaifuMood.sad);

      service.updateMoodFromMessage("I'm tired");
      expect(service.currentMood.value, WaifuMood.sleepy);
    });
  });
}
