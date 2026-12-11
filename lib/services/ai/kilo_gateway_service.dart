import 'dart:convert';

import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:http/http.dart' as http;

/// Anonymous client for the Kilo AI Gateway.
///
/// Free models are available without an API key (200 requests/hour/IP). The
/// `:free` models used here are text-only, so multimodal payloads are reduced
/// to their text parts before sending.
class KiloGatewayService {
  KiloGatewayService._();

  static final KiloGatewayService instance = KiloGatewayService._();

  static const String defaultBaseUrl =
      'https://ai-gateway.kilo.ai/api/v1/chat/completions';
  static const String defaultModel = 'nvidia/nemotron-3.5-lightning:free';
  static const List<String> fallbackModels = <String>[
    'nvidia/nemotron-3.5-super-vl:free',
  ];

  final http.Client _client = CertificatePinningClient();

  Future<String?> complete(
    List<Map<String, dynamic>> messages, {
    String? model,
    Duration timeout = const Duration(seconds: 8),
  }) async {
    if (messages.isEmpty) return null;

    final textMessages = _textOnly(messages);
    final config = AppConfig();
    final primary = (model ?? config.kiloModel).trim();
    final candidates = <String>{
      primary.isEmpty ? defaultModel : primary,
      ...fallbackModels,
    };
    final baseUrl = config.kiloBaseUrl.trim();

    for (final candidate in candidates) {
      try {
        final response = await _client
            .post(
              Uri.parse(baseUrl.isEmpty ? defaultBaseUrl : baseUrl),
              headers: const {'Content-Type': 'application/json'},
              body: jsonEncode({
                'model': candidate,
                'messages': textMessages,
                'temperature': 0.8,
                'max_tokens': 720,
                'top_p': 1,
                'reasoning': const {'enabled': false},
                'chat_template_kwargs': const {'enable_thinking': false},
              }),
            )
            .timeout(timeout);

        if (response.statusCode != 200) {
          if (kDebugMode) {
            AppLogger.warn(
              'Kilo',
              '$candidate returned ${response.statusCode}; trying next model',
            );
          }
          continue;
        }

        final content = _extractContent(response.body);
        if (content.isNotEmpty) {
          AppLogger.info('Kilo', 'Response from $candidate');
          return content;
        }
      } catch (error, stackTrace) {
        AppLogger.error(
          'Kilo',
          'Request failed for $candidate',
          error,
          stackTrace,
        );
      }
    }

    return null;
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
      AppLogger.warn('Kilo', 'Invalid JSON response: $error');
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
