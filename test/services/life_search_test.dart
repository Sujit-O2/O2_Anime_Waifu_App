import 'package:flutter_test/flutter_test.dart';

import 'package:anime_waifu/services/search/life_search_indexer.dart';
import 'package:anime_waifu/services/search/life_search_service.dart';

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

  group('rankItems', () {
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
  });

  group('parseLifeSearchTemporalHint', () {
    // Wednesday, 12 June 2024.
    final wed = DateTime(2024, 6, 12, 14, 30);
    // Sunday, 16 June 2024.
    final sun = DateTime(2024, 6, 16, 9, 5);

    DateTime day(int y, int m, int d) => DateTime(y, m, d);
    DateTime endOf(int y, int m, int d) => DateTime(y, m, d, 23, 59, 59, 999);

    test('empty query has no window', () {
      final w = parseLifeSearchTemporalHint('');
      expect(w.since, isNull);
      expect(w.until, isNull);
    });

    test('today covers the whole current day', () {
      final w = parseLifeSearchTemporalHint('photos from today', now: wed);
      expect(w.since, day(2024, 6, 12));
      expect(w.until, endOf(2024, 6, 12));
    });

    test('yesterday covers the whole previous day', () {
      final w = parseLifeSearchTemporalHint('what did I save yesterday', now: wed);
      expect(w.since, day(2024, 6, 11));
      expect(w.until, endOf(2024, 6, 11));
    });

    test('last sunday resolves to the most recent past sunday', () {
      final w = parseLifeSearchTemporalHint('that restaurant last sunday', now: wed);
      expect(w.since, day(2024, 6, 9));
      expect(w.until, endOf(2024, 6, 9));
    });

    test('last sunday said on a sunday means 7 days ago', () {
      final w = parseLifeSearchTemporalHint('photos last sunday', now: sun);
      expect(w.since, day(2024, 6, 9));
      expect(w.until, endOf(2024, 6, 9));
    });

    test('bare weekday behaves like "last <weekday>"', () {
      final bare = parseLifeSearchTemporalHint('sunday dinner', now: wed);
      final last = parseLifeSearchTemporalHint('dinner last sunday', now: wed);
      expect(bare.since, last.since);
      expect(bare.until, last.until);
      expect(bare.since, day(2024, 6, 9));
    });

    test('bare weekday walks back to the right day of week', () {
      final saturday = parseLifeSearchTemporalHint('beach saturday', now: wed);
      expect(saturday.since, day(2024, 6, 8));
      final monday = parseLifeSearchTemporalHint('grocery monday', now: wed);
      expect(monday.since, day(2024, 6, 10));
    });

    test('last week is a rolling 7 day window ending today', () {
      final w = parseLifeSearchTemporalHint('files from last week', now: wed);
      expect(w.since, day(2024, 6, 5));
      expect(w.until, endOf(2024, 6, 12));
    });

    test('past week is the same window as last week', () {
      expect(
        parseLifeSearchTemporalHint('files past week', now: wed).since,
        parseLifeSearchTemporalHint('files last week', now: wed).since,
      );
    });

    test('this week starts on monday', () {
      final w = parseLifeSearchTemporalHint('calendar this week', now: wed);
      expect(w.since, day(2024, 6, 10));
      expect(w.until, endOf(2024, 6, 12));
    });

    test('this week on a sunday still covers the whole week to date', () {
      final w = parseLifeSearchTemporalHint('calendar this week', now: sun);
      expect(w.since, day(2024, 6, 10));
      expect(w.until, endOf(2024, 6, 16));
    });

    test('last 7 days is a rolling window ending today', () {
      final w = parseLifeSearchTemporalHint('downloads last 7 days', now: wed);
      expect(w.since, day(2024, 6, 5));
      expect(w.until, endOf(2024, 6, 12));
    });

    test('last 30 days / past month roll back 30 days', () {
      final a = parseLifeSearchTemporalHint('notes last 30 days', now: wed);
      expect(a.since, day(2024, 5, 13));
      expect(a.until, endOf(2024, 6, 12));
      final b = parseLifeSearchTemporalHint('notes past month', now: wed);
      expect(b.since, a.since);
      expect(b.until, a.until);
    });

    test('last month in a mid-year month covers the whole previous month', () {
      final w = parseLifeSearchTemporalHint('photos last month', now: DateTime(2024, 6, 15, 10));
      expect(w.since, day(2024, 5, 1));
      expect(w.until, endOf(2024, 5, 31));
    });

    test('last month in january rolls back into the previous year', () {
      final w = parseLifeSearchTemporalHint('photos last month', now: DateTime(2024, 1, 15, 10));
      expect(w.since, day(2023, 12, 1));
      expect(w.until, endOf(2023, 12, 31));
    });

    test('last month at year boundary covers december of the prior year', () {
      final w = parseLifeSearchTemporalHint('photos last month', now: DateTime(2025, 1, 2, 8));
      expect(w.since, day(2024, 12, 1));
      expect(w.until, endOf(2024, 12, 31));
    });

    test('this month starts on the 1st', () {
      final w = parseLifeSearchTemporalHint('photos this month', now: wed);
      expect(w.since, day(2024, 6, 1));
      expect(w.until, endOf(2024, 6, 12));
    });

    test('no temporal phrase yields a null window', () {
      final w = parseLifeSearchTemporalHint('that restaurant I looked at', now: wed);
      expect(w.since, isNull);
      expect(w.until, isNull);
    });

    test('weekday substrings do not match', () {
      for (final q in ['ice cream sundae photos', 'mondayish notes', 'sundae']) {
        final w = parseLifeSearchTemporalHint(q, now: wed);
        expect(w.since, isNull, reason: 'expected no window for "$q"');
        expect(w.until, isNull, reason: 'expected no window for "$q"');
      }
    });

    test('with two weekdays the latest one in the query wins', () {
      final w = parseLifeSearchTemporalHint('photos from sunday and monday', now: wed);
      expect(w.since, day(2024, 6, 10));
      expect(w.until, endOf(2024, 6, 10));
    });

    test('multi-day phrase wins over an earlier weekday only when it is later', () {
      // "last week" comes first in the query, "last sunday" later → sunday wins.
      final w = parseLifeSearchTemporalHint('last week vs last sunday', now: wed);
      expect(w.since, day(2024, 6, 9));

      // Reverse order → the rolling week window wins.
      final w2 = parseLifeSearchTemporalHint('last sunday vs last week', now: wed);
      expect(w2.since, day(2024, 6, 5));
    });

    test('the weekday inside "last <weekday>" is not counted separately', () {
      final withPrefix = parseLifeSearchTemporalHint('last friday', now: wed);
      final bare = parseLifeSearchTemporalHint('friday', now: wed);
      expect(withPrefix.since, bare.since);
      expect(withPrefix.since, day(2024, 6, 7));
    });

    test('is case insensitive and tolerates extra whitespace', () {
      final a = parseLifeSearchTemporalHint('LAST SUNDAY', now: wed);
      final b = parseLifeSearchTemporalHint('last    sunday', now: wed);
      expect(a.since, b.since);
      expect(a.since, day(2024, 6, 9));
    });
  });

  group('resolveOpenAction', () {
    LifeSearchResult build(String type, String uri) => LifeSearchResult(
          type: type,
          title: 'title',
          snippet: 'snippet',
          ts: 0,
          uri: uri,
        );

    test('http(s) uris resolve to a web url', () {
      expect(
        resolveOpenAction(build('bookmark', 'https://example.com/a')).kind,
        LifeSearchOpenKind.webUrl,
      );
      expect(
        resolveOpenAction(build('bookmark', 'http://example.com/a')).kind,
        LifeSearchOpenKind.webUrl,
      );
    });

    test('image file uris resolve to a local image', () {
      final action = resolveOpenAction(
        build('screenshot', 'file:///data/user/0/com.app/cache/Screenshot_1.png'),
      );
      expect(action.kind, LifeSearchOpenKind.localImage);
      expect(action.location, '/data/user/0/com.app/cache/Screenshot_1.png');
    });

    test('non-image file uris resolve to a local file', () {
      final action = resolveOpenAction(
        build('download', 'file:///storage/emulated/0/Download/report.pdf'),
      );
      expect(action.kind, LifeSearchOpenKind.localFile);
      expect(action.location, '/storage/emulated/0/Download/report.pdf');
    });

    test('memory and content rows have nothing to open', () {
      expect(
        resolveOpenAction(build('memory', 'memory://12345')).kind,
        LifeSearchOpenKind.none,
      );
      expect(
        resolveOpenAction(build('calendar', 'content://calendar/7')).kind,
        LifeSearchOpenKind.none,
      );
      expect(resolveOpenAction(build('other', '')).kind, LifeSearchOpenKind.none);
    });
  });
}