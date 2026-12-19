import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/screens/utilities/dashboard_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('com.o2launcher/bridge'),
          (call) async {
            switch (call.method) {
              case 'checkCallMonitorPermissions':
                return <String, bool>{};
              case 'isAccessibilityServiceEnabled':
                return false;
              case 'isBlackBoxRunning':
                return false;
              case 'getAutoAnswerAnsweredCount':
                return 0;
              case 'getSmsTracking':
                return <Object?>[];
              default:
                return null;
            }
          },
        );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('com.o2launcher/bridge'),
          null,
        );
  });

  testWidgets('DashboardPage renders its cards', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppThemes.getDarkTheme(AppThemeMode.zeroTwo),
        home: const DashboardPage(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);
    expect(find.text('No call features active'), findsOneWidget);
    expect(find.text('Call Monitor'), findsWidgets);

    await tester.drag(find.byType(ListView), const Offset(0, -1600));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Phone Black Box'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
