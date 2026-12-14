import 'dart:convert';

import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/services/ai/openai_sse_stream.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:http/http.dart' as http;

/// OpenRouter chat client (OpenAI-compatible).
///
/// Default model is the uncensored Dolphin Venice edition, which follows
/// persona/roleplay instructions (including "no action words, short
/// replies") far more reliably than the fast free Kilo models. A free
/// OpenRouter API key is required; without one this service is skipped and
/// the caller falls back to Kilo/Groq.
class OpenRouterService {
  OpenRouterService._();

  static final OpenRouterService instance = OpenRouterService._();

  static const String defaultBaseUrl =
      'https://openrouter.ai/api/v1/chat/completions';
  static const String defaultModel =
      'cognitivecomputations/dolphin-mistral-24b-venice-edition';

  final http.Client _client = CertificatePinningClient();

  bool get isConfigured => AppConfig().openRouterApiKey.trim().isNotEmpty;

  Future<String?> complete(
    List<Map<String, dynamic>> messages, {
    String? model,
    Duration timeout = const Duration(seconds: 20),
  }) async {
    final apiKey = AppConfig().openRouterApiKey.trim();
    if (apiKey.isEmpty || messages.isEmpty) return null;

    final candidate = (model ?? AppConfig().openRouterModel).trim();
    final modelId = candidate.isEmpty ? defaultModel : candidate;

    try {
      final response = await _client
          .post(
            Uri.parse(defaultBaseUrl),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $apiKey',
              'HTTP-Referer': 'https://github.com/Sujit-O2/O2_Anime_Waifu_App',
              'X-Title': 'O2 Anime Waifu',
            },
            body: jsonEncode({
              'model': modelId,
              'messages': _textOnly(messages),
              'temperature': 0.8,
              // Short replies by design; the prompt enforces the rest.
              'max_tokens': 320,
            }),
          )
          .timeout(timeout);

      if (response.statusCode != 200) {
        if (kDebugMode) {
          AppLogger.warn(
            'OpenRouter',
            '$modelId returned ${response.statusCode}',
          );
        }
        return null;
      }
      return _extractContent(response.body);
    } catch (error, stackTrace) {
      AppLogger.error(
        'OpenRouter',
        'Request failed for $modelId',
        error,
        stackTrace,
      );
      return null;
    }
  }

  Stream<String> streamComplete(
    List<Map<String, dynamic>> messages, {
    String? model,
    Duration timeout = const Duration(seconds: 20),
    bool Function()? isCancelled,
  }) async* {
    final apiKey = AppConfig().openRouterApiKey.trim();
    if (apiKey.isEmpty || messages.isEmpty || isCancelled?.call() == true) {
      return;
    }

    final candidate = (model ?? AppConfig().openRouterModel).trim();
    final modelId = candidate.isEmpty ? defaultModel : candidate;
    var emittedAny = false;
    try {
      final stream = OpenAiSseStream.streamChat(
        client: _client,
        uri: Uri.parse(defaultBaseUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
          'HTTP-Referer': 'https://github.com/Sujit-O2/O2_Anime_Waifu_App',
          'X-Title': 'O2 Anime Waifu',
        },
        payload: {
          'model': modelId,
          'messages': _textOnly(messages),
          'temperature': 0.8,
          'max_tokens': 320,
        },
        connectTimeout: timeout,
        isCancelled: isCancelled,
      );
      await for (final delta in stream) {
        emittedAny = true;
        yield delta;
      }
    } catch (error, stackTrace) {
      if (emittedAny) {
        AppLogger.warn(
          'OpenRouter',
          'Stream interrupted mid-response for $modelId: $error',
        );
        return;
      }
      AppLogger.error(
        'OpenRouter',
        'Stream request failed for $modelId',
        error,
        stackTrace,
      );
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
      AppLogger.warn('OpenRouter', 'Invalid JSON response: $error');
      return '';
    }
  }

  List<Map<String, dynamic>> _textOnly(List<Map<String, dynamic>> messages) {
    return messages
        .map((message) {
          final content = message['content'];
          if (content is! List) return message;
          final text = content
              .whereType<Map<String, dynamic>>()
              .where((part) => part['type'] == 'text')
              .map((part) => part['text']?.toString() ?? '')
              .where((part) => part.isNotEmpty)
              .join(' ');
          return <String, dynamic>{...message, 'content': text};
        })
        .toList(growable: false);
  }
}
