// FEAT-GAME-004 — Virtual Room Decorator & Furniture Shop.
//
// Isometric-ish 2.5D room (CustomPainter grid tiles, wall/floor), a
// furniture catalog drawn with emoji/shapes (no new assets), and a shop
// priced in affection coins. Coin balance and room layout persist via
// [PrefsCache] JSON. There is no shared coin wallet in
// `lib/services/games_gamification/` (battle/raid coins are in-memory
// reward data only), so this feature keeps its own seeded wallet.

import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:anime_waifu/core/cache/prefs_cache.dart';

// ── Pure grid / placement logic (unit-tested without widgets) ─────────────

/// A tile on the room grid.
@immutable
class RoomTile {
  const RoomTile(this.x, this.y);

  final int x;
  final int y;

  @override
  bool operator ==(Object other) =>
      other is RoomTile && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'RoomTile($x, $y)';
}

/// One catalog entry. [emoji] is drawn in place of an asset image.
@immutable
class FurnitureItem {
  const FurnitureItem({
    required this.id,
    required this.name,
    required this.emoji,
    required this.price,
  });

  final String id;
  final String name;
  final String emoji;

  /// Price in affection coins.
  final int price;
}

/// A furniture instance placed on a tile.
@immutable
class PlacedItem {
  const PlacedItem({required this.itemId, required this.tile});

  final String itemId;
  final RoomTile tile;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'itemId': itemId,
        'x': tile.x,
        'y': tile.y,
      };

  factory PlacedItem.fromJson(Map<String, dynamic> json) => PlacedItem(
        itemId: json['itemId'] as String,
        tile: RoomTile(
          (json['x'] as num).toInt(),
          (json['y'] as num).toInt(),
        ),
      );
}

/// Pure room layout: bounds + occupancy rules, JSON (de)serialization.
class RoomLayout {
  static const int cols = 6;
  static const int rows = 5;
  static const int maxItems = 30;

  final List<PlacedItem> placements;

  RoomLayout([List<PlacedItem>? placements])
      : placements = placements ?? <PlacedItem>[];

  bool isInBounds(RoomTile tile) =>
      tile.x >= 0 && tile.x < cols && tile.y >= 0 && tile.y < rows;

  /// Index into [placements] occupying [tile], or -1 when free.
  int indexAt(RoomTile tile) =>
      placements.indexWhere((PlacedItem p) => p.tile == tile);

  PlacedItem? itemAt(RoomTile tile) {
    final i = indexAt(tile);
    return i < 0 ? null : placements[i];
  }

  bool canPlace(RoomTile tile) =>
      isInBounds(tile) && indexAt(tile) < 0 && placements.length < maxItems;

  /// Places [itemId] on [tile]; returns false when the tile is out of
  /// bounds, already occupied, or the room is full.
  bool place(String itemId, RoomTile tile) {
    if (!canPlace(tile)) return false;
    placements.add(PlacedItem(itemId: itemId, tile: tile));
    return true;
  }

  /// Removes the item on [tile]; returns the removed item or null.
  PlacedItem? removeAt(RoomTile tile) {
    final i = indexAt(tile);
    if (i < 0) return null;
    return placements.removeAt(i);
  }

  /// Moves the item on [from] to [to]; false when [from] is empty or
  /// [to] is invalid/occupied.
  bool move(RoomTile from, RoomTile to) {
    final i = indexAt(from);
    if (i < 0 || !isInBounds(to) || indexAt(to) >= 0) return false;
    placements[i] = PlacedItem(itemId: placements[i].itemId, tile: to);
    return true;
  }

  void clear() => placements.clear();

  Map<String, dynamic> toJson() => <String, dynamic>{
        'placements': placements.map((PlacedItem p) => p.toJson()).toList(),
      };

  factory RoomLayout.fromJson(Map<String, dynamic> json) {
    final raw = json['placements'];
    final items = <PlacedItem>[];
    if (raw is List) {
      for (final entry in raw) {
        if (entry is Map<String, dynamic>) {
          final placed = PlacedItem.fromJson(entry);
          // Re-validate so a corrupt/hand-edited payload can't overflow
          // the grid or stack two items on one tile.
          if (items.every((PlacedItem p) => p.tile != placed.tile) &&
              placed.tile.x >= 0 &&
              placed.tile.x < cols &&
              placed.tile.y >= 0 &&
              placed.tile.y < rows) {
            items.add(placed);
          }
        }
      }
    }
    return RoomLayout(items);
  }
}

/// Furniture catalog (emoji-drawn; no assets).
const List<FurnitureItem> furnitureCatalog = <FurnitureItem>[
  FurnitureItem(id: 'poster', name: 'Anime Poster', emoji: '🖼️', price: 50),
  FurnitureItem(id: 'plushie', name: 'Plushie', emoji: '🧸', price: 80),
  FurnitureItem(id: 'gaming_pc', name: 'Gaming PC', emoji: '🖥️', price: 200),
  FurnitureItem(id: 'plant', name: 'Plant', emoji: '🪴', price: 40),
  FurnitureItem(id: 'lamp', name: 'Lamp', emoji: '💡', price: 60),
  FurnitureItem(id: 'bookshelf', name: 'Bookshelf', emoji: '📚', price: 120),
  FurnitureItem(id: 'rug', name: 'Rug', emoji: '🟥', price: 70),
  FurnitureItem(id: 'cat_bed', name: 'Cat Bed', emoji: '🐱', price: 90),
  FurnitureItem(id: 'tent', name: 'Tent', emoji: '⛺', price: 150),
  FurnitureItem(id: 'star_lights', name: 'Star Lights', emoji: '✨', price: 110),
];

FurnitureItem? furnitureById(String id) {
  for (final item in furnitureCatalog) {
    if (item.id == id) return item;
  }
  return null;
}

/// Sell-back value: half the purchase price, rounded down.
int sellBackPrice(FurnitureItem item) => item.price ~/ 2;

/// Persisted affection-coin wallet for the room shop.
class RoomCoinWallet {
  static const String _coinsKey = 'room_decorator_coins_v1';
  static const String _layoutKey = 'room_decorator_layout_v1';
  static const int seedBalance = 500;

  static int get balance {
    return PrefsCache.getInt(_coinsKey) ?? seedBalance;
  }

  static Future<void> _setBalance(int value) async {
    await PrefsCache.setInt(_coinsKey, value.clamp(0, 999999));
  }

  static bool canAfford(int price) => balance >= price;

  /// Spends [amount]; false (no deduction) when the balance is too low.
  static Future<bool> spend(int amount) async {
    if (amount < 0 || balance < amount) return false;
    await _setBalance(balance - amount);
    return true;
  }

  static Future<void> add(int amount) async {
    if (amount <= 0) return;
    await _setBalance(balance + amount);
  }

  // ── Layout persistence ─────────────────────────────────────────────────

  static RoomLayout loadLayout() {
    final raw = PrefsCache.getString(_layoutKey);
    if (raw == null || raw.isEmpty) return RoomLayout();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return RoomLayout.fromJson(decoded);
      }
    } catch (_) {
      // Corrupt JSON — start from an empty room rather than crash.
    }
    return RoomLayout();
  }

  static Future<void> saveLayout(RoomLayout layout) async {
    await PrefsCache.setString(_layoutKey, jsonEncode(layout.toJson()));
  }
}

// ── Isometric-ish 2.5D room painter ────────────────────────────────────────

class _RoomPainter extends CustomPainter {
  _RoomPainter({
    required this.layout,
    required this.highlight,
    required this.tileW,
    required this.tileH,
    required this.originX,
    required this.originY,
  });

  final RoomLayout layout;
  final RoomTile? highlight;
  final double tileW;
  final double tileH;
  final double originX;
  final double originY;

  /// Center of tile (x, y) in the isometric projection.
  Offset tileCenter(int x, int y) => Offset(
        originX + (x - y) * tileW / 2 + tileW / 2,
        originY + (x + y) * tileH / 2 + tileH / 2,
      );

  Path _tilePath(int x, int y) {
    final c = tileCenter(x, y);
    final path = Path()
      ..moveTo(c.dx, c.dy - tileH / 2)
      ..lineTo(c.dx + tileW / 2, c.dy)
      ..lineTo(c.dx, c.dy + tileH / 2)
      ..lineTo(c.dx - tileW / 2, c.dy)
      ..close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Wall (back) and floor (front) blocks for the 2.5D look.
    final wallPaint = Paint()..color = const Color(0xFF3A2B52);
    final floorPaint = Paint()..color = const Color(0xFF241A38);
    final wallRect = Rect.fromLTWH(
      originX - tileW,
      originY - tileH * 2.2,
      (RoomLayout.cols + RoomLayout.rows) * tileW / 2 + tileW * 2,
      tileH * 2.2,
    );
    canvas.drawRect(wallRect, wallPaint);

    // Floor tiles, far-to-near so items sort naturally.
    for (var y = 0; y < RoomLayout.rows; y++) {
      for (var x = 0; x < RoomLayout.cols; x++) {
        final isHighlight = highlight != null &&
            highlight!.x == x &&
            highlight!.y == y;
        canvas.drawPath(
          _tilePath(x, y),
          Paint()
            ..color = isHighlight
                ? const Color(0xFFFFD54F)
                : ((x + y) % 2 == 0
                    ? const Color(0xFF4A3566)
                    : const Color(0xFF42305C)),
        );
      }
    }
    canvas.drawRect(
      Rect.fromLTWH(
        originX - tileW,
        originY + (RoomLayout.cols + RoomLayout.rows - 1) * tileH / 2,
        (RoomLayout.cols + RoomLayout.rows) * tileW / 2 + tileW * 2,
        tileH,
      ),
      floorPaint,
    );

    // Placed items, back-to-front (by x+y) for a little depth.
    final sorted = layout.placements.toList()
      ..sort((a, b) => (a.tile.x + a.tile.y).compareTo(b.tile.x + b.tile.y));
    for (final placed in sorted) {
      final item = furnitureById(placed.itemId);
      if (item == null) continue;
      final c = tileCenter(placed.tile.x, placed.tile.y);
      final tp = TextPainter(
        text: TextSpan(
          text: item.emoji,
          style: TextStyle(fontSize: tileH * 0.9),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(c.dx - tp.width / 2, c.dy - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _RoomPainter oldDelegate) =>
      oldDelegate.layout != layout ||
      oldDelegate.highlight != highlight ||
      oldDelegate.tileW != tileW ||
      oldDelegate.tileH != tileH ||
      oldDelegate.originX != originX ||
      oldDelegate.originY != originY;
}

// ── Page ───────────────────────────────────────────────────────────────────

class RoomDecoratorPage extends StatefulWidget {
  const RoomDecoratorPage({super.key});

  @override
  State<RoomDecoratorPage> createState() => _RoomDecoratorPageState();
}

class _RoomDecoratorPageState extends State<RoomDecoratorPage> {
  late RoomLayout _layout;
  int _coins = RoomCoinWallet.seedBalance;
  String? _selectedItemId;
  RoomTile? _highlight;

  static const double _tileW = 72;
  static const double _tileH = 36;

  @override
  void initState() {
    super.initState();
    _layout = RoomCoinWallet.loadLayout();
    _coins = RoomCoinWallet.balance;
  }

  Future<void> _persist() async {
    await RoomCoinWallet.saveLayout(_layout);
  }

  /// Converts a tap offset into a grid tile (inverse of the iso projection).
  RoomTile? _tileFromOffset(Offset local) {
    const originX = 24.0;
    const originY = 96.0;
    final dx = local.dx - originX - _tileW / 2;
    final dy = local.dy - originY - _tileH / 2;
    final gx = (dx / (_tileW / 2) + dy / (_tileH / 2)) / 2;
    final gy = (dy / (_tileH / 2) - dx / (_tileW / 2)) / 2;
    final tile = RoomTile(gx.round(), gy.round());
    return _layout.isInBounds(tile) ? tile : null;
  }

  Future<void> _onRoomTap(Offset local) async {
    final tile = _tileFromOffset(local);
    if (tile == null) return;
    setState(() => _highlight = tile);

    // Tap a placed item to remove it (with a half-price sell-back).
    final existing = _layout.itemAt(tile);
    if (existing != null) {
      final item = furnitureById(existing.itemId);
      final removed = _layout.removeAt(tile);
      if (removed != null && item != null) {
        await RoomCoinWallet.add(sellBackPrice(item));
        _coins = RoomCoinWallet.balance;
        await _persist();
        if (!mounted) return;
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Removed ${item.name} (+${sellBackPrice(item)} 🪙)',
            ),
          ),
        );
      }
      return;
    }

    // Tap an empty tile to place the selected item (purchases first).
    if (_selectedItemId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pick furniture from the catalog below')),
      );
      return;
    }
    final selectedItemId = _selectedItemId;
    if (selectedItemId == null) return;
    final item = furnitureById(selectedItemId);
    if (item == null) return;

    final paid = await RoomCoinWallet.spend(item.price);
    if (!paid) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Not enough coins for ${item.name} (${item.price} 🪙)',
          ),
        ),
      );
      return;
    }
    if (_layout.place(item.id, tile)) {
      _coins = RoomCoinWallet.balance;
      await _persist();
      if (!mounted) return;
      setState(() {});
    } else {
      // Placement failed after payment — refund.
      await RoomCoinWallet.add(item.price);
      _coins = RoomCoinWallet.balance;
      if (!mounted) return;
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedId = _selectedItemId;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Virtual Room Decorator'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Chip(
              avatar: const Text('🪙'),
              label: Text('$_coins'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              selectedId == null
                  ? 'Tap a catalog item, then tap a tile to place it. Tap a placed item to remove it.'
                  : 'Placing: ${furnitureById(selectedId)?.name ?? ''} — tap a tile.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth.isFinite
                    ? constraints.maxWidth
                    : 360.0;
                final height = constraints.maxHeight.isFinite
                    ? constraints.maxHeight
                    : 280.0;
                return GestureDetector(
                  onTapDown: (details) => _onRoomTap(details.localPosition),
                  child: CustomPaint(
                    size: Size(width, height),
                    painter: _RoomPainter(
                      layout: _layout,
                      highlight: _highlight,
                      tileW: _tileW,
                      tileH: _tileH,
                      originX: 24,
                      originY: 96,
                    ),
                  ),
                );
              },
            ),
          ),
          const Divider(height: 1),
          SizedBox(
            height: 132,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: furnitureCatalog.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final item = furnitureCatalog[index];
                final selected = _selectedItemId == item.id;
                final placedCount = _layout.placements
                    .where((PlacedItem p) => p.itemId == item.id)
                    .length;
                return InkWell(
                  onTap: () =>
                      setState(() => _selectedItemId = selected ? null : item.id),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 104,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: selected
                          ? Theme.of(context).colorScheme.primaryContainer
                          : Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                      border: selected
                          ? Border.all(
                              color: Theme.of(context).colorScheme.primary,
                              width: 2,
                            )
                          : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(item.emoji,
                            style: const TextStyle(fontSize: 28)),
                        const SizedBox(height: 4),
                        Text(
                          item.name,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text('${item.price} 🪙',
                            style: Theme.of(context).textTheme.bodySmall),
                        if (placedCount > 0)
                          Text('×$placedCount placed',
                              style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: _layout.placements.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () async {
                setState(_layout.clear);
                await _persist();
              },
              icon: const Icon(Icons.cleaning_services),
              label: const Text('Clear room'),
            ),
    );
  }
}
