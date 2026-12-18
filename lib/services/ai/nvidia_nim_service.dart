import 'dart:convert';

import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/services/ai/ai_request_context_limiter.dart';
import 'package:anime_waifu/services/ai/openai_sse_stream.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:http/http.dart' as http;

/// Ordered NIM candidates for a request: the requested model first (when it is
/// a known NIM model), then the remaining NIM models as fallbacks.
List<String> nimCandidates(String? model) {
  final requested = (model ?? '').trim();
  return <String>{
    if (NvidiaNimService.isNimModel(requested)) requested,
    ...NvidiaNimService.pickerModels,
  }.toList(growable: false);
}

/// OpenAI-compatible client for NVIDIA NIM (integrate.api.nvidia.com).
///
/// All three models accept text and image input, so image messages are sent
/// to the selected model as-is. A missing NVIDIA_API_KEY makes every call a
/// no-op failure, letting [KiloGatewayService] fall back to Kilo.
class NvidiaNimService {
  NvidiaNimService._();

  static final NvidiaNimService instance = NvidiaNimService._();

  static const String defaultBaseUrl =
      'https://integrate.api.nvidia.com/v1/chat/completions';

  static const String glm53Flash = 'z-ai/glm-5.3-flash';
  static const String step5Preview = 'stepfun-ai/step-5-preview';
  static const String inkling2Small = 'thinkingmachines/inkling-2-small';

  /// Chat models offered in the Settings model picker.
  static const List<String> pickerModels = <String>[
    glm53Flash,
    inkling2Small,
    step5Preview,
  ];

  /// NIM models are slower than Kilo's defaults, especially on cold starts.
  static const Duration _minTimeout = Duration(seconds: 60);
  static const Duration _slowModelTimeout = Duration(seconds: 120);

  /// Larger budget than Kilo because reasoning models (e.g. GLM 5.3 Flash)
  /// spend tokens on `reasoning_content` before writing the answer.
  static const int _maxTokens = 2048;

  final http.Client _client = CertificatePinningClient();

  static bool isNimModel(String model) => pickerModels.contains(model.trim());

  String get effectiveBaseUrl {
    final configured = AppConfig().nvidiaBaseUrl.trim();
    return configured.isEmpty ? defaultBaseUrl : configured;
  }

  Map<String, String> _headers(String apiKey) => <String, String>{
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $apiKey',
  };

  Duration _timeoutFor(String candidate, Duration requested) {
    final floor = candidate == step5Preview ? _slowModelTimeout : _minTimeout;
    return requested > floor ? requested : floor;
  }

  /// Sends an OpenAI-compatible chat payload to NIM, trying the selected
  /// model first and the remaining NIM models on failure.
  Future<http.Response> postChatCompletion(
    Map<String, dynamic> payload, {
    String? model,
    Duration timeout = const Duration(seconds: 60),
  }) async {
    final rawMessages = payload['messages'];
    if (rawMessages is! List) return http.Response('Missing messages', 400);
    final messages = _prepareMessages(rawMessages);
    if (messages.isEmpty) return http.Response('Missing messages', 400);

    final apiKey = AppConfig().nvidiaApiKey;
    if (apiKey.isEmpty) {
      return http.Response('NVIDIA NIM API key not configured', 401);
    }

    final uri = Uri.parse(effectiveBaseUrl);
    http.Response? lastResponse;

    for (final candidate in nimCandidates(model)) {
      try {
        final requestPayload = <String, dynamic>{
          ...payload,
          'model': candidate,
          'messages': messages,
        }..remove('stream');
        final response = await _client
            .post(
              uri,
              headers: _headers(apiKey),
              body: jsonEncode(requestPayload),
            )
            .timeout(_timeoutFor(candidate, timeout));
        if (response.statusCode >= 200 && response.statusCode < 300) {
          return response;
        }
        lastResponse = response;
        if (kDebugMode) {
          AppLogger.warn(
            'NIM',
            '$candidate returned ${response.statusCode}; trying next model',
          );
        }
      } catch (error, stackTrace) {
        AppLogger.error(
          'NIM',
          'Chat completion request failed',
          error,
          stackTrace,
        );
      }
    }
    return lastResponse ?? http.Response('NVIDIA NIM request failed', 503);
  }

  /// Non-streaming completion used by short utility calls.
  Future<String?> complete(
    List<Map<String, dynamic>> messages, {
    String? model,
    Duration timeout = const Duration(seconds: 60),
  }) async {
    if (messages.isEmpty) return null;

    final apiKey = AppConfig().nvidiaApiKey;
    if (apiKey.isEmpty) return null;

    final requestMessages = _prepareMessages(messages);
    final uri = Uri.parse(effectiveBaseUrl);

    for (final candidate in nimCandidates(model)) {
      try {
        final response = await _client
            .post(
              uri,
              headers: _headers(apiKey),
              body: jsonEncode({
                'model': candidate,
                'messages': requestMessages,
                'temperature': 0.4,
                'max_tokens': _maxTokens,
                'top_p': 1,
              }),
            )
            .timeout(_timeoutFor(candidate, timeout));

        if (response.statusCode != 200) {
          if (kDebugMode) {
            AppLogger.warn(
              'NIM',
              '$candidate returned ${response.statusCode}; trying next model',
            );
          }
          continue;
        }

        final content = _extractContent(response.body);
        if (content.isNotEmpty) {
          AppLogger.info('NIM', 'Response from $candidate');
          return content;
        }
      } catch (error, stackTrace) {
        AppLogger.error(
          'NIM',
          'Request failed for $candidate',
          error,
          stackTrace,
        );
      }
    }

    return null;
  }

  /// Streams completion text deltas from NIM, falling back through the other
  /// NIM models if a candidate fails before emitting any tokens.
  Stream<String> streamComplete(
    List<Map<String, dynamic>> messages, {
    String? model,
    Duration timeout = const Duration(seconds: 60),
    bool Function()? isCancelled,
  }) async* {
    if (messages.isEmpty || isCancelled?.call() == true) return;

    final apiKey = AppConfig().nvidiaApiKey;
    if (apiKey.isEmpty) return;

    final requestMessages = _prepareMessages(messages);
    final uri = Uri.parse(effectiveBaseUrl);

    for (final candidate in nimCandidates(model)) {
      if (isCancelled?.call() == true) return;
      var emittedAny = false;
      try {
        final stream = OpenAiSseStream.streamChat(
          client: _client,
          uri: uri,
          headers: _headers(apiKey),
          payload: {
            'model': candidate,
            'messages': requestMessages,
            'temperature': 0.4,
            'max_tokens': _maxTokens,
            'top_p': 1,
          },
          connectTimeout: _timeoutFor(candidate, timeout),
          isCancelled: isCancelled,
        );
        await for (final delta in stream) {
          emittedAny = true;
          yield delta;
        }
        if (emittedAny) {
          AppLogger.info('NIM', 'Streamed response from $candidate');
          return;
        }
      } catch (error, stackTrace) {
        if (emittedAny) {
          AppLogger.warn(
            'NIM',
            'Stream interrupted mid-response for $candidate: $error',
          );
          return;
        }
        AppLogger.error(
          'NIM',
          'Stream request failed for $candidate',
          error,
          stackTrace,
        );
      }
    }
  }

  String _extractContent(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) return '';
      final choices = decoded['choices'];
      if (choices is! List || choices.isEmpty) return '';
      final first = choices.first;
      if (first is! Map<String, dynamic>) return '';
      final message = first['message'];
      if (message is! Map<String, dynamic>) return '';
      return (message['content'] ?? '').toString().trim();
    } on FormatException catch (error) {
      AppLogger.warn('NIM', 'Invalid JSON response: $error');
      return '';
    }
  }

  List<Map<String, dynamic>> _prepareMessages(List<Object?> messages) {
    final typed = messages.whereType<Map<String, dynamic>>().toList(
      growable: false,
    );
    return AiRequestContextLimiter.limitConversationText(typed);
  }
}
