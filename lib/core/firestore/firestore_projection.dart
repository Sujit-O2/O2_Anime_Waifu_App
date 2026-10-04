library;

import 'package:anime_waifu/utils/app_logger.dart';

/// AL40 — Firestore over-fetch guard: read only the keys a screen needs.
///
/// Pulling whole user maps (settings, achievements, stats) on every screen
/// wastes bandwidth and memory. [FirestoreProjection] selects a key subset
/// client-side after a targeted `get()`, and documents which indexes/keys
/// each feature needs so future Cloud Functions can project server-side.

import 'package:cloud_firestore/cloud_firestore.dart';

/// Key-subset reads over Firestore documents (AL40).
abstract final class FirestoreProjection {
  /// Reads [docRef] and returns only [keys].
  ///
  /// Missing keys are omitted (not null-filled) so callers apply their own
  /// defaults. Failures return an empty map — offline-first callers fall
  /// back to local cache instead of crashing.
  static Future<Map<String, dynamic>> fetchKeys(
    DocumentReference<Map<String, dynamic>> docRef,
    Set<String> keys,
  ) async {
    try {
      final snap = await docRef.get();
      final data = snap.data();
      if (data == null) return <String, dynamic>{};
      return project(data, keys);
    } catch (_, st) {
      return <String, dynamic>{};
    }
  }

  /// Projects an already-fetched [data] map down to [keys] (AL40).
  ///
  /// Supports one level of dot-paths (`'stats.level'`) for nested maps.
  static Map<String, dynamic> project(
    Map<String, dynamic> data,
    Set<String> keys,
  ) {
    final out = <String, dynamic>{};
    for (final key in keys) {
      if (!key.contains('.')) {
        if (data.containsKey(key)) out[key] = data[key];
        continue;
      }
      final parts = key.split('.');
      Object? cursor = data;
      for (final part in parts) {
        if (cursor is Map<String, dynamic> && cursor.containsKey(part)) {
          cursor = cursor[part];
        } else {
          cursor = null;
          break;
        }
      }
      if (cursor != null) out[key] = cursor;
    }
    return out;
  }
}
