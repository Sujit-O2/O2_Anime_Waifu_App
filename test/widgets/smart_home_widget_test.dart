import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/widgets/launcher/smart_home_widget.dart';
import 'package:anime_waifu/core/constants.dart' show PrefsCache;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('SmartHomeWidget renders Lights, AC, TV',
      (WidgetTester tester) async {
    PrefsCache.reset();
    SharedPreferences.setMockInitialValues({});
    await PrefsCache.ensureInitialized();
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: SmartHomeWidget())),
    );
    await tester.pump();

    expect(find.text('Smart Home'), findsOneWidget);
    expect(find.textContaining('Lights'), findsWidgets);
    expect(find.textContaining('AC'), findsWidgets);
    expect(find.textContaining('TV'), findsWidgets);
  });
}
