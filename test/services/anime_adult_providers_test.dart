import 'dart:convert';

import 'package:anime_waifu/services/anime_providers/hanime_provider.dart';
import 'package:anime_waifu/services/anime_providers/hentai_heaven_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'Hentai Heaven catalog, episodes, and stream headers are mapped',
    () async {
      final provider = HentaiHeavenProvider(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/search')) {
            return http.Response(
              jsonEncode({
                'results': [
                  {
                    'id': 'sample',
                    'title': 'Sample',
                    'posterUrl': 'https://img.example/poster.jpg',
                  },
                ],
              }),
              200,
            );
          }
          if (request.url.path.endsWith('/episodes')) {
            return http.Response(
              jsonEncode({
                'episodes': [
                  {'number': 2, 'title': 'Part 2'},
                ],
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'streams': [
                {
                  'url': 'https://stream.example/video.m3u8',
                  'type': 'hls',
                  'label': '720p',
                  'headers': {'Referer': 'https://hentaihaven.com/'},
                },
              ],
            }),
            200,
          );
        }),
      );

      final catalog = await provider.searchAnime('sample');
      expect(catalog.single.id, 'hh:sample');
      expect(catalog.single.coverUrl, 'https://img.example/poster.jpg');
      final episodes = await provider.getEpisodes(catalog.single.id);
      expect(episodes.single.id, 'hh:sample:2');
      final sources = await provider.getVideoSources(episodes.single.id);
      expect(sources.single.url, 'https://stream.example/video.m3u8');
      expect(sources.single.isM3U8, isTrue);
      expect(sources.single.headers?['Referer'], 'https://hentaihaven.com/');
    },
  );

  test(
    'Hanime maps catalog and playback payloads and tolerates upstream errors',
    () async {
      final provider = HanimeProvider(
        client: MockClient((request) async {
          if (request.url.path == '/search') {
            return http.Response(
              jsonEncode({
                'data': [
                  {
                    'id': 'abc',
                    'name': 'Example',
                    'cover_url': 'https://img.example/a.jpg',
                  },
                ],
              }),
              200,
            );
          }
          if (request.url.path.startsWith('/getVideo/')) {
            return http.Response(
              jsonEncode({
                'streams': [
                  {
                    'url': 'https://stream.example/hanime.mp4',
                    'quality': '1080p',
                  },
                ],
              }),
              200,
            );
          }
          return http.Response('upstream unavailable', 503);
        }),
      );

      final catalog = await provider.searchAnime('Example');
      expect(catalog.single.id, 'hanime:abc');
      expect(catalog.single.title, 'Example');
      final sources = await provider.getVideoSources('hanime:abc');
      expect(sources.single.url, 'https://stream.example/hanime.mp4');
      expect(await provider.getTrending(), isEmpty);
    },
  );
}
