// FEAT-VOX-008 — SpeechCleanup post-processor tests.
import 'package:anime_waifu/services/audio_voice/speech_cleanup.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SpeechCleanup', () {
    test('empty and whitespace-only input returns empty', () {
      expect(SpeechCleanup.clean(''), '');
      expect(SpeechCleanup.clean('   '), '');
      expect(SpeechCleanup.clean('um uh hmm'), '');
    });

    test('removes filler words', () {
      expect(
        SpeechCleanup.clean('um hello uh there hmm friend'),
        'Hello there friend.',
      );
    });

    test('keeps verb "like" after a pronoun', () {
      expect(SpeechCleanup.clean('i like rem'), 'I like Rem.');
    });

    test('drops filler "like" at sentence start', () {
      expect(SpeechCleanup.clean('like i think it rained'), 'I think it rained.');
    });

    test('collapses immediately repeated words', () {
      expect(
        SpeechCleanup.clean('the the cat sat sat down'),
        'The cat sat down.',
      );
    });

    test('normalizes anime names, darling stays lowercase', () {
      expect(
        SpeechCleanup.clean('zero two and rem and mikasa and celty darling'),
        'Zero Two and Rem and Mikasa and Celty darling.',
      );
    });

    test('does not mangle names inside other words', () {
      expect(
        SpeechCleanup.clean('remember rem'),
        'Remember Rem.',
      );
    });

    test('inserts sentence punctuation by cue phrases', () {
      expect(
        SpeechCleanup.clean('i went home and then i slept'),
        'I went home. and then i slept.',
      );
    });

    test('adds terminating punctuation and capitalizes first letter', () {
      expect(SpeechCleanup.clean('hello world'), 'Hello world.');
      expect(SpeechCleanup.clean('what is this'), 'What is this?');
    });

    test('combined pipeline', () {
      expect(
        SpeechCleanup.clean('um zero two is like the best and then we hmm partied'),
        'Zero Two is the best. and then we partied.',
      );
    });
  });
}
