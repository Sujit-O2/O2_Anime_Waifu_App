import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/models/manga_models.dart';
import 'package:anime_waifu/screens/media/manga_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// No cover url on purpose: the page then renders its placeholder and the test
/// never touches the network.
const MangaItem _manga = MangaItem(
  id: 'berserk',
  title: 'Berserk',
  description: 'Guts and the Band of the Hawk.',
  status: 'ongoing',
  contentRating: 'safe',
  year: 1989,
  tags: <String>['dark fantasy', 'seinen', 'mercenary'],
  availableLanguages: <String>['en'],
);

Future<void> _pumpDetail(WidgetTester tester, ThemeData theme) async {
  await tester.pumpWidget(
    MaterialApp(theme: theme, home: const MangaDetailPage(manga: _manga)),
  );
  // Chapters come from the network, which fails in tests and resolves to an
  // empty list; a couple of pumps is enough for that future to settle.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  tearDown(PrefsCache.reset);

  for (final entry in <(String, bool)>[('dark', true), ('light', false)]) {
    final (name, dark) = entry;

    testWidgets('meta stats are labelled for screen readers ($name)',
        (WidgetTester tester) async {
      final theme = dark
          ? AppThemes.getDarkTheme(AppThemeMode.zeroTwo)
          : AppThemes.getLightTheme(AppThemeMode.zeroTwo);
      SharedPreferences.setMockInitialValues(<String, Object>{});
      PrefsCache.reset();
      await PrefsCache.ensureInitialized();

      await _pumpDetail(tester, theme);

      // S16: each stat is one "label: value" node instead of a bare icon plus
      // a bare number.
      expect(find.bySemanticsLabel('Chapters: 0'), findsOneWidget);
      expect(find.bySemanticsLabel('Status: Ongoing'), findsOneWidget);
      expect(find.bySemanticsLabel('Rating: SAFE'), findsOneWidget);

      // The icon + number are not announced separately.
      expect(
        find.bySemanticsLabel('Chapters'),
        findsNothing,
        reason: 'the raw label alone must not be its own node',
      );

      // S13: the symbol-stripped status is what the stat shows (no "●").
      expect(find.text('Ongoing'), findsOneWidget);
      expect(find.text('● Ongoing'), findsOneWidget);
    });
  }

  testWidgets('tags render inside a pinned sliver header',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.reset();
    await PrefsCache.ensureInitialized();

    await _pumpDetail(tester, AppThemes.getDarkTheme(AppThemeMode.zeroTwo));

    // S15: the tag strip is a SliverPersistentHeader (min == max extent), so it
    // pins under the app bar instead of scrolling away.
    expect(find.text('dark fantasy'), findsOneWidget);
    expect(find.text('seinen'), findsOneWidget);

    // SliverAppBar builds its own SliverPersistentHeader, so pick the tag one
    // by its private delegate type.
    final headers = tester
        .widgetList<SliverPersistentHeader>(find.byType(SliverPersistentHeader))
        .where((header) =>
            header.delegate.runtimeType.toString().contains('TagsHeaderDelegate'))
        .toList();
    expect(headers, hasLength(1));
    expect(headers.single.pinned, isTrue);
    expect(headers.single.delegate.minExtent, greaterThan(0));
    expect(headers.single.delegate.minExtent, headers.single.delegate.maxExtent);
  });

  testWidgets('renders and toggles with an uninitialised PrefsCache',
      (WidgetTester tester) async {
    // S12: no `ensureInitialized()` and no mocked platform channel, so
    // `PrefsCache.instance` throws and `ensureInitialized()` fails too. The
    // page must degrade to in-memory defaults instead of crashing.
    PrefsCache.reset();
    await _pumpDetail(tester, AppThemes.getDarkTheme(AppThemeMode.zeroTwo));

    expect(find.text('Berserk'), findsOneWidget);
    expect(find.byIcon(Icons.bookmark_outline_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.bookmark_outline_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byIcon(Icons.bookmark_rounded), findsOneWidget);
    expect(find.textContaining('Added to Reading List'), findsOneWidget);
  });

  testWidgets('reading list membership is read back from prefs',
      (WidgetTester tester) async {
    // S12: when prefs *are* available the page keeps using them.
    SharedPreferences.setMockInitialValues(<String, Object>{
      'manga_reading_list_v1': <String>['berserk'],
    });
    PrefsCache.reset();
    await PrefsCache.ensureInitialized();

    await _pumpDetail(tester, AppThemes.getDarkTheme(AppThemeMode.zeroTwo));

    expect(find.byIcon(Icons.bookmark_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.bookmark_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byIcon(Icons.bookmark_outline_rounded), findsOneWidget);
    expect(
      PrefsCache.instance.getStringList('manga_reading_list_v1'),
      isEmpty,
    );
  });
}
