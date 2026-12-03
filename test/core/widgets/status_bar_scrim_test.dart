import 'package:anime_waifu/core/widgets/status_bar_scrim.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget wrap(
    EdgeInsets padding, {
    EdgeInsets viewInsets = EdgeInsets.zero,
    EdgeInsets viewPadding = EdgeInsets.zero,
  }) => MediaQuery(
        data: MediaQueryData(
          padding: padding,
          viewInsets: viewInsets,
          viewPadding: viewPadding,
        ),
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: StatusBarScrim(child: Text('content')),
        ),
      );

  testWidgets('no scrim while the status bar is hidden (immersive)', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(EdgeInsets.zero));

    expect(find.byKey(StatusBarScrim.scrimKey), findsNothing);
    expect(find.byKey(StatusBarScrim.bottomScrimKey), findsNothing);
    expect(find.text('content'), findsOneWidget);
  });

  testWidgets('no scrim when the bar is revealed but no keyboard is open', (
    tester,
  ) async {
    // Some devices report padding.top > 0 permanently — the band must not
    // sit over the clock/battery area in normal use.
    await tester.pumpWidget(
      wrap(const EdgeInsets.only(top: 28, bottom: 24)),
    );

    expect(find.byKey(StatusBarScrim.scrimKey), findsNothing);
    expect(find.byKey(StatusBarScrim.bottomScrimKey), findsNothing);
    expect(find.text('content'), findsOneWidget);
  });

  testWidgets('scrim still covers the keyboard-exposed strip when top inset '
      'stays zero', (tester) async {
    await tester.pumpWidget(
      wrap(EdgeInsets.zero, viewInsets: const EdgeInsets.only(bottom: 300)),
    );

    final band = find.byKey(StatusBarScrim.scrimKey);
    expect(band, findsOneWidget);
    expect(tester.getSize(band).height, 24);

    final bottomBand = find.byKey(StatusBarScrim.bottomScrimKey);
    expect(bottomBand, findsOneWidget);
    expect(tester.getSize(bottomBand).height, 48);
    expect(tester.widget<ColoredBox>(bottomBand).color, StatusBarScrim.color);
  });

  testWidgets('scrim uses the real top view padding when the bar is exposed '
      'without a layout inset', (tester) async {
    await tester.pumpWidget(
      wrap(
        EdgeInsets.zero,
        viewInsets: const EdgeInsets.only(bottom: 300),
        viewPadding: const EdgeInsets.only(top: 48, bottom: 42),
      ),
    );

    final band = find.byKey(StatusBarScrim.scrimKey);
    expect(band, findsOneWidget);
    expect(tester.getSize(band).height, 50);

    final bottomBand = find.byKey(StatusBarScrim.bottomScrimKey);
    expect(bottomBand, findsOneWidget);
    expect(tester.getSize(bottomBand).height, 44);
  });

  testWidgets('top scrim retains last observed bar height when insets drop '
      'to zero while keyboard stays open', (tester) async {
    await tester.pumpWidget(
      wrap(
        EdgeInsets.zero,
        viewInsets: const EdgeInsets.only(bottom: 300),
        viewPadding: const EdgeInsets.only(top: 40, bottom: 36),
      ),
    );
    expect(tester.getSize(find.byKey(StatusBarScrim.scrimKey)).height, 42);

    await tester.pumpWidget(
      wrap(
        EdgeInsets.zero,
        viewInsets: const EdgeInsets.only(bottom: 300),
        viewPadding: EdgeInsets.zero,
      ),
    );
    expect(tester.getSize(find.byKey(StatusBarScrim.scrimKey)).height, 42);
    expect(
      tester.getSize(find.byKey(StatusBarScrim.bottomScrimKey)).height,
      38,
    );
  });

  testWidgets('bottom scrim clamps to keyboard inset height', (tester) async {
    await tester.pumpWidget(
      wrap(
        EdgeInsets.zero,
        viewInsets: const EdgeInsets.only(bottom: 20),
        viewPadding: const EdgeInsets.only(bottom: 48),
      ),
    );

    final bottomBand = find.byKey(StatusBarScrim.bottomScrimKey);
    expect(bottomBand, findsOneWidget);
    expect(tester.getSize(bottomBand).height, 20);
  });

  testWidgets(
    'scrim covers the full revealed band while the keyboard is open and '
    'never eats taps',
    (tester) async {
      await tester.pumpWidget(
        wrap(
          const EdgeInsets.only(top: 28),
          viewInsets: const EdgeInsets.only(bottom: 300),
        ),
      );

      final band = find.byKey(StatusBarScrim.scrimKey);
      expect(band, findsOneWidget);
      expect(tester.widget<ColoredBox>(band).color, StatusBarScrim.color);
      expect(tester.getSize(band).height, 30);
      expect(tester.getSize(band).width, 800);

      final bottomBand = find.byKey(StatusBarScrim.bottomScrimKey);
      expect(bottomBand, findsOneWidget);
      expect(
        find.ancestor(of: bottomBand, matching: find.byType(IgnorePointer)),
        findsOneWidget,
      );

      // Taps at the tip pass through to the page underneath.
      expect(
        find.ancestor(of: band, matching: find.byType(IgnorePointer)),
        findsOneWidget,
      );
      await tester.tap(find.text('content'), warnIfMissed: false);
    },
  );

  test('overlayStyle forces dark bars, light icons, and no system contrast', () {
    expect(StatusBarScrim.overlayStyle.statusBarColor, StatusBarScrim.color);
    expect(
      StatusBarScrim.overlayStyle.systemNavigationBarColor,
      StatusBarScrim.color,
    );
    expect(
      StatusBarScrim.overlayStyle.statusBarIconBrightness,
      Brightness.light,
    );
    expect(
      StatusBarScrim.overlayStyle.systemNavigationBarIconBrightness,
      Brightness.light,
    );
    expect(StatusBarScrim.overlayStyle.systemStatusBarContrastEnforced, isFalse);
    expect(
      StatusBarScrim.overlayStyle.systemNavigationBarContrastEnforced,
      isFalse,
    );
  });

  testWidgets('switches to top-only overlay while keyboard is open and '
      'restores immersiveSticky on close', (tester) async {
    final List<MethodCall> calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          calls.add(call);
          return null;
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    await tester.pumpWidget(wrap(EdgeInsets.zero));
    await tester.pump();

    calls.clear();
    await tester.pumpWidget(
      wrap(EdgeInsets.zero, viewInsets: const EdgeInsets.only(bottom: 300)),
    );
    await tester.pump();

    expect(
      calls.where((c) => c.method == 'SystemChrome.setEnabledSystemUIOverlays'),
      isNotEmpty,
    );
    expect(
      calls
          .where((c) => c.method == 'SystemChrome.setEnabledSystemUIOverlays')
          .last
          .arguments,
      <String>['SystemUiOverlay.top'],
    );

    calls.clear();
    await tester.pumpWidget(wrap(EdgeInsets.zero));
    await tester.pump();

    expect(
      calls
          .where((c) => c.method == 'SystemChrome.setEnabledSystemUIMode')
          .last
          .arguments,
      'SystemUiMode.immersiveSticky',
    );
  });
}
