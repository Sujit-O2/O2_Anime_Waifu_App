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
}
