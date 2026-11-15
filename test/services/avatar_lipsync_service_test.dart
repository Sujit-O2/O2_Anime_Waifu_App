import 'package:anime_waifu/services/avatar/avatar_lipsync_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final service = AvatarLipSyncService.instance;

  tearDown(service.stop);

  test('maps Latin vowels to the five VRM mouth shapes', () {
    service.start();
    final cases = <String, String>{
      'a': 'aa',
      'i': 'ih',
      'y': 'ih',
      'u': 'ou',
      'e': 'ee',
      'o': 'oh',
    };

    for (final entry in cases.entries) {
      service.setSpeechText(entry.key);
      service.updateSpeechProgress(0);
      expect(service.visemeWeights[entry.value], 0.78);
    }
  });

  test('maps accented Latin and Cyrillic vowels to VRM mouth shapes', () {
    service.start();
    final cases = <String, String>{
      'á': 'aa',
      'é': 'ee',
      'î': 'ih',
      'ö': 'oh',
      'ü': 'ou',
      'а': 'aa',
      'е': 'ee',
      'и': 'ih',
      'о': 'oh',
      'у': 'ou',
    };

    for (final entry in cases.entries) {
      service.setSpeechText(entry.key);
      service.updateSpeechProgress(0);
      expect(
        service.visemeWeights[entry.value],
        0.78,
        reason: 'Character ${entry.key} should map to ${entry.value}',
      );
    }
  });

  test('scales viseme weights with audio amplitude envelope', () {
    service.start();
    service.setSpeechText('a');
    // Set an envelope with half amplitude: 0.5
    service.setAudioAmplitudeEnvelope([0.5]);
    service.updateSpeechProgress(0);

    // audioGain = 0.15 + 0.5 * 0.85 = 0.575
    // weight = 0.78 * 0.575 = 0.4485
    expect(service.visemeWeights['aa'], closeTo(0.4485, 0.001));
    expect(service.mouthOpen, closeTo(0.4485, 0.001));
  });

  test('maps Japanese kana and indexes Unicode code points', () {
    service.start();
    service.setSpeechText('あい');
    service.updateSpeechProgress(0.5);

    expect(service.visemeWeights['ih'], 0.78);
    expect(service.visemeWeights['aa'], 0);
  });

  test('extends the previous viseme over a Japanese long-vowel mark', () {
    service.start();
    service.setSpeechText('オー');
    service.updateSpeechProgress(0);
    service.updateSpeechProgress(0.5);

    expect(service.visemeWeights['oh'], 0.78);
  });

  test('closes the mouth for stop consonants and speech completion', () {
    service.start();
    service.setSpeechText('m');
    service.updateSpeechProgress(0);
    expect(service.mouthOpen, 0.04);

    service.updateSpeechProgress(1);
    expect(service.mouthOpen, 0);
    expect(service.visemeWeights.values.every((weight) => weight == 0), isTrue);
  });
}
