import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../utils/app_logger.dart';

/// Pure decode-size policy shared by every chat bubble image path.
///
/// Returns the number of *physical* pixels an image should be decoded to for a
/// given on-screen logical [size], clamped so a 4K screenshot or a 5x
/// accessibility text scale can never blow up the memory budget.
int decodePixelsForSize(
  double size, {
  double devicePixelRatio = 3.0,
  int minPixels = 64,
  int maxPixels = 2048,
}) {
  if (!size.isFinite || size <= 0) return minPixels;
  final dpr = devicePixelRatio.isFinite && devicePixelRatio > 0
      ? devicePixelRatio
      : 3.0;
  final pixels = (size * dpr).round();
  if (pixels < minPixels) return minPixels;
  if (pixels > maxPixels) return maxPixels;
  return pixels;
}

/// L22 — chat image pre-cache.
///
/// The chat list has no explicit "next expression" concept: the avatar/outfit is
/// a single asset (`SettingsProvider.chatImageAsset` or the user's custom path)
/// that every AI bubble reuses, so there is nothing meaningful to look up "one
/// expression step ahead".
///
/// What *is* predictable is which providers a bubble is about to need:
///
///  1. the waifu avatar next to the bubble — shared by every AI bubble and the
///     chat header, so warming it removes a decode on the next scroll;
///  2. the remote attachment of this bubble, decoded at the exact size it is
///     laid out at (the very decode the bubble itself triggers);
///  3. the local gallery attachment, at its laid-out size.
///
/// [precacheBubbleImages] warms exactly those. Each entry carries an explicit
/// [BubbleImagePrefetch] cache key so a provider is warmed at most once per
/// session, and warming is fire-and-forget — safe from `build`, never blocking
/// layout, and every failure is swallowed so an unreachable URL or deleted file
/// can never surface as a red error box.
final Set<String> _warmedImageKeys = <String>{};

/// A single "warm this image" request: a stable [key] (used for de-duplication)
/// plus the provider to resolve.
@immutable
class BubbleImagePrefetch {
  final String key;
  final ImageProvider provider;

  const BubbleImagePrefetch({required this.key, required this.provider});
}

/// Warms every entry in [entries]; returns how many were newly scheduled.
int precacheBubbleImages(
  BuildContext context,
  Iterable<BubbleImagePrefetch> entries,
) {
  var scheduled = 0;
  for (final entry in entries) {
    if (precacheBubbleImage(context, entry)) scheduled++;
  }
  return scheduled;
}

/// Warms [entry] unless it was already warmed this session.
bool precacheBubbleImage(BuildContext context, BubbleImagePrefetch entry) {
  if (!_warmedImageKeys.add(entry.key)) return false;
  try {
    precacheImage(
      entry.provider,
      context,
      // Supplying `onError` is what keeps a failed pre-cache (deleted file,
      // unreachable URL, renamed asset) out of the global error handler —
      // without it `precacheImage` reports through `FlutterError.reportError`,
      // which surfaces as a red error in debug builds.
      onError: (Object error, StackTrace? stackTrace) {
        AppLogger.debug(
          'ChatImagePrecache',
          'Precache failed for ${entry.key}: $error',
          error,
          stackTrace,
        );
      },
    ).catchError((Object error, StackTrace st) {
      AppLogger.debug(
        'ChatImagePrecache',
        'Precache threw for ${entry.key}',
        error,
        st,
      );
    });
  } catch (e, st) {
    _warmedImageKeys.remove(entry.key);
    AppLogger.debug(
      'ChatImagePrecache',
      'Precache threw for ${entry.key}',
      e,
      st,
    );
    return false;
  }
  return true;
}

/// The `CachedNetworkImage` provider used for bubble attachments, decoded at
/// [decodeWidth] so the cache entry matches what the bubble actually shows.
ImageProvider bubbleNetworkImageProvider(
  String url, {
  int? decodeWidth,
  int? decodeHeight,
}) {
  return CachedNetworkImageProvider(
    url,
    maxWidth: decodeWidth,
    maxHeight: decodeHeight,
  );
}

/// Test seam: forget everything already warmed.
void resetBubbleImagePrecacheForTest() => _warmedImageKeys.clear();
