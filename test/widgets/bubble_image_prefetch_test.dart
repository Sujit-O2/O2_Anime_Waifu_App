import 'package:anime_waifu/widgets/chat/bubble_image_prefetch.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('decodePixelsForSize (L4 decode budget)', () {
    test('converts logical pixels to physical pixels', () {
      expect(decodePixelsForSize(300, devicePixelRatio: 2), 600);
      expect(decodePixelsForSize(300, devicePixelRatio: 3), 900);
    });

    test('clamps to the upper bound so huge images cannot blow up memory', () {
      expect(decodePixelsForSize(4000, devicePixelRatio: 3), 2048);
    });

    test('clamps to the lower bound for tiny sizes', () {
      expect(decodePixelsForSize(4, devicePixelRatio: 1), 64);
    });

    test('degenerate sizes and DPRs fall back safely', () {
      expect(decodePixelsForSize(0), 64);
      expect(decodePixelsForSize(-10), 64);
      expect(decodePixelsForSize(double.nan), 64);
      expect(decodePixelsForSize(double.infinity), 64);
      expect(decodePixelsForSize(300, devicePixelRatio: 0), 900);
      expect(decodePixelsForSize(300, devicePixelRatio: double.nan), 900);
    });

    test('is monotonic in the logical size within a single bucket', () {
      expect(
        decodePixelsForSize(120, devicePixelRatio: 2),
        lessThan(decodePixelsForSize(240, devicePixelRatio: 2)),
      );
    });
  });


  group('precacheBubbleImages (L22)', () {
    testWidgets('warms an entry once per session', (tester) async {
      resetBubbleImagePrecacheForTest();
      late BuildContext hostContext;
      await tester.pumpWidget(MaterialApp(
        home: Builder(builder: (context) {
          hostContext = context;
          return const SizedBox.shrink();
        }),
      ));

      const entry = BubbleImagePrefetch(
        key: 'test:asset:assets/img/zero_two/bg.webp:96',
        provider: AssetImage('assets/img/zero_two/bg.webp'),
      );

      expect(precacheBubbleImages(hostContext, const [entry]), 1);
      // Second build of the same bubble must not schedule anything new.
      expect(precacheBubbleImages(hostContext, const [entry]), 0);

      resetBubbleImagePrecacheForTest();
      expect(precacheBubbleImages(hostContext, const [entry]), 1);
      await tester.pump();
    });

    testWidgets('a missing asset does not throw into the widget tree',
        (tester) async {
      resetBubbleImagePrecacheForTest();
      late BuildContext hostContext;
      await tester.pumpWidget(MaterialApp(
        home: Builder(builder: (context) {
          hostContext = context;
          return const SizedBox.shrink();
        }),
      ));

      expect(
        precacheBubbleImages(hostContext, const [
          BubbleImagePrefetch(
            key: 'test:missing',
            provider: AssetImage('assets/does_not_exist.png'),
          ),
        ]),
        1,
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      resetBubbleImagePrecacheForTest();
    });
  });
}
