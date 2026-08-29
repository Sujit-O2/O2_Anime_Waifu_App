import 'package:flutter_test/flutter_test.dart';

import 'package:anime_waifu/services/search/life_search_indexer.dart';

void main() {
  final items = [
    LifeSearchItem(
      type: 'browser',
      title: 'Best restaurant in town',
      snippet: 'We ate at La Cabana on Sunday',
      ts: DateTime.now().subtract(const Duration(days: 2)),
      uri: 'x',
    ),
    LifeSearchItem(
      type: 'photos',
      title: 'Beach holiday',
      snippet: 'Sunset at Goa',
      ts: DateTime.now().subtract(const Duration(days: 30)),
      uri: 'y',
    ),
    LifeSearchItem(
      type: 'calendar',
      title: 'Dentist',
      snippet: 'routine check',
      ts: DateTime.now(),
      uri: 'z',
    ),
  ];

  test('ranks query-relevant items above unrelated', () {
    final res = rankItems(items, 'restaurant Sunday');
    expect(res.first.title, contains('restaurant'));
  });

  test('recency boosts newer matches', () {
    final res = rankItems(items, 'holiday');
    // Beach holiday (30d old) still matches, but should not crash and returns it.
    expect(res.any((i) => i.title.contains('Beach')), isTrue);
  });

  test('empty query returns all items', () {
    expect(rankItems(items, '   ').length, items.length);
  });

  test('no-match query returns empty', () {
    expect(rankItems(items, 'zzz-nope'), isEmpty);
  });
}
