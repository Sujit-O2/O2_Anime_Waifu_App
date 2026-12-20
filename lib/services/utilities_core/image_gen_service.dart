import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

enum ImageGenProvider { automatic, novita, fal, stability, replicate, pollinations }

extension ImageGenProviderInfo on ImageGenProvider {
  String get label => switch (this) {
    ImageGenProvider.automatic => 'Auto',
    ImageGenProvider.novita => 'Novita',
    ImageGenProvider.fal => 'fal.ai',
    ImageGenProvider.stability => 'Stability AI',
    ImageGenProvider.replicate => 'Replicate',
    ImageGenProvider.pollinations => 'Pollinations',
  };

  String? get keyName => switch (this) {
    ImageGenProvider.novita => 'NOVITA_API_KEY',
    ImageGenProvider.fal => 'FAL_API_KEY',
    ImageGenProvider.stability => 'STABILITY_API_KEY',
    ImageGenProvider.replicate => 'REPLICATE_API_KEY',
    _ => null,
  };

  String get description => switch (this) {
    ImageGenProvider.automatic => 'Use the first configured provider.',
    ImageGenProvider.novita => 'FLUX.1 Schnell image generation.',
    ImageGenProvider.fal => 'FLUX Schnell image generation.',
    ImageGenProvider.stability => 'Stable Image Core generation.',
    ImageGenProvider.replicate => 'FLUX Schnell on Replicate (also powers AI Music & Video).',
    ImageGenProvider.pollinations => 'Free fallback; no API key required.',
  };
}

class ImageGenService {
  ImageGenService._();

  @visibleForTesting
  static http.Client client = secureHttpClient;

  static final Random _random = Random();
  static const _defaultModels = <String>['flux', 'turbo'];
  static const _falModel = 'fal-ai/flux/schnell';
  static const _replicateImageModel = 'black-forest-labs/flux-schnell';

  static Future<bool> isConfigured(ImageGenProvider provider) async {
    final keyName = provider.keyName;
    if (keyName == null) return provider == ImageGenProvider.pollinations;
    return (await AppConfig().readSecret(keyName)).isNotEmpty;
  }

  static Future<ImageGenProvider> firstConfiguredProvider() async {
    for (final provider in const [
      ImageGenProvider.novita,
      ImageGenProvider.fal,
      ImageGenProvider.stability,
      ImageGenProvider.replicate,
    ]) {
      if (await isConfigured(provider)) return provider;
    }
    return ImageGenProvider.pollinations;
  }

  static Future<ImageGenResult?> generateImage(
    String prompt, {
    ImageGenProvider provider = ImageGenProvider.automatic,
    @visibleForTesting String? apiKeyOverride,
  }) async {
    final cleanPrompt = prompt.trim();
    if (cleanPrompt.isEmpty) return null;
    final enhancedPrompt =
        '$cleanPrompt, anime art style, cinematic lighting, crisp linework, vibrant palette, detailed illustration';
    final selected = provider == ImageGenProvider.automatic
        ? await firstConfiguredProvider()
        : provider;

    if (selected == ImageGenProvider.pollinations) {
      return _generatePollinations(enhancedPrompt);
    }
    final keyName = selected.keyName;
    final key =
        apiKeyOverride?.trim() ??
        (keyName == null
            ? null
            : (await AppConfig().readSecret(keyName)).trim());
    if (key == null || key.isEmpty) {
      throw ImageGenException(
        'Add a ${selected.label} API key in provider settings.',
      );
    }
    // REPLICATE_API_KEY may hold a comma-separated key list in .env; the
    // provider-settings field stores a single key. Use the first entry.
    final effectiveKey = selected == ImageGenProvider.replicate
        ? (key.split(',').map((part) => part.trim()).firstWhere(
            (part) => part.isNotEmpty,
            orElse: () => key,
          ))
        : key;

    return switch (selected) {
      ImageGenProvider.novita => _generateNovita(enhancedPrompt, effectiveKey),
      ImageGenProvider.fal => _generateFal(enhancedPrompt, effectiveKey),
      ImageGenProvider.stability => _generateStability(
        enhancedPrompt,
        effectiveKey,
      ),
      ImageGenProvider.replicate => _generateReplicate(
        enhancedPrompt,
        effectiveKey,
      ),
      _ => _generatePollinations(enhancedPrompt),
    };
  }

  static Future<ImageGenResult> _generateNovita(
    String prompt,
    String key,
  ) async {
    final response = await client
        .post(
          Uri.parse('https://api.novita.ai/v3beta/flux-1-schnell'),
          headers: {
            'Authorization': 'Bearer $key',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'prompt': prompt,
            'width': 1024,
            'height': 1024,
            'steps': 4,
            'image_num': 1,
            'seed': -1,
          }),
        )
        .timeout(const Duration(seconds: 60));
    _checkStatus(response.statusCode, response.body, 'Novita');
    final decoded = jsonDecode(response.body);
    if (decoded is! Map) {
      throw const ImageGenException('Novita returned invalid response.');
    }
    final data = Map<String, dynamic>.from(decoded);
    final images = data['images'] as List<dynamic>? ?? const [];
    final firstImage = images.isNotEmpty && images.first is Map
        ? images.first as Map
        : null;
    final url = firstImage?['image_url']?.toString();
    if (url == null || url.isEmpty) {
      throw const ImageGenException('Novita returned no image.');
    }
    return _download(url, ImageGenProvider.novita);
  }

  static Future<ImageGenResult> _generateFal(String prompt, String key) async {
    final base = Uri.parse('https://queue.fal.run/$_falModel');
    final submitted = await client
        .post(
          base,
          headers: {
            'Authorization': 'Key $key',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'prompt': prompt,
            'image_size': 'square_hd',
            'num_inference_steps': 4,
            'num_images': 1,
            'enable_safety_checker': true,
          }),
        )
        .timeout(const Duration(seconds: 45));
    _checkStatus(submitted.statusCode, submitted.body, 'fal.ai');
    final queuedRaw = jsonDecode(submitted.body);
    if (queuedRaw is! Map) {
      throw const ImageGenException('fal.ai returned invalid response.');
    }
    final queued = Map<String, dynamic>.from(queuedRaw);
    final requestId = queued['request_id']?.toString();
    if (requestId == null || requestId.isEmpty) {
      throw const ImageGenException('fal.ai did not return a request ID.');
    }

    final statusUri = Uri.parse(
      'https://queue.fal.run/$_falModel/requests/$requestId/status',
    );
    final resultUri = Uri.parse(
      'https://queue.fal.run/$_falModel/requests/$requestId',
    );
    for (var attempt = 0; attempt < 60; attempt++) {
      await Future<void>.delayed(const Duration(seconds: 2));
      final status = await client
          .get(statusUri, headers: {'Authorization': 'Key $key'})
          .timeout(const Duration(seconds: 20));
      _checkStatus(status.statusCode, status.body, 'fal.ai');
      final decodedStatus = jsonDecode(status.body);
      final statusData = decodedStatus is Map
          ? Map<String, dynamic>.from(decodedStatus)
          : <String, dynamic>{};
      final state = statusData['status']?.toString() ?? '';
      if (state == 'COMPLETED') {
        final result = await client
            .get(resultUri, headers: {'Authorization': 'Key $key'})
            .timeout(const Duration(seconds: 45));
        _checkStatus(result.statusCode, result.body, 'fal.ai');
        final decodedResult = jsonDecode(result.body);
        final output = decodedResult is Map
            ? Map<String, dynamic>.from(decodedResult)
            : <String, dynamic>{};
        final images = output['images'] as List<dynamic>? ?? const [];
        final firstImage = images.isNotEmpty && images.first is Map
            ? images.first as Map
            : null;
        final url = firstImage?['url']?.toString();
        if (url == null || url.isEmpty) {
          throw const ImageGenException('fal.ai returned no image.');
        }
        return _download(url, ImageGenProvider.fal);
      }
      if (state == 'FAILED') {
        throw const ImageGenException('fal.ai could not generate this image.');
      }
    }
    throw const ImageGenException('fal.ai generation timed out. Try again.');
  }

  static Future<ImageGenResult> _generateStability(
    String prompt,
    String key,
  ) async {
    final request =
        http.MultipartRequest(
            'POST',
            Uri.parse(
              'https://api.stability.ai/v2beta/stable-image/generate/core',
            ),
          )
          ..headers.addAll({
            'Authorization': 'Bearer $key',
            'Accept': 'image/*',
          })
          ..fields['prompt'] = prompt
          ..fields['output_format'] = 'png';
    final streamed = await client
        .send(request)
        .timeout(const Duration(seconds: 90));
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode != 200) {
      _checkStatus(response.statusCode, response.body, 'Stability AI');
    }
    if (!_isImageBytes(response.bodyBytes)) {
      throw const ImageGenException('Stability AI returned an invalid image.');
    }
    return ImageGenResult(
      url: '',
      bytes: response.bodyBytes,
      provider: ImageGenProvider.stability,
    );
  }

  static Future<ImageGenResult> _generateReplicate(
    String prompt,
    String key,
  ) async {
    final headers = {
      'Authorization': 'Bearer $key',
      'Content-Type': 'application/json',
      // Ask Replicate to wait for completion so most calls finish in one
      // request; the poll loop below covers long-running predictions.
      'Prefer': 'wait',
    };
    final submitted = await client
        .post(
          Uri.parse(
            'https://api.replicate.com/v1/models/$_replicateImageModel/predictions',
          ),
          headers: headers,
          body: jsonEncode({
            'input': {'prompt': prompt, 'aspect_ratio': '1:1'},
          }),
        )
        .timeout(const Duration(seconds: 60));
    _checkStatus(submitted.statusCode, submitted.body, 'Replicate');

    var prediction = _decodePrediction(submitted.body);
    for (var attempt = 0; attempt < 60; attempt++) {
      final status = prediction['status']?.toString() ?? '';
      if (status == 'succeeded') break;
      if (status == 'failed' || status == 'canceled') {
        throw const ImageGenException(
          'Replicate could not generate this image.',
        );
      }
      final pollUrl = _predictionPollUrl(prediction);
      if (pollUrl == null) break;
      await Future<void>.delayed(const Duration(seconds: 2));
      final poll = await client
          .get(Uri.parse(pollUrl), headers: headers)
          .timeout(const Duration(seconds: 20));
      _checkStatus(poll.statusCode, poll.body, 'Replicate');
      prediction = _decodePrediction(poll.body);
    }
    if ((prediction['status']?.toString() ?? '') != 'succeeded') {
      throw const ImageGenException('Replicate generation timed out.');
    }
    final url = _firstOutputUrl(prediction['output']);
    if (url == null || url.isEmpty) {
      throw const ImageGenException('Replicate returned no image.');
    }
    return _download(url, ImageGenProvider.replicate);
  }

  static Map<String, dynamic> _decodePrediction(String body) {
    final decoded = jsonDecode(body);
    return decoded is Map
        ? Map<String, dynamic>.from(decoded)
        : <String, dynamic>{};
  }

  static String? _predictionPollUrl(Map<String, dynamic> prediction) {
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

  static Future<ImageGenResult?> _generatePollinations(String prompt) async {
    for (final model in _defaultModels) {
      final seed = _random.nextInt(999999);
      final uri =
          Uri.parse(
            'https://image.pollinations.ai/prompt/${Uri.encodeComponent(prompt)}',
          ).replace(
            queryParameters: {
              'seed': '$seed',
              'width': '768',
              'height': '768',
              'nologo': 'true',
              'private': 'true',
              'model': model,
            },
          );
      try {
        final response = await client
            .get(uri, headers: const {'Accept': 'image/*'})
            .timeout(const Duration(seconds: 45));
        if (response.statusCode == 200 &&
            response.bodyBytes.length > 2048 &&
            _isImageBytes(response.bodyBytes)) {
          return ImageGenResult(
            url: uri.toString(),
            bytes: response.bodyBytes,
            provider: ImageGenProvider.pollinations,
          );
        }
      } catch (e) {
        // Try the next free model.
      }
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    return null;
  }

  static Future<ImageGenResult> _download(
    String url,
    ImageGenProvider provider,
  ) async {
    final response = await client
        .get(Uri.parse(url), headers: const {'Accept': 'image/*'})
        .timeout(const Duration(seconds: 45));
    if (response.statusCode != 200 || !_isImageBytes(response.bodyBytes)) {
      throw ImageGenException('${provider.label} returned an invalid image.');
    }
    return ImageGenResult(
      url: url,
      bytes: response.bodyBytes,
      provider: provider,
    );
  }

  static void _checkStatus(int code, String body, String provider) {
    if (code >= 200 && code < 300) return;
    final detail = _safeErrorMessage(body);
    throw ImageGenException('$provider request failed ($code): $detail');
  }

  static String _safeErrorMessage(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) {
        final message =
            decoded['message'] ??
            decoded['detail'] ??
            (decoded['error'] is Map
                ? (decoded['error'] as Map)['message']
                : null);
        if (message != null && message.toString().isNotEmpty) {
          return message.toString();
        }
      }
    } catch (e, stackTrace) {
      debugPrint('Ignoring error in image_gen_service.dart: $e $stackTrace');
    }
    return 'Check your provider key and account credits.';
  }

  static bool _isImageBytes(Uint8List bytes) {
    if (bytes.length < 4) return false;
    if (bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return true;
    }
    if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) return true;
    if (bytes.length > 11 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45) {
      return true;
    }
    return bytes[0] == 0x47 && bytes[1] == 0x49 && bytes[2] == 0x46;
  }
}

class ImageGenResult {
  const ImageGenResult({
    required this.url,
    required this.bytes,
    this.provider = ImageGenProvider.pollinations,
  });

  final String url;
  final Uint8List bytes;
  final ImageGenProvider provider;
}

class ImageGenException implements Exception {
  const ImageGenException(this.message);
  final String message;
  @override
  String toString() => message;
}
