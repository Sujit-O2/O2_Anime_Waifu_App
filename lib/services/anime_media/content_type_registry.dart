import 'package:anime_waifu/utils/app_logger.dart';

// ---------------------------------------------------------------------------
// C63 — Content Type & Media Source Support
// ContentTypeRegistry maps URL patterns to typed content handlers, providing
// a single routing point for all media ingestion paths.
// ---------------------------------------------------------------------------

const _kTag = 'ContentTypeRegistry';

// ── Abstract handler ──────────────────────────────────────────────────────────

/// Abstract contract for a content handler.
abstract class ContentHandler {
  /// Returns `true` when this handler can process [url].
  bool canHandle(String url);

  /// Loads content from [url] and returns a generic result object.
  /// The concrete type depends on the handler implementation.
  Future<Object?> load(String url);
}

// ── Built-in handlers ─────────────────────────────────────────────────────────

class _AnimeHandler extends ContentHandler {
  @override
  bool canHandle(String url) =>
      url.contains('/anime') ||
      url.contains('anilist') ||
      url.contains('myanimelist') ||
      url.endsWith('.anime');

  @override
  Future<Object?> load(String url) async {
    AppLogger.debug(_kTag, 'AnimeHandler loading: $url');
    // Delegate to the free_apis_service or similar in full integration.
    return {'type': 'anime', 'url': url};
  }
}

class _MangaHandler extends ContentHandler {
  @override
  bool canHandle(String url) =>
      url.contains('/manga') ||
      url.contains('mangadex') ||
      url.contains('mangakakalot') ||
      url.endsWith('.manga');

  @override
  Future<Object?> load(String url) async {
    AppLogger.debug(_kTag, 'MangaHandler loading: $url');
    return {'type': 'manga', 'url': url};
  }
}

class _ImageHandler extends ContentHandler {
  static final RegExp _ext = RegExp(
    r'\.(jpg|jpeg|png|gif|webp|bmp|svg)(\?.*)?$',
    caseSensitive: false,
  );

  @override
  bool canHandle(String url) =>
      _ext.hasMatch(url) ||
      url.contains('/image') ||
      url.contains('images/') ||
      url.contains('cloudinary');

  @override
  Future<Object?> load(String url) async {
    AppLogger.debug(_kTag, 'ImageHandler loading: $url');
    return {'type': 'image', 'url': url};
  }
}

class _AudioHandler extends ContentHandler {
  static final RegExp _ext = RegExp(
    r'\.(mp3|wav|aac|ogg|m4a|flac)(\?.*)?$',
    caseSensitive: false,
  );

  @override
  bool canHandle(String url) =>
      _ext.hasMatch(url) || url.contains('/audio');

  @override
  Future<Object?> load(String url) async {
    AppLogger.debug(_kTag, 'AudioHandler loading: $url');
    return {'type': 'audio', 'url': url};
  }
}

class _VideoHandler extends ContentHandler {
  static final RegExp _ext = RegExp(
    r'\.(mp4|mkv|webm|avi|mov)(\?.*)?$',
    caseSensitive: false,
  );

  @override
  bool canHandle(String url) =>
      _ext.hasMatch(url) ||
      url.contains('/video') ||
      url.contains('hianime') ||
      url.contains('youtube.com') ||
      url.contains('youtu.be');

  @override
  Future<Object?> load(String url) async {
    AppLogger.debug(_kTag, 'VideoHandler loading: $url');
    return {'type': 'video', 'url': url};
  }
}

class _NewsHandler extends ContentHandler {
  @override
  bool canHandle(String url) =>
      url.contains('/news') ||
      url.contains('rss') ||
      url.contains('newsapi') ||
      url.contains('gnews');

  @override
  Future<Object?> load(String url) async {
    AppLogger.debug(_kTag, 'NewsHandler loading: $url');
    return {'type': 'news', 'url': url};
  }
}

class _WeatherHandler extends ContentHandler {
  @override
  bool canHandle(String url) =>
      url.contains('openweathermap') ||
      url.contains('/weather') ||
      url.contains('weather.com');

  @override
  Future<Object?> load(String url) async {
    AppLogger.debug(_kTag, 'WeatherHandler loading: $url');
    return {'type': 'weather', 'url': url};
  }
}

// ── Registry ──────────────────────────────────────────────────────────────────

/// C63 — Singleton registry that routes URLs to the appropriate
/// [ContentHandler] implementation.
class ContentTypeRegistry {
  ContentTypeRegistry._() {
    _register();
  }

  static final ContentTypeRegistry instance = ContentTypeRegistry._();

  final List<ContentHandler> _handlers = [];

  void _register() {
    // Order matters: more specific handlers registered before general ones.
    _handlers.addAll([
      _AnimeHandler(),
      _MangaHandler(),
      _VideoHandler(),
      _AudioHandler(),
      _ImageHandler(),
      _NewsHandler(),
      _WeatherHandler(),
    ]);
  }

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Returns the first handler that can process [url], or `null` if none.
  ContentHandler? handlerFor(String url) {
    for (final handler in _handlers) {
      if (handler.canHandle(url)) return handler;
    }
    AppLogger.warn(_kTag, 'No handler for: $url');
    return null;
  }

  /// Returns `true` when at least one handler supports [url].
  bool isSupported(String url) => handlerFor(url) != null;

  /// The list of descriptive type names supported by this registry.
  List<String> get supportedTypes =>
      const ['anime', 'manga', 'image', 'audio', 'video', 'news', 'weather'];
}
