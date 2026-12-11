import 'package:anime_waifu/services/audio_voice/edge_tts_voice_catalog.dart';
import 'package:anime_waifu/utils/stt.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('EdgeTtsVoiceCatalog', () {
    test('maps legacy presets to Edge neural voices', () {
      expect(EdgeTtsVoiceCatalog.resolve('autumn'), 'en-US-AriaNeural');
      expect(EdgeTtsVoiceCatalog.resolve('english'), 'en-US-AriaNeural');
      expect(EdgeTtsVoiceCatalog.resolve('aisha'), 'ar-SA-ZariyahNeural');
      expect(EdgeTtsVoiceCatalog.resolve('arabic'), 'ar-SA-ZariyahNeural');
      expect(EdgeTtsVoiceCatalog.resolve('noura'), 'ar-KW-NouraNeural');
    });

    test('passes full Edge voice names through unchanged', () {
      expect(
        EdgeTtsVoiceCatalog.resolve('en-GB-MaisieNeural'),
        'en-GB-MaisieNeural',
      );
      expect(
        EdgeTtsVoiceCatalog.resolve('zh-CN-liaoning-XiaobeiNeural'),
        'zh-CN-liaoning-XiaobeiNeural',
      );
    });

    test('falls back to the default voice for unknown or empty input', () {
      expect(
        EdgeTtsVoiceCatalog.resolve('not-a-voice'),
        EdgeTtsVoiceCatalog.defaultVoice,
      );
      expect(EdgeTtsVoiceCatalog.resolve(''), EdgeTtsVoiceCatalog.defaultVoice);
    });

    test('recognizes Edge short names', () {
      expect(EdgeTtsVoiceCatalog.isEdgeVoice('en-US-AriaNeural'), isTrue);
      expect(EdgeTtsVoiceCatalog.isEdgeVoice('autumn'), isFalse);
    });
  });

  group('SpeechService (speech_to_text)', () {
    test('defaults to the Android system recognizer', () {
      final service = SpeechService();
      expect(service.sttProvider, 'android');
      expect(service.state, SttState.idle);
      expect(service.listening, isFalse);
    });

    test('legacy compatibility getters stay safe without the plugin', () {
      final service = SpeechService();
      expect(service.hasConfiguredApiKeys, isFalse);
      expect(service.hasKeyFailure, isFalse);
      expect(service.lastKeyError, '');
      service.clearKeyErrors();
      service.setSensitivity(-30);
      service.setAutoCalibration(true);
      expect(service.voiceThresholdDb, SpeechService.defaultVoiceThresholdDb);
    });
  });
}
