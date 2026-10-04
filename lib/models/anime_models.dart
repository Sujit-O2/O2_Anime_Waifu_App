/// Core data models for the Anime Streaming Engine.
library;

import 'package:equatable/equatable.dart';

class AnimeItem with EquatableMixin {
  final String id;       // MAL ID or provider-specific ID
  final String title;
  final String description;
  final String coverUrl;
  final String status;   // 'Airing', 'Finished Airing', etc.
  final int totalEpisodes;
  final double score;
  final List<String> genres;

  const AnimeItem({
    required this.id,
    required this.title,
    this.description = '',
    this.coverUrl = '',
    this.status = 'Unknown',
    this.totalEpisodes = 0,
    this.score = 0.0,
    this.genres = const [],
  });

  /// #257: add serialization so items can be cached / restored from storage.
  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'coverUrl': coverUrl,
        'status': status,
        'totalEpisodes': totalEpisodes,
        'score': score,
        'genres': genres,
      };

  AnimeItem copyWith({
    String? id,
    String? title,
    String? description,
    String? coverUrl,
    String? status,
    int? totalEpisodes,
    double? score,
    List<String>? genres,
  }) =>
      AnimeItem(
        id: id ?? this.id,
        title: title ?? this.title,
        description: description ?? this.description,
        coverUrl: coverUrl ?? this.coverUrl,
        status: status ?? this.status,
        totalEpisodes: totalEpisodes ?? this.totalEpisodes,
        score: score ?? this.score,
        genres: genres != null ? List<String>.unmodifiable(genres) : this.genres,
      );

  factory AnimeItem.fromJson(Map<String, dynamic> map) {
    final rawScore = (map['score'] as num?)?.toDouble() ?? 0.0;
    final rawEpisodes = (map['totalEpisodes'] as num?)?.toInt() ?? 0;
    return AnimeItem(
      id: (map['id'] ?? '').toString(),
      title: (map['title'] ?? '').toString(),
      description: (map['description'] ?? '').toString(),
      coverUrl: (map['coverUrl'] ?? '').toString(),
      status: (map['status'] ?? 'Unknown').toString(),
      totalEpisodes: rawEpisodes < 0 ? 0 : rawEpisodes,
      score: rawScore.clamp(0.0, 10.0),
      genres: List<String>.unmodifiable(
        (map['genres'] as List?)?.map((e) => e.toString()) ?? const [],
      ),
    );
  }

  @override
  List<Object?> get props => [id, title, description, coverUrl, status, totalEpisodes, score, genres];
}

class AnimeEpisode with EquatableMixin {
  final String id;       // Episode identifier (for fetching sources)
  final int number;
  final String title;
  final bool isFiller;

  const AnimeEpisode({
    required this.id,
    required this.number,
    this.title = '',
    this.isFiller = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'number': number,
        'title': title,
        'isFiller': isFiller,
      };

  AnimeEpisode copyWith({
    String? id,
    int? number,
    String? title,
    bool? isFiller,
  }) =>
      AnimeEpisode(
        id: id ?? this.id,
        number: number ?? this.number,
        title: title ?? this.title,
        isFiller: isFiller ?? this.isFiller,
      );

  factory AnimeEpisode.fromJson(Map<String, dynamic> map) {
    final rawNumber = (map['number'] as num?)?.toInt() ?? 0;
    return AnimeEpisode(
      id: (map['id'] ?? '').toString(),
      number: rawNumber < 0 ? 0 : rawNumber,
      title: (map['title'] ?? '').toString(),
      isFiller: (map['isFiller'] as bool?) ?? false,
    );
  }

  @override
  List<Object?> get props => [id, number, title, isFiller];
}

class AnimeVideoSource with EquatableMixin {
  final String url;
  final String quality;  // '1080p', '720p', 'default', etc.
  final bool isM3U8;
  final Map<String, String>? headers;

  const AnimeVideoSource({
    required this.url,
    this.quality = 'default',
    this.isM3U8 = true,
    this.headers,
  });

  Map<String, dynamic> toJson() => {
        'url': url,
        'quality': quality,
        'isM3U8': isM3U8,
        if (headers != null) 'headers': headers,
      };

  AnimeVideoSource copyWith({
    String? url,
    String? quality,
    bool? isM3U8,
    Map<String, String>? headers,
  }) =>
      AnimeVideoSource(
        url: url ?? this.url,
        quality: quality ?? this.quality,
        isM3U8: isM3U8 ?? this.isM3U8,
        headers: headers ?? this.headers,
      );

  factory AnimeVideoSource.fromJson(Map<String, dynamic> map) {
    final rawHeaders = map['headers'] as Map?;
    final safeHeaders = rawHeaders?.map((key, value) => MapEntry(key.toString(), value.toString()));
    return AnimeVideoSource(
      url: (map['url'] ?? '').toString(),
      quality: (map['quality'] ?? 'default').toString(),
      isM3U8: (map['isM3U8'] as bool?) ?? true,
      headers: safeHeaders,
    );
  }

  @override
  List<Object?> get props => [url, quality, isM3U8, headers];
}
