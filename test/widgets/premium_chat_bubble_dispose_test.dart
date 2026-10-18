// G (wave 2): disposal sanity for the premium chat bubble widgets — pump each
// state, swap the subtree out to force dispose(), and assert no exceptions.
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/widgets/premium_chat_bubble.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget host(Widget child, {bool disableAnimations = false}) {
    return MaterialApp(
      theme: ThemeData(
        extensions: <ThemeExtension<dynamic>>[AppDesignTokens.fallback()],
      ),
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(390, 844),
          disableAnimations: disableAnimations,
        ),
        child: Scaffold(body: Center(child: child)),
      ),
    );
  }

  testWidgets('PremiumChatBubble state pumps and disposes cleanly', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        PremiumChatBubble(
          message: ChatMessage(role: 'user', content: 'Darling~'),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);

    // Swap the subtree out: the bubble state is disposed synchronously.
    await tester.pumpWidget(host(const SizedBox.shrink()));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('PremiumChatBubble reduce-motion path also disposes cleanly', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        PremiumChatBubble(
          message: ChatMessage(role: 'assistant', content: 'Welcome back.'),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      host(const SizedBox.shrink(), disableAnimations: true),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('PremiumTypingIndicator state pumps and disposes cleanly', (
    tester,
  ) async {
    await tester.pumpWidget(host(const PremiumTypingIndicator()));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(host(const SizedBox.shrink()));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('QuickReplyChips state pumps and disposes cleanly', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        QuickReplyChips(
          replies: const ['Good morning', 'Miss me?', 'Tell me a story'],
          onReplyTap: (_) {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(host(const SizedBox.shrink()));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
