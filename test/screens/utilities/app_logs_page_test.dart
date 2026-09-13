import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/screens/utilities/app_logs_page.dart';
import 'package:anime_waifu/services/app_log.dart';

void main() {
  setUp(() {
    AppLog.instance.clearAll();
  });

  testWidgets('AppLogsPage renders properly and displays live logs', (tester) async {
    AppLog.instance.record(LogLevel.info, 'Bootstrap', 'Application initialized');
    AppLog.instance.record(LogLevel.warn, 'Battery', 'Battery at 15%');
    AppLog.instance.record(LogLevel.error, 'Network', 'Connection timed out');

    await tester.pumpWidget(
      const MaterialApp(
        home: AppLogsPage(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify title and logs
    expect(find.text('Live App Logs'), findsOneWidget);
    expect(find.textContaining('Application initialized'), findsOneWidget);
    expect(find.textContaining('Battery at 15%'), findsOneWidget);
    expect(find.textContaining('Connection timed out'), findsOneWidget);

    // Verify filter chips
    expect(find.text('INFO (1)'), findsOneWidget);
    expect(find.text('WARN (1)'), findsOneWidget);
    expect(find.text('ERROR (1)'), findsOneWidget);

    // Verify stream additions update live
    AppLog.instance.record(LogLevel.debug, 'Diagnostics', 'Live heartbeat tick');
    await tester.pumpAndSettle();
    expect(find.textContaining('Live heartbeat tick'), findsOneWidget);
  });
}
