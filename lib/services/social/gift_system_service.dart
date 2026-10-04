import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';

import 'dart:convert';

class Gift {
  final String id;
  final String name;
  final String description;
  final String iconPath;
  final int rarity;

  Gift({
    required this.id,
    required this.name,
    required this.description,
    required this.iconPath,
    this.rarity = 1,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'iconPath': iconPath,
    'rarity': rarity,
  };

  factory Gift.fromJson(Map<String, dynamic> json) => Gift(
    id: json['id'] as String,
    name: json['name'] as String,
    description: json['description'] as String,
    iconPath: json['iconPath'] as String,
    rarity: json['rarity'] as int? ?? 1,
  );
}

class GiftSystemService {
  static const String _unlockedKey = 'unlocked_gifts_v1';

  static final List<Gift> _allGifts = [
    Gift(
      id: 'heart',
      name: 'Heart',
      description: 'A loving heart',
      iconPath: '❤️',
      rarity: 1,
    ),
    Gift(
      id: 'flower',
      name: 'Flower',
      description: 'A beautiful flower',
      iconPath: '🌸',
      rarity: 1,
    ),
    Gift(
      id: 'star',
      name: 'Star',
      description: 'A twinkling star',
      iconPath: '⭐',
      rarity: 2,
    ),
    Gift(
      id: 'moon',
      name: 'Moon',
      description: 'Lunar beauty',
      iconPath: '🌙',
      rarity: 2,
    ),
    Gift(
      id: 'sparkle',
      name: 'Sparkle',
      description: 'Magical sparkles',
      iconPath: '✨',
      rarity: 3,
    ),
  ];

  static List<Gift> getAllGifts() => _allGifts;

  static Future<List<Gift>> getUnlockedGifts() async {
    final prefs = PrefsCache.instance;
    final raw = prefs.getString(_unlockedKey) ?? '[]';
    try {
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => Gift.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e, st) {
      return [];
    }
  }

  static Future<void> unlockGift(Gift gift) async {
    final gifts = await getUnlockedGifts();
    if (!gifts.any((g) => g.id == gift.id)) {
      gifts.add(gift);
      final prefs = PrefsCache.instance;
      await prefs.setString(
        _unlockedKey,
        jsonEncode(gifts.map((g) => g.toJson()).toList()),
      );
    }
  }

  static Future<void> resetGifts() async {
    final prefs = PrefsCache.instance;
    await prefs.remove(_unlockedKey);
  }
}
