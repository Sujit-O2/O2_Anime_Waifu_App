import 'dart:convert';

import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/ai/ai_request_context_limiter.dart';
import 'package:anime_waifu/services/ai/nvidia_nim_service.dart';
import 'package:anime_waifu/services/ai/openai_sse_stream.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode, visibleForTesting;
import 'package:http/http.dart' as http;

/// Anonymous client for the Kilo AI Gateway.
///
/// Chat requests use the selected Kilo model. Image requests use the default
/// vision model so image content is preserved and sent to a capable model.
class KiloGatewayService {
  KiloGatewayService._();

  static final KiloGatewayService instance = KiloGatewayService._();

  static const String defaultBaseUrl =
      'https://ai-gateway.kilo.ai/api/v1/chat/completions';
  static const String defaultModel = 'nvidia/nemotron-3.5-super-vl:free';
  static const String legacyFastModel = 'nvidia/nemotron-3.5-lightning:free';

  /// Current free Kilo models offered in the Settings model picker.
  static const List<String> pickerModels = <String>[
    defaultModel,
    'nvidia/nemotron-3-ultra-550b-a55b:free',
  ];

  static const List<String> fallbackModels = <String>[
    defaultModel,
    'nvidia/nemotron-3-ultra-550b-a55b:free',
  ];

  final http.Client _client = CertificatePinningClient();

  String get effectiveBaseUrl {
    final configured = AppConfig().kiloBaseUrl.trim();
    return configured.isEmpty ? defaultBaseUrl : configured;
  }

  /// Sends an OpenAI-compatible chat payload through Kilo only. The model is
  /// always replaced with a Kilo model and credentials for other providers are
  /// never forwarded.
  Future<http.Response> postChatCompletion(
    Map<String, dynamic> payload, {
    Duration timeout = const Duration(seconds: 30),
  }) async {
    // A selected NVIDIA NIM model is tried first; Kilo stays the fallback.
    final requestedModel = effectiveModel;
    if (NvidiaNimService.isNimModel(requestedModel)) {
      final nimResponse = await NvidiaNimService.instance.postChatCompletion(
        payload,
        model: requestedModel,
        timeout: timeout,
      );
      if (nimResponse.statusCode >= 200 && nimResponse.statusCode < 300) {
        return nimResponse;
      }
    }

    final rawMessages = payload['messages'];
    if (rawMessages is! List) {
      return http.Response('Missing messages', 400);
    }
    final messages = _prepareMessages(rawMessages);
    if (messages.isEmpty) return http.Response('Missing messages', 400);

    final hasImage = _containsImage(messages);
    final candidates = hasImage
        ? const <String>[defaultModel]
        : _candidateModels(model: effectiveModel);
    final uri = Uri.parse(effectiveBaseUrl);
    http.Response? lastResponse;

    for (final candidate in candidates) {
      try {
        final requestPayload = <String, dynamic>{
          ...payload,
          'model': candidate,
          'messages': messages,
        }..remove('stream');
        final response = await _client
            .post(
              uri,
              headers: const {'Content-Type': 'application/json'},
              body: jsonEncode(requestPayload),
            )
            .timeout(timeout);
        if (response.statusCode >= 200 && response.statusCode < 300) {
          return response;
        }
        lastResponse = response;
        if (hasImage) break;
      } catch (error, stackTrace) {
        AppLogger.error(
          'Kilo',
          'Chat completion request failed',
          error,
          stackTrace,
        );
      }
    }
    return lastResponse ?? http.Response('Kilo Gateway request failed', 503);
  }

  /// The model that chat will try first, including stored settings and legacy
  /// preference migration from the weaker Lightning default.
  String get effectiveModel {
    String userModel = '';
    try {
      userModel = PrefsCache.instance.getString('kilo_model_v1') ?? '';
    } catch (_) {
      userModel = '';
    }
    final configured = userModel.trim().isNotEmpty
        ? userModel.trim()
        : AppConfig().kiloModel.trim();
    return _canonicalModel(configured);
  }

  static String _canonicalModel(String model) {
    if (model.isEmpty || model == legacyFastModel) return defaultModel;
    return model;
  }

  List<String> _candidateModels({String? model}) {
    final config = AppConfig();
    String userModel = '';
    try {
      userModel = PrefsCache.instance.getString('kilo_model_v1') ?? '';
    } catch (_) {
      userModel = '';
    }

    final requested = (model ?? userModel).trim();
    final configured = config.kiloModel.trim();
    final candidates = <String>{};
    void addCandidate(String candidate) {
      if (candidate.isNotEmpty) candidates.add(_canonicalModel(candidate));
    }

    if (requested.isNotEmpty) {
      addCandidate(requested);
    } else if (configured.isNotEmpty) {
      addCandidate(configured);
    } else {
      addCandidate(defaultModel);
    }
    for (final fallback in fallbackModels) {
      addCandidate(fallback);
    }
    return candidates.toList(growable: false);
  }

  Future<String?> complete(
    List<Map<String, dynamic>> messages, {
    String? model,
    Duration timeout = const Duration(seconds: 8),
  }) async {
    if (messages.isEmpty) return null;

    final requestedModel = (model ?? effectiveModel).trim();
    if (NvidiaNimService.isNimModel(requestedModel)) {
      final nimReply = await NvidiaNimService.instance.complete(
        messages,
        model: requestedModel,
        timeout: timeout,
      );
      if (nimReply != null && nimReply.isNotEmpty) return nimReply;
    }

    final requestMessages = _prepareMessages(messages);
    final config = AppConfig();
    final hasImage = _containsImage(requestMessages);
    final candidates = hasImage
        ? const <String>[defaultModel]
        : _candidateModels(model: model);
    final baseUrl = config.kiloBaseUrl.trim();

    for (final candidate in candidates) {
      // The larger Ultra model gets a longer budget; Super VL remains the
      // normal chat model because it responds well to direct instructions.
      final candidateTimeout =
          candidate.contains('ultra') || candidate.contains('550b')
          ? const Duration(seconds: 20)
          : timeout;
      var maxTokens = 720;
      for (var attempt = 0; attempt < 2; attempt++) {
        try {
          final response = await _client
              .post(
                Uri.parse(baseUrl.isEmpty ? defaultBaseUrl : baseUrl),
                headers: const {'Content-Type': 'application/json'},
                body: jsonEncode({
                  'model': candidate,
                  'messages': requestMessages,
                  'temperature': 0.4,
                  'max_tokens': maxTokens,
                  'top_p': 1,
                }),
              )
              .timeout(candidateTimeout);

          if (response.statusCode != 200) {
            if (kDebugMode) {
              AppLogger.warn(
                'Kilo',
                '$candidate returned ${response.statusCode}; trying next model',
              );
            }
            break;
          }

          final content = _extractContent(response.body);
          if (content.isNotEmpty) {
            AppLogger.info('Kilo', 'Response from $candidate');
            return content;
          }

          final finishReason = _extractFinishReason(response.body);
          AppLogger.warn(
            'Kilo',
            '$candidate returned empty content (finish=$finishReason, max_tokens=$maxTokens)',
          );
          if (finishReason != 'length' || attempt == 1) break;
          maxTokens = 2048;
        } catch (error, stackTrace) {
          AppLogger.error(
            'Kilo',
            'Request failed for $candidate',
            error,
            stackTrace,
          );
          break;
        }
      }
    }

    return null;
  }

  /// Streams completion text deltas from Kilo Gateway, falling back through
  /// candidate models if a candidate fails before emitting any tokens.
  Stream<String> streamComplete(
    List<Map<String, dynamic>> messages, {
    String? model,
    Duration timeout = const Duration(seconds: 10),
    bool Function()? isCancelled,
  }) async* {
    if (messages.isEmpty || isCancelled?.call() == true) return;

    final requestedModel = (model ?? effectiveModel).trim();
    if (NvidiaNimService.isNimModel(requestedModel)) {
      var emittedFromNim = false;
      await for (final delta in NvidiaNimService.instance.streamComplete(
        messages,
        model: requestedModel,
        timeout: timeout,
        isCancelled: isCancelled,
      )) {
        emittedFromNim = true;
        yield delta;
      }
      if (emittedFromNim || isCancelled?.call() == true) return;
    }

    final requestMessages = _prepareMessages(messages);
    final config = AppConfig();
    final hasImage = _containsImage(requestMessages);
    final candidates = hasImage
        ? const <String>[defaultModel]
        : _candidateModels(model: model);
    final baseUrl = config.kiloBaseUrl.trim();
    final uri = Uri.parse(baseUrl.isEmpty ? defaultBaseUrl : baseUrl);

    for (final candidate in candidates) {
      if (isCancelled?.call() == true) return;
      final candidateTimeout =
          candidate.contains('ultra') || candidate.contains('550b')
          ? const Duration(seconds: 22)
          : timeout;
      var emittedAny = false;
      try {
        final stream = OpenAiSseStream.streamChat(
          client: _client,
          uri: uri,
          headers: const {'Content-Type': 'application/json'},
          payload: {
            'model': candidate,
            'messages': requestMessages,
            'temperature': 0.4,
            'max_tokens': 720,
            'top_p': 1,
          },
          connectTimeout: candidateTimeout,
          isCancelled: isCancelled,
        );
        await for (final delta in stream) {
          emittedAny = true;
          yield delta;
        }
        if (emittedAny) {
          AppLogger.info('Kilo', 'Streamed response from $candidate');
          return;
        }
      } catch (error, stackTrace) {
        if (emittedAny) {
          AppLogger.warn(
            'Kilo',
            'Stream interrupted mid-response for $candidate: $error',
          );
          return;
        }
        AppLogger.error(
          'Kilo',
          'Stream request failed for $candidate',
          error,
          stackTrace,
        );
      }
    }
  }

  @visibleForTesting
  static String extractContentForTest(String body) => _extractContent(body);

  @visibleForTesting
  static String extractFinishReasonForTest(String body) =>
      _extractFinishReason(body);

  static String _extractContent(String body) {
    try {
      final first = _firstChoice(body);
      if (first == null) return '';
      final message = first['message'];
      if (message is! Map<String, dynamic>) return '';
      return (message['content'] ?? '').toString().trim();
    } on FormatException catch (error) {
      AppLogger.warn('Kilo', 'Invalid JSON response: $error');
      return '';
    }
  }

  static String _extractFinishReason(String body) {
    try {
      return (_firstChoice(body)?['finish_reason'] ?? '').toString().trim();
    } on FormatException {
      return '';
    }
  }

  static Map<String, dynamic>? _firstChoice(String body) {
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) return null;
    final choices = decoded['choices'];
    if (choices is! List || choices.isEmpty) return null;
    final first = choices.first;
    return first is Map<String, dynamic> ? first : null;
  }

  List<Map<String, dynamic>> _prepareMessages(List<Object?> messages) {
    return AiRequestContextLimiter.limitConversationText(
      messages.whereType<Map<String, dynamic>>().toList(growable: false),
    );
  }

  bool _containsImage(List<Map<String, dynamic>> messages) =>
      messages.any((message) {
        final content = message['content'];
        return content is List &&
            content.whereType<Map<String, dynamic>>().any(
              (part) => part['type'] == 'image_url',
            );
      });
}
