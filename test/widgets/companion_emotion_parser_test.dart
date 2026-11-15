import 'package:anime_waifu/widgets/live2d/companion_emotion_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CompanionEmotionParser', () {
    test('parses leading bracketed emotion tags correctly', () {
      final res1 = CompanionEmotionParser.parse(
        '[happy] Good morning, darling! I am so glad to see you.',
      );
      expect(res1.emotion, 'happy');
      expect(res1.cleanText, 'Good morning, darling! I am so glad to see you.');

      final res2 = CompanionEmotionParser.parse(
        '[blush] Stop teasing me like that...',
      );
      expect(res2.emotion, 'blush');
      expect(res2.cleanText, 'Stop teasing me like that...');

      final res3 = CompanionEmotionParser.parse(
        '[pout] You took so long to reply!',
      );
      expect(res3.emotion, 'pout');
      expect(res3.cleanText, 'You took so long to reply!');

      final res4 = CompanionEmotionParser.parse(
        '[smug] I knew you could not resist talking to me.',
      );
      expect(res4.emotion, 'smug');
      expect(res4.cleanText, 'I knew you could not resist talking to me.');

      final res5 = CompanionEmotionParser.parse(
        '[surprised] Wait, is that really true?!',
      );
      expect(res5.emotion, 'surprised');
      expect(res5.cleanText, 'Wait, is that really true?!');

      final res6 = CompanionEmotionParser.parse(
        '[wink] Leave today to me~',
      );
      expect(res6.emotion, 'wink');
      expect(res6.cleanText, 'Leave today to me~');

      final res7 = CompanionEmotionParser.parse(
        '[love] You mean everything to me.',
      );
      expect(res7.emotion, 'love');
      expect(res7.cleanText, 'You mean everything to me.');
    });

    test('strips inline bracketed tags within the first 35 chars', () {
      final res = CompanionEmotionParser.parse('Oh [blush] really now?');
      expect(res.emotion, 'blush');
      expect(res.cleanText, 'Oh really now?');
    });

    test('falls back to heuristics when tags are omitted', () {
      final res1 = CompanionEmotionParser.parse('Hehe, you are sweet, darling.');
      expect(res1.emotion, 'blush');
      expect(res1.cleanText, 'Hehe, you are sweet, darling.');

      final res2 = CompanionEmotionParser.parse('Yay, today is a great day!');
      expect(res2.emotion, 'happy');

      final res3 = CompanionEmotionParser.parse('Hmph, b-baka...');
      expect(res3.emotion, 'pout');

      final res4 = CompanionEmotionParser.parse('Wow, really?! That is incredible!');
      expect(res4.emotion, 'surprised');

      final res5 = CompanionEmotionParser.parse('Fufu, obviously.');
      expect(res5.emotion, 'smug');
    });

    test('returns neutral for plain text without tags or cues', () {
      final res = CompanionEmotionParser.parse(
        'The weather in Tokyo is 18 degrees Celsius.',
      );
      expect(res.emotion, 'neutral');
      expect(res.cleanText, 'The weather in Tokyo is 18 degrees Celsius.');
    });

    test('handles empty and whitespace input safely', () {
      final res = CompanionEmotionParser.parse('   ');
      expect(res.emotion, 'neutral');
      expect(res.cleanText, '');
    });
  });
}
