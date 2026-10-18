// P5 — the records board used to render seven counters that no code ever
// wrote, so they showed a permanent 0 that read as "you have never done this"
// rather than "this is not tracked here". These tests pin that no unwritten
// counter is surfaced, and that the counters which *are* written still show
// real values.

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/widgets/best_records_display_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Counters that must never appear: nothing in lib/ writes these prefs keys,
/// so any value shown for them would be fabricated or permanently zero.
const List<String> _unwrittenCounters = <String>[
  'Daily Quests',
  'Achievements Unlocked',
  'Milestones Reached',
  'Events Participated',
  'Boss Defeats',
  'Raid Rewards',
  'Legendary Pulls',
  'Events',
];

Widget host(Widget child) => MaterialApp(
  theme: ThemeData(
    extensions: <ThemeExtension<dynamic>>[AppDesignTokens.fallback()],
  ),
  home: Scaffold(body: child),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    PrefsCache.reset();
    await PrefsCache.ensureInitialized();
  });

  group('BestRecordsDisplay does not surface unwritten counters', () {
    testWidgets('full view omits every never-written counter', (tester) async {
      await tester.pumpWidget(host(const BestRecordsDisplay()));
      await tester.pumpAndSettle();

      for (final label in _unwrittenCounters) {
        expect(
          find.text(label),
          findsNothing,
          reason: '"$label" is never written by any code and must not render',
        );
      }
    });

    testWidgets('compact view omits every never-written counter',
        (tester) async {
      await tester.pumpWidget(host(const BestRecordsDisplay(compact: true)));
      await tester.pumpAndSettle();

      for (final label in _unwrittenCounters) {
        expect(
          find.text(label),
          findsNothing,
          reason: '"$label" is never written by any code and must not render',
        );
      }
    });

    testWidgets('still shows the counters that are actually recorded',
        (tester) async {
      await PrefsCache.instance.setInt('game_rps_wins', 7);
      await PrefsCache.instance.setInt('game_rps_losses', 3);
      await PrefsCache.instance.setInt('game_trivia_wins', 4);
      await PrefsCache.instance.setInt('game_trivia_total', 5);
      await PrefsCache.instance.setInt('game_ttt_wins', 2);
      await PrefsCache.instance.setInt('game_ttt_losses', 1);

      await tester.pumpWidget(host(const BestRecordsDisplay()));
      await tester.pumpAndSettle();

      expect(find.text('Mini Games'), findsOneWidget);
      expect(find.text('Relationship'), findsOneWidget);
      expect(find.text('7 wins / 3 losses'), findsOneWidget);
      expect(find.text('4/5 correct'), findsOneWidget);
      expect(find.text('2 wins / 1 losses'), findsOneWidget);
    });
  });
}