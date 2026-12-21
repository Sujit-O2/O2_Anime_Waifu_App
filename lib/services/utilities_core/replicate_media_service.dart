import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:http/http.dart' as http;

/// Text-to-music and text-to-video generation on Replicate.
///
/// This is the runtime for `REPLICATE_API_KEY` (README/.env: MusicGen +
/// zeroscope-v2-xl). The key comes from secure provider settings (AI Art
/// Generator → provider keys) or `.env` (`AppConfig.readSecret`); a
/// comma-separated list in `.env` uses its first entry. Image generation
/// on Replicate lives in `ImageGenService` (`ImageGenProvider.replicate`).
///
/// Predictions use Replicate's `Prefer: wait` header and fall back to
/// polling, mirroring the fal.ai flow in `ImageGenService`.
class ReplicateMediaService {
  ReplicateMediaService._();

  @visibleForTesting
  static http.Client client = secureHttpClient;

  static const String musicModel = 'meta/musicgen';
  static const String videoModel = 'anotherjesse/zeroscope-v2-xl';

  /// Pinned latest versions. The `/v1/models/{model}/predictions` shortcut
  /// returns 404 for these models, so predictions are created via
  /// `POST /v1/predictions` with a version string instead.
  static const String musicModelVersion =
      'meta/musicgen:671ac645ce5e552cc63a54a2bbff63fcf798043055d2dac5fc9e36a837eedcfb';
  static const String videoModelVersion =
      'anotherjesse/zeroscope-v2-xl:9f747673945c62801b13b84701c783929c0ee784e4748ec062204894dda1a351';

  static const String _keyName = 'REPLICATE_API_KEY';
  static const String _openSoundBoxKeyName = 'OPENSNDBOX_API_KEY';
  static const String _openSoundBoxBaseUrl = 'https://opensoundbox.com/api/v1';
  static const String openSoundBoxModel = 'opensoundbox';
  static const Duration _pollInterval = Duration(seconds: 3);
  static const int _maxPollAttempts = 100;

  /// First usable key from secure storage / `.env`, or empty when unset.
  static Future<String> resolveKey({String? apiKeyOverride}) async {
    final override = apiKeyOverride?.trim() ?? '';
    final raw = override.isNotEmpty
        ? override
        : (await AppConfig().readSecret(_keyName)).trim();
    for (final part in raw.split(',')) {
      final trimmed = part.trim();
      if (trimmed.isNotEmpty) return trimmed;
    }
    return '';
  }

  static Future<bool> isConfigured({String? apiKeyOverride}) async =>
      (await resolveKey(apiKeyOverride: apiKeyOverride)).isNotEmpty;

  /// All configured OpenSoundBox keys (comma-separated in `.env`), for
  /// rotating past each key's daily quota. Empty when unset.
  static Future<List<String>> resolveOpenSoundBoxKeys({
    String? openSoundBoxKeyOverride,
  }) async {
    final override = openSoundBoxKeyOverride?.trim() ?? '';
    final raw = override.isNotEmpty
        ? override
        : (await AppConfig().readSecret(_openSoundBoxKeyName)).trim();
    if (raw.isEmpty) return const [];
    return raw
        .split(',')
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();
  }

  /// First configured OpenSoundBox key, or empty when unset.
  static Future<String> resolveOpenSoundBoxKey({
    String? openSoundBoxKeyOverride,
  }) async {
    final keys = await resolveOpenSoundBoxKeys(
      openSoundBoxKeyOverride: openSoundBoxKeyOverride,
    );
    return keys.isEmpty ? '' : keys.first;
  }

  static final RegExp _generationVerb = RegExp(
    r'\b(?:give|make|create|generate|compose|produce)\b',
  );
  static final RegExp _musicNoun = RegExp(
    r'\b(?:music|sound|song|tune|beat|track|melody|lofi|lo-fi)\b',
  );
  static final RegExp _videoNoun = RegExp(r'\b(?:video|clip|animation)\b');

  /// Parses a chat message like "give me a lofi sound" or "make a video of
  /// a girl dancing in the rain" into a generation request, or null when
  /// the message is not a generation request. Pure "play music" is
  /// deliberately excluded — chat keeps routing that to the local player.
  static ({ReplicateMediaKind kind, String prompt})? parseChatGenerationRequest(
    String text,
  ) {
    final trimmed = text.trim();
    if (trimmed.isEmpty || !_generationVerb.hasMatch(trimmed)) return null;

    final musicMatch = _musicNoun.firstMatch(trimmed.toLowerCase());
    final videoMatch = _videoNoun.firstMatch(trimmed.toLowerCase());
    if (musicMatch == null && videoMatch == null) return null;

    final kind =
        (videoMatch != null &&
            (musicMatch == null || videoMatch.start < musicMatch.start))
        ? ReplicateMediaKind.video
        : ReplicateMediaKind.music;

    var prompt = trimmed.toLowerCase();
    prompt = prompt.replaceFirst(
      RegExp(
        r'^(?:please\s+)?(?:hey\s+)?(?:give|make|create|generate|compose|produce)(?:\s+me)?\s+(?:a|an|some|the)?\s*',
      ),
      '',
    );
    prompt = prompt
        .replaceAll(
          RegExp(
            r'\b(?:music|sound|song|tune|beat|track|melody|video|clip|animation)\b',
          ),
          ' ',
        )
        .replaceFirst(RegExp(r'^\s*(?:of|about|like|on)\s+'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .replaceAll(RegExp(r'^(?:a|an|the)\s+'), '')
        .trim();
    if (prompt.isEmpty) {
      prompt = kind == ReplicateMediaKind.music
          ? 'anime background music'
          : 'anime video scene';
    }
    return (kind: kind, prompt: prompt);
  }

  /// Generates a short music clip from [prompt] via MusicGen.
  /// [durationSeconds] is clamped to MusicGen's 1–30s range.
  static Future<ReplicateMediaResult> generateMusic(
    String prompt, {
    int durationSeconds = 10,
    String? apiKeyOverride,
    String? openSoundBoxKeyOverride,
    void Function(String status)? onStatus,
  }) async {
    final cleanPrompt = prompt.trim();
    if (cleanPrompt.isEmpty) {
      throw const ReplicateMediaException('Describe the music first.');
    }
    // Free OpenSoundBox (20 songs/day per key) is preferred when
    // configured; rotate through comma-separated keys when one hits its
    // quota. The Replicate path below remains as fallback (needs credit).
    final soundBoxKeys = await resolveOpenSoundBoxKeys(
      openSoundBoxKeyOverride: openSoundBoxKeyOverride,
    );
    if (soundBoxKeys.isNotEmpty) {
      Object? lastError;
      for (final soundBoxKey in soundBoxKeys) {
        try {
          final url = await _generateMusicOpenSoundBox(
            cleanPrompt,
            soundBoxKey,
            onStatus: onStatus,
          );
          return ReplicateMediaResult(
            url: url,
            model: openSoundBoxModel,
            prompt: cleanPrompt,
            kind: ReplicateMediaKind.music,
          );
        } catch (e) {
          lastError = e;
          // Rotate to the next key on any per-key failure (quota, invalid/
          // revoked key); prompt/validation errors would fail on every key
          // too, but continuing is harmless and keeps the last error final.
          if (soundBoxKeys.indexOf(soundBoxKey) == soundBoxKeys.length - 1) {
            rethrow;
          }
        }
      }
      throw lastError ??
          const ReplicateMediaException('OpenSoundBox generation failed.');
    }
    final key = await resolveKey(apiKeyOverride: apiKeyOverride);
    if (key.isEmpty) {
      throw const ReplicateMediaException(
        'Add an OpenSoundBox or Replicate API key in provider settings.',
      );
    }
    final duration = durationSeconds.clamp(1, 30);
    final url = await _runPrediction(
      model: musicModel,
      version: musicModelVersion,
      input: {'prompt': cleanPrompt, 'duration': duration},
      key: key,
      onStatus: onStatus,
    );
    return ReplicateMediaResult(
      url: url,
      model: musicModel,
      prompt: cleanPrompt,
      kind: ReplicateMediaKind.music,
    );
  }

  /// Generates a short text-to-video clip via zeroscope-v2-xl.
  /// Defaults stay small (576×320, 24 frames) to bound cost/latency.
  static Future<ReplicateMediaResult> generateVideo(
    String prompt, {
    int width = 576,
    int height = 320,
    int fps = 10,
    int numFrames = 24,
    String? apiKeyOverride,
    void Function(String status)? onStatus,
  }) async {
    final cleanPrompt = prompt.trim();
    if (cleanPrompt.isEmpty) {
      throw const ReplicateMediaException('Describe the video first.');
    }
    final key = await resolveKey(apiKeyOverride: apiKeyOverride);
    if (key.isEmpty) {
      throw const ReplicateMediaException(
        'Add a Replicate API key in provider settings.',
      );
    }
    final url = await _runPrediction(
      model: videoModel,
      version: videoModelVersion,
      input: {
        'prompt': cleanPrompt,
        'width': width,
        'height': height,
        'fps': fps,
        'num_frames': numFrames,
        'negative_prompt': 'blurry, low quality, distorted, watermark',
      },
      key: key,
      onStatus: onStatus,
    );
    return ReplicateMediaResult(
      url: url,
      model: videoModel,
      prompt: cleanPrompt,
      kind: ReplicateMediaKind.video,
    );
  }

  /// Creates a song on OpenSoundBox and polls until it is ready.
  /// Prompt is capped to the API's 600-char limit; duration uses the
  /// API minimum (60s) since free songs run 45–120s.
  static Future<String> _generateMusicOpenSoundBox(
    String prompt,
    String key, {
    void Function(String status)? onStatus,
  }) async {
    final headers = {
      'Authorization': 'Bearer $key',
      'Content-Type': 'application/json',
      'Idempotency-Key': DateTime.now().millisecondsSinceEpoch.toString() +
          Random.secure().nextInt(1 << 32).toString(),
    };
    onStatus?.call('Starting $openSoundBoxModel…');
    final truncated = prompt.length > 600 ? prompt.substring(0, 600) : prompt;
    final submitted = await client
        .post(
          Uri.parse('$_openSoundBoxBaseUrl/songs'),
          headers: headers,
          body: jsonEncode({
            'prompt': truncated,
            'duration_seconds': 60,
          }),
        )
        .timeout(const Duration(seconds: 30));
    _checkStatus(submitted.statusCode, submitted.body);
    var song = _decode(submitted.body);
    final id = song['id']?.toString() ?? '';
    if (id.isEmpty) {
      throw const ReplicateMediaException('OpenSoundBox returned no song id.');
    }
    for (var attempt = 0; attempt < 40; attempt++) {
      final status = song['status']?.toString() ?? '';
      if (status == 'ready') break;
      onStatus?.call(
        'Generating… (${status.isEmpty ? 'queued' : status})',
      );
      await Future<void>.delayed(_pollInterval);
      final poll = await client
          .get(
            Uri.parse('$_openSoundBoxBaseUrl/songs/$id'),
            headers: headers,
          )
          .timeout(const Duration(seconds: 20));
      _checkStatus(poll.statusCode, poll.body);
      song = _decode(poll.body);
    }
    if ((song['status']?.toString() ?? '') != 'ready') {
      throw const ReplicateMediaException(
        'OpenSoundBox generation timed out. Try again.',
      );
    }
    final url = (song['audio_url'] ?? song['download_url'])?.toString();
    if (url == null || url.isEmpty) {
      throw const ReplicateMediaException('OpenSoundBox returned no audio.');
    }
    onStatus?.call('Done.');
    return url;
  }

  static Future<String> _runPrediction({
    required String model,
    required String version,
    required Map<String, dynamic> input,
    required String key,
    void Function(String status)? onStatus,
  }) async {
    final headers = {
      'Authorization': 'Bearer $key',
      'Content-Type': 'application/json',
      'Prefer': 'wait',
    };
    onStatus?.call('Starting $model…');
    final submitted = await client
        .post(
          Uri.parse('https://api.replicate.com/v1/predictions'),
          headers: headers,
          body: jsonEncode({'version': version, 'input': input}),
        )
        .timeout(const Duration(seconds: 60));
    _checkStatus(submitted.statusCode, submitted.body);

    var prediction = _decode(submitted.body);
    for (var attempt = 0; attempt < _maxPollAttempts; attempt++) {
      final status = prediction['status']?.toString() ?? '';
      if (status == 'succeeded') break;
      if (status == 'failed' || status == 'canceled') {
        throw ReplicateMediaException(
          'Replicate generation failed ($status). Try a simpler prompt.',
        );
      }
      onStatus?.call('Generating… (${status.isEmpty ? 'queued' : status})');
      final pollUrl = _pollUrl(prediction);
      if (pollUrl == null) break;
      await Future<void>.delayed(_pollInterval);
      final poll = await client
          .get(Uri.parse(pollUrl), headers: headers)
          .timeout(const Duration(seconds: 20));
      _checkStatus(poll.statusCode, poll.body);
      prediction = _decode(poll.body);
    }
    if ((prediction['status']?.toString() ?? '') != 'succeeded') {
      throw const ReplicateMediaException(
        'Replicate generation timed out. Try again.',
      );
    }
    final url = _firstOutputUrl(prediction['output']);
    if (url == null || url.isEmpty) {
      throw const ReplicateMediaException('Replicate returned no output.');
    }
    onStatus?.call('Done.');
    return url;
  }

  static Map<String, dynamic> _decode(String body) {
    final decoded = jsonDecode(body);
    return decoded is Map
        ? Map<String, dynamic>.from(decoded)
        : <String, dynamic>{};
  }

  static String? _pollUrl(Map<String, dynamic> prediction) {
    final urls = prediction['urls'];
    if (urls is Map) {
      final get = urls['get']?.toString();
      if (get != null && get.isNotEmpty) return get;
    }
    final id = prediction['id']?.toString();
    return (id == null || id.isEmpty)
        ? null
        : 'https://api.replicate.com/v1/predictions/$id';
  }

  /// MusicGen/zeroscope return a bare URL string or a single-item list;
  /// tolerate maps/lists defensively.
  static String? _firstOutputUrl(dynamic output) {
    if (output is String && output.isNotEmpty) return output;
    if (output is List) {
      for (final item in output) {
        final url = _firstOutputUrl(item);
        if (url != null) return url;
      }
    }
    if (output is Map) {
      for (final value in output.values) {
        final url = _firstOutputUrl(value);
        if (url != null) return url;
      }
    }
    return null;
  }

  static void _checkStatus(int code, String body) {
    if (code >= 200 && code < 300) return;
    throw ReplicateMediaException(
      'Replicate request failed ($code): ${_safeMessage(body)}',
    );
  }

  static String _safeMessage(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) {
        final detail = decoded['detail'] ?? decoded['title'];
        if (detail != null && detail.toString().isNotEmpty) {
          return detail.toString();
        }
        final error = decoded['error'];
        if (error != null && error.toString().isNotEmpty) {
          return error.toString();
        }
      }
    } catch (_) {
      // Fall through to the generic hint; never surface raw bodies/keys.
    }
    return 'Check your Replicate key and account credits.';
  }
}

enum ReplicateMediaKind { music, video }

class ReplicateMediaResult {
  const ReplicateMediaResult({
    required this.url,
    required this.model,
    required this.prompt,
    required this.kind,
  });

  final String url;
  final String model;
  final String prompt;
  final ReplicateMediaKind kind;
}

class ReplicateMediaException implements Exception {
  const ReplicateMediaException(this.message);

  final String message;

  @override
  String toString() => message;
}
