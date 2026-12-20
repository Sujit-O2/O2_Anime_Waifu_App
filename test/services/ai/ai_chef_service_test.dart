import 'dart:convert';


import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:anime_waifu/services/ai/ai_chef_service.dart';

void main() {
  group('AiChefRequest.toGroqBody', () {
    test('serializes model/messages/temperature', () {
      const req = AiChefRequest(
        ingredients: 'chicken, rice',
        cuisine: 'Thai',
        diet: 'Vegan',
        servings: 4,
      );
      final body = req.toGroqBody();
      expect(body['model'], isNotNull);
      expect(body['max_completion_tokens'], 1500);
      expect(body['temperature'], 0.6);
      final messages = body['messages'] as List;
      expect(messages.length, 2);
      expect((messages[0] as Map)['role'], 'system');
      final user = (messages[1] as Map)['content'] as String;
      expect(user, contains('Thai'));
      expect(user, contains('Vegan'));
      expect(user, contains('4 servings'));
      expect(user, contains('chicken, rice'));
    });
  });

  group('ChefRecipeResponse.parse', () {
    test('plain markdown passes through', () {
      const md = '# Pasta\n\n1. Boil water\n2. Cook\n';
      final r = ChefRecipeResponse.parse(md);
      expect(r.recipe, contains('Pasta'));
    });

    test('whole-payload code fence is stripped', () {
      const md = '```markdown\n# Soup\nsteps\n```';
      final r = ChefRecipeResponse.parse(md);
      expect(r.recipe, contains('Soup'));
      expect(r.recipe, isNot(contains('```')));
    });

    test('JSON inside a code fence is parsed', () {
      const md = '```json\n{"recipe": "# Curry\\n1. Mix", "title": "Curry"}\n```';
      final r = ChefRecipeResponse.parse(md);
      expect(r.recipe, contains('Curry'));
      expect(r.title, 'Curry');
    });

    test('prefixed text with embedded JSON object', () {
      const md = 'Sure! Here is your recipe:\n{"recipe": "# Fried Rice"}';
      final r = ChefRecipeResponse.parse(md);
      expect(r.recipe, contains('Fried Rice'));
    });

    test('missing fields fall back to markdown text', () {
      final r = ChefRecipeResponse.parse('{"foo": 1}');
      expect(r.recipe, contains('foo'));
    });

    test('wrong types are coerced', () {
      const md = '{"recipe": 42, "title": 7}';
      final r = ChefRecipeResponse.parse(md);
      expect(r.recipe, '42');
      expect(r.title, '7');
    });

    test('empty content throws', () {
      expect(() => ChefRecipeResponse.parse('   '), throwsA(isA<AiChefException>()));
    });

    test('decodeAiOutput catches FormatException and returns fallback map', () {
      final res = ChefRecipeResponse.decodeAiOutput('{invalid json');
      expect(res, equals({'error': true}));
    });

    test('decodeAiOutput returns parsed map on valid json', () {
      final res = ChefRecipeResponse.decodeAiOutput('{"recipe": "Pancakes"}');
      expect(res['recipe'], 'Pancakes');
      expect(res['error'], isNull);
    });

    test('AiChefService.decodeAiOutput delegates to ChefRecipeResponse', () {
      final res = AiChefService.decodeAiOutput('{not-json');
      expect(res, equals({'error': true}));
    });
  });

  group('ChefRecipeResponse.parseGroqContent', () {
    test('valid envelope extracts content', () {
      final body = jsonEncode({
        'choices': [
          {'message': {'content': '# Tacos'}}
        ],
      });
      expect(ChefRecipeResponse.parseGroqContent(body), '# Tacos');
    });

    test('missing choices returns null', () {
      expect(ChefRecipeResponse.parseGroqContent('{"foo": 1}'), isNull);
    });

    test('wrong types return null', () {
      final body = jsonEncode({
        'choices': [
          {'message': {'content': 123}}
        ],
      });
      expect(ChefRecipeResponse.parseGroqContent(body), isNull);
    });

    test('invalid JSON returns null', () {
      expect(ChefRecipeResponse.parseGroqContent('not json'), isNull);
    });
  });

  group('AiChefService.parseRetryAfter', () {
    test('parses seconds', () {
      expect(
        AiChefService.parseRetryAfter({'Retry-After': '30'}),
        30,
      );
    });

    test('case-insensitive header name', () {
      expect(
        AiChefService.parseRetryAfter({'retry-after': '5'}),
        5,
      );
    });

    test('garbage returns null', () {
      expect(AiChefService.parseRetryAfter({'retry-after': 'abc'}), isNull);
      expect(AiChefService.parseRetryAfter({}), isNull);
    });
  });

  group('validateIngredients', () {
    test('empty and whitespace rejected', () {
      expect(AiChefService.validateIngredients(''), isNotNull);
      expect(AiChefService.validateIngredients('   '), isNotNull);
    });

    test('punctuation-only rejected', () {
      expect(AiChefService.validateIngredients('!!!???,.,;'), isNotNull);
      expect(AiChefService.validateIngredients('🍕🍕🍕'), isNotNull);
    });

    test('too long rejected', () {
      expect(
        AiChefService.validateIngredients('a' * 501),
        isNotNull,
      );
    });

    test('real ingredients accepted', () {
      expect(AiChefService.validateIngredients('chicken, rice'), isNull);
      expect(AiChefService.validateIngredients('卵、豆腐'), isNull);
    });
  });

  group('generateRecipe HTTP handling', () {
    AiChefRequest req() => const AiChefRequest(ingredients: 'eggs, spinach');

    test('429 → rate limited with retryAfterSeconds', () async {
      final client = MockClient((request) async => http.Response(
            '{}',
            429,
            headers: {'retry-after': '12'},
          ));
      final service = AiChefService(client: client);
      await expectLater(
        service.generateRecipe(req(), apiKey: 'k'),
        throwsA(
          isA<AiChefException>()
              .having((e) => e.isRateLimited, 'isRateLimited', true)
              .having((e) => e.retryAfterSeconds, 'retryAfterSeconds', 12),
        ),
      );
    });

    test('5xx → retryable', () async {
      final client = MockClient((request) async => http.Response('err', 502));
      final service = AiChefService(client: client);
      await expectLater(
        service.generateRecipe(req(), apiKey: 'k'),
        throwsA(
          isA<AiChefException>()
              .having((e) => e.isRetryable, 'isRetryable', true),
        ),
      );
    });

    test('401 → non-retryable key error', () async {
      final client = MockClient((request) async => http.Response('err', 401));
      final service = AiChefService(client: client);
      await expectLater(
        service.generateRecipe(req(), apiKey: 'k'),
        throwsA(
          isA<AiChefException>()
              .having((e) => e.isRetryable, 'isRetryable', false)
              .having((e) => e.message, 'message', contains('API key')),
        ),
      );
    });

    test('blank API key still reaches anonymous Kilo fallback endpoint', () async {
      var called = false;
      final client = MockClient((request) async {
        called = true;
        return http.Response('{}', 200);
      });
      final service = AiChefService(client: client);
      await expectLater(
        service.generateRecipe(req(), apiKey: '  '),
        throwsA(isA<AiChefException>()),
      );
      expect(called, isTrue);
    });

    test('cancelled before request → cancelled exception', () async {
      final token = ChefCancelToken()..cancel();
      final client = MockClient((request) async => http.Response('{}', 200));
      final service = AiChefService(client: client);
      await expectLater(
        service.generateRecipe(req(), apiKey: 'k', cancelToken: token),
        throwsA(isA<AiChefException>().having((e) => e.isCancelled, 'isCancelled', true)),
      );
    });

    test('cancelled during response → cancelled, no recipe returned', () async {
      final token = ChefCancelToken();
      final client = MockClient((request) async {
        token.cancel();
        return http.Response(
          jsonEncode({
            'choices': [
              {'message': {'content': '# Nope'}}
            ],
          }),
          200,
        );
      });
      final service = AiChefService(client: client);
      await expectLater(
        service.generateRecipe(req(), apiKey: 'k', cancelToken: token),
        throwsA(isA<AiChefException>().having((e) => e.isCancelled, 'isCancelled', true)),
      );
    });

    test('successful response → recipe parsed and returned', () async {
      final client = MockClient((request) async => http.Response(
            jsonEncode({
              'choices': [
                {'message': {'content': '```json\n{"recipe": "# Eggs Benedict"}\n```'}}
              ],
            }),
            200,
          ));
      final service = AiChefService(client: client);
      final recipe = await service.generateRecipe(req(), apiKey: 'k');
      expect(recipe, contains('Eggs Benedict'));
    });

    test('timeout → friendly timeout message', () async {
      final client = MockClient((request) async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        return http.Response('{}', 200);
      });
      final service = AiChefService(client: client);
      await expectLater(
        service.generateRecipe(req(), apiKey: 'k',
            timeout: const Duration(milliseconds: 10)),
        throwsA(
          isA<AiChefException>()
              .having((e) => e.message, 'message', contains('timed out')),
        ),
      );
    });
  });
}
