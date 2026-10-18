import 'dart:convert';
import 'package:flutter/foundation.dart';

/// ASSET-006: Third-party attribution metadata.
class AssetAttribution {
  final String author;
  final String license;
  final String? sourceUrl;
  final String? notes;

  const AssetAttribution({
    required this.author,
    required this.license,
    this.sourceUrl,
    this.notes,
  });

  Map<String, dynamic> toJson() => {
        'author': author,
        'license': license,
        if (sourceUrl != null) 'sourceUrl': sourceUrl,
        if (notes != null) 'notes': notes,
      };

  factory AssetAttribution.fromJson(Map<String, dynamic> json) => AssetAttribution(
        author: json['author'] as String? ?? 'Unknown',
        license: json['license'] as String? ?? 'Proprietary',
        sourceUrl: json['sourceUrl'] as String?,
        notes: json['notes'] as String?,
      );
}

/// ASSET-004: Density and resolution variants for an asset.
class AssetDensityVariant {
  final double ratio; // e.g. 1.0, 2.0, 3.0
  final String path;
  final int? width;
  final int? height;
  final int bytes;

  const AssetDensityVariant({
    required this.ratio,
    required this.path,
    required this.bytes,
    this.width,
    this.height,
  });

  Map<String, dynamic> toJson() => {
        'ratio': ratio,
        'path': path,
        'bytes': bytes,
        if (width != null) 'width': width,
        if (height != null) 'height': height,
      };

  factory AssetDensityVariant.fromJson(Map<String, dynamic> json) => AssetDensityVariant(
        ratio: (json['ratio'] as num).toDouble(),
        path: json['path'] as String,
        bytes: json['bytes'] as int? ?? 0,
        width: json['width'] as int?,
        height: json['height'] as int?,
      );
}

/// ASSET-001: Machine-checkable record for an asset.
class AssetManifestEntry {
  final String id;
  final String kind; // image, audio, model, font, data
  final String format; // png, webp, ogg, etc.
  final int bytes;
  final String sha256;
  final int? width;
  final int? height;
  final int? sampleRate;
  final int? channels;
  final double? durationSeconds;
  final AssetAttribution? attribution;
  final List<AssetDensityVariant> densityVariants;

  const AssetManifestEntry({
    required this.id,
    required this.kind,
    required this.format,
    required this.bytes,
    required this.sha256,
    this.width,
    this.height,
    this.sampleRate,
    this.channels,
    this.durationSeconds,
    this.attribution,
    this.densityVariants = const [],
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind,
        'format': format,
        'bytes': bytes,
        'sha256': sha256,
        if (width != null) 'width': width,
        if (height != null) 'height': height,
        if (sampleRate != null) 'sampleRate': sampleRate,
        if (channels != null) 'channels': channels,
        if (durationSeconds != null) 'durationSeconds': durationSeconds,
        if (attribution != null) 'attribution': attribution!.toJson(),
        if (densityVariants.isNotEmpty)
          'densityVariants': densityVariants.map((v) => v.toJson()).toList(),
      };

  factory AssetManifestEntry.fromJson(Map<String, dynamic> json) => AssetManifestEntry(
        id: json['id'] as String,
        kind: json['kind'] as String? ?? 'data',
        format: json['format'] as String? ?? '',
        bytes: json['bytes'] as int? ?? 0,
        sha256: json['sha256'] as String? ?? '',
        width: json['width'] as int?,
        height: json['height'] as int?,
        sampleRate: json['sampleRate'] as int?,
        channels: json['channels'] as int?,
        durationSeconds: (json['durationSeconds'] as num?)?.toDouble(),
        attribution: json['attribution'] != null
            ? AssetAttribution.fromJson(json['attribution'] as Map<String, dynamic>)
            : null,
        densityVariants: (json['densityVariants'] as List<dynamic>?)
                ?.map((e) => AssetDensityVariant.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
      );

  /// ASSET-004: Resolves the closest density variant path for a target device pixel ratio.
  String resolveVariantForDensity(double targetRatio) {
    if (densityVariants.isEmpty) return id;
    AssetDensityVariant closest = densityVariants.first;
    double smallestDiff = (closest.ratio - targetRatio).abs();
    for (final variant in densityVariants.skip(1)) {
      final diff = (variant.ratio - targetRatio).abs();
      if (diff < smallestDiff) {
        smallestDiff = diff;
        closest = variant;
      }
    }
    return closest.path;
  }
}

/// ASSET-001: Machine-checkable asset manifest registry and query interface.
class AssetManifest {
  final Map<String, AssetManifestEntry> _entries;

  AssetManifest([Map<String, AssetManifestEntry>? entries])
      : _entries = entries ?? {};

  int get length => _entries.length;
  Iterable<AssetManifestEntry> get entries => _entries.values;

  void add(AssetManifestEntry entry) {
    _entries[entry.id] = entry;
  }

  AssetManifestEntry? get(String id) => _entries[id];

  bool contains(String id) => _entries.containsKey(id);

  List<AssetManifestEntry> byKind(String kind) =>
      _entries.values.where((e) => e.kind == kind).toList();

  int get totalBytes =>
      _entries.values.fold<int>(0, (sum, e) => sum + e.bytes);

  Map<String, dynamic> toJson() => {
        'version': 1,
        'generatedAt': DateTime.now().toUtc().toIso8601String(),
        'assets': _entries.map((k, v) => MapEntry(k, v.toJson())),
      };

  factory AssetManifest.fromJson(Map<String, dynamic> json) {
    final rawAssets = json['assets'] as Map<String, dynamic>? ?? {};
    final entries = <String, AssetManifestEntry>{};
    for (final entry in rawAssets.entries) {
      entries[entry.key] = AssetManifestEntry.fromJson(entry.value as Map<String, dynamic>);
    }
    return AssetManifest(entries);
  }

  factory AssetManifest.parse(String jsonString) {
    return AssetManifest.fromJson(jsonDecode(jsonString) as Map<String, dynamic>);
  }

  /// Backward compatibility for existing stub call.
  void checkManifest() {}
}
