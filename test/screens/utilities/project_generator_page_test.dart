import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/screens/utilities/project_generator_page.dart';

void main() {
  testWidgets('project generator shows polished template guidance', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ProjectGeneratorPage(),
      ),
    );

    expect(find.text('Choose your stack'), findsOneWidget);
  });
}
