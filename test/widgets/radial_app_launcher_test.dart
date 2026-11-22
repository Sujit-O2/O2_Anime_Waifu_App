import 'dart:math' as math;

import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/widgets/launcher/apps_carousel_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List dummyIconBytes() => Uint8List.fromList([
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

List<Map<String, dynamic>> syntheticApps(int count) {
  final bytes = dummyIconBytes();
  return List.generate(count, (index) {
    final number = index.toString().padLeft(2, '0');
    return <String, dynamic>{
      'name': 'App $number',
      'packageName': 'com.test.app$number',
      'version': '1.0',
      'isSystemApp': false,
      'iconBytes': bytes,
    };
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('RadialLayoutPlanner', () {
    test(
      '81 apps are distributed across concentric rings with safe spacing',
      () {
        const maxRadius = 260.0;
        final rings = RadialLayoutPlanner.plan(
          appCount: 81,
          maxRadius: maxRadius,
        );
        final capacity = RadialLayoutPlanner.capacity(maxRadius);

        expect(rings.length, greaterThanOrEqualTo(2));
        expect(
          rings.fold<int>(0, (sum, ring) => sum + ring.count),
          equals(math.min(81, capacity)),
        );
        expect((81 / capacity).ceil(), greaterThanOrEqualTo(2));

        for (final ring in rings) {
          final chord = ring.count < 2
              ? double.infinity
              : 2 * ring.radius * math.sin(math.pi / ring.count);
          expect(
            chord,
            greaterThanOrEqualTo(RadialLayoutPlanner.tangentialSpacing),
            reason: 'ring ${ring.index} icons must not overlap tangentially',
          );
          expect(ring.radius, lessThanOrEqualTo(maxRadius));
        }

        for (var i = 1; i < rings.length; i++) {
          expect(
            rings[i].radius - rings[i - 1].radius,
            greaterThanOrEqualTo(RadialLayoutPlanner.radialGap),
          );
        }
      },
    );

    test('item footprints do not overlap on a large screen', () {
      const size = Size(600, 900);
      const topReserved = 154.0;
      const bottomReserved = 84.0;
      final maxRadius = RadialLayoutPlanner.maxRadius(
        size,
        topReserved: topReserved,
        bottomReserved: bottomReserved,
      );
      final rings = RadialLayoutPlanner.plan(
        appCount: RadialLayoutPlanner.capacity(maxRadius),
        maxRadius: maxRadius,
      );
      final rects = <Rect>[];

      for (final ring in rings) {
        final phase = RadialLayoutPlanner.phaseForRing(ring.index, ring.count);
        for (var i = 0; i < ring.count; i++) {
          final angle = -math.pi / 2 + phase + (2 * math.pi * i / ring.count);
          final center = Offset(
            ring.radius * math.cos(angle),
            ring.radius * math.sin(angle),
          );
          rects.add(
            Rect.fromCenter(
              center: center,
              width: RadialLayoutPlanner.itemWidth,
              height: RadialLayoutPlanner.itemHeight,
            ),
          );
        }
      }

      for (var i = 0; i < rects.length; i++) {
        for (var j = i + 1; j < rects.length; j++) {
          expect(
            rects[i].overlaps(rects[j]),
            isFalse,
            reason: 'item $i and item $j overlap',
          );
        }
      }
    });

    test('outer items stay inside a typical phone screen', () {
      const size = Size(390, 844);
      const topReserved = 154.0;
      const bottomReserved = 84.0;
      final maxRadius = RadialLayoutPlanner.maxRadius(
        size,
        topReserved: topReserved,
        bottomReserved: bottomReserved,
      );
      final center = RadialLayoutPlanner.wheelCenter(
        size,
        topReserved: topReserved,
        bottomReserved: bottomReserved,
      );
      final rings = RadialLayoutPlanner.plan(
        appCount: RadialLayoutPlanner.capacity(maxRadius),
        maxRadius: maxRadius,
      );

      for (final ring in rings) {
        for (var i = 0; i < ring.count; i++) {
          final angle =
              -math.pi / 2 +
              RadialLayoutPlanner.phaseForRing(ring.index, ring.count) +
              (2 * math.pi * i / ring.count);
          final itemCenter = Offset(
            center.dx + ring.radius * math.cos(angle),
            center.dy + ring.radius * math.sin(angle),
          );
          final rect = Rect.fromCenter(
            center: itemCenter,
            width: RadialLayoutPlanner.itemWidth,
            height: RadialLayoutPlanner.itemHeight,
          );
          expect(rect.left, greaterThanOrEqualTo(0));
          expect(rect.right, lessThanOrEqualTo(size.width));
          expect(rect.top, greaterThanOrEqualTo(topReserved));
          expect(rect.bottom, lessThanOrEqualTo(size.height - bottomReserved));
        }
      }
    });
  });

  group('InstalledApp icons', () {
    test('decodes generic platform icon byte lists', () {
      final app = InstalledApp.fromMap(<String, dynamic>{
        'name': 'Settings',
        'packageName': 'com.android.settings',
        'iconBytes': <int>[137, 80, 78, 71],
      });

      expect(app.iconBytes, equals(Uint8List.fromList([137, 80, 78, 71])));
    });
  });

  group('RadialAppItem', () {
    testWidgets('renders real launcher icon bytes without initials', (
      tester,
    ) async {
      final app = RadialAppItemData(
        packageName: 'com.whatsapp',
        name: 'WhatsApp',
        iconBytes: dummyIconBytes(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: RadialAppItem(
                app: app,
                iconSize: RadialLayoutPlanner.iconSize,
                itemWidth: RadialLayoutPlanner.itemWidth,
              ),
            ),
          ),
        ),
      );

      expect(find.text('WhatsApp'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      expect(find.text('W'), findsNothing);
    });

    testWidgets('uses a neutral fallback only when icon bytes are missing', (
      tester,
    ) async {
      const app = RadialAppItemData(
        packageName: 'com.example.unknown',
        name: 'UnknownApp',
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: RadialAppItem(
                app: app,
                iconSize: RadialLayoutPlanner.iconSize,
                itemWidth: RadialLayoutPlanner.itemWidth,
              ),
            ),
          ),
        ),
      );

      expect(find.text('UnknownApp'), findsOneWidget);
      expect(find.byIcon(Icons.apps_rounded), findsOneWidget);
      expect(find.text('U'), findsNothing);
    });
  });

  group('Radial launcher with 81 apps', () {
    const channel = MethodChannel('com.o2launcher/bridge');

    setUp(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            switch (call.method) {
              case 'getInstalledApps':
                return syntheticApps(81);
              case 'getAppIcon':
                return dummyIconBytes();
              case 'openApp':
                return true;
              default:
                return null;
            }
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    testWidgets(
      'loads real icons, lays out non-overlapping items and searches',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pump();

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => showAppsCarouselSheet(context),
                  child: const Text('Open Radial'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Radial'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump();

        final itemFinder = find.byType(RadialAppItem);
        final items = tester.widgetList<RadialAppItem>(itemFinder).toList();
        expect(items.length, greaterThan(1));
        expect(items.every((item) => item.app.iconBytes != null), isTrue);
        expect(
          find.descendant(
            of: itemFinder,
            matching: find.byIcon(Icons.apps_rounded),
          ),
          findsNothing,
        );

        final rects = <Rect>[];
        for (var i = 0; i < items.length; i++) {
          rects.add(tester.getRect(itemFinder.at(i)));
        }
        for (var i = 0; i < rects.length; i++) {
          for (var j = i + 1; j < rects.length; j++) {
            expect(
              rects[i].overlaps(rects[j]),
              isFalse,
              reason: 'rendered app items $i and $j overlap',
            );
          }
        }

        await tester.enterText(find.byType(TextField), 'App 80');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pump();

        expect(
          find.descendant(of: itemFinder, matching: find.text('App 80')),
          findsOneWidget,
        );
        expect(itemFinder, findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('radial_close_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump();

        expect(find.byType(RadialAppItem), findsNothing);
      },
    );
  });
}
