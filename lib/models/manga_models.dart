import 'package:equatable/equatable.dart';
// fallback if needed

/// #258: MangaDex cover host moved to a single constant so a base-URL change
/// (or regional mirror) only needs one edit.
const String kMangaDexCoverBase = 'https://uploads.mangadex.org/covers';

class MangaItem extends Equatable {
  final String id;
  final String title;
  final String description;
  final String status;
  final String contentRating;
  final int? year;
  final String? coverFileName; // Used by MangaDex
  final String? externalCoverUrl; // Used by external scrapers
  final List<String> tags;
  final List<String> availableLanguages;

  const MangaItem({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    required this.contentRating,
    this.year,
    this.coverFileName,
    this.externalCoverUrl,
    required this.tags,
    required this.availableLanguages,
  });

  String? get coverUrl {
    if (externalCoverUrl != null) return externalCoverUrl;
    if (coverFileName != null) return '$kMangaDexCoverBase/$id/$coverFileName.256.jpg';
    return null;
  }

  String? get coverUrlFull {
    if (externalCoverUrl != null) return externalCoverUrl;
    if (coverFileName != null) return '$kMangaDexCoverBase/$id/$coverFileName';
    return null;
  }

  MangaItem copyWith({
    String? id,
    String? title,
    String? description,
    String? status,
    String? contentRating,
    int? year,
    String? coverFileName,
    String? externalCoverUrl,
    List<String>? tags,
    List<String>? availableLanguages,
  }) =>
      MangaItem(
        id: id ?? this.id,
        title: title ?? this.title,
        description: description ?? this.description,
        status: status ?? this.status,
        contentRating: contentRating ?? this.contentRating,
        year: year ?? this.year,
        coverFileName: coverFileName ?? this.coverFileName,
        externalCoverUrl: externalCoverUrl ?? this.externalCoverUrl,
        tags: tags != null ? List<String>.unmodifiable(tags) : this.tags,
        availableLanguages: availableLanguages != null
            ? List<String>.unmodifiable(availableLanguages)
            : this.availableLanguages,
      );

  factory MangaItem.fromJson(Map<String, dynamic> json) {
    final attrs = json['attributes'] as Map? ?? {};
    final titleMap = attrs['title'] as Map? ?? {};
    final title = (titleMap['en'] ?? titleMap.values.firstOrNull ?? '').toString();

    final descMap = attrs['description'] as Map? ?? {};
    final description = (descMap['en'] ?? descMap.values.firstOrNull ?? '').toString();

    final rels = json['relationships'] as List? ?? [];
    String? coverFileName;
    for (final r in rels) {
      if (r is Map) {
        if (r['type'] == 'cover_art') {
          final coverAttrs = r['attributes'] as Map?;
          coverFileName = coverAttrs?['fileName']?.toString();
          break;
        }
      }
    }

    final tagList = (attrs['tags'] as List? ?? []).map((t) {
      if (t is Map) {
        final tAttrs = t['attributes'] as Map? ?? {};
        final nameMap = tAttrs['name'] as Map? ?? {};
        return (nameMap['en'] ?? '').toString();
      }
      return '';
    }).where((t) => t.isNotEmpty).toList();

    final langs = (attrs['availableTranslatedLanguages'] as List? ?? []).map((e) => e.toString()).toList();

    return MangaItem(
      id: json['id'].toString(),
      title: title,
      description: description,
      status: attrs['status']?.toString() ?? 'unknown',
      contentRating: attrs['contentRating']?.toString() ?? 'safe',
      year: attrs['year'] as int?,
      coverFileName: coverFileName,
      tags: List<String>.unmodifiable(tagList),
      availableLanguages: List<String>.unmodifiable(langs),
    );
  }
    }

    final tagList = (attrs['tags'] as List<dynamic>? ?? []).map((t) {
      final tAttrs = (t as Map<String, dynamic>)['attributes'] as Map<String, dynamic>;
      final nameMap = tAttrs['name'] as Map<String, dynamic>? ?? {};
      return (nameMap['en'] ?? '') as String;
    }).where((t) => t.isNotEmpty).toList();

    final langs = (attrs['availableTranslatedLanguages'] as List<dynamic>? ?? []).cast<String>();

    return MangaItem(
      id: json['id'] as String,
      title: title,
      description: description,
      status: (attrs['status'] as String?) ?? 'unknown',
      contentRating: (attrs['contentRating'] as String?) ?? 'safe',
      year: attrs['year'] as int?,
      coverFileName: coverFileName,
      tags: List<String>.unmodifiable(tagList),
      availableLanguages: List<String>.unmodifiable(langs),
    );
  }

  @override
  List<Object?> get props => [id, title, description, status, contentRating, year, coverFileName, externalCoverUrl, tags, availableLanguages];
}

class ChapterItem extends Equatable {
  final String id;
  final String? volume;
  final String? chapter;
  final String? title;
  final String? publishedAt;
  final int pageCount;

  const ChapterItem({
    required this.id,
    this.volume,
    this.chapter,
    this.title,
    this.publishedAt,
    required this.pageCount,
  });

  String get displayTitle {
    final chNum = chapter != null ? 'Ch. $chapter' : '';
    final vol = volume != null ? 'Vol. $volume ' : '';
    final extra = title != null && title!.isNotEmpty ? ' — $title' : '';
    return '$vol$chNum$extra'.trim();
  }

  ChapterItem copyWith({
    String? id,
    String? volume,
    String? chapter,
    String? title,
    String? publishedAt,
    int? pageCount,
  }) =>
      ChapterItem(
        id: id ?? this.id,
        volume: volume ?? this.volume,
        chapter: chapter ?? this.chapter,
        title: title ?? this.title,
        publishedAt: publishedAt ?? this.publishedAt,
        pageCount: pageCount ?? this.pageCount,
      );

  factory ChapterItem.fromJson(Map<String, dynamic> json) {
    final attrs = json['attributes'] as Map? ?? {};
    return ChapterItem(
      id: json['id'].toString(),
      volume: attrs['volume']?.toString(),
      chapter: attrs['chapter']?.toString(),
      title: attrs['title']?.toString(),
      publishedAt: attrs['publishAt']?.toString(),
      pageCount: (attrs['pages'] as int?) ?? 0,
    );
  }

  @override
  List<Object?> get props => [id, volume, chapter, title, publishedAt, pageCount];
}

class ChapterPages extends Equatable {
  final String chapterId;
  final List<String> pageUrls;
  ChapterPages({required this.chapterId, required List<String> pageUrls})
      : pageUrls = List<String>.unmodifiable(pageUrls);

  @override
  List<Object?> get props => [chapterId, pageUrls];
}

class TagItem extends Equatable {
  final String id;
  final String name;
  final String group;
  const TagItem({required this.id, required this.name, required this.group});

  factory TagItem.fromJson(Map<String, dynamic> json) {
    final attrs = json['attributes'] as Map? ?? {};
    final nameMap = attrs['name'] as Map? ?? {};
    return TagItem(
      id: json['id'].toString(),
      name: (nameMap['en'] ?? '').toString(),
      group: attrs['group']?.toString() ?? '',
    );
  }

  @override
  List<Object?> get props => [id, name, group];
}

class MangaGenres extends Equatable {
  static const Map<String, String> popular = {
    '🔥 Action': 'id_action',
    '💕 Romance': 'id_romance',
    '😂 Comedy': 'id_comedy',
    '🗡️ Fantasy': 'id_fantasy',
    '🚀 Sci-Fi': 'id_scifi',
    '🎭 Drama': 'id_drama',
    '🔞 Adult': 'id_adult', // Used purely for UI switching
  };

  @override
  List<Object?> get props => [];
}


