import 'dart:convert';

import 'package:anime_waifu/services/anime_media/recommendation_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('jaccardSimilarity', () {
    test('identical sets score 1', () {
      expect(
        jaccardSimilarity(['Action', 'Romance'], ['romance', 'action']),
        1.0,
      );
    });

    test('disjoint and empty sets score 0, never NaN', () {
      expect(jaccardSimilarity(['Action'], ['Comedy']), 0);
      expect(jaccardSimilarity([], ['Action']), 0);
      expect(jaccardSimilarity([], []), 0);
    });

    test('partial overlap is between 0 and 1', () {
      final score = jaccardSimilarity(['Action', 'Drama'], ['Action', 'Comedy']);
      expect(score, greaterThan(0));
      expect(score, lessThan(1));
    });
  });

  group('rankRecommendations', () {
    const favorites = [
      AnimeProfile(id: 1, title: 'Fav A', genres: ['Action', 'Romance']),
      AnimeProfile(id: 2, title: 'Fav B', genres: ['Action', 'Drama']),
    ];

    test('excludes favorites and ranks genre-overlapping candidate first', () {
      final candidates = [
        const RecommendationCandidate(
          profile: AnimeProfile(id: 1, title: 'Fav A', genres: ['Action']),
        ),
        const RecommendationCandidate(
          profile: AnimeProfile(
            id: 3,
            title: 'Close Match',
            genres: ['Action', 'Romance', 'Drama'],
            averageScore: 80,
            popularity: 5000,
          ),
          sourceFavoriteIds: {1, 2},
        ),
        const RecommendationCandidate(
          profile: AnimeProfile(
            id: 4,
            title: 'Far Match',
            genres: ['Sports'],
            averageScore: 90,
            popularity: 9000,
          ),
          sourceFavoriteIds: {1},
        ),
      ];

      final ranked = rankRecommendations(
        candidates: candidates,
        favorites: favorites,
      );

      expect(ranked.map((r) => r.candidate.profile.id), [3, 4]);
      expect(ranked.first.sharedGenres, containsAll(['action', 'romance']));
      expect(ranked.first.commentary, contains('Zero Two'));
      expect(ranked.first.score, inInclusiveRange(0.0, 1.0));
    });

    test('empty favorites produce zero scores but no crash', () {
      final ranked = rankRecommendations(
        candidates: const [
          RecommendationCandidate(
            profile: AnimeProfile(id: 9, title: 'Solo', genres: ['Action']),
          ),
        ],
        favorites: const [],
      );
      expect(ranked.single.score, 0);
    });
  });

  group('buildZeroTwoCommentary', () {
    test('mentions shared genres and the title', () {
      final text = buildZeroTwoCommentary(
        title: 'Darling Test',
        sharedGenres: ['Romance', 'Action'],
        sharedTags: const [],
        sourceCount: 3,
      );
      expect(text, contains('Darling Test'));
      expect(text, contains('Romance'));
      expect(text, contains('3'));
    });
  });

  group('RecommendationEngine network parsing', () {
    test('searchAnime parses AniList media results', () async {
      final client = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'data': {
              'Page': {
                'media': [
                  {
                    'id': 42,
                    'title': {'romaji': 'Test', 'english': 'Test EN'},
                    'description': '<p>Desc</p>',
                    'coverImage': {'large': 'https://x.test/a.jpg'},
                    'genres': ['Action'],
                    'tags': [
                      {'name': 'mecha'}
                    ],
                    'averageScore': 77,
                    'popularity': 1234,
                  },
                ],
              },
            },
          }),
          200,
        );
      });
      final engine = RecommendationEngine(client: client);
      final results = await engine.searchAnime('Test');
      expect(results.single.id, 42);
      expect(results.single.title, 'Test EN');
      expect(results.single.tags, ['mecha']);
      client.close();
    });

    test('fetchRecommendationsFor parses recommendation media', () async {
      final client = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'data': {
              'Media': {
                'recommendations': [
                  {
                    'media': {
                      'id': 7,
                      'title': {'english': 'Rec Title'},
                      'genres': ['Romance'],
                      'tags': <Object>[],
                    },
                  },
                ],
              },
            },
          }),
          200,
        );
      });
      final engine = RecommendationEngine(client: client);
      final recs = await engine.fetchRecommendationsFor(1);
      expect(recs.single.profile.title, 'Rec Title');
      client.close();
    });
  });
}
