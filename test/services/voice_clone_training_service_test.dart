import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/ai_personalization/voice_clone_training_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// There is no voice-cloning provider in this build, so the default backend
/// must never let a caller believe a model was produced. These tests pin the
/// simulated contract: no model id, `simulated` status, `isProfileReady`
/// false, and a false return from `startTraining`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late VoiceCloneTrainingService service;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    PrefsCache.reset();
    await PrefsCache.ensureInitialized();
    service = VoiceCloneTrainingService.instance
      ..configureBackend(SimulatedVoiceCloneBackend());
    await service.initialize();
  });

  Future<VoiceProfile> profileWithSamples({int samples = 5}) async {
    final profile = await service.createProfile(
      name: 'Test voice',
      description: 'test',
    );
    for (var i = 0; i < samples; i++) {
      await service.addSample(
        profileId: profile.id,
        audioPath: '/tmp/sample_$i.wav',
        durationSeconds: 5,
      );
    }
    return service.getProfile(profile.id)!;
  }

  group('VoiceCloneTrainingService — simulated backend', () {
    test('reports that training is simulated', () {
      expect(service.trainingIsSimulated, isTrue);
      expect(service.backend.isSimulated, isTrue);
    });

    test('startTraining reports failure and mints no model id', () async {
      final profile = await profileWithSamples();

      final ok = await service.startTraining(profile.id, 'local');

      expect(ok, isFalse);
      final stored = service.getProfile(profile.id)!;
      expect(stored.status, TrainingStatus.simulated);
      expect(stored.status, isNot(TrainingStatus.completed));
      expect(stored.modelId, isNull);
      expect(stored.isSimulated, isTrue);
      expect(service.isProfileReady(profile.id), isFalse);
    });

    test('never fabricates an id shaped like the old placeholder model id',
        () async {
      final profile = await profileWithSamples();

      await service.startTraining(profile.id, 'local');

      final stored = service.getProfile(profile.id)!;
      expect(stored.modelId, isNull);
      expect(
        RegExp(r'^model_\d+_\d+$').hasMatch(stored.modelId ?? 'none'),
        isFalse,
      );
    });

    test('does not reach completed even after a full progress sweep',
        () async {
      final profile = await profileWithSamples();

      await service.startTraining(profile.id, 'local');

      final stored = service.getProfile(profile.id)!;
      expect(stored.trainingProgress, 1.0);
      expect(stored.status, TrainingStatus.simulated);
      expect(service.isProfileReady(profile.id), isFalse);
    });

    test('refuses to start below the minimum sample count', () async {
      final profile = await profileWithSamples(samples: 4);

      expect(await service.startTraining(profile.id, 'local'), isFalse);
      expect(service.getProfile(profile.id)!.status, TrainingStatus.pending);
    });

    test('a simulated profile survives reload as simulated', () async {
      final profile = await profileWithSamples();
      await service.startTraining(profile.id, 'local');

      // Re-read straight from prefs through a fresh instance load.
      final service2 = VoiceCloneTrainingService.instance;
      await service2.initialize();

      final reloaded = service2.getProfile(profile.id)!;
      expect(reloaded.status, TrainingStatus.simulated);
      expect(reloaded.modelId, isNull);
      expect(service2.isProfileReady(profile.id), isFalse);
    });

    test('TrainingStatus separates simulated from completed', () {
      expect(TrainingStatus.values, contains(TrainingStatus.simulated));
      expect(TrainingStatus.simulated, isNot(TrainingStatus.completed));
    });
  });
}