import 'dart:convert';

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/l10n/app_localizations.dart';
import 'package:anime_waifu/screens/media/watchlist_page.dart';
import 'package:anime_waifu/services/anime_media/watchlist_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart'
    show databaseFactoryOrNull, databaseFactorySqflitePlugin;

/// Freezes the transient state instead of sampling live time.
DateTime _fixedNow() => DateTime(2026, 10, 18, 12, 0);

/// The page fires `AppDB.instance.recordUsage(...)` (unawaited) on open, and
/// AppDB's first open hits the sqflite platform channel. On a headless test
/// host the plugin factory is never registered, so the global factory must be
/// wired to the plugin implementation by hand, and the plugin channel itself
/// gets a minimal protocol stub:
///   getDatabasesPath -> a path
///   openDatabase     -> an id
///   query            -> no rows (so PRAGMA user_version reads as 0 → onCreate)
///   execute/insert/… -> no-ops
/// Test files run in separate isolates, so installing the factory here does
/// not leak into other suites.
void _setUpSqfliteMock() {
  TestWidgetsFlutterBinding.ensureInitialized();
  databaseFactoryOrNull ??= databaseFactorySqflitePlugin;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('com.tekartik.sqflite'),
        (call) async {
          switch (call.method) {
            case 'getDatabasesPath':
              return '/tmp/watchlist_test_dbs';
            case 'openDatabase':
              return 1;
            case 'query':
              return <Map<String, Object?>>[];
            case 'rawInsert':
            case 'insert':
              return 1;
            default:
              return null;
          }
        },
      );
}

Future<void> _seed({
  List<WatchlistItem> anime = const [],
  List<WatchlistItem> manga = const [],
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'watchlist_anime': anime
        .map((i) => jsonEncode(i.toJson()))
        .toList(),
    'watchlist_manga': manga
        .map((i) => jsonEncode(i.toJson()))
        .toList(),
  });
  PrefsCache.reset();
  await PrefsCache.ensureInitialized();
}

Future<void> _pumpWatchlist(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppThemes.getDarkTheme(AppThemeMode.zeroTwo),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const WatchlistPage(),
    ),
  );
  // pumpAndSettle never settles (animated background looper); two pumps are
  // enough for the load future + fade-in to land.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  setUp(_setUpSqfliteMock);
  testWidgets('empty watchlist renders one honest empty state, not silence',
      (tester) async {
    await _seed();
    await _pumpWatchlist(tester);

    // The anime tab (active by default) shows the guidance, not a blank body.
    expect(
      find.text('No favorites yet'),
      findsOneWidget,
      reason: 'empty list must show the empty-state title',
    );
    expect(
      find.text('Tap ❤️ on any anime to save it here'),
      findsOneWidget,
      reason: 'empty list must show one-line guidance',
    );
    expect(
      find.byIcon(Icons.favorite_rounded),
      findsOneWidget,
      reason: 'empty state carries its icon',
    );
    // Header counters agree that nothing is stored.
    expect(find.text('0 anime • 0 manga'), findsOneWidget);
    // Loading state is gone: no spinner while the (empty) list is displayed.
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('filtered-to-nothing keep their own empty state, different copy',
      (tester) async {
    await _seed(
      anime: [
        WatchlistItem(
          id: 'frieren',
          title: 'Frieren: Beyond Journey\u2019s End',
          coverUrl: '',
          type: 'anime',
          addedAt: _fixedNow(),
        ),
      ],
    );
    await _pumpWatchlist(tester);

    // Non-empty first: the seeded title renders (empty-state title absent).
    expect(find.text('No favorites yet'), findsNothing);
    expect(find.text('Frieren: Beyond Journey\u2019s End'), findsOneWidget);

    // Search for something that matches nothing → the search-flavoured
    // empty state replaces the grid instead of leaving a blank scroll area.
    await tester.enterText(find.byType(TextField).first, 'zzz-no-match');
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('No matching anime'), findsOneWidget);
    expect(find.text('Tap ❤️ on any anime to save it here'), findsOneWidget);
  });
}
