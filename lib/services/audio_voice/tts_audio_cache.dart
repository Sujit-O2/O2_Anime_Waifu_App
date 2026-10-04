import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

import '../../utils/app_logger.dart';

/// L16 — on-disk cache for synthesised TTS audio.
///
/// Replaying the same line (a greeting, a repeated phrase, an emotion burst)
/// used to re-hit the Groq TTS endpoint every single time: a fresh round trip,
/// fresh latency and fresh quota for a byte-identical WAV. Keyed on the sha256 of
/// the *normalised* text plus the voice and model that produced it, a repeat is
/// a file read.
///
/// Design notes:
///  * **Where** — `<app support>/tts_cache/`. Support (not documents) because
///    this is machine-owned scratch data, never user content.
///  * **Atomic** — every write lands in a sibling `.tmp` file and is then
///    `rename`d over the final name, so a kill mid-write can never leave a
///    truncated WAV that would play as garbage.
///  * **Bounded** — LRU by file mtime, enforced by count *and* total bytes after
///    each store; a touch-on-read keeps the hot line alive.
///  * **Streaming reads** — `dart:io` has no `mmap`, so reads go through
///    `openRead()` into the returned buffer: the OS page cache serves the file
///    and nothing is held twice.
///  * **Fail-open** — every method swallows its own errors and returns `null` /
///    `false`. A full disk, a revoked directory permission or a rename race must
///    degrade to "synthesise again", never to a broken chat.
class TtsAudioCache {
  TtsAudioCache({
    required this.directory,
    this.maxEntries = 48,
    this.maxBytes = 32 * 1024 * 1024,
    this.tmpGrace = const Duration(minutes: 5),
  });

  /// Resolves the cache inside the OS app-support directory.
  ///
  /// Returns `null` when [path_provider] is unavailable (unit tests, desktop
  /// without a plugin registration) — callers then simply skip caching.
  static Future<TtsAudioCache?> openDefault({
    int maxEntries = 48,
    int maxBytes = 32 * 1024 * 1024,
  }) async {
    try {
      final support = await getApplicationSupportDirectory();
      final dir = Directory('${support.path}/tts_cache');
      if (!await dir.exists()) await dir.create(recursive: true);
      return TtsAudioCache(
        directory: dir,
        maxEntries: maxEntries,
        maxBytes: maxBytes,
      );
    } catch (e, st) {
      AppLogger.debug('TtsCache', 'Cache unavailable: $e', e, st);
      return null;
    }
  }

  final Directory directory;
  final int maxEntries;
  final int maxBytes;
  final Duration tmpGrace;

  static const String _prefix = 'tts_';
  static final RegExp _whitespace = RegExp(r'\s+');

  /// Collapses whitespace and case so `"Hi  there!"` and `"hi there!"` hit the
  /// same entry — the synthesiser cannot tell them apart anyway.
  static String normaliseText(String text) =>
      text.trim().toLowerCase().replaceAll(_whitespace, ' ');

  /// Stable cache key for a synthesis request.
  static String keyFor({
    required String text,
    required String voice,
    required String model,
  }) {
    final canonical =
        '${voice.trim().toLowerCase()}|${model.trim().toLowerCase()}|${normaliseText(text)}';
    return sha256.convert(utf8.encode(canonical)).toString();
  }

  File fileForKey(String key) => File('${directory.path}/$_prefix$key.wav');

  /// Returns the cached WAV for [key], or `null` on a miss or any failure.
  /// A successful read refreshes the mtime so the entry counts as most-recently
  /// used for the next prune.
  Future<File?> read(String key) async {
    try {
      final file = fileForKey(key);
      if (!await file.exists()) return null;
      if (await file.length() == 0) {
        // Defensive: an empty WAV would make the player fail loudly.
        await file.delete();
        return null;
      }
      try {
        await file.setLastModified(DateTime.now());
      } catch (_, st) {
        // Read-only media dirs: the touch is best-effort only.
      }
      return file;
    } catch (e, st) {
      AppLogger.debug('TtsCache', 'read failed for $key: $e', e, st);
      return null;
    }
  }

  /// Stores [bytes] for [key] and returns the final file path (or `null` if the
  /// write failed, in which case the caller keeps its own temp file).
  Future<File?> store(String key, List<int> bytes) async {
    if (bytes.isEmpty) return null;
    File? tmp;
    try {
      if (!await directory.exists()) await directory.create(recursive: true);
      final target = fileForKey(key);
      tmp = File('${target.path}.${DateTime.now().microsecondsSinceEpoch}.tmp');
      await tmp.writeAsBytes(bytes, flush: true);
      await tmp.rename(target.path);
      tmp = null;
      await _prune();
      return target;
    } catch (e, st) {
      AppLogger.warn('TtsCache', 'store failed for $key: $e', e, st);
      return null;
    } finally {
      if (tmp != null) {
        try {
          if (await tmp.exists()) await tmp.delete();
        } catch (_, st) {
          // Nothing else to do — the orphan is swept by the next prune.
        }
      }
    }
  }

  /// LRU eviction: keep the most recently used [maxEntries] files whose total
  /// size stays under [maxBytes]; delete the rest, plus stale `.tmp` orphans.
  Future<void> _prune() async {
    try {
      final cutoff = DateTime.now().subtract(tmpGrace);
      final entries = <({File file, DateTime modified, int bytes})>[];
      await for (final entity in directory.list()) {
        if (entity is! File) continue;
        if (entity.path.endsWith('.tmp')) {
          try {
            if (await entity.lastModified().then((m) => m.isBefore(cutoff))) {
              await entity.delete();
            }
          } catch (_, st) {
            // Ignore individual tmp cleanup failures.
          }
          continue;
        }
        if (!entity.path.contains(_prefix)) continue;
        try {
          entries.add((
            file: entity,
            modified: await entity.lastModified(),
            bytes: await entity.length(),
          ));
        } catch (_, st) {
          // Raced with a delete — skip it.
        }
      }

      if (entries.isEmpty) return;
      entries.sort((a, b) => b.modified.compareTo(a.modified));

      var total = 0;
      for (var i = 0; i < entries.length; i++) {
        final entry = entries[i];
        final overCount = i >= maxEntries;
        final overBytes = total + entry.bytes > maxBytes && i > 0;
        if (overCount || overBytes) {
          try {
            await entry.file.delete();
          } catch (_, st) {
            // Ignore.
          }
          continue;
        }
        total += entry.bytes;
      }
    } catch (e, st) {
      AppLogger.debug('TtsCache', 'prune failed: $e', e, st);
    }
  }

  /// Test/diagnostic helper: number of cached WAV files currently on disk.
  Future<int> entryCount() async {
    try {
      if (!await directory.exists()) return 0;
      var count = 0;
      await for (final entity in directory.list()) {
        if (entity is File && entity.path.contains(_prefix)) count++;
      }
      return count;
    } catch (_, st) {
      return 0;
    }
  }
}
