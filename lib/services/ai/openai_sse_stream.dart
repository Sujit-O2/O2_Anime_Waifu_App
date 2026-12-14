import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Thrown when an SSE chat endpoint responds with a non-200 HTTP status.
class OpenAiSseHttpException implements Exception {
  OpenAiSseHttpException({
    required this.statusCode,
    required this.body,
    required this.headers,
  });

  final int statusCode;
  final String body;
  final Map<String, String> headers;

  @override
  String toString() => 'OpenAiSseHttpException($statusCode)';
}

/// Shared OpenAI-compatible Server-Sent Events (SSE) chat completion streamer.
///
/// Reused by Groq, Kilo Gateway, and OpenRouter streaming clients so chunk
/// decoding, JSON fallback, cancellation, and timeouts live in one place.
class OpenAiSseStream {
  const OpenAiSseStream._();

  static Stream<String> streamChat({
    required http.Client client,
    required Uri uri,
    required Map<String, String> headers,
    required Map<String, dynamic> payload,
    Duration connectTimeout = const Duration(seconds: 20),
    Duration chunkIdleTimeout = const Duration(seconds: 25),
    bool Function()? isCancelled,
  }) async* {
    if (isCancelled?.call() == true) return;

    final streamPayload = <String, dynamic>{...payload, 'stream': true};
    final request = http.Request('POST', uri)
      ..headers.addAll(headers)
      ..body = jsonEncode(streamPayload);

    final streamed = await client.send(request).timeout(connectTimeout);

    if (streamed.statusCode != 200) {
      final errBody = await streamed.stream
          .bytesToString()
          .timeout(const Duration(seconds: 5), onTimeout: () => '');
      throw OpenAiSseHttpException(
        statusCode: streamed.statusCode,
        body: errBody,
        headers: streamed.headers,
      );
    }

    final contentType = (streamed.headers['content-type'] ?? '').toLowerCase();
    // Some gateways return plain application/json even when stream=true.
    if (contentType.contains('application/json')) {
      final body = await streamed.stream.bytesToString().timeout(connectTimeout);
      final single = _extractMessageContent(body);
      if (single.isNotEmpty) yield single;
      return;
    }

    final lines = streamed.stream
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .timeout(chunkIdleTimeout);

    await for (final line in lines) {
      if (isCancelled?.call() == true) break;
      final trimmed = line.trim();
      if (trimmed.isEmpty || trimmed.startsWith(':')) continue;
      if (!trimmed.startsWith('data:')) continue;

      final data = trimmed.substring(5).trim();
      if (data.isEmpty) continue;
      if (data == '[DONE]') break;

      final delta = _extractDeltaContent(data);
      if (delta.isNotEmpty) {
        yield delta;
      }
    }
  }

  static String _extractDeltaContent(String jsonPayload) {
    try {
      final decoded = jsonDecode(jsonPayload);
      if (decoded is! Map<String, dynamic>) return '';
      final choices = decoded['choices'];
      if (choices is! List || choices.isEmpty) return '';
      final first = choices.first;
      if (first is! Map<String, dynamic>) return '';

      final delta = first['delta'];
      if (delta is Map<String, dynamic>) {
        final content = delta['content'];
        if (content is String) return content;
      }

      final message = first['message'];
      if (message is Map<String, dynamic>) {
        final content = message['content'];
        if (content is String) return content;
      }
      return '';
    } on FormatException {
      return '';
    }
  }

  static String _extractMessageContent(String jsonPayload) {
    try {
      final decoded = jsonDecode(jsonPayload);
      if (decoded is! Map<String, dynamic>) return '';
      final choices = decoded['choices'];
      if (choices is! List || choices.isEmpty) return '';
      final first = choices.first;
      if (first is! Map<String, dynamic>) return '';
      final message = first['message'];
      if (message is! Map<String, dynamic>) return '';
      return (message['content'] ?? '').toString();
    } on FormatException {
      return '';
    }
  }
}
