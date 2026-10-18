import 'dart:typed_data';
import 'package:flutter/material.dart';

/// ASSET-010, ASSET-013: Fallback and placeholder asset coordinator.
class GameAssetFallback {
  static const String defaultCharacterPlaceholder = 'assets/images/o2_character_placeholder.png';
  static const String defaultBackgroundPlaceholder = 'assets/images/default_bg.jpg';
  static const String defaultSoundFallback = 'assets/sounds/fallback_tap.ogg';

  /// Resolves a safe bundled fallback asset path for a given media category.
  static String resolveFallback(String category) {
    switch (category.toLowerCase()) {
      case 'character':
      case 'avatar':
      case 'waifu':
        return defaultCharacterPlaceholder;
      case 'background':
      case 'scenery':
        return defaultBackgroundPlaceholder;
      case 'audio':
      case 'sound':
      case 'voice':
        return defaultSoundFallback;
      default:
        return defaultCharacterPlaceholder;
    }
  }

  /// ASSET-010, ASSET-013: Verifies if asset bytes are corrupt or truncated.
  static bool isCorrupt(Uint8List bytes, String format) {
    if (bytes.length < 4) return true;

    final fmt = format.toLowerCase().replaceAll('.', '');
    switch (fmt) {
      case 'png':
        // PNG magic number: 0x89 0x50 0x4E 0x47
        return !(bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47);
      case 'gif':
        // GIF magic number: GIF87a or GIF89a
        if (bytes.length < 6) return true;
        final header = String.fromCharCodes(bytes.sublist(0, 6));
        return header != 'GIF87a' && header != 'GIF89a';
      case 'jpg':
      case 'jpeg':
        // JPEG magic number: 0xFF 0xD8 0xFF
        return !(bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF);
      case 'ogg':
        // Ogg magic number: "OggS"
        final magic = String.fromCharCodes(bytes.sublist(0, 4));
        return magic != 'OggS';
      default:
        return false;
    }
  }

  /// ASSET-010: Widget rendering a user-friendly placeholder with retry controls.
  static Widget buildErrorFallbackWidget({
    required BuildContext context,
    required String assetId,
    VoidCallback? onRetry,
    String? errorMessage,
    double? width,
    double? height,
  }) {
    final theme = Theme.of(context);
    return Container(
      width: width,
      height: height,
      color: theme.colorScheme.surfaceVariant.withOpacity(0.5),
      padding: const EdgeInsets.all(12),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.broken_image_rounded, size: 40, color: theme.colorScheme.error),
            const SizedBox(height: 8),
            Text(
              'Failed to load asset',
              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            if (errorMessage != null) ...[
              const SizedBox(height: 4),
              Text(
                errorMessage,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            if (onRetry != null) ...[
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Retry'),
                style: ElevatedButton.styleFrom(visualDensity: VisualDensity.compact),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Preserved stub interface.
  void provideFallback() {}
}
