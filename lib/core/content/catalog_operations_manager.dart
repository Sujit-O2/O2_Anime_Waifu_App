import 'package:flutter/foundation.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Content categories supported across catalogs (CONTENT-001).
enum ContentCategory { character, voice, wallpaper, theme, game, badge }

/// Age rating suitability categories (CONTENT-012).
enum ContentAgeRating { allAges, teen, mature }

/// Content moderation status (CONTENT-012).
enum ModerationStatus { approved, pendingReview, rejected }

/// License and attribution specifications (CONTENT-005).
class AssetLicense {
  final String licenseType; // e.g., 'CC-BY-4.0', 'MIT', 'Proprietary'
  final String author;
  final String sourceUrl;
  final bool attributionRequired;
  final bool commercialUsePermitted;
  final DateTime? expirationDate;

  const AssetLicense({
    required this.licenseType,
    required this.author,
    required this.sourceUrl,
    this.attributionRequired = true,
    this.commercialUsePermitted = false,
    this.expirationDate,
  });

  Map<String, dynamic> toJson() => {
    'licenseType': licenseType,
    'author': author,
    'sourceUrl': sourceUrl,
    'attributionRequired': attributionRequired,
    'commercialUsePermitted': commercialUsePermitted,
    'expirationDate': expirationDate?.toIso8601String(),
  };

  factory AssetLicense.fromJson(Map<String, dynamic> json) {
    return AssetLicense(
      licenseType: json['licenseType'] as String? ?? 'Proprietary',
      author: json['author'] as String? ?? 'Unknown',
      sourceUrl: json['sourceUrl'] as String? ?? '',
      attributionRequired: json['attributionRequired'] as bool? ?? true,
      commercialUsePermitted: json['commercialUsePermitted'] as bool? ?? false,
      expirationDate: json['expirationDate'] != null
          ? DateTime.tryParse(json['expirationDate'] as String)
          : null,
    );
  }
}

/// Dimensions for media asset validation (CONTENT-010).
class MediaDimensions {
  final int? width;
  final int? height;
  final double? durationSeconds;
  final int? audioSampleRate;

  const MediaDimensions({
    this.width,
    this.height,
    this.durationSeconds,
    this.audioSampleRate,
  });

  bool get hasValidImageDimensions {
    final w = width;
    final h = height;
    return w != null && h != null && w > 0 && h > 0;
  }

  bool get hasValidAudioDimensions {
    final d = durationSeconds;
    return d != null && d > 0;
  }

  Map<String, dynamic> toJson() => {
    'width': width,
    'height': height,
    'durationSeconds': durationSeconds,
    'audioSampleRate': audioSampleRate,
  };

  factory MediaDimensions.fromJson(Map<String, dynamic> json) {
    return MediaDimensions(
      width: json['width'] as int?,
      height: json['height'] as int?,
      durationSeconds: (json['durationSeconds'] as num?)?.toDouble(),
      audioSampleRate: json['audioSampleRate'] as int?,
    );
  }
}

/// Required metadata for every bundled and remotely delivered item (CONTENT-001).
class ContentItemMetadata {
  final String id; // Stable unique identifier (CONTENT-007)
  final String title;
  final int version; // Versioning (CONTENT-003)
  final ContentCategory category;
  final List<String> tags;
  final List<String> aliases; // Punctuation & alternate spellings (CONTENT-008)
  final String assetUri;
  final String? thumbnailUri;
  final AssetLicense license; // Attribution & licensing (CONTENT-005)
  final ContentAgeRating ageRating; // Age suitability (CONTENT-012)
  final ModerationStatus moderationStatus; // Moderation gate (CONTENT-012)
  final String checksum; // SHA-256 checksum (CONTENT-015)
  final int fileSizeBytes; // Cellular guard check (CONTENT-014)
  final MediaDimensions dimensions; // Dimension verification (CONTENT-010)
  final bool isBundled;
  final DateTime createdAt;

  const ContentItemMetadata({
    required this.id,
    required this.title,
    required this.version,
    required this.category,
    this.tags = const [],
    this.aliases = const [],
    required this.assetUri,
    this.thumbnailUri,
    required this.license,
    this.ageRating = ContentAgeRating.allAges,
    this.moderationStatus = ModerationStatus.approved,
    required this.checksum,
    required this.fileSizeBytes,
    this.dimensions = const MediaDimensions(),
    this.isBundled = false,
    required this.createdAt,
  });

  ContentItemMetadata copyWith({
    String? id,
    String? title,
    int? version,
    ContentCategory? category,
    List<String>? tags,
    List<String>? aliases,
    String? assetUri,
    String? thumbnailUri,
    AssetLicense? license,
    ContentAgeRating? ageRating,
    ModerationStatus? moderationStatus,
    String? checksum,
    int? fileSizeBytes,
    MediaDimensions? dimensions,
    bool? isBundled,
    DateTime? createdAt,
  }) {
    return ContentItemMetadata(
      id: id ?? this.id,
      title: title ?? this.title,
      version: version ?? this.version,
      category: category ?? this.category,
      tags: tags ?? this.tags,
      aliases: aliases ?? this.aliases,
      assetUri: assetUri ?? this.assetUri,
      thumbnailUri: thumbnailUri ?? this.thumbnailUri,
      license: license ?? this.license,
      ageRating: ageRating ?? this.ageRating,
      moderationStatus: moderationStatus ?? this.moderationStatus,
      checksum: checksum ?? this.checksum,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      dimensions: dimensions ?? this.dimensions,
      isBundled: isBundled ?? this.isBundled,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'version': version,
    'category': category.name,
    'tags': tags,
    'aliases': aliases,
    'assetUri': assetUri,
    'thumbnailUri': thumbnailUri,
    'license': license.toJson(),
    'ageRating': ageRating.name,
    'moderationStatus': moderationStatus.name,
    'checksum': checksum,
    'fileSizeBytes': fileSizeBytes,
    'dimensions': dimensions.toJson(),
    'isBundled': isBundled,
    'createdAt': createdAt.toIso8601String(),
  };

  factory ContentItemMetadata.fromJson(Map<String, dynamic> json) {
    return ContentItemMetadata(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      version: json['version'] as int? ?? 1,
      category: ContentCategory.values.firstWhere(
        (c) => c.name == json['category'],
        orElse: () => ContentCategory.character,
      ),
      tags: (json['tags'] as List?)?.map((e) => e.toString()).toList() ?? [],
      aliases:
          (json['aliases'] as List?)?.map((e) => e.toString()).toList() ?? [],
      assetUri: json['assetUri'] as String? ?? '',
      thumbnailUri: json['thumbnailUri'] as String?,
      license: json['license'] != null
          ? AssetLicense.fromJson(
              Map<String, dynamic>.from(json['license'] as Map),
            )
          : const AssetLicense(
              licenseType: 'Proprietary',
              author: 'Unknown',
              sourceUrl: '',
            ),
      ageRating: ContentAgeRating.values.firstWhere(
        (r) => r.name == json['ageRating'],
        orElse: () => ContentAgeRating.allAges,
      ),
      moderationStatus: ModerationStatus.values.firstWhere(
        (m) => m.name == json['moderationStatus'],
        orElse: () => ModerationStatus.approved,
      ),
      checksum: json['checksum'] as String? ?? '',
      fileSizeBytes: json['fileSizeBytes'] as int? ?? 0,
      dimensions: json['dimensions'] != null
          ? MediaDimensions.fromJson(
              Map<String, dynamic>.from(json['dimensions'] as Map),
            )
          : const MediaDimensions(),
      isBundled: json['isBundled'] as bool? ?? false,
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

/// Catalog manifest versioning (CONTENT-003).
class CatalogManifest {
  final int schemaVersion;
  final int catalogVersion;
  final DateTime releaseTimestamp;
  final List<ContentItemMetadata> items;

  const CatalogManifest({
    required this.schemaVersion,
    required this.catalogVersion,
    required this.releaseTimestamp,
    required this.items,
  });

  Map<String, dynamic> toJson() => {
    'schemaVersion': schemaVersion,
    'catalogVersion': catalogVersion,
    'releaseTimestamp': releaseTimestamp.toIso8601String(),
    'items': items.map((i) => i.toJson()).toList(),
  };

  factory CatalogManifest.fromJson(Map<String, dynamic> json) {
    return CatalogManifest(
      schemaVersion: json['schemaVersion'] as int? ?? 1,
      catalogVersion: json['catalogVersion'] as int? ?? 1,
      releaseTimestamp:
          DateTime.tryParse(json['releaseTimestamp'] as String? ?? '') ??
          DateTime.now(),
      items:
          (json['items'] as List?)
              ?.map(
                (item) => ContentItemMetadata.fromJson(
                  Map<String, dynamic>.from(item as Map),
                ),
              )
              .toList() ??
          [],
    );
  }
}

/// Persistent filter and sort state between sessions (CONTENT-009).
class CatalogFilterState {
  final ContentCategory? selectedCategory;
  final List<String> selectedTags;
  final String sortBy; // 'name', 'date', 'size', 'popularity'
  final bool sortAscending;

  const CatalogFilterState({
    this.selectedCategory,
    this.selectedTags = const [],
    this.sortBy = 'name',
    this.sortAscending = true,
  });

  Map<String, dynamic> toJson() => {
    'selectedCategory': selectedCategory?.name,
    'selectedTags': selectedTags,
    'sortBy': sortBy,
    'sortAscending': sortAscending,
  };

  factory CatalogFilterState.fromJson(Map<String, dynamic> json) {
    return CatalogFilterState(
      selectedCategory: json['selectedCategory'] != null
          ? ContentCategory.values.firstWhere(
              (c) => c.name == json['selectedCategory'],
              orElse: () => ContentCategory.character,
            )
          : null,
      selectedTags:
          (json['selectedTags'] as List?)?.map((e) => e.toString()).toList() ??
          [],
      sortBy: json['sortBy'] as String? ?? 'name',
      sortAscending: json['sortAscending'] as bool? ?? true,
    );
  }
}

/// Release integrity audit result (CONTENT-015).
class CatalogAuditReport {
  final bool isValid;
  final List<String> errors;
  final List<String> warnings;
  final int totalItems;

  const CatalogAuditReport({
    required this.isValid,
    required this.errors,
    required this.warnings,
    required this.totalItems,
  });
}

/// Downloaded item tracking for storage inspection & recovery (CONTENT-013).
class DownloadedItemRecord {
  final String itemId;
  final int sizeBytes;
  final DateTime downloadedAt;
  final String localFilePath;

  const DownloadedItemRecord({
    required this.itemId,
    required this.sizeBytes,
    required this.downloadedAt,
    required this.localFilePath,
  });
}

/// Production-ready catalog and content operations manager (CONTENT-001..CONTENT-015).
class CatalogOperationsManager extends ChangeNotifier {
  static const String _tag = 'CatalogOperationsManager';

  CatalogManifest _currentManifest;
  final CatalogManifest _bundledFallbackManifest;
  CatalogManifest? _previousSnapshot; // Safe rollback snapshot (CONTENT-004)

  final Set<String> _userFavoriteIds = {}; // Stable IDs (CONTENT-007)
  final Map<String, DownloadedItemRecord> _downloadedItems =
      {}; // Storage cleanup (CONTENT-013)
  CatalogFilterState _filterState =
      const CatalogFilterState(); // Persistent filter (CONTENT-009)

  int cellularDownloadThresholdBytes; // Cellular guard (CONTENT-014)

  CatalogOperationsManager({
    CatalogManifest? bundledFallback,
    CatalogManifest? initialManifest,
    this.cellularDownloadThresholdBytes = 10 * 1024 * 1024, // 10 MB default
  }) : _bundledFallbackManifest =
           bundledFallback ??
           CatalogManifest(
             schemaVersion: 1,
             catalogVersion: 1,
             releaseTimestamp: DateTime.now(),
             items: [],
           ),
       _currentManifest =
           initialManifest ??
           bundledFallback ??
           CatalogManifest(
             schemaVersion: 1,
             catalogVersion: 1,
             releaseTimestamp: DateTime.now(),
             items: [],
           );

  CatalogManifest get currentManifest => _currentManifest;
  CatalogManifest get bundledFallbackManifest => _bundledFallbackManifest;
  CatalogFilterState get filterState => _filterState;
  Set<String> get userFavoriteIds => Set.unmodifiable(_userFavoriteIds);
  Map<String, DownloadedItemRecord> get downloadedItems =>
      Map.unmodifiable(_downloadedItems);

  // ===========================================================================
  // CONTENT-001: Metadata requirements validation
  // ===========================================================================
  List<String> validateMetadata(ContentItemMetadata item) {
    final errors = <String>[];
    if (item.id.trim().isEmpty) errors.add('Item ID cannot be empty');
    if (item.title.trim().isEmpty) errors.add('Item title cannot be empty');
    if (item.assetUri.trim().isEmpty)
      errors.add('Item assetUri cannot be empty');
    if (item.checksum.trim().isEmpty)
      errors.add('Item checksum cannot be empty');
    if (item.fileSizeBytes < 0) errors.add('fileSizeBytes cannot be negative');
    if (item.license.author.trim().isEmpty)
      errors.add('License author is required');
    if (item.license.licenseType.trim().isEmpty)
      errors.add('License type is required');
    return errors;
  }

  // ===========================================================================
  // CONTENT-002: Catalog reference validation
  // ===========================================================================
  bool validateAssetReference(String uri, {Set<String>? availableLocalAssets}) {
    if (uri.trim().isEmpty) return false;
    if (uri.startsWith('http://') || uri.startsWith('https://')) {
      return Uri.tryParse(uri)?.hasAuthority ?? false;
    }
    if (uri.startsWith('assets/')) {
      if (availableLocalAssets != null) {
        return availableLocalAssets.contains(uri);
      }
      return true;
    }
    return false;
  }

  // ===========================================================================
  // CONTENT-003 & CONTENT-004 & CONTENT-006: Versioning, Safe Rollback, Anti-Duplicate
  // ===========================================================================
  /// Ingests a new catalog release with validation, safe rollback, and deduplication.
  bool ingestCatalogRelease(CatalogManifest newManifest) {
    AppLogger.info(
      _tag,
      'Ingesting catalog version ${newManifest.catalogVersion} (CONTENT-003, CONTENT-004)',
    );

    // 1. Enforce version monotonicity
    if (newManifest.catalogVersion <= _currentManifest.catalogVersion) {
      AppLogger.warn(
        _tag,
        'Ignoring catalog update: new version ${newManifest.catalogVersion} is not newer than ${_currentManifest.catalogVersion}',
      );
      return false;
    }

    // 2. Deduplicate items to prevent repeated refresh duplicates (CONTENT-006)
    final deduplicatedItems = _deduplicateItems(newManifest.items);
    final sanitizedManifest = CatalogManifest(
      schemaVersion: newManifest.schemaVersion,
      catalogVersion: newManifest.catalogVersion,
      releaseTimestamp: newManifest.releaseTimestamp,
      items: deduplicatedItems,
    );

    // 3. Audit integrity of new release before accepting (CONTENT-015)
    final audit = auditCatalogIntegrity(sanitizedManifest);
    if (!audit.isValid) {
      AppLogger.error(
        _tag,
        'Catalog release failed validation: ${audit.errors}. Initiating safe rollback.',
      );
      rollbackToPrevious();
      return false;
    }

    // 4. Save current state as safe rollback snapshot (CONTENT-004)
    _previousSnapshot = _currentManifest;

    _currentManifest = sanitizedManifest;

    notifyListeners();
    return true;
  }

  /// Rolls back to previous verified catalog snapshot or bundled fallback (CONTENT-004).
  void rollbackToPrevious() {
    AppLogger.warn(
      _tag,
      'Rolling back catalog to previous snapshot or bundled fallback (CONTENT-004)',
    );
    final prev = _previousSnapshot;
    if (prev != null) {
      _currentManifest = prev;
      _previousSnapshot = null;
    } else {
      _currentManifest = _bundledFallbackManifest;
    }
    notifyListeners();
  }

  /// Merges duplicate entries preserving highest item version (CONTENT-006).
  List<ContentItemMetadata> _deduplicateItems(
    List<ContentItemMetadata> incoming,
  ) {
    final Map<String, ContentItemMetadata> map = {};
    for (final item in incoming) {
      final existing = map[item.id];
      if (existing == null || item.version > existing.version) {
        map[item.id] = item;
      }
    }
    return map.values.toList();
  }

  // ===========================================================================
  // CONTENT-005: Licensing, attribution and permitted use tracking
  // ===========================================================================
  String generateAttributionReport() {
    final buffer = StringBuffer();
    buffer.writeln('# Content Catalog Attribution & Licensing Report');
    buffer.writeln(
      '| Item ID | Title | Author | License | Source | Commercial Use | Expiration |',
    );
    buffer.writeln('|---|---|---|---|---|---|---|');

    for (final item in _currentManifest.items) {
      final lic = item.license;
      buffer.writeln(
        '| ${item.id} | ${item.title} | ${lic.author} | ${lic.licenseType} | ${lic.sourceUrl} | ${lic.commercialUsePermitted ? "Yes" : "No"} | ${lic.expirationDate?.toIso8601String() ?? "Perpetual"} |',
      );
    }
    return buffer.toString();
  }

  // ===========================================================================
  // CONTENT-007: Stable identifiers for favorites
  // ===========================================================================
  void toggleFavorite(String stableId) {
    if (_userFavoriteIds.contains(stableId)) {
      _userFavoriteIds.remove(stableId);
    } else {
      _userFavoriteIds.add(stableId);
    }
    notifyListeners();
  }

  bool isFavorite(String stableId) => _userFavoriteIds.contains(stableId);

  List<ContentItemMetadata> getFavoriteItems() {
    return _currentManifest.items
        .where((item) => _userFavoriteIds.contains(item.id))
        .toList();
  }

  // ===========================================================================
  // CONTENT-008: Search handling for aliases, punctuation, and alternate spellings
  // ===========================================================================
  List<ContentItemMetadata> searchContent(String query) {
    final normalizedQuery = _normalizeSearchText(query);
    if (normalizedQuery.isEmpty) return _currentManifest.items;

    return _currentManifest.items.where((item) {
      final normalizedTitle = _normalizeSearchText(item.title);
      if (normalizedTitle.contains(normalizedQuery)) return true;

      // Check tags
      for (final tag in item.tags) {
        if (_normalizeSearchText(tag).contains(normalizedQuery)) return true;
      }

      // Check aliases (CONTENT-008)
      for (final alias in item.aliases) {
        if (_normalizeSearchText(alias).contains(normalizedQuery)) return true;
      }

      return false;
    }).toList();
  }

  String _normalizeSearchText(String text) {
    return text
        .toLowerCase()
        .replaceAll(
          RegExp(r'[^\w\s\u3040-\u30ff\u3400-\u4dbf\u4e00-\u9fff]'),
          '',
        ) // strips punctuation
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  // ===========================================================================
  // CONTENT-009: Persistent content filters and sort order between sessions
  // ===========================================================================
  void updateFilterState(CatalogFilterState state) {
    _filterState = state;
    notifyListeners();
  }

  List<ContentItemMetadata> getFilteredAndSortedItems({
    ContentAgeRating maxAllowedAge = ContentAgeRating.mature,
  }) {
    var list = _currentManifest.items.where((item) {
      // Age suitability moderation filter (CONTENT-012)
      if (item.moderationStatus != ModerationStatus.approved) return false;
      if (item.ageRating.index > maxAllowedAge.index) return false;

      // Category filter (CONTENT-009)
      if (_filterState.selectedCategory != null &&
          item.category != _filterState.selectedCategory) {
        return false;
      }

      // Tags filter (CONTENT-009)
      if (_filterState.selectedTags.isNotEmpty) {
        final hasMatch = _filterState.selectedTags.any(item.tags.contains);
        if (!hasMatch) return false;
      }

      return true;
    }).toList();

    // Sort order (CONTENT-009)
    list.sort((a, b) {
      int cmp = 0;
      switch (_filterState.sortBy) {
        case 'date':
          cmp = a.createdAt.compareTo(b.createdAt);
          break;
        case 'size':
          cmp = a.fileSizeBytes.compareTo(b.fileSizeBytes);
          break;
        case 'name':
        default:
          cmp = a.title.toLowerCase().compareTo(b.title.toLowerCase());
          break;
      }
      return _filterState.sortAscending ? cmp : -cmp;
    });

    return list;
  }

  // ===========================================================================
  // CONTENT-010: Media dimension validation
  // ===========================================================================
  List<String> validateMediaDimensions(ContentItemMetadata item) {
    final errors = <String>[];
    final dims = item.dimensions;

    if (item.category == ContentCategory.wallpaper ||
        item.category == ContentCategory.character) {
      final w = dims.width;
      if (w == null || w <= 0 || w > 8192) {
        errors.add('Invalid width for image asset: $w');
      }
      final h = dims.height;
      if (h == null || h <= 0 || h > 8192) {
        errors.add('Invalid height for image asset: $h');
      }
    }

    if (item.category == ContentCategory.voice) {
      final d = dims.durationSeconds;
      if (d == null || d <= 0 || d > 600) {
        errors.add('Voice duration exceeds limit or is non-positive: ${d}s');
      }
    }

    return errors;
  }

  // ===========================================================================
  // CONTENT-011: Fallbacks when remote media is unavailable or deleted
  // ===========================================================================
  String resolveAssetFallback(ContentCategory category) {
    switch (category) {
      case ContentCategory.character:
        return 'assets/images/fallback_avatar.png';
      case ContentCategory.wallpaper:
        return 'assets/images/default_wallpaper.jpg';
      case ContentCategory.voice:
        return 'assets/audio/default_greeting.ogg';
      case ContentCategory.theme:
        return 'assets/themes/default_theme.json';
      case ContentCategory.game:
        return 'assets/games/default_game_icon.png';
      case ContentCategory.badge:
        return 'assets/icons/default_badge.png';
    }
  }

  // ===========================================================================
  // CONTENT-012: Moderation and age suitability review
  // ===========================================================================
  bool isContentPermitted({
    required ContentItemMetadata item,
    required ContentAgeRating userAgeLimit,
    bool allowUnapproved = false,
  }) {
    if (!allowUnapproved &&
        item.moderationStatus != ModerationStatus.approved) {
      return false;
    }
    return item.ageRating.index <= userAgeLimit.index;
  }

  // ===========================================================================
  // CONTENT-013: Downloaded content cleanup visible and recoverable
  // ===========================================================================
  void recordDownload({
    required String itemId,
    required int sizeBytes,
    required String localFilePath,
  }) {
    _downloadedItems[itemId] = DownloadedItemRecord(
      itemId: itemId,
      sizeBytes: sizeBytes,
      downloadedAt: DateTime.now(),
      localFilePath: localFilePath,
    );
    notifyListeners();
  }

  int get totalDownloadedStorageBytes =>
      _downloadedItems.values.fold(0, (sum, item) => sum + item.sizeBytes);

  /// Evicts downloaded asset while preserving user favorites & history (CONTENT-013).
  bool evictDownloadedAsset(String itemId) {
    if (_downloadedItems.containsKey(itemId)) {
      _downloadedItems.remove(itemId);
      notifyListeners();
      return true;
    }
    return false;
  }

  // ===========================================================================
  // CONTENT-014: Cellular download guards
  // ===========================================================================
  bool shouldPromptCellularConfirmation({
    required int fileSizeBytes,
    required bool isCellularConnection,
    bool userExplicitlyPermittedCellular = false,
  }) {
    if (!isCellularConnection) return false;
    if (userExplicitlyPermittedCellular) return false;
    return fileSizeBytes > cellularDownloadThresholdBytes;
  }

  // ===========================================================================
  // CONTENT-015: Catalog integrity checks in release validation
  // ===========================================================================
  CatalogAuditReport auditCatalogIntegrity(CatalogManifest manifest) {
    final errors = <String>[];
    final warnings = <String>[];
    final seenIds = <String>{};

    if (manifest.schemaVersion < 1) {
      errors.add('Schema version must be >= 1');
    }
    if (manifest.items.isEmpty) {
      warnings.add('Catalog items list is empty');
    }

    for (final item in manifest.items) {
      if (seenIds.contains(item.id)) {
        errors.add(
          'Duplicate item ID found: ${item.id} (CONTENT-006, CONTENT-015)',
        );
      }
      seenIds.add(item.id);

      final metaErrors = validateMetadata(item);
      errors.addAll(metaErrors);

      final dimErrors = validateMediaDimensions(item);
      errors.addAll(dimErrors);

      if (item.checksum.length < 16) {
        warnings.add(
          'Item ${item.id} has potentially weak checksum: ${item.checksum}',
        );
      }
    }

    return CatalogAuditReport(
      isValid: errors.isEmpty,
      errors: errors,
      warnings: warnings,
      totalItems: manifest.items.length,
    );
  }
}
