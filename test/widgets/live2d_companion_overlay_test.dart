import 'package:anime_waifu/widgets/live2d/live2d_companion_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// UI-flow coverage for the rewritten overlay:
/// single stable tree (chip → page → full screen → back), header/pill swap,
/// offstage after the slide-out, and the static [Live2DCompanionOverlay.handleBack].
///
/// The model never attaches under `flutter test` (no native side), so the
/// loading spinner stays indeterminate — use timed pumps, never pumpAndSettle.
void main() {
  const overlay = Live2DCompanionOverlay();

  Future<void> pumpOverlay(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Stack(children: [overlay])),
      ),
    );
    await tester.pump(); // chip position post-frame callback
  }

  testWidgets(
    'chip opens page, full screen swaps chrome, handleBack closes it',
    (tester) async {
      await pumpOverlay(tester);
      expect(find.byIcon(Icons.auto_awesome_rounded), findsOneWidget);
      expect(find.text('O2 Companion'), findsNothing);

      // Expand: slide-in (280ms) → header + action row visible, chip hidden.
      await tester.tap(find.byIcon(Icons.auto_awesome_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));
      expect(find.text('O2 Companion'), findsOneWidget);
      expect(find.text('Wave'), findsOneWidget);
      expect(find.text('Full'), findsOneWidget);
      expect(find.byIcon(Icons.auto_awesome_rounded), findsNothing);

      // Full screen: header/action rows replaced by the floating pill.
      await tester.tap(find.text('Full'));
      await tester.pump();
      expect(find.text('O2 Companion'), findsNothing);
      expect(find.text('Wave'), findsNothing);
      expect(find.byIcon(Icons.fullscreen_exit_rounded), findsOneWidget);
      expect(find.byIcon(Icons.auto_awesome_rounded), findsNothing);

      // Exit full screen: chrome comes back, page stays open.
      await tester.tap(find.byIcon(Icons.fullscreen_exit_rounded));
      await tester.pump();
      expect(find.text('O2 Companion'), findsOneWidget);
      expect(find.byIcon(Icons.fullscreen_exit_rounded), findsNothing);

      // Back consumes once (collapse), then reports idle.
      expect(Live2DCompanionOverlay.handleBack(), isTrue);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 260)); // reverse (220ms)
      await tester.pump(); // dismissed-status setState → Offstage engages
      expect(find.text('O2 Companion'), findsNothing);
      expect(find.byIcon(Icons.auto_awesome_rounded), findsOneWidget);
      expect(Live2DCompanionOverlay.handleBack(), isFalse);
    },
  );

  testWidgets('second back press while closed is not consumed', (tester) async {
    await pumpOverlay(tester);
    expect(Live2DCompanionOverlay.handleBack(), isFalse);

    // Re-open after a full cycle: keep-alive path (page already mounted).
    await tester.tap(find.byIcon(Icons.auto_awesome_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 320));
    expect(find.text('O2 Companion'), findsOneWidget);

    expect(Live2DCompanionOverlay.handleBack(), isTrue);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 260));
    await tester.pump();
    expect(find.byIcon(Icons.auto_awesome_rounded), findsOneWidget);
  });
}
