import 'package:anime_waifu/services/anime_media/manga_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Manga and Manhwa have at least 20 providers with ZERO overlap', () {
    final mangaSources = kCategorySources[MangaCategory.manga]!;
    final manhwaSources = kCategorySources[MangaCategory.manhwa]!;

    expect(mangaSources.length, greaterThanOrEqualTo(20));
    expect(manhwaSources.length, greaterThanOrEqualTo(20));

    final overlap = mangaSources.toSet().intersection(manhwaSources.toSet());
    expect(overlap, isEmpty, reason: 'Manga and Manhwa sources must not overlap!');
  });

  test('All sources have valid display names', () {
    final allSources = {
      ...kCategorySources[MangaCategory.manga]!,
      ...kCategorySources[MangaCategory.manhwa]!,
    };

    for (final src in allSources) {
      final name = MangaService.sourceDisplayName(src);
      expect(name, isNotEmpty);
      expect(name.contains('Unknown'), isFalse);
    }
  });
}
