import 'package:anime_waifu/widgets/companion/unified_companion_overlay.dart';
import 'package:anime_waifu/widgets/live2d/live2d_companion_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('always renders the Live2D companion', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Stack(children: [UnifiedCompanionOverlay()])),
      ),
    );
    await tester.pump();

    expect(find.byType(Live2DCompanionOverlay), findsOneWidget);
  });

  test('handleBack delegates to the Live2D overlay without throwing', () {
    expect(UnifiedCompanionOverlay.handleBack(), isFalse);
  });
}
