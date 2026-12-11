import 'dart:async';
import 'dart:convert';

import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:http/http.dart' as http;

/// AI Horde text generation — free, crowdsourced, **no API key** (anonymous
/// `0000000000` key, lowest priority). Used only as a last-resort fallback
/// when Kilo/OpenRouter/Groq are unavailable: latency and the responding
/// worker/model vary, so replies can be slow or off-persona. Never primary.
class AiHordeService {
  AiHordeService._();

  static final AiHordeService instance = AiHordeService._();

  static const String _baseUrl = 'https://aihorde.net/api/v2';
  static const String _anonymousKey = '0000000000';

  final http.Client _client = CertificatePinningClient();

  Map<String, String> get _headers => const {
    'Content-Type': 'application/json',
    'apikey': _anonymousKey,
    'User-Agent': 'O2-Anime-Waifu-App/1.0',
  };

  Future<String?> complete(
    List<Map<String, dynamic>> messages, {
    Duration overallTimeout = const Duration(seconds: 30),
  }) async {
    if (messages.isEmpty) return null;
    final deadline = DateTime.now().add(overallTimeout);
    try {
      final prompt = _flatten(messages);
      if (prompt.trim().isEmpty) return null;

      final submit = await _client
          .post(
            Uri.parse('$_baseUrl/generate/text/async'),
            headers: _headers,
            body: jsonEncode({
              'prompt': prompt,
              'params': {'n': 1, 'max_new_tokens': 220, 'temperature': 0.8},
            }),
          )
          .timeout(const Duration(seconds: 10));
      if (submit.statusCode != 200 && submit.statusCode != 202) {
        if (kDebugMode) {
          AppLogger.warn('AiHorde', 'Submit returned ${submit.statusCode}');
        }
        return null;
      }
      final jobId = (jsonDecode(submit.body) as Map<String, dynamic>)['id']
          ?.toString();
      if (jobId == null || jobId.isEmpty) return null;

      while (DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(const Duration(seconds: 2));
        final status = await _client
            .get(
              Uri.parse('$_baseUrl/generate/text/status/$jobId'),
              headers: _headers,
            )
            .timeout(const Duration(seconds: 8));
        if (status.statusCode != 200) continue;
        final decoded = jsonDecode(status.body);
        if (decoded is! Map<String, dynamic>) continue;
        if (decoded['done'] == true) {
          final generations = decoded['generations'];
          if (generations is List && generations.isNotEmpty) {
            final first = generations.first;
            if (first is Map<String, dynamic>) {
              final text = (first['text'] ?? '').toString().trim();
              if (text.isNotEmpty) {
                AppLogger.info(
                  'AiHorde',
                  'Reply from ${first['model'] ?? 'unknown worker model'}',
                );
                return text;
              }
            }
          }
          return null;
        }
      }
      AppLogger.warn('AiHorde', 'Timed out waiting for worker reply');
      return null;
    } catch (error, stackTrace) {
      AppLogger.error('AiHorde', 'Request failed', error, stackTrace);
      return null;
    }
  }

  /// Joins chat messages into one completion prompt for worker models.
  String _flatten(List<Map<String, dynamic>> messages) {
    final buffer = StringBuffer();
    for (final message in messages) {
      final role = (message['role'] ?? 'user').toString();
      final content = message['content'];
      final text = content is List
          ? content
                .whereType<Map<String, dynamic>>()
                .where((part) => part['type'] == 'text')
                .map((part) => part['text']?.toString() ?? '')
                .join(' ')
          : content?.toString() ?? '';
      if (text.trim().isEmpty) continue;
      final label = switch (role) {
        'system' => 'System',
        'assistant' => 'Assistant',
        _ => 'User',
      };
      buffer.writeln('$label: ${text.trim()}');
    }
    buffer.write('Assistant:');
    return buffer.toString();
  }
}
