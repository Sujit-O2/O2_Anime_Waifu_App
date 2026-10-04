import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:anime_waifu/screens/utilities/animated_splash_screen.dart';

void main() {
  Future<void> pumpSplash(
    WidgetTester tester, {
    required ValueListenable<bool> signal,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AnimatedSplashScreen(
          nextScreen: const Scaffold(body: Text('NEXT_SCREEN')),
          readySignal: signal,
          minimumDisplay: const Duration(milliseconds: 700),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('T7: waits for the auth gate, but never for a fixed 2.8s', (
    WidgetTester tester,
  ) async {
    final ValueNotifier<bool> signal = ValueNotifier<bool>(false);
    addTearDown(signal.dispose);

    await pumpSplash(tester, signal: signal);

    // The old splash advanced on its own at 2800ms regardless of boot state.
    await tester.pump(const Duration(milliseconds: 2000));
    expect(find.text('NEXT_SCREEN'), findsNothing);

    signal.value = true;
    await tester.pumpAndSettle();
    expect(find.text('NEXT_SCREEN'), findsOneWidget);
  });

  testWidgets('T7: the minimum display floor is respected', (
    WidgetTester tester,
  ) async {
    final ValueNotifier<bool> signal = ValueNotifier<bool>(true);
    addTearDown(signal.dispose);

    await pumpSplash(tester, signal: signal);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('NEXT_SCREEN'), findsNothing);

    await tester.pumpAndSettle();
    expect(find.text('NEXT_SCREEN'), findsOneWidget);
  });

  testWidgets('T7: tap-to-skip works even when the gate never resolves', (
    WidgetTester tester,
  ) async {
    final ValueNotifier<bool> signal = ValueNotifier<bool>(false);
    addTearDown(signal.dispose);

    await pumpSplash(tester, signal: signal);
    await tester.tapAt(const Offset(200, 400));
    await tester.pumpAndSettle();

    expect(find.text('NEXT_SCREEN'), findsOneWidget);
  });

  testWidgets('T7: tapping twice still advances exactly once', (
    WidgetTester tester,
  ) async {
    final ValueNotifier<bool> signal = ValueNotifier<bool>(true);
    addTearDown(signal.dispose);

    await pumpSplash(tester, signal: signal);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(200, 400));
    await tester.pumpAndSettle();

    expect(find.text('NEXT_SCREEN'), findsOneWidget);
  });
}
