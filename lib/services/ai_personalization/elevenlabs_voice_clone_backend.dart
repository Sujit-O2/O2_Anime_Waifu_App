// ElevenLabs voice-clone training backend (TODO #180).
//
// Implements [VoiceCloneBackend] against the ElevenLabs v1 API:
//   POST /v1/voices/add           — create a voice from the recorded samples
//   POST /v1/text-to-speech/{id}  — (not used here; synthesis stays local)
//
// The service owns persistence and progress mapping; this class only performs
// the network work and returns the provider's voice id.
//
// Wire it in once an API key is configured:
//   VoiceCloneTrainingService.instance.backend = ElevenLabsVoiceCloneBackend();
//
// The key is read from secure storage at call time (never hardcoded):
//   SecureStorageService.instance.read('elevenlabs_api_key')
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anime_waifu/core/secure_storage_service.dart';
import 'package:anime_waifu/services/ai_personalization/voice_clone_training_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:http/http.dart' as http;

/// ElevenLabs implementation of [VoiceCloneBackend].
///
/// Uploads every [VoiceSample] as a file part, creates the voice, and returns
/// the ElevenLabs voice id. Progress is reported as a coarse 0.1 → 0.9 ramp
/// across the upload, then 1.0 on success — ElevenLabs exposes no per-sample
/// progress for voice creation.
class ElevenLabsVoiceCloneBackend implements VoiceCloneBackend {
  static const String _tag = 'ElevenLabsVoiceClone';
  static const String _baseUrl = 'https://api.elevenlabs.io/v1';

  final http.Client _client;

  ElevenLabsVoiceCloneBackend({http.Client? client})
      : _client = client ?? http.Client();

  @override
  bool get isSimulated => false;

  @override
  Future<String?> trainModel(
    VoiceProfile profile,
    String apiKey, {
    required Future<void> Function(double progress) onProgress,
  }) async {
    if (apiKey.isEmpty) {
      throw StateError('ElevenLabs API key is empty');
    }

    final samples = profile.samples;
    if (samples.isEmpty) {
      throw StateError('No voice samples to train from');
    }

    await onProgress(0.05);

    final uri = Uri.parse('$_baseUrl/voices/add');
    final request = http.MultipartRequest('POST', uri)
      ..headers['xi-api-key'] = apiKey
      ..fields['name'] = profile.name
      ..fields['description'] = profile.description;

    for (var i = 0; i < samples.length; i++) {
      final sample = samples[i];
      final bytes = await File(sample.audioPath).readAsBytes();
      request.files.add(
        http.MultipartFile.fromBytes(
          'files',
          bytes,
          filename: sample.audioPath.split(Platform.pathSeparator).last,
        ),
      );
      // Coarse progress across the upload phase.
      await onProgress(0.05 + 0.85 * ((i + 1) / samples.length));
    }

    final streamed = await _client.send(request);
    final response = await http.Response.fromStream(streamed);

    if (response.statusCode != 200 && response.statusCode != 201) {
      AppLogger.error(
        _tag,
        'voice/add failed: ${response.statusCode} ${response.body}',
      );
      throw HttpException(
        'ElevenLabs voice/add failed (${response.statusCode})',
      );
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final voiceId = body['voice_id'] as String?;
    if (voiceId == null || voiceId.isEmpty) {
      throw StateError('ElevenLabs returned no voice_id');
    }

    await onProgress(1.0);
    AppLogger.info(_tag, 'Voice created: $voiceId');
    return voiceId;
  }

  /// Convenience: reads the key from secure storage and trains.
  ///
  /// Returns null when no key is stored (the caller keeps the simulated
  /// backend's behaviour in that case).
  Future<String?> trainWithStoredKey(
    VoiceProfile profile, {
    required Future<void> Function(double progress) onProgress,
  }) async {
    final key = await SecureStorageService.instance.read('elevenlabs_api_key');
    if (key == null || key.isEmpty) return null;
    return trainModel(profile, key, onProgress: onProgress);
  }
}

/// Exposed for tests that need to build a backend with a stub client.
typedef VoiceCloneHttpClient = http.Client;

/// Helper for callers that already hold the raw bytes (avoids re-reading files).
Uint8List bytesFromSamplePath(String path) => File(path).readAsBytesSync();
