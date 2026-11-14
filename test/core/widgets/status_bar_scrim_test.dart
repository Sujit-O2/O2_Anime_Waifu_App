import 'package:anime_waifu/core/widgets/status_bar_scrim.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget wrap(EdgeInsets padding) => MediaQuery(
    data: MediaQueryData(padding: padding),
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

  testWidgets('scrim covers the full revealed band and never eats taps', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(const EdgeInsets.only(top: 28)));

    final band = find.byKey(StatusBarScrim.scrimKey);
    expect(band, findsOneWidget);
    expect(tester.widget<ColoredBox>(band).color, StatusBarScrim.color);
    expect(tester.getSize(band).height, 28);
    expect(tester.getSize(band).width, 800);

    // Taps at the tip pass through to the page underneath.
    expect(
      find.ancestor(of: band, matching: find.byType(IgnorePointer)),
      findsOneWidget,
    );
    await tester.tap(find.text('content'), warnIfMissed: false);
  });
}
