import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/screens/utilities/black_box_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('com.o2launcher/bridge'),
          (call) async {
            switch (call.method) {
              case 'isBlackBoxRunning':
                return false;
              case 'getBlackBoxLast':
                return <String, Object?>{};
              case 'queryBlackBox':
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

  testWidgets('BlackBoxPage renders controls and sections', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppThemes.getDarkTheme(AppThemeMode.zeroTwo),
        home: const BlackBoxPage(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);
    expect(find.text('Phone Black Box'), findsOneWidget);
    expect(find.text('Telemetry Recording'), findsOneWidget);
    expect(find.text('Behavior Insights'), findsOneWidget);
  });
}
