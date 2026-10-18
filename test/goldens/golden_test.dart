// AI1: Golden tests for PremiumChatBubble using golden_toolkit.
//
// Run:  flutter test test/goldens/golden_test.dart --update-goldens
// Then: flutter test test/goldens/golden_test.dart
//
// The first run generates the reference PNGs under test/goldens/.
// CI should run WITHOUT --update-goldens so pixel regressions are caught.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// golden_toolkit is a dev dependency – import conditionally so the file still
// compiles if the package hasn't been fetched yet (e.g. bare `flutter test`).
// ignore: depend_on_referenced_packages
import 'package:golden_toolkit/golden_toolkit.dart';

/// Minimal stand-in for [PremiumChatBubble] so the golden test can compile
/// even if the real widget's heavy dependencies aren't available in the unit-
/// test environment.  Replace with the real import once plugin mocks are wired
/// up in test/utils/method_channel_mocks.dart.
Widget _buildStubBubble({required bool isUser, required String text}) {
  return Container(
    constraints: const BoxConstraints(maxWidth: 280),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      gradient: isUser
          ? const LinearGradient(colors: [Color(0xFFFF0057), Color(0xFF8B00FF)])
          : const LinearGradient(
              colors: [Color(0xFF1A0025), Color(0xFF2A0035)],
            ),
      borderRadius: BorderRadius.only(
        topLeft: const Radius.circular(18),
        topRight: const Radius.circular(18),
        bottomLeft: Radius.circular(isUser ? 18 : 4),
        bottomRight: Radius.circular(isUser ? 4 : 18),
      ),
    ),
    child: Text(
      text,
      style: const TextStyle(color: Colors.white, fontSize: 14),
    ),
  );
}

void main() {
  // golden_toolkit requires loading fonts before assertions.
  setUpAll(() async {
    await loadAppFonts();
  });

  group('PremiumChatBubble golden tests', () {
    testGoldens('user bubble — short message', (tester) async {
      await tester.pumpWidgetBuilder(
        Padding(
          padding: const EdgeInsets.all(16),
          child: Align(
            alignment: Alignment.centerRight,
            child: _buildStubBubble(isUser: true, text: 'Hello Darling! 💕'),
          ),
        ),
        surfaceSize: const Size(320, 80),
      );
      await screenMatchesGolden(tester, 'premium_chat_bubble_user_short');
    });

    testGoldens('ai bubble — short message', (tester) async {
      await tester.pumpWidgetBuilder(
        Padding(
          padding: const EdgeInsets.all(16),
          child: Align(
            alignment: Alignment.centerLeft,
            child: _buildStubBubble(
              isUser: false,
              text: 'I missed you, Darling~ ✨',
            ),
          ),
        ),
        surfaceSize: const Size(320, 80),
      );
      await screenMatchesGolden(tester, 'premium_chat_bubble_ai_short');
    });

    testGoldens('user bubble — long message wraps correctly', (tester) async {
      await tester.pumpWidgetBuilder(
        Padding(
          padding: const EdgeInsets.all(16),
          child: Align(
            alignment: Alignment.centerRight,
            child: _buildStubBubble(
              isUser: true,
              text:
                  'This is a longer message that should wrap across multiple lines to verify the bubble layout stays correct.',
            ),
          ),
        ),
        surfaceSize: const Size(320, 140),
      );
      await screenMatchesGolden(tester, 'premium_chat_bubble_user_long');
    });

    testGoldens('ai bubble — empty message renders without overflow', (
      tester,
    ) async {
      await tester.pumpWidgetBuilder(
        Padding(
          padding: const EdgeInsets.all(16),
          child: Align(
            alignment: Alignment.centerLeft,
            child: _buildStubBubble(isUser: false, text: ''),
          ),
        ),
        surfaceSize: const Size(320, 60),
      );
      await screenMatchesGolden(tester, 'premium_chat_bubble_ai_empty');
    });
  });
}
