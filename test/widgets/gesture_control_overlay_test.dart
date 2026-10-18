// test/widgets/gesture_control_overlay_test.dart
// AI5 — Widget tests for GestureControlOverlay swipe velocity state changes.
//
// The overlay gates swipes on *velocity* (200 px/s), so these tests drive it
// with `timedDrag`, not `drag`. `WidgetTester.drag` emits its pointer events at
// an unchanging fake-clock timestamp, which yields `Velocity.zero` — a
// velocity-gated detector can never fire under it, so `drag` made these
// assertions unreachable rather than meaningful.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/widgets/gesture_control_overlay.dart';

void main() {
  group('GestureControlOverlay', () {
    // -200px over 300ms == -666.7 px/s: well past the 200 px/s gate, while
    // staying far below the ~6667 px/s a single-step drag implies.
    const swipeDuration = Duration(milliseconds: 300);

    testWidgets('renders without error', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: GestureControlOverlay(
              child: SizedBox(width: 200, height: 200),
            ),
          ),
        ),
      );
      expect(find.byType(GestureControlOverlay), findsOneWidget);
    });

    testWidgets('child is rendered inside the overlay', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: GestureControlOverlay(
              child: Text('test-child'),
            ),
          ),
        ),
      );
      expect(find.text('test-child'), findsOneWidget);
    });

    testWidgets('detects horizontal swipe left', (tester) async {
      bool swipedLeft = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GestureControlOverlay(
              onSwipeLeft: () => swipedLeft = true,
              child: const SizedBox(width: 400, height: 400),
            ),
          ),
        ),
      );
      await tester.timedDrag(
        find.byType(GestureControlOverlay),
        const Offset(-200, 0),
        swipeDuration,
      );
      await tester.pumpAndSettle();
      expect(swipedLeft, isTrue);
    });

    testWidgets('detects swipe right', (tester) async {
      bool swipedRight = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GestureControlOverlay(
              onSwipeRight: () => swipedRight = true,
              child: const SizedBox(width: 400, height: 400),
            ),
          ),
        ),
      );
      await tester.timedDrag(
        find.byType(GestureControlOverlay),
        const Offset(200, 0),
        swipeDuration,
      );
      await tester.pumpAndSettle();
      expect(swipedRight, isTrue);
    });

    testWidgets('detects swipe up', (tester) async {
      bool swipedUp = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GestureControlOverlay(
              onSwipeUp: () => swipedUp = true,
              child: const SizedBox(width: 400, height: 400),
            ),
          ),
        ),
      );
      await tester.timedDrag(
        find.byType(GestureControlOverlay),
        const Offset(0, -200),
        swipeDuration,
      );
      await tester.pumpAndSettle();
      expect(swipedUp, isTrue);
    });

    testWidgets('ignores tiny drag below threshold', (tester) async {
      bool triggered = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GestureControlOverlay(
              onSwipeLeft: () => triggered = true,
              child: const SizedBox(width: 400, height: 400),
            ),
          ),
        ),
      );
      // 5px over 300ms == 16.7 px/s, and it never clears kTouchSlop, so the
      // pan recognizer is rejected outright. The overlay must still receive the
      // pointer events (see HitTestBehavior.opaque in the widget) and decline.
      await tester.timedDrag(
        find.byType(GestureControlOverlay),
        const Offset(-5, 0),
        swipeDuration,
      );
      await tester.pumpAndSettle();
      expect(triggered, isFalse);
    });
  });
}
