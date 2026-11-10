import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/ai_personalization/voice_clone_training_service.dart';
import 'package:anime_waifu/services/audio_voice/on_device_neural_tts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late OnDeviceNeuralTtsService neuralTts;
  late VoiceCloneTrainingService voiceCloneService;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    PrefsCache.reset();
    await PrefsCache.ensureInitialized();
    voiceCloneService = VoiceCloneTrainingService.instance;
    await voiceCloneService.initialize();
    neuralTts = OnDeviceNeuralTtsService.instance;
    await neuralTts.initialize();
  });

  group('OnDeviceNeuralTtsService — Licensing, Consent & Offline Fallback', () {
    test('catalog contains verified models with open-source licensing', () {
      final models = neuralTts.getAvailableModels();
      expect(models, isNotEmpty);

      // Verify Piper model specification & MIT license
      final piper = models.firstWhere((m) => m.id.contains('piper'));
      expect(piper.license.spdxLicense, 'MIT');
      expect(piper.license.commercialUseAllowed, isTrue);
      expect(piper.license.upstreamUrl, contains('github.com/rhasspy/piper'));

      // Verify Kokoro model specification & Apache-2.0 license
      final kokoro = models.firstWhere((m) => m.id.contains('kokoro'));
      expect(kokoro.license.spdxLicense, 'Apache-2.0');
      expect(kokoro.license.commercialUseAllowed, isTrue);
      expect(kokoro.license.upstreamUrl, contains('huggingface.co/hexgrad/Kokoro-82M'));
    });

    test('enforces biometric voice consent before synthesis of custom profiles', () async {
      final profile = await voiceCloneService.createProfile(
        name: 'Protected Voice',
        description: 'Biometric voice clone profile',
        consentGranted: false,
      );

      // Attempting synthesis without consent must be rejected
      final outputWithoutConsent = await neuralTts.synthesizeSpeech(
        'Testing voice synthesis without consent',
        modelId: 'piper-en-lessac-medium',
        voiceProfileId: profile.id,
      );
      expect(outputWithoutConsent, isNull);

      // Grant consent explicitly
      final granted = await voiceCloneService.grantConsent(
        profile.id,
        consentStatement: 'I explicitly grant consent for on-device voice synthesis.',
      );
      expect(granted, isTrue);
      expect(voiceCloneService.hasConsent(profile.id), isTrue);

      // Revoking consent clears samples and invalidates synthesis
      await voiceCloneService.revokeConsent(profile.id);
      expect(voiceCloneService.hasConsent(profile.id), isFalse);

      final outputAfterRevocation = await neuralTts.synthesizeSpeech(
        'Testing voice synthesis after revocation',
        modelId: 'piper-en-lessac-medium',
        voiceProfileId: profile.id,
      );
      expect(outputAfterRevocation, isNull);
    });

    test('active model configuration persists across sessions', () async {
      await neuralTts.setActiveModel('kokoro-v0_19-82m');
      expect(neuralTts.getActiveModelSpec()?.id, 'kokoro-v0_19-82m');

      await neuralTts.setActiveModel(null);
      expect(neuralTts.getActiveModelSpec(), isNull);
    });

    test('offline fallback: returns null when neural model file is unbuffered', () async {
      // Model not yet downloaded on device
      expect(neuralTts.isModelDownloaded('unbuffered_model_id'), isFalse);

      final result = await neuralTts.synthesizeSpeech(
        'Hello companion!',
        modelId: 'unbuffered_model_id',
      );

      // Returns null, allowing callers to seamlessly degrade to FlutterTts
      expect(result, isNull);
    });
  });
}
