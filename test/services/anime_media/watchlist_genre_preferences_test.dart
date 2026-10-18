import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/anime_media/watchlist_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.reset();
    await PrefsCache.ensureInitialized();
  });

  test('saved genres produce per-title preference weights', () {
    final preferences = WatchlistService.genrePreferences(<WatchlistItem>[
      WatchlistItem(
        id: '1',
        title: 'One',
        coverUrl: '',
        type: 'anime',
        genres: <String>['Romance', 'Romance', 'Drama'],
      ),
      WatchlistItem(
        id: '2',
        title: 'Two',
        coverUrl: '',
        type: 'manga',
        genres: <String>[' romance ', 'Action'],
      ),
    ]);

    expect(preferences, <String, int>{'romance': 2, 'drama': 1, 'action': 1});
  });

  test('genre ranking is stable and keeps untagged titles', () {
    final ranked = WatchlistService.rankByGenrePreferences<String>(
      items: <String>['untagged', 'drama', 'romance-a', 'romance-b'],
      genresOf: (title) => switch (title) {
        'drama' => <String>['Drama'],
        'romance-a' || 'romance-b' => <String>['Romance'],
        _ => const <String>[],
      },
      preferences: <String, int>{'romance': 2, 'drama': 1},
    );

    expect(ranked, <String>['romance-a', 'romance-b', 'drama', 'untagged']);
  });

  test(
    'legacy entries load without genre fields and updates enrich them',
    () async {
      final legacy = WatchlistItem.fromJson(<String, dynamic>{
        'id': 'old',
        'title': 'Old Favorite',
        'coverUrl': '',
        'type': 'anime',
      });
      expect(legacy.genres, isEmpty);

      await WatchlistService.addAnime(legacy);
      await WatchlistService.addAnime(
        WatchlistItem(
          id: 'old',
          title: 'Old Favorite',
          coverUrl: '',
          type: 'anime',
          genres: <String>['Romance'],
        ),
      );
      final items = await WatchlistService.getAnimeWatchlist();

      expect(items, hasLength(1));
      expect(items.single.genres, <String>['Romance']);
    },
  );
}
