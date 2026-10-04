import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/chat/typing_indicator.dart';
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

  group('typing indicators', () {
    testWidgets('TypingIndicator renders', (tester) async {
      await tester.pumpWidget(host(const TypingIndicator(sender: 'zero two')));
      await tester.pump();
      expect(find.byType(TypingIndicator), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('PremiumTypingIndicator renders', (tester) async {
      await tester.pumpWidget(host(const PremiumTypingIndicator()));
      await tester.pump();
      expect(find.byType(PremiumTypingIndicator), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('both announce a single live region (L21)', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(host(const TypingIndicator(sender: 'zero two')));
      await tester.pump();
      expect(find.bySemanticsLabel('Waifu is typing…'), findsOneWidget);

      await tester.pumpWidget(host(const PremiumTypingIndicator()));
      await tester.pump();
      expect(find.bySemanticsLabel('Waifu is typing…'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('the animated dots animate by default (L20)', (tester) async {
      await tester.pumpWidget(host(const TypingIndicator(sender: 'zero two')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.binding.transientCallbackCount, greaterThan(0));
    });

    testWidgets('reduce-motion renders a static indicator (L20)',
        (tester) async {
      await tester.pumpWidget(host(
        const TypingIndicator(sender: 'zero two'),
        disableAnimations: true,
      ));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.binding.transientCallbackCount, 0);
      expect(find.byType(TypingIndicator), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('reduce-motion stops the premium indicator too (L20)',
        (tester) async {
      await tester.pumpWidget(host(
        const PremiumTypingIndicator(),
        disableAnimations: true,
      ));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.binding.transientCallbackCount, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the dot row uses a single controller-driven builder (L20)',
        (tester) async {
      await tester.pumpWidget(host(const PremiumTypingIndicator()));
      await tester.pump();
      // Three separate AnimatedBuilders (the old implementation) would each
      // subscribe to the controller; now exactly one builder is driven by it
      // and nothing else animates off the controller.
      final controllerBuilders = tester
          .widgetList<ListenableBuilder>(find.byType(ListenableBuilder))
          .where((b) => b.listenable is AnimationController);
      expect(controllerBuilders, hasLength(1));
      final animatedBuilders = tester
          .widgetList<AnimatedBuilder>(find.byType(AnimatedBuilder))
          .where((b) => b.listenable is AnimationController);
      expect(animatedBuilders, isEmpty);
    });
  });
}
