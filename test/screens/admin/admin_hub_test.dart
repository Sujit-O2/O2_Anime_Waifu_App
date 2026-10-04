import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/l10n/app_localizations.dart';
import 'package:anime_waifu/screens/admin/admin_hub_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pumpHub(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1200, 1600);
  tester.view.devicePixelRatio = 1.0;
  await tester.pumpWidget(
    MaterialApp(
      restorationScopeId: 'admin_hub_test',
      theme: AppThemes.getLightTheme(AppThemeMode.zeroTwo),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const AdminHubPage(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('T6: selecting a category enum switches the visible tools',
      (tester) async {
    await _pumpHub(tester);
    expect(find.text('Admin Dashboard'), findsOneWidget);
    expect(find.text('Discord Webhooks'), findsNothing);

    await tester.tap(find.text('Integrations'));
    await tester.pumpAndSettle();

    expect(find.text('Discord Webhooks'), findsOneWidget);
    expect(find.text('Admin Dashboard'), findsNothing);
  });

  testWidgets('T14/T8: search filters tools and feeds the empty state',
      (tester) async {
    await _pumpHub(tester);
    await tester.tap(find.text('System'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(EditableText).first, 'backup');
    await tester.pumpAndSettle();
    expect(find.text('Backup & Restore'), findsOneWidget);
    expect(find.text('Live System Logs'), findsNothing);

    await tester.enterText(find.byType(EditableText).first, 'zzzz');
    await tester.pumpAndSettle();
    expect(find.text('No tools found'), findsOneWidget);
    expect(find.text('Clear search'), findsOneWidget);
  });

  testWidgets('T5: tiles expose button semantics with tool title', (tester) async {
    await _pumpHub(tester);
    // T5: Semantics widget with button:true + localized tool title exists.
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            w.properties.button == true &&
            w.properties.label == 'Admin Dashboard',
      ),
      findsOneWidget,
    );
  });

  testWidgets('T11: sensitive tool is gated by a confirmation dialog',
      (tester) async {
    await _pumpHub(tester);
    await tester.tap(find.text('System'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('System Health'));
    await tester.pumpAndSettle();
    expect(find.text('Run "System Health"?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('System is running optimally'), findsNothing);

    await tester.tap(find.text('System Health'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(find.text('System is running optimally'), findsOneWidget);
  });
}
