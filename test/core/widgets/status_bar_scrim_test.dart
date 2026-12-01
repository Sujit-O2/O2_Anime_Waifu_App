import 'package:anime_waifu/core/widgets/status_bar_scrim.dart';
import 'package:flutter/material.dart';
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
    expect(find.text('content'), findsOneWidget);
  });

  testWidgets('no scrim when the bar is revealed but no keyboard is open', (
    tester,
  ) async {
    // Some devices report padding.top > 0 permanently — the band must not
    // sit over the clock/battery area in normal use.
    await tester.pumpWidget(wrap(const EdgeInsets.only(top: 28)));

    expect(find.byKey(StatusBarScrim.scrimKey), findsNothing);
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
  });

  testWidgets('scrim uses the real top view padding when the bar is exposed '
      'without a layout inset', (tester) async {
    await tester.pumpWidget(
      wrap(
        EdgeInsets.zero,
        viewInsets: const EdgeInsets.only(bottom: 300),
        viewPadding: const EdgeInsets.only(top: 48),
      ),
    );

    final band = find.byKey(StatusBarScrim.scrimKey);
    expect(band, findsOneWidget);
    expect(tester.getSize(band).height, 50);
  });

  testWidgets(
    'scrim covers the full revealed band while the keyboard is open and '
    'never eats taps',
    (tester) async {
      await tester.pumpWidget(
        wrap(const EdgeInsets.only(top: 28), viewInsets: const EdgeInsets.only(bottom: 300)),
      );

      final band = find.byKey(StatusBarScrim.scrimKey);
      expect(band, findsOneWidget);
      expect(tester.widget<ColoredBox>(band).color, StatusBarScrim.color);
      expect(tester.getSize(band).height, 30);
      expect(tester.getSize(band).width, 800);

      // Taps at the tip pass through to the page underneath.
      expect(
        find.ancestor(of: band, matching: find.byType(IgnorePointer)),
        findsOneWidget,
      );
      await tester.tap(find.text('content'), warnIfMissed: false);
    },
  );
}
