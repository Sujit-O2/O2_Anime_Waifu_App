import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/widgets/premium_upsell_card.dart';

void main() {
  group('PremiumUpsellCard', () {
    testWidgets('renders title, default description, and action button', (tester) async {
      bool actionTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PremiumUpsellCard(
              onAction: () {
                actionTapped = true;
              },
            ),
          ),
        ),
      );

      expect(find.text('Unlock Premium'), findsOneWidget);
      expect(find.byType(Card), findsOneWidget);
      expect(find.text('Upgrade Now'), findsOneWidget);

      await tester.tap(find.text('Upgrade Now'));
      await tester.pump();

      expect(actionTapped, isTrue);
    });

    testWidgets('supports custom title, description, and dismiss action', (tester) async {
      bool dismissed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PremiumUpsellCard(
              title: 'Unlock Premium Waifu Tier',
              description: 'Exclusive voice packs and outfits.',
              actionLabel: 'Go Pro',
              onDismiss: () {
                dismissed = true;
              },
            ),
          ),
        ),
      );

      expect(find.text('Unlock Premium Waifu Tier'), findsOneWidget);
      expect(find.text('Exclusive voice packs and outfits.'), findsOneWidget);
      expect(find.text('Go Pro'), findsOneWidget);
      expect(find.byIcon(Icons.close_rounded), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pump();

      expect(dismissed, isTrue);
    });
  });
}
