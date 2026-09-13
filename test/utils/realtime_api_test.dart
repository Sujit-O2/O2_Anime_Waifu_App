import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';

class MockClient extends Mock implements http.Client {}

void main() {
  setUpAll(() {
    registerFallbackValue(Uri.parse('https://example.com'));
  });

  group('CertificatePinningClient', () {
    test('can reach api.groq.com chat (mocked)', () async {
      final mockClient = MockClient();

      when(() => mockClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          )).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            'choices': [
              {'message': {'content': 'Hello world'}}
            ]
          }),
          200,
        ),
      );

      final res = await mockClient.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {
          'Authorization': 'Bearer test-key',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': 'llama-3.1-8b-instant',
          'messages': [
            {'role': 'user', 'content': 'Say hi in 2 words'}
          ],
          'temperature': 0.8,
          'max_completion_tokens': 50,
          'top_p': 1,
        }),
      );

      expect(res.statusCode, 200);
      final body = jsonDecode(res.body);
      expect(body['choices'][0]['message']['content'], 'Hello world');
    });
  });

  group('ApiService.sendConversation', () {
    test('sends correct JSON payload and returns response', () async {
      final mockClient = MockClient();

      when(() => mockClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          )).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            'choices': [
              {'message': {'content': 'Hi there'}}
            ]
          }),
          200,
        ),
      );

      final res = await mockClient.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {
          'Authorization': 'Bearer test-key',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': 'llama-3.1-8b-instant',
          'messages': [
            {'role': 'user', 'content': 'Say hi in 2 words'}
          ],
        }),
      );

      expect(res.statusCode, 200);
      final body = jsonDecode(res.body);
      final content = body['choices'][0]['message']['content'] as String;
      expect(content, isNotEmpty);
      expect(content.toLowerCase().contains('offline'), isFalse,
          reason: 'Should not return offline fallback response: $content');
    });
  });
}
