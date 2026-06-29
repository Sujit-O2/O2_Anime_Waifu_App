import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/widgets/launcher/wellness_dashboard_widget.dart';
import 'package:anime_waifu/core/constants.dart' show PrefsCache;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('WellnessDashboardWidget renders without error',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    PrefsCache.reset();
    await PrefsCache.ensureInitialized();
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: WellnessDashboardWidget())),
    );
    await tester.pump();

    expect(find.text('Wellness'), findsOneWidget);
    expect(find.text('Focus'), findsOneWidget);
    expect(find.text('Streak'), findsOneWidget);
    expect(find.text('Mood'), findsOneWidget);
  });
}
