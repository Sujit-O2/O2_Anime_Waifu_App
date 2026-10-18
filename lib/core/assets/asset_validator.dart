import 'package:flutter/foundation.dart';
import 'package:anime_waifu/core/assets/asset_manifest.dart';

/// Validation finding severity.
enum AssetSeverity { warning, error }

/// A single finding reported by the asset validator.
class AssetValidationFinding {
  final String code;
  final AssetSeverity severity;
  final String assetId;
  final String message;

  const AssetValidationFinding({
    required this.code,
    required this.severity,
    required this.assetId,
    required this.message,
  });

  @override
  String toString() => '[$severity] $code on $assetId: $message';
}

/// Result of running the asset validator.
class AssetValidationResult {
  final bool isValid;
  final List<AssetValidationFinding> findings;

  const AssetValidationResult({
    required this.isValid,
    required this.findings,
  });

  List<AssetValidationFinding> get errors =>
      findings.where((f) => f.severity == AssetSeverity.error).toList();

  List<AssetValidationFinding> get warnings =>
      findings.where((f) => f.severity == AssetSeverity.warning).toList();
}

/// ASSET-002, ASSET-005, ASSET-011, ASSET-012: Asset validator.
class AssetValidator {
  /// Sensitive tokens in filenames or metadata (ASSET-011).
  static final List<RegExp> sensitiveFilenamePatterns = [
    RegExp(r'(?:api[_-]?key|secret|token|password|auth[_-]?token)', caseSensitive: false),
    RegExp(r'(?:private[_-]?key|credential|staging|internal|confidential)', caseSensitive: false),
    RegExp(r'(?:test[_-]?secret|mock[_-]?prod|id_rsa)', caseSensitive: false),
  ];

  /// Standard accepted sample rates for mobile audio (ASSET-005).
  static const Set<int> standardSampleRates = {
    16000, 22050, 24000, 32000, 44100, 48000
  };

  /// Validates an asset manifest for integrity, audio standards, sensitive keywords, and duplicates.
  AssetValidationResult validate({
    required AssetManifest manifest,
    Set<String>? referencedAssetIds,
    Set<String>? availableDiskPaths,
  }) {
    final findings = <AssetValidationFinding>[];
    final shaToAsset = <String, String>{};

    // Deterministic sorting (ASSET-012)
    final sortedEntries = manifest.entries.toList()
      ..sort((a, b) => a.id.compareTo(b.id));

    for (final entry in sortedEntries) {
      // ASSET-011: Sensitive tokens in filename/ID
      for (final pattern in sensitiveFilenamePatterns) {
        if (pattern.hasMatch(entry.id)) {
          findings.add(AssetValidationFinding(
            code: 'sensitive-filename-token',
            severity: AssetSeverity.error,
            assetId: entry.id,
            message: 'Filename contains sensitive token matching ${pattern.pattern}',
          ));
        }
      }

      // ASSET-002: Duplicate detection via SHA-256
      if (entry.sha256.isNotEmpty) {
        final existing = shaToAsset[entry.sha256];
        if (existing != null && existing != entry.id) {
          findings.add(AssetValidationFinding(
            code: 'duplicate-asset',
            severity: AssetSeverity.error,
            assetId: entry.id,
            message: 'Asset duplicate content of $existing (sha256: ${entry.sha256})',
          ));
        } else {
          shaToAsset[entry.sha256] = entry.id;
        }
      }

      // ASSET-002: Missing asset check (if availableDiskPaths provided)
      if (availableDiskPaths != null && !availableDiskPaths.contains(entry.id)) {
        findings.add(AssetValidationFinding(
          code: 'missing-asset',
          severity: AssetSeverity.error,
          assetId: entry.id,
          message: 'Asset declared in manifest is missing from disk',
        ));
      }

      // ASSET-005: Audio validation
      if (entry.kind == 'audio') {
        _validateAudio(entry, findings);
      }
    }

    // ASSET-002: Unreferenced asset detection (if referencedAssetIds provided)
    if (referencedAssetIds != null) {
      for (final entry in sortedEntries) {
        if (!referencedAssetIds.contains(entry.id)) {
          findings.add(AssetValidationFinding(
            code: 'unreferenced-asset',
            severity: AssetSeverity.warning,
            assetId: entry.id,
            message: 'Asset is bundled but never referenced in code or routes',
          ));
        }
      }
    }

    final hasErrors = findings.any((f) => f.severity == AssetSeverity.error);
    return AssetValidationResult(isValid: !hasErrors, findings: findings);
  }

  void _validateAudio(AssetManifestEntry entry, List<AssetValidationFinding> findings) {
    // Check format
    final ext = entry.format.toLowerCase();
    if (ext != 'ogg' && ext != 'mp3' && ext != 'wav') {
      findings.add(AssetValidationFinding(
        code: 'audio-unsupported-format',
        severity: AssetSeverity.error,
        assetId: entry.id,
        message: 'Unsupported audio container "$ext"; expected ogg, mp3, or wav.',
      ));
    }

    // Check sample rate
    if (entry.sampleRate != null && !standardSampleRates.contains(entry.sampleRate)) {
      findings.add(AssetValidationFinding(
        code: 'audio-nonstandard-samplerate',
        severity: AssetSeverity.warning,
        assetId: entry.id,
        message: 'Sample rate ${entry.sampleRate}Hz is non-standard. Recommend 44100Hz or 48000Hz.',
      ));
    }

    // Check channels
    if (entry.channels != null && (entry.channels! < 1 || entry.channels! > 2)) {
      findings.add(AssetValidationFinding(
        code: 'audio-invalid-channels',
        severity: AssetSeverity.error,
        assetId: entry.id,
        message: 'Channel count ${entry.channels} is invalid; expected mono (1) or stereo (2).',
      ));
    }

    // Check duration limit (e.g. max 360 seconds for bundled sound)
    if (entry.durationSeconds != null && entry.durationSeconds! > 360) {
      findings.add(AssetValidationFinding(
        code: 'audio-exceeds-duration-limit',
        severity: AssetSeverity.warning,
        assetId: entry.id,
        message: 'Audio duration ${entry.durationSeconds}s exceeds bundled recommendation of 360s.',
      ));
    }
  }

  /// Preserved stub interface.
  void validateAssets() {}
}
