import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/chat/reaction_emoji_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget host({
    required ValueChanged<String> onSelected,
    VoidCallback? onClose,
    double width = 360,
    TextScaler scaler = TextScaler.noScaling,
  }) {
    return MaterialApp(
      theme: ThemeData(
        extensions: <ThemeExtension<dynamic>>[AppDesignTokens.fallback()],
      ),
      home: MediaQuery(
        data: MediaQueryData(size: Size(width, 800), textScaler: scaler),
        child: Scaffold(
          body: Center(
            child: ReactionEmojiPicker(
              onSelected: onSelected,
              onClose: onClose ?? () {},
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('renders every emoji exactly once', (tester) async {
    await tester.pumpWidget(host(onSelected: (_) {}));
    for (final emoji in ReactionEmojiPicker.emojis) {
      expect(find.text(emoji), findsOneWidget);
    }
  });

  testWidgets('does not overflow on a narrow screen', (tester) async {
    await tester.pumpWidget(host(onSelected: (_) {}, width: 320));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('does not overflow at a 2x text scale', (tester) async {
    await tester.pumpWidget(host(
      onSelected: (_) {},
      width: 320,
      scaler: const TextScaler.linear(2),
    ));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('reports the selection', (tester) async {
    final picked = <String>[];
    await tester.pumpWidget(host(onSelected: picked.add));
    await tester.tap(find.text('🔥'));
    expect(picked, ['🔥']);
  });

  testWidgets('close button fires onClose', (tester) async {
    var closed = false;
    await tester.pumpWidget(host(onSelected: (_) {}, onClose: () => closed = true));
    await tester.tap(find.byIcon(Icons.close));
    expect(closed, isTrue);
  });

  testWidgets('every emoji button exposes a semantic label', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(host(onSelected: (_) {}));
    await tester.pump();
    for (final label in const [
      'React with Heart',
      'React with Joy',
      'React with Fire',
    ]) {
      expect(find.bySemanticsLabel(label), findsOneWidget);
    }
    handle.dispose();
  });
}
