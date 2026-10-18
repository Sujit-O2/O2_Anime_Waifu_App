import 'dart:convert';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/anime_media/free_apis_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.reset();
    await PrefsCache.ensureInitialized();
  });

  test('genre discovery calls Jikan with ranked safe genre filters', () async {
    Uri? requestedUri;
    final client = MockClient((request) async {
      requestedUri = request.url;
      return http.Response(
        jsonEncode(<String, Object>{
          'data': <Object>[
            <String, Object>{
              'title': 'Example Romance',
              'score': 8.4,
              'synopsis': 'A sample.',
              'images': <String, Object>{
                'jpg': <String, String>{
                  'image_url': 'https://cdn.example.test/cover.jpg',
                },
              },
              'episodes': 12,
              'status': 'Finished Airing',
              'genres': <Object>[
                <String, Object>{'name': 'Romance'},
              ],
            },
          ],
        }),
        200,
        headers: <String, String>{'content-type': 'application/json'},
      );
    });
    final service = FreeApisService.forTest(client);

    final results = await service.getAnimeByGenres(<int>[22, 1, 22], limit: 5);

    expect(requestedUri?.path, '/v4/anime');
    expect(requestedUri?.queryParameters['genres'], '1,22');
    expect(requestedUri?.queryParameters['order_by'], 'score');
    expect(requestedUri?.queryParameters['sort'], 'desc');
    expect(requestedUri?.queryParameters['limit'], '5');
    expect(requestedUri?.queryParameters['sfw'], 'true');
    expect(results.single['title'], 'Example Romance');
    expect(results.single['genres'], <String>['Romance']);
    client.close();
  });

  test('unsupported genre ids are ignored', () async {
    final client = MockClient((_) async => http.Response('{}', 200));
    final service = FreeApisService.forTest(client);

    // No supported filters falls back to the normal top list. The result is
    // provided from the service's offline catalog when no external response
    // is configured by the test client.
    final results = await service.getAnimeByGenres(<int>[-1, 999]);

    expect(results, isNotEmpty);
    client.close();
  });
}
