import 'dart:convert';

import 'package:anime_waifu/services/utilities_core/image_gen_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final originalClient = ImageGenService.client;
  tearDown(() => ImageGenService.client = originalClient);

  test('Novita provider submits prompt and downloads returned image', () async {
    final requests = <http.Request>[];
    ImageGenService.client = MockClient((request) async {
      requests.add(request);
      if (request.url.host == 'api.novita.ai') {
        expect(request.url.path, '/v3beta/flux-1-schnell');
        expect(request.headers['authorization'], 'Bearer test-key');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['prompt'], contains('anime art style'));
        return http.Response(
          jsonEncode({
            'images': [
              {'image_url': 'https://images.example.test/generated.png'},
            ],
          }),
          200,
        );
      }
      return http.Response.bytes(
        [0x89, 0x50, 0x4e, 0x47, 0, 0, 0, 0],
        200,
        headers: {'content-type': 'image/png'},
      );
    });

    final result = await ImageGenService.generateImage(
      'a girl under cherry blossoms',
      provider: ImageGenProvider.novita,
      apiKeyOverride: 'test-key',
    );

    expect(result, isNotNull);
    expect(result!.provider, ImageGenProvider.novita);
    expect(result.bytes.take(4), [0x89, 0x50, 0x4e, 0x47]);
    expect(requests, hasLength(2));
  });

  test('Stability provider sends multipart and accepts image bytes', () async {
    ImageGenService.client = MockClient((request) async {
      expect(request.url.path, '/v2beta/stable-image/generate/core');
      expect(request.headers['authorization'], 'Bearer test-key');
      expect(
        request.headers['content-type'],
        startsWith('multipart/form-data;'),
      );
      return http.Response.bytes(
        [0xff, 0xd8, 0xff, 0, 0],
        200,
        headers: {'content-type': 'image/jpeg'},
      );
    });

    final result = await ImageGenService.generateImage(
      'a neon city at night',
      provider: ImageGenProvider.stability,
      apiKeyOverride: 'test-key',
    );

    expect(result, isNotNull);
    expect(result!.provider, ImageGenProvider.stability);
    expect(result.url, isEmpty);
  });

  test(
    'fal provider submits, polls, and retrieves the generated image',
    () async {
      ImageGenService.client = MockClient((request) async {
        if (request.url.host == 'queue.fal.run' && request.method == 'POST') {
          expect(request.headers['authorization'], 'Key test-key');
          return http.Response(jsonEncode({'request_id': 'req-1'}), 200);
        }
        if (request.url.path.endsWith('/status')) {
          expect(request.headers['authorization'], 'Key test-key');
          return http.Response(jsonEncode({'status': 'COMPLETED'}), 200);
        }
        if (request.url.host == 'queue.fal.run') {
          expect(request.headers['authorization'], 'Key test-key');
          return http.Response(
            jsonEncode({
              'images': [
                {'url': 'https://images.example.test/fal.png'},
              ],
            }),
            200,
          );
        }
        return http.Response.bytes([0x89, 0x50, 0x4e, 0x47, 0, 0, 0, 0], 200);
      });

      final result = await ImageGenService.generateImage(
        'a moonlit anime garden',
        provider: ImageGenProvider.fal,
        apiKeyOverride: 'test-key',
      );

      expect(result, isNotNull);
      expect(result!.provider, ImageGenProvider.fal);
      expect(result.url, 'https://images.example.test/fal.png');
    },
  );

  test(
    'Replicate provider submits FLUX prediction and downloads image',
    () async {
      final requests = <http.Request>[];
      ImageGenService.client = MockClient((request) async {
        requests.add(request);
        if (request.url.host == 'api.replicate.com' &&
            request.method == 'POST') {
          expect(
            request.url.path,
            '/v1/models/black-forest-labs/flux-schnell/predictions',
          );
          expect(request.headers['authorization'], 'Bearer test-key');
          expect(request.headers['prefer'], 'wait');
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final input = body['input'] as Map<String, dynamic>;
          expect(input['prompt'], contains('anime art style'));
          return http.Response(
            jsonEncode({
              'id': 'pred-1',
              'status': 'succeeded',
              'output': ['https://replicate.delivery/generated.png'],
            }),
            200,
          );
        }
        if (request.url.host == 'replicate.delivery') {
          return http.Response.bytes(
            [0x89, 0x50, 0x4e, 0x47, 0, 0, 0, 0],
            200,
            headers: {'content-type': 'image/png'},
          );
        }
        return http.Response('unexpected', 404);
      });

      final result = await ImageGenService.generateImage(
        'a cyberpunk waifu portrait',
        provider: ImageGenProvider.replicate,
        // Simulates the comma-separated REPLICATE_API_KEY list in .env.
        apiKeyOverride: 'test-key,second-key',
      );

      expect(result, isNotNull);
      expect(result!.provider, ImageGenProvider.replicate);
      expect(result.url, 'https://replicate.delivery/generated.png');
      expect(requests, hasLength(2));
    },
  );

  test('provider error does not expose the API key', () async {
    ImageGenService.client = MockClient(
      (_) async => http.Response('invalid', 401),
    );

    await expectLater(
      ImageGenService.generateImage(
        'test prompt',
        provider: ImageGenProvider.novita,
        apiKeyOverride: 'secret-test-key',
      ),
      throwsA(
        isA<ImageGenException>().having(
          (error) => error.message,
          'message',
          isNot(contains('secret-test-key')),
        ),
      ),
    );
  });
}
