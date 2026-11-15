import 'package:anime_waifu/services/ai/wake_word_service.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/widgets/live2d/live2d_companion_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Wake word detection automatically expands collapsed companion overlay',
    (tester) async {
      const overlay = Live2DCompanionOverlay();

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Stack(children: [overlay])),
        ),
      );
      await tester.pump();

      // Initially collapsed: circle action button visible, full chrome hidden
      expect(find.byIcon(Icons.auto_awesome_rounded), findsOneWidget);
      expect(find.text('O2 Companion'), findsNothing);

      // Simulate wake word trigger: "zerotwo"
      WakeWordService().testTriggerByIndex(0);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));

      // Overlay should automatically expand into view!
      expect(find.text('O2 Companion'), findsOneWidget);
      expect(find.byIcon(Icons.auto_awesome_rounded), findsNothing);
      expect(find.text('Wave'), findsOneWidget);
    },
  );

  testWidgets(
    'Companion overlay header displays relationship tier from AffectionService',
    (tester) async {
      const overlay = Live2DCompanionOverlay();

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Stack(children: [overlay])),
        ),
      );
      await tester.pump();

      // Open companion
      await tester.tap(find.byIcon(Icons.auto_awesome_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));

      // Should display the current affection tier name (e.g. 'Newlyweds 💍')
      final tierName = AffectionService.instance.levelName;
      expect(find.text(tierName), findsOneWidget);
    },
  );

  testWidgets(
    'Head pat on upper region triggers affection badge and smile reaction',
    (tester) async {
      const overlay = Live2DCompanionOverlay();

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Stack(children: [overlay])),
        ),
      );
      await tester.pump();

      // Open companion
      await tester.tap(find.byIcon(Icons.auto_awesome_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));

      // Initial affection badge should not be visible
      expect(find.text('+2 Affection (Head Pat)'), findsNothing);

      // Perform a stroke in the head region (top 20% of screen center)
      final center = tester.getCenter(find.byType(Live2DCompanionOverlay));
      final headPatStart = Offset(center.dx, center.dy * 0.4);

      final gesture = await tester.startGesture(headPatStart);
      await tester.pump(const Duration(milliseconds: 50));
      await gesture.moveBy(const Offset(0, 15));
      await tester.pump(const Duration(milliseconds: 50));
      await gesture.up();
      await tester.pump();

      // The affection toast badge should appear!
      expect(find.text('+2 Affection (Head Pat)'), findsOneWidget);
    },
  );
}
