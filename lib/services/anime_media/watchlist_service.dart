import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:convert';

/// Unified watchlist for both anime and manga.
/// Stores locally in SharedPrefs, can sync to Firestore later.
class WatchlistService {
  static const String _animeKey = 'watchlist_anime';
  static const String _mangaKey = 'watchlist_manga';

  // ── Anime Watchlist ──

  static Future<List<WatchlistItem>> getAnimeWatchlist() async {
    final prefs = PrefsCache.instance;
    final raw = prefs.getStringList(_animeKey) ?? [];
    final list = <WatchlistItem>[];
    for (final s in raw) {
      try {
        final decoded = jsonDecode(s);
        if (decoded is Map<String, dynamic>) {
          list.add(WatchlistItem.fromJson(decoded));
        } else if (decoded is Map) {
          list.add(WatchlistItem.fromJson(Map<String, dynamic>.from(decoded)));
        }
      } catch (_) { /* skip corrupt stored entry; keep defaults */ }
    }
    return list;
  }

  static Future<void> addAnime(WatchlistItem item) async {
    final list = await getAnimeWatchlist();
    final existing = list.indexWhere((e) => e.id == item.id);
    if (existing >= 0) {
      list[existing] = item;
    } else {
      list.insert(0, item);
    }
    await _saveAnimeList(list);
  }

  static Future<void> removeAnime(String id) async {
    final list = await getAnimeWatchlist();
    list.removeWhere((e) => e.id == id);
    await _saveAnimeList(list);
  }

  static Future<bool> isAnimeFavorited(String id) async {
    final list = await getAnimeWatchlist();
    return list.any((e) => e.id == id);
  }

  static Future<void> _saveAnimeList(List<WatchlistItem> list) async {
    final prefs = PrefsCache.instance;
    await prefs.setStringList(
      _animeKey,
      list.map((e) => jsonEncode(e.toJson())).toList(),
    );
  }

  // ── Manga Watchlist ──

  static Future<List<WatchlistItem>> getMangaWatchlist() async {
    final prefs = PrefsCache.instance;
    final raw = prefs.getStringList(_mangaKey) ?? [];
    final list = <WatchlistItem>[];
    for (final s in raw) {
      try {
        final decoded = jsonDecode(s);
        if (decoded is Map<String, dynamic>) {
          list.add(WatchlistItem.fromJson(decoded));
        } else if (decoded is Map) {
          list.add(WatchlistItem.fromJson(Map<String, dynamic>.from(decoded)));
        }
      } catch (_) { /* skip corrupt stored entry; keep defaults */ }
    }
    return list;
  }

  static Future<void> addManga(WatchlistItem item) async {
    final list = await getMangaWatchlist();
    final existing = list.indexWhere((e) => e.id == item.id);
    if (existing >= 0) {
      list[existing] = item;
    } else {
      list.insert(0, item);
    }
    await _saveMangaList(list);
  }

  /// Counts each genre at most once per saved title, so repeated tags do not
  /// overweight one item in a user's taste profile.
  static Map<String, int> genrePreferences(Iterable<WatchlistItem> items) {
    final weights = <String, int>{};
    for (final item in items) {
      final genres = item.genres
          .map(_normalizeGenre)
          .where((genre) => genre.isNotEmpty)
          .toSet();
      for (final genre in genres) {
        weights.update(genre, (count) => count + 1, ifAbsent: () => 1);
      }
    }
    return Map<String, int>.unmodifiable(weights);
  }

  /// Stable taste ordering that keeps every catalogue item visible.
  static List<T> rankByGenrePreferences<T>({
    required Iterable<T> items,
    required List<String> Function(T) genresOf,
    required Map<String, int> preferences,
  }) {
    final values = items.toList(growable: false);
    if (preferences.isEmpty || values.length < 2) return values;
    final weights = <String, int>{
      for (final entry in preferences.entries)
        _normalizeGenre(entry.key): entry.value,
    };
    final ranked = values.indexed.map((entry) {
      final score = genresOf(entry.$2)
          .map(_normalizeGenre)
          .toSet()
          .fold<int>(0, (sum, genre) => sum + (weights[genre] ?? 0));
      return (index: entry.$1, item: entry.$2, score: score);
    }).toList();
    ranked.sort((a, b) {
      final scoreOrder = b.score.compareTo(a.score);
      return scoreOrder != 0 ? scoreOrder : a.index.compareTo(b.index);
    });
    return ranked.map((entry) => entry.item).toList(growable: false);
  }

  static String _normalizeGenre(String genre) =>
      genre.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  static Future<void> removeManga(String id) async {
    final list = await getMangaWatchlist();
    list.removeWhere((e) => e.id == id);
    await _saveMangaList(list);
  }

  static Future<bool> isMangaFavorited(String id) async {
    final list = await getMangaWatchlist();
    return list.any((e) => e.id == id);
  }

  static Future<void> _saveMangaList(List<WatchlistItem> list) async {
    final prefs = PrefsCache.instance;
    await prefs.setStringList(
      _mangaKey,
      list.map((e) => jsonEncode(e.toJson())).toList(),
    );
  }
}

/// A single item in the watchlist (works for both anime and manga).
class WatchlistItem {
  final String id;
  final String title;
  final String coverUrl;
  final String type; // 'anime' or 'manga'
  final List<String> genres;
  final DateTime addedAt;
  late final String searchTitle = title.toLowerCase();

  WatchlistItem({
    required this.id,
    required this.title,
    required this.coverUrl,
    required this.type,
    this.genres = const <String>[],
    DateTime? addedAt,
  }) : addedAt = addedAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'coverUrl': coverUrl,
    'type': type,
    'genres': genres,
    'addedAt': addedAt.toIso8601String(),
  };

  factory WatchlistItem.fromJson(Map<String, dynamic> j) => WatchlistItem(
    id: j['id']?.toString() ?? '',
    title: j['title']?.toString() ?? '',
    coverUrl: j['coverUrl']?.toString() ?? '',
    type: j['type']?.toString() ?? 'anime',
    genres: (j['genres'] as List?)
            ?.map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList() ??
        const [],
    addedAt: DateTime.tryParse(j['addedAt']?.toString() ?? '') ?? DateTime.now(),
  );
}
