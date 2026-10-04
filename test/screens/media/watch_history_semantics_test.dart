import 'dart:convert';

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/screens/media/watch_history_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One Piece — 10m 48s of a 24m episode = 45% watched.
const int _onePieceDurationMs = 24 * 60 * 1000;
const int _onePiecePositionMs = 648000;

Map<String, Object?> _entry({
  required String animeId,
  required String title,
  required int episode,
  required int positionMs,
  required int durationMs,
  int minutesAgo = 10,
}) {
  return <String, Object?>{
    'animeId': animeId,
    'animeTitle': title,
    'animeCoverUrl': '',
    'episodeId': '$animeId-$episode',
    'episodeNumber': episode,
    'positionMs': positionMs,
    'durationMs': durationMs,
    'watchedAt': DateTime.now()
        .subtract(Duration(minutes: minutesAgo))
        .toIso8601String(),
  };
}

/// Seeds shared preferences, which is all `WatchHistoryService` needs, so the
/// page can be pumped without any plugin channel.
Future<void> _seedHistory() async {
  final entries = <Map<String, Object?>>[
    _entry(
      animeId: 'one-piece',
      title: 'One Piece',
      episode: 512,
      positionMs: _onePiecePositionMs,
      durationMs: _onePieceDurationMs,
    ),
    _entry(
      animeId: 'bleach',
      title: 'Bleach: Sennen Kessen-hen',
      episode: 366,
      // Finished (>90%) so it only shows up in the full history list.
      positionMs: 23 * 60 * 1000,
      durationMs: 24 * 60 * 1000,
      minutesAgo: 90,
    ),
  ];
  SharedPreferences.setMockInitialValues(<String, Object>{
    'watch_history': entries.map(jsonEncode).toList(),
  });
  PrefsCache.reset();
  await PrefsCache.ensureInitialized();
}

Future<void> _pumpHistory(WidgetTester tester, ThemeData theme) async {
  await tester.pumpWidget(
    MaterialApp(theme: theme, home: const WatchHistoryPage()),
  );
  // Let the shared-prefs futures settle without pumpAndSettle, which never
  // settles here because of the animated background.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

/// Every node an assistive technology would actually visit.
List<SemanticsNode> _announcedNodes(WidgetTester tester) =>
    tester.semantics.simulatedAccessibilityTraversal().toList();

/// The continue card owns the page's only progress bar, so its merged
/// semantics node is the card's node.
SemanticsNode _continueCardNode(WidgetTester tester) =>
    tester.semantics.find(find.byType(LinearProgressIndicator));

void main() {
  setUp(_seedHistory);

  for (final entry in <(String, bool)>[('dark', true), ('light', false)]) {
    final (name, dark) = entry;

    testWidgets('continue card is announced as one labelled node ($name)',
        (WidgetTester tester) async {
      final theme = dark
          ? AppThemes.getDarkTheme(AppThemeMode.zeroTwo)
          : AppThemes.getLightTheme(AppThemeMode.zeroTwo);
      await _pumpHistory(tester, theme);

      // The continue-watching row is rendered (title shows up here and again
      // in the full history list below).
      expect(find.textContaining('Continue Watching'), findsOneWidget);
      expect(find.text('One Piece'), findsNWidgets(2));

      // S8: title + episode + progress all land on a single merged node whose
      // label reads like one sentence. The card's own Texts are excluded, so
      // the title is never announced twice.
      final cardNode = _continueCardNode(tester);
      expect(cardNode.label, 'One Piece, episode 512\n45 percent watched');
      expect(
        RegExp('One Piece').allMatches(cardNode.label).length,
        1,
        reason: 'the title must be announced exactly once',
      );
      expect(
        _announcedNodes(tester)
            .where((n) => n.label.contains('percent watched'))
            .length,
        1,
        reason: 'progress must be announced on the card node only',
      );
      expect(
        cardNode.getSemanticsData().hasFlag(SemanticsFlag.isButton),
        isTrue,
        reason: 'the card is still announced as tappable',
      );

      // S9: the percentage is contributed by the progress bar's own
      // semanticsLabel (the card label has no percentage of its own) and the
      // bar keeps its 0..100 value.
      expect(cardNode.value, '45');
    });
  }

  testWidgets('progress percentage follows the watched fraction',
      (WidgetTester tester) async {
    await _pumpHistory(tester, AppThemes.getDarkTheme(AppThemeMode.zeroTwo));

    final cardNode = _continueCardNode(tester);
    expect(cardNode.label, contains('45 percent watched'));
    expect(cardNode.label, isNot(contains('100 percent')));
    expect(cardNode.value, '45');
  });
}
