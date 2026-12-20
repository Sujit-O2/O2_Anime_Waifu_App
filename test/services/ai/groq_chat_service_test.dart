import 'dart:convert';

import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/services/ai/groq_chat_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('AppConfig default provider', () {
    setUp(() {
      dotenv.clean();
      dotenv.testLoad(fileInput: '');
    });

    test('Groq is the default chat provider', () {
      final config = AppConfig();
      expect(config.aiProvider, 'groq');
      expect(config.preferGroqGateway, isTrue);
      expect(config.preferKiloGateway, isFalse);
    });

    test('AI_PROVIDER=kilo still opts back into Kilo-first', () {
      dotenv.testLoad(fileInput: 'AI_PROVIDER=kilo');
      final config = AppConfig();
      expect(config.preferKiloGateway, isTrue);
      expect(config.preferGroqGateway, isFalse);
    });
  });

  group('GroqChatService.postChatCompletion', () {
    setUp(() {
      dotenv.clean();
      dotenv.testLoad(fileInput: 'API_KEY=gsk_test_key_123');
    });

    test('Groq is tried first with bearer auth and Groq token field', () async {
      late http.Request seen;
      final client = MockClient((request) async {
        seen = request;
        return http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {'content': 'hello from groq'},
              },
            ],
          }),
          200,
        );
      });
      final service = GroqChatService.forTesting(client);

      final response = await service.postChatCompletion({
        'messages': [
          {'role': 'user', 'content': 'hi'},
        ],
        'temperature': 0.5,
        'max_tokens': 123,
      });

      expect(response.statusCode, 200);
      expect(seen.url.toString(), contains('api.groq.com'));
      expect(seen.headers['Authorization'], 'Bearer gsk_test_key_123');
      final body = jsonDecode(seen.body) as Map<String, dynamic>;
      expect(body['model'], isNotNull);
      expect(body['max_completion_tokens'], 123);
      expect(body.containsKey('max_tokens'), isFalse);
      expect(body.containsKey('stream'), isFalse);
    });

    test('missing messages returns 400 without a network call', () async {
      var called = false;
      final client = MockClient((request) async {
        called = true;
        return http.Response('{}', 200);
      });
      final service = GroqChatService.forTesting(client);

      final response = await service.postChatCompletion({'temperature': 0.5});

      expect(response.statusCode, 400);
      expect(called, isFalse);
    });
  });
}
