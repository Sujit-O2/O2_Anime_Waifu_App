import 'dart:async';

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/config/v2_upgrade_kit.dart' as v2;
import 'package:anime_waifu/core/theme/o2_design_system.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppThemes.getTheme(AppThemeMode.zeroTwo),
    home: Scaffold(body: child),
  );
}

void main() {
  group('Zero Two Design System Components', () {
    testWidgets('O2PageHeader displays title, subtitle, back button, and trailing',
        (tester) async {
      bool backPressed = false;
      bool actionPressed = false;

      await tester.pumpWidget(
        _wrap(
          O2PageHeader(
            title: 'Test Title',
            subtitle: 'Test Subtitle',
            onBack: () => backPressed = true,
            trailing: IconButton(
              icon: const Icon(Icons.settings),
              onPressed: () => actionPressed = true,
            ),
          ),
        ),
      );

      expect(find.text('Test Title'), findsOneWidget);
      expect(find.text('Test Subtitle'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      expect(backPressed, isTrue);

      await tester.tap(find.byIcon(Icons.settings));
      expect(actionPressed, isTrue);
    });

    testWidgets('O2PageHeader hides subtitle on compact widths', (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _wrap(
          const O2PageHeader(
            title: 'Compact Title',
            subtitle: 'Compact Subtitle',
          ),
        ),
      );

      expect(find.text('Compact Title'), findsOneWidget);
      expect(find.text('Compact Subtitle'), findsNothing);
    });

    testWidgets('O2PageHeader hides subtitle below 380dp', (tester) async {
      tester.view.physicalSize = const Size(375, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _wrap(
          const O2PageHeader(
            title: 'Compact Title',
            subtitle: 'Compact Subtitle',
          ),
        ),
      );

      expect(find.text('Compact Subtitle'), findsNothing);
    });

    testWidgets('PremiumSearchField updates query and supports clearing',
        (tester) async {
      String currentText = '';
      bool cleared = false;
      final controller = TextEditingController();

      await tester.pumpWidget(
        _wrap(
          PremiumSearchField(
            controller: controller,
            hintText: 'Search features...',
            onChanged: (val) => currentText = val,
            onCleared: () => cleared = true,
          ),
        ),
      );

      expect(find.text('Search features...'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'voice');
      await tester.pump();
      expect(currentText, 'voice');

      // Clear button should now appear
      expect(find.byIcon(Icons.close_rounded), findsOneWidget);
      expect(find.byTooltip('Clear search'), findsOneWidget);
      expect(find.bySemanticsLabel('Clear search'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pump();

      expect(cleared, isTrue);
      expect(controller.text, isEmpty);
    });

    testWidgets('PremiumCard renders calm surface and fires onTap',
        (tester) async {
      bool tapped = false;

      await tester.pumpWidget(
        _wrap(
          PremiumCard(
            onTap: () => tapped = true,
            child: const Text('Card Content'),
          ),
        ),
      );

      expect(find.text('Card Content'), findsOneWidget);
      await tester.tap(find.text('Card Content'));
      expect(tapped, isTrue);
    });

    testWidgets('PremiumSwitchTile toggles value with touch-safe target',
        (tester) async {
      bool switchVal = false;

      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) {
              return PremiumSwitchTile(
                title: 'Wake Word',
                subtitle: 'Listen for Darling',
                value: switchVal,
                onChanged: (val) => setState(() => switchVal = val),
              );
            },
          ),
        ),
      );

      expect(find.text('Wake Word'), findsOneWidget);
      expect(find.text('Listen for Darling'), findsOneWidget);

      // Tap anywhere on the tile to toggle
      await tester.tap(find.text('Wake Word'));
      await tester.pump();
      expect(switchVal, isTrue);
    });

    testWidgets('PremiumButton runs async callback and disables while busy',
        (tester) async {
      final gate = Completer<void>();
      int calls = 0;

      await tester.pumpWidget(
        _wrap(
          PremiumButton(
            text: 'Save',
            onAsyncPressed: () async {
              calls++;
              await gate.future;
            },
          ),
        ),
      );

      InkWell buttonInkWell() => tester.widget<InkWell>(
            find
                .ancestor(
                  of: find.text('Save'),
                  matching: find.byType(InkWell),
                )
                .first,
          );

      expect(buttonInkWell().onTap, isNotNull);

      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(calls, 1);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(buttonInkWell().onTap, isNull);

      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(calls, 1);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(buttonInkWell().onTap, isNotNull);
    });

    testWidgets('PremiumButton recovers from async errors', (tester) async {
      int calls = 0;

      await tester.pumpWidget(
        _wrap(
          PremiumButton(
            text: 'Fail',
            onAsyncPressed: () async {
              calls++;
              throw StateError('boom');
            },
          ),
        ),
      );

      await tester.tap(find.text('Fail'));
      await tester.pumpAndSettle();

      expect(calls, 1);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('PremiumSegmentedControl is touch-safe and labelled',
        (tester) async {
      String selected = 'day';

      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) {
              return PremiumSegmentedControl<String>(
                items: const ['day', 'night'],
                selectedItem: selected,
                onSelected: (value) => setState(() => selected = value),
                labelBuilder: (value) => value.toUpperCase(),
              );
            },
          ),
        ),
      );

      expect(
        tester.getSize(find.byType(PremiumSegmentedControl<String>)).height,
        greaterThanOrEqualTo(O2Dimensions.minTouchTarget),
      );
      expect(find.byTooltip('DAY'), findsOneWidget);
      expect(find.byTooltip('NIGHT'), findsOneWidget);
      expect(find.bySemanticsLabel('NIGHT'), findsOneWidget);

      await tester.tap(find.byTooltip('NIGHT'));
      await tester.pump();
      expect(selected, 'night');
    });

    testWidgets('PremiumSegmentedControl scrolls nine categories on narrow screens',
        (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      const items = <String>[
        'All',
        'AI',
        'Chat',
        'Creative',
        'Games',
        'Life',
        'Media',
        'Productivity',
        'Utilities',
      ];

      await tester.pumpWidget(
        _wrap(
          PremiumSegmentedControl<String>(
            items: items,
            selectedItem: items.first,
            onSelected: (_) {},
            labelBuilder: (value) => value,
            iconBuilder: (_) => Icons.apps_rounded,
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      for (final String item in items) {
        expect(find.byTooltip(item), findsOneWidget);
      }
    });

    testWidgets('PremiumSwitchTile toggles once on a direct switch tap',
        (tester) async {
      bool value = false;
      int calls = 0;

      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) {
              return PremiumSwitchTile(
                title: 'Notifications',
                value: value,
                onChanged: (next) {
                  calls++;
                  setState(() => value = next);
                },
              );
            },
          ),
        ),
      );

      expect(
        tester.getSize(find.byType(PremiumSwitchTile)).height,
        greaterThanOrEqualTo(60),
      );

      await tester.tap(find.byType(Switch), warnIfMissed: false);
      await tester.pump();
      expect(calls, 1);
      expect(value, isTrue);

      await tester.tap(find.byType(Switch), warnIfMissed: false);
      await tester.pump();
      expect(calls, 2);
      expect(value, isFalse);
    });

    testWidgets('PremiumListTile exposes a button semantics label',
        (tester) async {
      await tester.pumpWidget(
        _wrap(
          PremiumListTile(
            title: 'Open profile',
            onTap: () {},
          ),
        ),
      );

      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.label == 'Open profile' &&
              widget.properties.button == true,
        ),
        findsOneWidget,
      );
      expect(
        tester.getSize(find.byType(PremiumListTile)).height,
        greaterThanOrEqualTo(60),
      );
    });

    testWidgets('v2 state components delegate to calm kit states',
        (tester) async {
      await tester.pumpWidget(
        _wrap(
          const v2.PremiumLoadingState(
            label: 'Loading dashboard',
            icon: Icons.dashboard_rounded,
          ),
        ),
      );

      expect(find.text('Loading dashboard'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);

      bool retried = false;
      await tester.pumpWidget(
        _wrap(
          v2.PremiumErrorState(
            title: 'Dashboard unavailable',
            subtitle: 'Try again shortly',
            buttonText: 'Retry',
            onRetry: () => retried = true,
          ),
        ),
      );

      expect(find.text('Dashboard unavailable'), findsOneWidget);
      expect(find.text('Try again shortly'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);
      await tester.tap(find.text('Retry'));
      expect(retried, isTrue);
    });
  });
}
