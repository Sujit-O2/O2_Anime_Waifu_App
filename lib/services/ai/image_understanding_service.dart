import 'dart:async';
import 'package:injectable/injectable.dart';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:anime_waifu/core/error_handler.dart' as app_errors;
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/services/ai/ai_request_context_limiter.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

@lazySingleton
class ImageUnderstandingService {
  static final ImageUnderstandingService _instance =
      ImageUnderstandingService._();
  factory ImageUnderstandingService() => _instance;

  ImageUnderstandingService._({
    String? visionModel,
    Duration requestTimeout = defaultRequestTimeout,
  }) : _visionModelOverride = visionModel,
       _requestTimeout = requestTimeout;

  /// Explicit singleton accessor for #19
  static ImageUnderstandingService get instance => _instance;

  static const String _visionApiUrl =
      'https://api.openai.com/v1/chat/completions';
  static const String _apiKeyStorageKey = 'openai_api_key';

  /// Vision model used when neither [configure] nor [visionModelEnvKey] supplies
  /// an override. Keeping the previously hardcoded model as the default means
  /// behaviour is unchanged until an override is applied.
  static const String defaultVisionModel = 'gpt-4o-mini';

  /// Optional `.env` key that lets the model be swapped without a new build.
  /// Ignored when unset/empty (see [visionModel]).
  static const String visionModelEnvKey = 'VISION_MODEL';

  /// Ceiling for the whole vision round-trip (multipart upload plus response
  /// body read). Stops the Future from hanging forever when a socket silently
  /// drops. Override per-instance through [configure].
  static const Duration defaultRequestTimeout = Duration(seconds: 45);

  /// Longest edge, in pixels, of the image actually uploaded. Larger captures
  /// are downscaled to this before `base64Encode` so a 12MP photo cannot exhaust
  /// the heap on low-end devices.
  static const int maxImageEdgePx = 1024;

  // AppException codes logged/reported for each failure mode.
  static const String codeNoApiKey = 'vision_missing_api_key';
  static const String codeEmptyImage = 'vision_empty_image';
  static const String codeTimeout = 'vision_timeout';
  static const String codeNetwork = 'vision_network_error';
  static const String codeUnauthorized = 'vision_unauthorized';
  static const String codeForbidden = 'vision_forbidden';
  static const String codeBadResponse = 'vision_bad_response';
  static const String codeEmptyResponse = 'vision_empty_response';
  static const String codeImageDecode = 'vision_image_decode_failed';

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  String? _apiKey;

  /// Memo of the secure-storage read: concurrent callers share one platform
  /// channel round trip, and it is only dropped when [init] writes a new key.
  Future<String?>? _apiKeyRead;

  String? _visionModelOverride;
  Duration _requestTimeout;

  /// Model actually used for requests: explicit override, then `.env`, then
  /// [defaultVisionModel].
  String get visionModel {
    final override = _visionModelOverride;
    if (override != null && override.trim().isNotEmpty) {
      return override.trim();
    }
    if (true) {
      final env = const bool.hasEnvironment('VISION_MODEL') ? const String.fromEnvironment('VISION_MODEL').trim() : '';
      if (env.isNotEmpty) return env;
    }
    return defaultVisionModel;
  }

  /// Timeout applied to each vision request.
  Duration get requestTimeout => _requestTimeout;

  /// Runtime override hook for remote config. A `null` [visionModel] restores
  /// the `.env` / [defaultVisionModel] fallback.
  void configure({String? visionModel, Duration? requestTimeout}) {
    if (visionModel != null) _visionModelOverride = visionModel;
    if (requestTimeout != null) _requestTimeout = requestTimeout;
  }

  Future<void> init(String apiKey) async {
    await _secureStorage.write(key: _apiKeyStorageKey, value: apiKey);
    _apiKey = apiKey;
    _apiKeyRead = null;
  }

  Future<String?> loadApiKey() => _resolveApiKey();

  /// Returns the cached key, reading secure storage at most once. Repeat calls
  /// are served from [_apiKey] without touching the platform channel again.
  Future<String?> _resolveApiKey() {
    final cached = _apiKey;
    if (cached != null && cached.isNotEmpty) {
      return Future<String?>.value(cached);
    }
    return _apiKeyRead ??= _readStoredApiKey();
  }

  Future<String?> _readStoredApiKey() async {
    try {
      final stored = await _secureStorage.read(key: _apiKeyStorageKey);
      if (stored != null && stored.isNotEmpty) _apiKey = stored;
      return stored;
    } catch (e, st) {
      AppLogger.error(
        'ImageAI',
        'Failed to read API key from secure storage',
        e,
        st,
      );
      return null;
    }
  }

  /// Analyzes [imageBytes] and returns the model's description of the image.
  ///
  /// Throws an [app_errors.AppException] carrying a `code` that identifies the
  /// failure mode when the key is missing, the image cannot be prepared, the
  /// request fails or times out, or the API answers without usable content.
  /// Use [analyzeImageOrNull] for the legacy swallow-and-return-null behaviour.
  Future<ImageAnalysis> analyzeImage(
    Uint8List imageBytes, {
    String? prompt,
  }) async {
    if (imageBytes.isEmpty) {
      throw app_errors.AppException(
        message: 'Image analysis received an empty image buffer.',
        code: codeEmptyImage,
      );
    }

    final apiKey = await _resolveApiKey();
    if (apiKey == null || apiKey.isEmpty) {
      AppLogger.info('ImageAI', 'No API key configured');
      throw app_errors.AppException(
        message:
            'Image understanding is unavailable: no OpenAI API key configured.',
        code: codeNoApiKey,
      );
    }

    final image = await _prepareImage(imageBytes);

    try {
      final request = http.MultipartRequest('POST', Uri.parse(_visionApiUrl))
        ..headers['Authorization'] = 'Bearer $apiKey'
        ..files.add(
          http.MultipartFile.fromBytes(
            'file',
            image.bytes,
            filename: image.fileName,
          ),
        )
        ..fields['model'] = visionModel
        ..fields['messages'] = jsonEncode([
          {
            'role': 'user',
            'content': [
              {
                'type': 'text',
                'text': AiRequestContextLimiter.limitText(
                  prompt ?? 'Describe this image in detail.',
                ),
              },
              {
                'type': 'image_url',
                'image_url': {
                  'url':
                      'data:${image.mimeType};base64,${base64Encode(image.bytes)}',
                },
              },
            ],
          },
        ]);

      final response = await secureHttpClient
          .send(request)
          .timeout(_requestTimeout);

      if (response.statusCode != 200) {
        final body = await response.stream.bytesToString().timeout(
          _requestTimeout,
        );
        AppLogger.warn(
          'ImageAI',
          'Vision request rejected: HTTP ${response.statusCode}',
        );
        if (response.statusCode == 401) {
          throw app_errors.UnauthorizedException(
            message:
                'Image analysis failed: the configured vision API key is invalid.',
          );
        }
        if (response.statusCode == 403) {
          throw app_errors.ForbiddenException(
            message:
                'Image analysis is not permitted for the configured vision API key.',
          );
        }
        throw app_errors.AppException(
          message: 'Image analysis failed with HTTP ${response.statusCode}.',
          code: codeBadResponse,
          originalError: body.length > 300 ? body.substring(0, 300) : body,
        );
      }

      final data = await response.stream.bytesToString().timeout(
        _requestTimeout,
      );
      final decodedRaw = jsonDecode(data);
      if (decodedRaw is! Map) {
        throw app_errors.AppException(
          message: 'Image analysis returned unexpected response format.',
          code: codeBadResponse,
        );
      }
      final decoded = Map<String, dynamic>.from(decodedRaw);
      final choices = decoded['choices'];
      String content = '';
      if (choices is List && choices.isNotEmpty) {
        final firstChoice = choices.first;
        if (firstChoice is Map) {
          final message = firstChoice['message'];
          if (message is Map) {
            content = message['content']?.toString() ?? '';
          }
        }
      }
      if (content.isEmpty) {
        throw app_errors.AppException(
          message: 'Image analysis returned an empty description.',
          code: codeEmptyResponse,
        );
      }
      return ImageAnalysis(description: content, timestamp: DateTime.now());
    } on TimeoutException catch (e, st) {
      AppLogger.error(
        'ImageAI',
        'Vision request timed out after $_requestTimeout',
        e,
        st,
      );
      throw app_errors.AppException(
        message: app_errors.ErrorMessages.networkTimeout,
        code: codeTimeout,
        originalError: e,
        stackTrace: st,
      );
    } on app_errors.AppException {
      rethrow;
    } catch (e, st) {
      AppLogger.error('ImageAI', 'Analysis error: $e', e, st);
      throw app_errors.AppException(
        message: app_errors.ErrorMessages.networkError,
        code: codeNetwork,
        originalError: e,
        stackTrace: st,
      );
    }
  }

  /// Non-throwing variant of [analyzeImage] that keeps the historical contract
  /// of returning `null` on any failure. Failures are still logged with their
  /// stack trace via [analyzeImage]'s error path.
  Future<ImageAnalysis?> analyzeImageOrNull(
    Uint8List imageBytes, {
    String? prompt,
  }) async {
    try {
      return await analyzeImage(imageBytes, prompt: prompt);
    } catch (e, st) {
      AppLogger.error('ImageAI', 'Image analysis unavailable: $e', e, st);
      return null;
    }
  }

  /// Analyses [imageBytes] and converts the result into a two-message chat
  /// exchange. Propagates the same exceptions as [analyzeImage].
  Future<List<ChatMessage>> generateFromImage(Uint8List imageBytes) async {
    final analysis = await analyzeImage(imageBytes);

    return [
      ChatMessage(role: 'user', content: '[Image shared]'),
      ChatMessage(role: 'assistant', content: analysis.description),
    ];
  }

  /// Downscales [raw] so its longest edge is at most [maxImageEdgePx] before it
  /// is base64-encoded, returning the bytes to upload plus their MIME type. The
  /// original bytes are returned untouched when already small enough or when
  /// decode/encode fails for any reason.
  Future<_PreparedImage> _prepareImage(Uint8List raw) async {
    ui.ImmutableBuffer? buffer;
    ui.ImageDescriptor? descriptor;
    ui.Codec? codec;
    ui.Image? decodedImage;
    try {
      final immutableBuffer = await ui.ImmutableBuffer.fromUint8List(raw);
      buffer = immutableBuffer;
      final imageDescriptor = await ui.ImageDescriptor.encoded(immutableBuffer);
      descriptor = imageDescriptor;

      final width = imageDescriptor.width;
      final height = imageDescriptor.height;
      final longestEdge = math.max(width, height);
      if (longestEdge <= 0 || longestEdge <= maxImageEdgePx) {
        return _original(raw);
      }

      final scale = maxImageEdgePx / longestEdge;
      final targetWidth = math.max(1, (width * scale).round());
      final targetHeight = math.max(1, (height * scale).round());
      final imageCodec = await imageDescriptor.instantiateCodec(
        targetWidth: targetWidth,
        targetHeight: targetHeight,
      );
      codec = imageCodec;
      final frame = await imageCodec.getNextFrame();
      final image = frame.image;
      decodedImage = image;
      final encoded = await image.toByteData(format: ui.ImageByteFormat.png);
      if (encoded == null) {
        throw app_errors.AppException(
          message: 'Failed to encode the downscaled image.',
          code: codeImageDecode,
        );
      }
      final bytes = encoded.buffer.asUint8List();
      AppLogger.debug(
        'ImageAI',
        'Downscaled image ${width}x$height -> ${targetWidth}x$targetHeight '
            '(${raw.length} -> ${bytes.length} bytes)',
      );
      return _PreparedImage(
        bytes: bytes,
        mimeType: 'image/png',
        fileName: 'image.png',
      );
    } catch (e, st) {
      AppLogger.error(
        'ImageAI',
        'Image downscale failed, sending original bytes',
        e,
        st,
      );
      return _original(raw);
    } finally {
      decodedImage?.dispose();
      codec?.dispose();
      descriptor?.dispose();
      buffer?.dispose();
    }
  }

  static _PreparedImage _original(Uint8List raw) {
    final mimeType = _sniffMimeType(raw);
    return _PreparedImage(
      bytes: raw,
      mimeType: mimeType,
      fileName: mimeType == 'image/png'
          ? 'image.png'
          : (mimeType == 'image/webp' ? 'image.webp' : 'image.jpg'),
    );
  }

  /// Best-effort MIME type from the leading magic bytes, so the data URL sent to
  /// the model matches the real payload (previously always declared JPEG).
  static String _sniffMimeType(Uint8List bytes) {
    if (_matches(bytes, 0, const [0x89, 0x50, 0x4E, 0x47])) return 'image/png';
    if (_matches(bytes, 0, const [0xFF, 0xD8, 0xFF])) return 'image/jpeg';
    if (_matches(bytes, 0, const [0x52, 0x49, 0x46, 0x46]) &&
        _matches(bytes, 8, const [0x57, 0x45, 0x42, 0x50])) {
      return 'image/webp';
    }
    return 'image/jpeg';
  }

  static bool _matches(Uint8List bytes, int offset, List<int> magic) {
    if (bytes.length < offset + magic.length) return false;
    for (var i = 0; i < magic.length; i++) {
      if (bytes[offset + i] != magic[i]) return false;
    }
    return true;
  }
}

/// Bytes to upload plus the MIME type / filename that describe them.
class _PreparedImage {
  final Uint8List bytes;
  final String mimeType;
  final String fileName;

  const _PreparedImage({
    required this.bytes,
    required this.mimeType,
    required this.fileName,
  });
}

class ImageAnalysis {
  final String description;
  final DateTime timestamp;
  final List<String> labels;

  ImageAnalysis({
    required this.description,
    required this.timestamp,
    this.labels = const [],
  });
}
