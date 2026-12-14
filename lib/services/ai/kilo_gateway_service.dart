import 'dart:convert';

import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/ai/openai_sse_stream.dart';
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

  /// Free Kilo models offered in the Settings model picker, fastest first.
  static const List<String> pickerModels = <String>[
    'nvidia/nemotron-3.5-lightning:free',
    'nvidia/nemotron-3.5-super-vl:free',
    'nvidia/nemotron-3-ultra-550b-a55b:free',
    'nvidia/nemotron-3-nano-omni-30b-a3b-reasoning:free',
  ];

  static const List<String> fallbackModels = <String>[
    'nvidia/nemotron-3.5-lightning:free',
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
    // Settings picker choice wins over .env when set.
    String userModel = '';
    try {
      userModel = PrefsCache.instance.getString('kilo_model_v1') ?? '';
    } catch (_) {
      userModel = '';
    }
    // Default = Lightning first (fastest). An explicit picker choice (or a
    // caller-supplied model) goes first instead; slow picks keep their
    // longer per-candidate budget below.
    final explicit = (model ?? userModel).trim();
    final envModel = config.kiloModel.trim();
    final candidates = <String>{};
    void addCandidate(String m) {
      if (m.isNotEmpty && !candidates.contains(m)) candidates.add(m);
    }

    if (explicit.isNotEmpty) {
      addCandidate(explicit);
    } else {
      addCandidate(defaultModel);
      addCandidate(envModel);
    }
    for (final fallback in fallbackModels) {
      addCandidate(fallback);
    }
    final baseUrl = config.kiloBaseUrl.trim();

    for (final candidate in candidates) {
      // Big slow models get a longer budget; small ones fail fast so the
      // next candidate (or provider) can answer quickly.
      final candidateTimeout =
          candidate.contains('ultra') ||
              candidate.contains('550b') ||
              candidate.contains('nano-omni')
          ? const Duration(seconds: 20)
          : timeout;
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
            .timeout(candidateTimeout);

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

  /// Streams completion text deltas from Kilo Gateway, falling back through
  /// candidate models if a candidate fails before emitting any tokens.
  Stream<String> streamComplete(
    List<Map<String, dynamic>> messages, {
    String? model,
    Duration timeout = const Duration(seconds: 10),
    bool Function()? isCancelled,
  }) async* {
    if (messages.isEmpty || isCancelled?.call() == true) return;

    final textMessages = _textOnly(messages);
    final config = AppConfig();
    String userModel = '';
    try {
      userModel = PrefsCache.instance.getString('kilo_model_v1') ?? '';
    } catch (_) {
      userModel = '';
    }
    final explicit = (model ?? userModel).trim();
    final envModel = config.kiloModel.trim();
    final candidates = <String>{};
    void addCandidate(String m) {
      if (m.isNotEmpty && !candidates.contains(m)) candidates.add(m);
    }

    if (explicit.isNotEmpty) {
      addCandidate(explicit);
    } else {
      addCandidate(defaultModel);
      addCandidate(envModel);
    }
    for (final fallback in fallbackModels) {
      addCandidate(fallback);
    }
    final baseUrl = config.kiloBaseUrl.trim();
    final uri = Uri.parse(baseUrl.isEmpty ? defaultBaseUrl : baseUrl);

    for (final candidate in candidates) {
      if (isCancelled?.call() == true) return;
      final candidateTimeout =
          candidate.contains('ultra') ||
              candidate.contains('550b') ||
              candidate.contains('nano-omni')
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
            'messages': textMessages,
            'temperature': 0.8,
            'max_tokens': 720,
            'top_p': 1,
            'reasoning': const {'enabled': false},
            'chat_template_kwargs': const {'enable_thinking': false},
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
