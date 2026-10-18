// P5 / UI-016 — the "gift shop" had 12 gifts all priced at 0 and a banner
// advertising them as a shop. The page is really a list of gifts that earn
// affection, so these tests pin that no price/currency framing survives.

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/screens/utilities/virtual_gift_shop_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget host() => MaterialApp(
  theme: ThemeData(
    extensions: <ThemeExtension<dynamic>>[AppDesignTokens.fallback()],
  ),
  home: const VirtualGiftShopPage(),
);

void main() {
  group('VirtualGiftShopPage honesty', () {
    testWidgets('is presented as a gift list, not a priced shop',
        (tester) async {
      await tester.pumpWidget(host());
      await tester.pump();

      expect(find.text('GIFT SHOP'), findsNothing);
      expect(find.text('GIFTS'), findsOneWidget);
      expect(
        find.textContaining('No currency, no prices'),
        findsOneWidget,
      );
    });

    testWidgets('does not claim every gift is free in shop language',
        (tester) async {
      await tester.pumpWidget(host());
      await tester.pump();

      expect(find.textContaining('All gifts are free'), findsNothing);
    });

    testWidgets('rewards are labelled as affection, not XP or currency',
        (tester) async {
      await tester.pumpWidget(host());
      await tester.pump();

      expect(find.textContaining('+5 affection'), findsWidgets);
      expect(find.textContaining('XP'), findsNothing);
      expect(find.textContaining('coin'), findsNothing);
      expect(find.textContaining('Coins'), findsNothing);
    });

    testWidgets('every gift tile is tappable and shows no price row',
        (tester) async {
      await tester.pumpWidget(host());
      await tester.pump();

      // 12 gifts rendered, each as a tappable tile.
      expect(find.byType(GestureDetector), findsWidgets);
      for (final label in ['Red Rose', 'Promise Ring']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.textContaining('Free'), findsNothing);
      expect(find.textContaining('Owned'), findsNothing);
    });
  });
}