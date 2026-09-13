import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/screens/utilities/project_generator_page.dart';
import 'package:anime_waifu/config/app_themes.dart';

void main() {
  testWidgets('project generator shows polished template guidance', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark().copyWith(
          extensions: <ThemeExtension<dynamic>>[AppDesignTokens.fallback()],
        ),
        home: const ProjectGeneratorPage(),
      ),
    );

    expect(find.text('Choose your stack'), findsOneWidget);
  });
}
