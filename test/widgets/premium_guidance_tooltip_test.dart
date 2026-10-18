import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/widgets/premium_guidance_tooltip.dart';

void main() {
  testWidgets('PremiumGuidanceTooltip renders Tooltip with expected message', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PremiumGuidanceTooltip(
            child: Text('Advanced Feature'),
          ),
        ),
      ),
    );

    final tooltipFinder = find.byType(Tooltip);
    expect(tooltipFinder, findsOneWidget);

    final Tooltip tooltip = tester.widget(tooltipFinder);
    expect(tooltip.message, equals('Welcome to advanced mode!'));
    expect(find.text('Advanced Feature'), findsOneWidget);
  });
}
