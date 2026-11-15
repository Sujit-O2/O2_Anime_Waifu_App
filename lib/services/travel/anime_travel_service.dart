import 'dart:convert';
import 'dart:math' as math;

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Categories surfaced in the anime travel & event guide.
enum AnimeSpotCategory { convention, store, cafe, museum, other }

extension AnimeSpotCategoryLabel on AnimeSpotCategory {
  String get label => switch (this) {
        AnimeSpotCategory.convention => 'Convention / Event',
        AnimeSpotCategory.store => 'Anime Store',
        AnimeSpotCategory.cafe => 'Maid / Anime Cafe',
        AnimeSpotCategory.museum => 'Museum / Gallery',
        AnimeSpotCategory.other => 'Spot',
      };
}

/// A single nearby place returned by OpenStreetMap Overpass.
class AnimeSpot {
  const AnimeSpot({
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.category,
    this.address,
    this.website,
    this.openingHours,
    this.distanceMeters,
  });

  final String name;
  final double latitude;
  final double longitude;
  final AnimeSpotCategory category;
  final String? address;
  final String? website;
  final String? openingHours;
  final double? distanceMeters;

  String get mapsUrl =>
      'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude';

  AnimeSpot copyWithDistance(double meters) => AnimeSpot(
        name: name,
        latitude: latitude,
        longitude: longitude,
        category: category,
        address: address,
        website: website,
        openingHours: openingHours,
        distanceMeters: meters,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'lat': latitude,
        'lng': longitude,
        'category': category.name,
        'address': address,
        'website': website,
        'openingHours': openingHours,
        'distanceMeters': distanceMeters,
      };

  factory AnimeSpot.fromJson(Map<String, dynamic> json) => AnimeSpot(
        name: json['name'] as String? ?? 'Unnamed spot',
        latitude: (json['lat'] as num?)?.toDouble() ?? 0.0,
        longitude: (json['lng'] as num?)?.toDouble() ?? 0.0,
        category: AnimeSpotCategory.values.firstWhere(
          (e) => e.name == json['category'],
          orElse: () => AnimeSpotCategory.other,
        ),
        address: json['address'] as String?,
        website: json['website'] as String?,
        openingHours: json['openingHours'] as String?,
        distanceMeters: (json['distanceMeters'] as num?)?.toDouble(),
      );
}

/// FEAT-LIFE-008: nearby anime conventions / maid cafes / Japanese stores
/// via the OpenStreetMap Overpass API, with an offline PrefsCache fallback.
///
/// Overpass query (kept intentionally simple and documented):
/// ```ql
/// [out:json][timeout:25];
/// (
///   node["tourism"~"museum|gallery"](around:RADIUS,LAT,LON);
///   way["tourism"~"museum|gallery"](around:RADIUS,LAT,LON);
///   node["shop"~"anime|manga|comics"](around:RADIUS,LAT,LON);
///   way["shop"~"anime|manga|comics"](around:RADIUS,LAT,LON);
///   node["amenity"="cafe"]["name"~"anime|maid|otaku|manga",i]
///     (around:RADIUS,LAT,LON);
///   node["name"~"anime|manga|otaku|maid|cosplay",i](around:RADIUS,LAT,LON);
/// );
/// out center 50;
/// ```
/// Note: Overpass has no first-class "anime convention" tag — conventions are
/// temporary events, so we approximate with the name-based catch-all above and
/// label them [AnimeSpotCategory.convention] when the name says so.
class AnimeTravelService {
  AnimeTravelService._();
  static final AnimeTravelService instance = AnimeTravelService._();

  static const String overpassEndpoint =
      'https://overpass-api.de/api/interpreter';
  static const String _cacheKey = 'anime_travel_guide_cache_v1';
  static const Duration cacheTtl = Duration(hours: 12);
  static const int defaultRadiusMeters = 20000;
  static const int maxResults = 50;

  /// Builds the documented Overpass QL query for [lat]/[lng].
  String buildOverpassQuery(
    double lat,
    double lng, {
    int radius = defaultRadiusMeters,
  }) {
    final around = 'around:$radius,$lat,$lng';
    return '''
[out:json][timeout:25];
(
  node["tourism"~"museum|gallery"]($around);
  way["tourism"~"museum|gallery"]($around);
  node["shop"~"anime|manga|comics"]($around);
  way["shop"~"anime|manga|comics"]($around);
  node["amenity"="cafe"]["name"~"anime|maid|otaku|manga",i]($around);
  node["name"~"anime|manga|otaku|maid|cosplay",i]($around);
);
out center $maxResults;
''';
  }

  /// Fetches nearby spots, sorts by distance, caches them, and returns them.
  /// Throws on network failure — callers should fall back to [readCache].
  Future<List<AnimeSpot>> fetchNearby(
    double lat,
    double lng, {
    int radius = defaultRadiusMeters,
  }) async {
    final query = buildOverpassQuery(lat, lng, radius: radius);
    final response = await http
        .post(
          Uri.parse(overpassEndpoint),
          headers: {'Content-Type': 'application/x-www-form-urlencoded'},
          body: {'data': query},
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception('Overpass HTTP ${response.statusCode}');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map) return [];
    final rawElements = decoded['elements'];
    final elements = rawElements is List ? rawElements : const [];
    final spots = elements
        .whereType<Map<dynamic, dynamic>>()
        .map((e) => _parseElement(Map<String, dynamic>.from(e)))
        .whereType<AnimeSpot>()
        .toList()
      ..sort((a, b) => haversineMeters(lat, lng, a.latitude, a.longitude)
          .compareTo(haversineMeters(lat, lng, b.latitude, b.longitude)));
    final sorted = spots
        .map((s) => s.copyWithDistance(
            haversineMeters(lat, lng, s.latitude, s.longitude)))
        .toList();
    await _writeCache(lat, lng, radius, sorted);
    return sorted;
  }

  /// Returns cached spots if present and fresh (within [cacheTtl]).
  List<AnimeSpot>? readCache({bool requireFresh = true}) {
    try {
      final raw = PrefsCache.instance.getString(_cacheKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final data = Map<String, dynamic>.from(decoded);
      final ts = (data['timestamp'] as num?)?.toInt() ?? 0;
      if (requireFresh &&
          DateTime.now().millisecondsSinceEpoch - ts >
              cacheTtl.inMilliseconds) {
        return null;
      }
      final rawSpots = data['spots'];
      if (rawSpots is! List) return null;
      return rawSpots
          .whereType<Map<dynamic, dynamic>>()
          .map((e) => AnimeSpot.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', '[AnimeTravel] cache read: $e');
      return null;
    }
  }

  DateTime? cacheTimestamp() {
    try {
      final raw = PrefsCache.instance.getString(_cacheKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final ts = (decoded['timestamp'] as num?)?.toInt();
      return ts == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(ts);
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeCache(
    double lat,
    double lng,
    int radius,
    List<AnimeSpot> spots,
  ) async {
    try {
      await PrefsCache.instance.setString(
        _cacheKey,
        jsonEncode({
          'timestamp': DateTime.now().millisecondsSinceEpoch,
          'lat': lat,
          'lng': lng,
          'radius': radius,
          'spots': spots.map((s) => s.toJson()).toList(),
        }),
      );
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', '[AnimeTravel] cache write: $e');
    }
  }

  AnimeSpot? _parseElement(Map<String, dynamic> el) {
    final tags = (el['tags'] as Map<String, dynamic>? ?? {}).cast<String, dynamic>();
    double? lat = (el['lat'] as num?)?.toDouble();
    double? lng = (el['lon'] as num?)?.toDouble();
    if (lat == null || lng == null) {
      final center = el['center'] as Map<String, dynamic>?;
      lat = (center?['lat'] as num?)?.toDouble();
      lng = (center?['lon'] as num?)?.toDouble();
    }
    if (lat == null || lng == null) return null;

    final name =
        (tags['name'] as String?)?.trim() ?? '';
    if (name.isEmpty) return null;

    final shop = '${tags['shop'] ?? ''}';
    final tourism = '${tags['tourism'] ?? ''}';
    final amenity = '${tags['amenity'] ?? ''}';
    final lowerName = name.toLowerCase();

    AnimeSpotCategory category;
    if (lowerName.contains('convention') ||
        lowerName.contains('comiket') ||
        lowerName.contains('anime expo')) {
      category = AnimeSpotCategory.convention;
    } else if (shop.contains('anime') ||
        shop.contains('manga') ||
        shop.contains('comics') ||
        lowerName.contains('anime') && shop.isNotEmpty) {
      category = AnimeSpotCategory.store;
    } else if (amenity == 'cafe' ||
        lowerName.contains('maid') ||
        lowerName.contains('cafe')) {
      category = AnimeSpotCategory.cafe;
    } else if (tourism == 'museum' || tourism == 'gallery') {
      category = AnimeSpotCategory.museum;
    } else {
      category = AnimeSpotCategory.other;
    }

    final addrParts = <String>[
      if (tags['addr:street'] != null) '${tags['addr:street']}',
      if (tags['addr:city'] != null) '${tags['addr:city']}',
      if (tags['addr:country'] != null) '${tags['addr:country']}',
    ];
    final website = (tags['website'] ?? tags['contact:website']) as String?;

    return AnimeSpot(
      name: name,
      latitude: lat,
      longitude: lng,
      category: category,
      address: addrParts.isEmpty ? null : addrParts.join(', '),
      website: (website != null && website.isNotEmpty) ? website : null,
      openingHours: tags['opening_hours'] as String?,
    );
  }

  /// Great-circle distance in meters (haversine).
  static double haversineMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const r = 6371000.0;
    final dLat = _toRad(lat2 - lat1);
    final dLng = _toRad(lng2 - lng1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRad(lat1)) *
            math.cos(_toRad(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return 2 * r * math.asin(math.sqrt(a));
  }

  static double _toRad(double deg) => deg * math.pi / 180;
}
