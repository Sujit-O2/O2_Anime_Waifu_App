import 'dart:convert';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/anime_media/manga_service.dart';

class MangaReadingEntry {
  const MangaReadingEntry({
    required this.manga,
    required this.chapter,
    required this.source,
    required this.readAt,
  });

  final MangaItem manga;
  final ChapterItem chapter;
  final MangaSource source;
  final DateTime readAt;

  Map<String, dynamic> toJson() => {
    'mangaId': manga.id,
    'title': manga.title,
    'description': manga.description,
    'status': manga.status,
    'contentRating': manga.contentRating,
    'year': manga.year,
    'coverFileName': manga.coverFileName,
    'coverUrl': manga.externalCoverUrl ?? manga.coverUrl,
    'tags': manga.tags,
    'languages': manga.availableLanguages,
    'chapterId': chapter.id,
    'chapter': chapter.chapter,
    'chapterTitle': chapter.title,
    'volume': chapter.volume,
    'source': source.name,
    'readAt': readAt.toIso8601String(),
  };

  factory MangaReadingEntry.fromJson(Map<String, dynamic> json) {
    final sourceName = json['source']?.toString();
    final source = MangaSource.values.firstWhere(
      (value) => value.name == sourceName,
      orElse: () => MangaSource.dex,
    );
    final tags = (json['tags'] as List? ?? const []).map((e) => '$e').toList();
    final languages = (json['languages'] as List? ?? const [])
        .map((e) => '$e')
        .toList();
    final cover = json['coverUrl']?.toString();
    final manga = MangaItem(
      id: json['mangaId']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Unknown title',
      description: json['description']?.toString() ?? '',
      status: json['status']?.toString() ?? 'unknown',
      contentRating: json['contentRating']?.toString() ?? 'safe',
      year: (json['year'] as num?)?.toInt(),
      coverFileName: json['coverFileName']?.toString(),
      externalCoverUrl: cover,
      tags: tags,
      availableLanguages: languages,
    );
    final chapter = ChapterItem(
      id: json['chapterId']?.toString() ?? '',
      chapter: json['chapter']?.toString(),
      title: json['chapterTitle']?.toString(),
      volume: json['volume']?.toString(),
      pageCount: 0,
    );
    return MangaReadingEntry(
      manga: manga,
      chapter: chapter,
      source: source,
      readAt:
          DateTime.tryParse(json['readAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

class MangaReadingHistoryService {
  static const String _key = 'manga_reading_history_v1';
  static const int _maxEntries = 30;

  static Future<List<MangaReadingEntry>> getRecent() async {
    final raw = PrefsCache.instance.getStringList(_key) ?? const <String>[];
    final entries = <MangaReadingEntry>[];
    for (final value in raw) {
      try {
        final decoded = jsonDecode(value);
        if (decoded is Map) {
          entries.add(
            MangaReadingEntry.fromJson(Map<String, dynamic>.from(decoded)),
          );
        }
      } catch (_) {
        // Ignore corrupt history rows and keep the rest of the shelf usable.
      }
    }
    entries.sort((a, b) => b.readAt.compareTo(a.readAt));
    return entries;
  }

  static Future<void> record({
    required MangaItem manga,
    required ChapterItem chapter,
    required MangaSource source,
  }) async {
    final entries = await getRecent();
    entries.removeWhere(
      (entry) => entry.manga.id == manga.id && entry.source == source,
    );
    entries.insert(
      0,
      MangaReadingEntry(
        manga: manga,
        chapter: chapter,
        source: source,
        readAt: DateTime.now(),
      ),
    );
    if (entries.length > _maxEntries) {
      entries.removeRange(_maxEntries, entries.length);
    }
    await PrefsCache.instance.setStringList(
      _key,
      entries.map((entry) => jsonEncode(entry.toJson())).toList(),
    );
  }
}
