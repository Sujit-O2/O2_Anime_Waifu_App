// FEAT-GAME-004 — pure grid/placement logic tests (no widgets).

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/screens/games/room_decorator_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('RoomLayout bounds', () {
    test('in-bounds corners are valid, edges are not', () {
      final layout = RoomLayout();
      expect(layout.isInBounds(const RoomTile(0, 0)), isTrue);
      expect(
        layout.isInBounds(
          const RoomTile(RoomLayout.cols - 1, RoomLayout.rows - 1),
        ),
        isTrue,
      );
      expect(layout.isInBounds(const RoomTile(-1, 0)), isFalse);
      expect(layout.isInBounds(const RoomTile(0, -1)), isFalse);
      expect(layout.isInBounds(const RoomTile(RoomLayout.cols, 0)), isFalse);
      expect(layout.isInBounds(const RoomTile(0, RoomLayout.rows)), isFalse);
    });
  });

  group('RoomLayout placement', () {
    test('place succeeds on a free in-bounds tile and blocks the tile', () {
      final layout = RoomLayout();
      expect(layout.place('plant', const RoomTile(1, 2)), isTrue);
      expect(layout.canPlace(const RoomTile(1, 2)), isFalse);
      expect(layout.place('poster', const RoomTile(1, 2)), isFalse);
      expect(layout.placements, hasLength(1));
      expect(layout.itemAt(const RoomTile(1, 2))?.itemId, 'plant');
    });

    test('place fails out of bounds', () {
      final layout = RoomLayout();
      expect(layout.place('plant', const RoomTile(99, 99)), isFalse);
      expect(layout.placements, isEmpty);
    });

    test('removeAt returns the item and frees the tile', () {
      final layout = RoomLayout();
      layout.place('plushie', const RoomTile(2, 2));
      final removed = layout.removeAt(const RoomTile(2, 2));
      expect(removed?.itemId, 'plushie');
      expect(layout.canPlace(const RoomTile(2, 2)), isTrue);
      expect(layout.removeAt(const RoomTile(2, 2)), isNull);
    });

    test('move relocates to a free tile only', () {
      final layout = RoomLayout();
      layout.place('gaming_pc', const RoomTile(0, 0));
      layout.place('plant', const RoomTile(1, 0));
      expect(layout.move(const RoomTile(0, 0), const RoomTile(1, 0)), isFalse);
      expect(layout.move(const RoomTile(0, 0), const RoomTile(3, 3)), isTrue);
      expect(layout.itemAt(const RoomTile(3, 3))?.itemId, 'gaming_pc');
      expect(layout.itemAt(const RoomTile(0, 0)), isNull);
      expect(layout.move(const RoomTile(5, 5), const RoomTile(0, 0)), isFalse);
    });

    test('clear empties the room', () {
      final layout = RoomLayout();
      layout.place('lamp', const RoomTile(0, 0));
      layout.clear();
      expect(layout.placements, isEmpty);
    });

    test('JSON round-trip preserves placements', () {
      final layout = RoomLayout()
        ..place('poster', const RoomTile(0, 4))
        ..place('plant', const RoomTile(5, 0));
      final restored = RoomLayout.fromJson(layout.toJson());
      expect(restored.placements, hasLength(2));
      expect(restored.itemAt(const RoomTile(0, 4))?.itemId, 'poster');
      expect(restored.itemAt(const RoomTile(5, 0))?.itemId, 'plant');
    });

    test('fromJson drops out-of-bounds and duplicate tiles', () {
      final restored = RoomLayout.fromJson(<String, dynamic>{
        'placements': <dynamic>[
          <String, dynamic>{'itemId': 'plant', 'x': 0, 'y': 0},
          <String, dynamic>{'itemId': 'poster', 'x': 0, 'y': 0},
          <String, dynamic>{'itemId': 'rug', 'x': 99, 'y': 99},
        ],
      });
      expect(restored.placements, hasLength(1));
    });
  });

  group('catalog & economy', () {
    test('required furniture types are present with positive prices', () {
      for (final id in ['poster', 'plushie', 'gaming_pc', 'plant']) {
        final item = furnitureById(id);
        expect(item, isNotNull, reason: 'missing $id');
        expect(item!.price, greaterThan(0));
      }
      expect(furnitureById('nope'), isNull);
    });

    test('sell-back is half price rounded down', () {
      expect(sellBackPrice(furnitureById('poster')!), 25);
      expect(sellBackPrice(furnitureById('plant')!), 20);
    });
  });

  group('RoomCoinWallet', () {
    setUp(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues(<String, Object>{});
      PrefsCache.reset();
      await PrefsCache.ensureInitialized();
    });

    tearDown(() => PrefsCache.reset());

    test('seed balance, spend, and insufficient funds', () async {
      expect(RoomCoinWallet.balance, RoomCoinWallet.seedBalance);
      expect(RoomCoinWallet.canAfford(100), isTrue);
      expect(await RoomCoinWallet.spend(100), isTrue);
      expect(RoomCoinWallet.balance, RoomCoinWallet.seedBalance - 100);
      expect(await RoomCoinWallet.spend(999999), isFalse);
      expect(RoomCoinWallet.balance, RoomCoinWallet.seedBalance - 100);
      await RoomCoinWallet.add(50);
      expect(RoomCoinWallet.balance, RoomCoinWallet.seedBalance - 50);
    });

    test('layout persists through PrefsCache JSON', () async {
      final layout = RoomLayout()..place('plushie', const RoomTile(2, 1));
      await RoomCoinWallet.saveLayout(layout);
      final loaded = RoomCoinWallet.loadLayout();
      expect(loaded.itemAt(const RoomTile(2, 1))?.itemId, 'plushie');
    });
  });
}
