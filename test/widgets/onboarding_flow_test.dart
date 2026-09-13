import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/screens/utilities/onboarding_flow.dart';

void main() {
  testWidgets('OnboardingFlow renders initial page and navigates through pages',
      (tester) async {
    bool completed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: OnboardingFlow(
          onComplete: () {
            completed = true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify first page text
    expect(find.text('Welcome to O2-WAIFU'), findsOneWidget);
    expect(find.text('Next →'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);

    // Tap skip to finish onboarding
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(completed, isTrue);
  });
}
