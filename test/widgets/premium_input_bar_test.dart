import 'package:anime_waifu/widgets/premium_input_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('prefilled controller text sends immediately', (tester) async {
    final controller = TextEditingController(text: 'voice typed message');
    var sent = 0;
    var micTapped = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(
          body: PremiumChatInputBar(
            controller: controller,
            onSend: () => sent++,
            onMicTap: () => micTapped++,
            onImagePick: () {},
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.arrow_upward_rounded), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('chat_input_action_button')));
    await tester.pump();

    expect(sent, 1);
    expect(micTapped, 0);
  });

  testWidgets('programmatic controller text switches mic button to send',
      (tester) async {
    final controller = TextEditingController();
    var sent = 0;
    var micTapped = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(
          body: PremiumChatInputBar(
            controller: controller,
            onSend: () => sent++,
            onMicTap: () => micTapped++,
            onImagePick: () {},
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.mic_rounded), findsOneWidget);

    controller.text = 'transcribed text';
    await tester.pump();

    expect(find.byIcon(Icons.arrow_upward_rounded), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('chat_input_action_button')));
    await tester.pump();

    expect(sent, 1);
    expect(micTapped, 0);
  });
}
