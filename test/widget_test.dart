// Basic sanity test.
//
// The full app (VoiceAiApp) requires Firebase, dotenv and platform plugins to
// be initialized before it can be pumped, so it cannot be smoke-tested in a
// plain widget test. This test just verifies the test harness itself works.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('test harness renders a widget', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: Text('ok'))),
      ),
    );

    expect(find.text('ok'), findsOneWidget);
  });
}
