import 'dart:convert';

import 'package:anime_waifu/core/api_config.dart';
import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/services/ai/ai_request_context_limiter.dart';
import 'package:anime_waifu/services/ai/kilo_gateway_service.dart';
import 'package:anime_waifu/services/ai/nvidia_nim_service.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:http/http.dart' as http;

/// Default chat-completion client for chatting and every chat-related
/// feature (pen pal, therapist, translators, proactive messages, memory
/// extraction, image understanding, ...).
///
/// Ordering follows `AI_PROVIDER`:
/// - `groq` (default): Groq first (needs `API_KEY`/`GROQ_API_KEY`), then
///   its fallback models, then the keyless Kilo gateway.
/// - `kilo`: Kilo first, then Groq as fallback.
/// - a model explicitly picked in Settings → Chat Model that is an NVIDIA
///   NIM model: routed through [KiloGatewayService] (NIM first, Kilo
///   fallback), preserving the existing picker behaviour.
/// - no Groq key configured: Kilo, so the keyless path keeps working.
class GroqChatService {
  GroqChatService._({http.Client? client})
    : _client = client ?? CertificatePinningClient();

  static final GroqChatService instance = GroqChatService._();

  /// Groq multimodal models tried first for image payloads; text-only
  /// fallbacks would reject `image_url` parts, so vision stays here and
  /// then falls back to Kilo's vision model.
  static const List<String> visionModels = <String>[
    'meta-llama/llama-4-scout-17b-16e-instruct',
    'meta-llama/llama-4-maverick-17b-128e-instruct',
  ];

  final http.Client _client;

  @visibleForTesting
  factory GroqChatService.forTesting(http.Client client) =>
      GroqChatService._(client: client);

  /// Sends an OpenAI-compatible chat payload with the Groq-first ordering
  /// described above and returns the first successful response, mirroring
  /// the `http.Response` contract callers already handle.
  Future<http.Response> postChatCompletion(
    Map<String, dynamic> payload, {
    Duration timeout = const Duration(seconds: 30),
  }) async {
    final rawMessages = payload['messages'];
    if (rawMessages is! List) {
      return http.Response('Missing messages', 400);
    }
    final messages = _prepareMessages(rawMessages);
    if (messages.isEmpty) return http.Response('Missing messages', 400);

    final config = AppConfig();
    final hasImage = _containsImage(messages);
    final keys = _groqKeys;
    http.Response? lastResponse;
    var kiloTried = false;

    Future<http.Response> viaKilo() {
      kiloTried = true;
      return KiloGatewayService.instance.postChatCompletion(
        payload,
        timeout: timeout,
      );
    }

    final nimPickerSelected =
        payload['model'] == null &&
        NvidiaNimService.isNimModel(KiloGatewayService.instance.effectiveModel);
    if (config.preferKiloGateway || nimPickerSelected) {
      final response = await viaKilo();
      if (_isSuccess(response)) return response;
      lastResponse = response;
    }

    if (keys.isNotEmpty) {
      final response = await _tryGroq(
        payload,
        messages: messages,
        keys: keys,
        hasImage: hasImage,
        timeout: timeout,
      );
      if (response != null) {
        if (_isSuccess(response)) return response;
        lastResponse = response;
      }
    }

    if (!kiloTried) {
      final response = await viaKilo();
      if (_isSuccess(response)) return response;
      lastResponse = response;
    }

    return lastResponse ?? http.Response('Chat request failed', 503);
  }

  Future<http.Response?> _tryGroq(
    Map<String, dynamic> payload, {
    required List<Map<String, dynamic>> messages,
    required List<String> keys,
    required bool hasImage,
    required Duration timeout,
  }) async {
    final candidates = _candidateModels(payload, hasImage: hasImage);
    final uri = Uri.parse(AppConfig().aiApiUrl);
    http.Response? lastResponse;

    for (final candidate in candidates) {
      for (final apiKey in keys) {
        try {
          final response = await _client
              .post(
                uri,
                headers: {
                  'Authorization': 'Bearer $apiKey',
                  'Content-Type': 'application/json',
                },
                body: jsonEncode(
                  _groqPayload(payload, messages, model: candidate),
                ),
              )
              .timeout(timeout);
          if (_isSuccess(response)) {
            AppLogger.info('Groq', 'Response from $candidate');
            return response;
          }
          lastResponse = response;
          AppLogger.warn(
            'Groq',
            '$candidate returned ${response.statusCode}; trying next',
          );
          // A 4xx other than auth/rate-limit/model issues is unlikely to
          // be fixed by another key; try the next candidate model instead.
          if (response.statusCode >= 400 &&
              response.statusCode < 500 &&
              response.statusCode != 401 &&
              response.statusCode != 403 &&
              response.statusCode != 429) {
            break;
          }
        } catch (error, stackTrace) {
          AppLogger.error(
            'Groq',
            'Chat completion request failed for $candidate',
            error,
            stackTrace,
          );
        }
      }
    }
    return lastResponse;
  }

  /// Primary model first, then the shared Groq fallback chain. A model
  /// already present in [payload] wins when it looks like a Groq model
  /// (Kilo `:free` ids and NIM ids are never sent to Groq). Image payloads
  /// only try Groq's multimodal models.
  List<String> _candidateModels(
    Map<String, dynamic> payload, {
    required bool hasImage,
  }) {
    if (hasImage) return visionModels;
    final candidates = <String>{};
    final requested = payload['model'];
    if (requested is String &&
        requested.trim().isNotEmpty &&
        !requested.contains(':free') &&
        !NvidiaNimService.isNimModel(requested.trim())) {
      candidates.add(requested.trim());
    } else {
      candidates.add(AppConfig().aiModel);
    }
    candidates.addAll(ApiConfig.fallbackModels);
    return candidates.toList(growable: false);
  }

  Map<String, dynamic> _groqPayload(
    Map<String, dynamic> payload,
    List<Map<String, dynamic>> messages, {
    required String model,
  }) {
    final request = <String, dynamic>{
      ...payload,
      'model': model,
      'messages': messages,
    }..remove('stream');
    // Groq's OpenAI-compatible API prefers max_completion_tokens.
    if (request.containsKey('max_tokens') &&
        !request.containsKey('max_completion_tokens')) {
      request['max_completion_tokens'] = request.remove('max_tokens');
    }
    return request;
  }

  List<String> get _groqKeys => AppConfig().groqApiKey
      .split(',')
      .map((key) => key.trim())
      .where((key) => key.isNotEmpty)
      .toList(growable: false);

  static bool _isSuccess(http.Response response) =>
      response.statusCode >= 200 && response.statusCode < 300;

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
