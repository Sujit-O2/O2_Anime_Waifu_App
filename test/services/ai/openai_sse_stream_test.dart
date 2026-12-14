import 'dart:async';
import 'dart:convert';

import 'package:anime_waifu/services/ai/openai_sse_stream.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

class _FakeStreamingClient extends http.BaseClient {
  _FakeStreamingClient(this._handler);

  final Future<http.StreamedResponse> Function(http.BaseRequest request) _handler;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      _handler(request);
}

void main() {
  group('OpenAiSseStream', () {
    test('yields SSE delta content chunks incrementally in order', () async {
      final controller = StreamController<List<int>>();
      final client = _FakeStreamingClient((request) async {
        expect(jsonDecode((request as http.Request).body)['stream'], isTrue);
        return http.StreamedResponse(
          controller.stream,
          200,
          headers: const {'content-type': 'text/event-stream'},
        );
      });

      final chunks = <String>[];
      final done = OpenAiSseStream.streamChat(
        client: client,
        uri: Uri.parse('https://example.com/v1/chat/completions'),
        headers: const {'Content-Type': 'application/json'},
        payload: const {'model': 'test-model'},
      ).forEach(chunks.add);

      controller.add(utf8.encode(': keepalive\n\n'));
      controller.add(
        utf8.encode('data: {"choices":[{"delta":{"content":"Hello "}}]}\n\n'),
      );
      await pumpEventQueue();
      expect(chunks, <String>['Hello ']);

      controller.add(
        utf8.encode('data: {"choices":[{"delta":{"content":"darling!"}}]}\n'),
      );
      controller.add(utf8.encode('data: [DONE]\n\n'));
      await controller.close();
      await done;

      expect(chunks, <String>['Hello ', 'darling!']);
    });

    test('falls back to JSON payload when server omits SSE stream', () async {
      final client = _FakeStreamingClient((_) async {
        final body = jsonEncode({
          'choices': [
            {
              'message': {'content': 'Full JSON reply.'},
            },
          ],
        });
        return http.StreamedResponse(
          Stream.value(utf8.encode(body)),
          200,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final chunks = await OpenAiSseStream.streamChat(
        client: client,
        uri: Uri.parse('https://example.com/v1/chat/completions'),
        headers: const {'Content-Type': 'application/json'},
        payload: const {'model': 'test-model'},
      ).toList();

      expect(chunks, <String>['Full JSON reply.']);
    });

    test('stops emitting when cancelled', () async {
      var cancelled = false;
      final controller = StreamController<List<int>>();
      final client = _FakeStreamingClient((_) async {
        return http.StreamedResponse(
          controller.stream,
          200,
          headers: const {'content-type': 'text/event-stream'},
        );
      });

      final chunks = <String>[];
      final subFuture = OpenAiSseStream.streamChat(
        client: client,
        uri: Uri.parse('https://example.com/v1/chat/completions'),
        headers: const {'Content-Type': 'application/json'},
        payload: const {'model': 'test-model'},
        isCancelled: () => cancelled,
      ).forEach((chunk) {
        chunks.add(chunk);
        cancelled = true;
      });

      controller.add(
        utf8.encode('data: {"choices":[{"delta":{"content":"First."}}]}\n'),
      );
      controller.add(
        utf8.encode('data: {"choices":[{"delta":{"content":"Second."}}]}\n'),
      );
      await controller.close();
      await subFuture;

      expect(chunks, <String>['First.']);
    });

    test('throws OpenAiSseHttpException on non-200 HTTP status', () async {
      final client = _FakeStreamingClient((_) async {
        return http.StreamedResponse(
          Stream.value(utf8.encode('rate limit')),
          429,
          headers: const {'retry-after': '5'},
        );
      });

      await expectLater(
        OpenAiSseStream.streamChat(
          client: client,
          uri: Uri.parse('https://example.com/v1/chat/completions'),
          headers: const {'Content-Type': 'application/json'},
          payload: const {'model': 'test-model'},
        ).toList(),
        throwsA(
          isA<OpenAiSseHttpException>().having((e) => e.statusCode, 'status', 429),
        ),
      );
    });
  });
}
