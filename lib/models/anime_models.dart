/// Core data models for the Anime Streaming Engine.
library;

class AnimeItem {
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

  factory AnimeItem.fromJson(Map<String, dynamic> map) => AnimeItem(
        id: (map['id'] ?? '').toString(),
        title: (map['title'] ?? '').toString(),
        description: (map['description'] ?? '').toString(),
        coverUrl: (map['coverUrl'] ?? '').toString(),
        status: (map['status'] ?? 'Unknown').toString(),
        totalEpisodes: (map['totalEpisodes'] as num?)?.toInt() ?? 0,
        score: (map['score'] as num?)?.toDouble() ?? 0.0,
        genres: (map['genres'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      );
}

class AnimeEpisode {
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

  factory AnimeEpisode.fromJson(Map<String, dynamic> map) => AnimeEpisode(
        id: (map['id'] ?? '').toString(),
        number: (map['number'] as num?)?.toInt() ?? 0,
        title: (map['title'] ?? '').toString(),
        isFiller: (map['isFiller'] as bool?) ?? false,
      );
}

class AnimeVideoSource {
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

  factory AnimeVideoSource.fromJson(Map<String, dynamic> map) => AnimeVideoSource(
        url: (map['url'] ?? '').toString(),
        quality: (map['quality'] ?? 'default').toString(),
        isM3U8: (map['isM3U8'] as bool?) ?? true,
        headers: (map['headers'] as Map?)?.cast<String, String>(),
      );
}


