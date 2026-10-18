// lib/utils/weak_cache.dart
// AC12 — WeakReference-based cache for large contextual data structures.
//
// Unlike a regular Map cache, entries here do not prevent GC. When memory
// pressure occurs the Dart runtime can collect the held objects; the next
// access simply misses and re-computes.
//
// Usage:
//   final cache = WeakCache<String, LargeContextObject>();
//   cache.put('ctx-1', myContext);
//   final ctx = cache.get('ctx-1'); // null if GC'd

/// A cache that holds [WeakReference]s to its values.
///
/// Entries may be reclaimed by the garbage collector at any time.
/// Use this for large in-memory objects that can be cheaply recomputed
/// (e.g., rendered Markdown, decoded image data, AI context snapshots).
class WeakCache<K, V extends Object> {
  final Map<K, WeakReference<V>> _store = {};

  /// Associates [key] with [value] via a [WeakReference].
  void put(K key, V value) {
    _store[key] = WeakReference(value);
  }

  /// Returns the value for [key], or [null] if it was GC'd or never set.
  V? get(K key) {
    final ref = _store[key];
    if (ref == null) return null;
    final target = ref.target;
    if (target == null) {
      // Entry has been GC'd; evict the dead reference.
      _store.remove(key);
    }
    return target;
  }

  /// Returns [true] if the cache currently holds a live reference for [key].
  bool containsKey(K key) => get(key) != null;

  /// Removes a specific key from the cache.
  void remove(K key) => _store.remove(key);

  /// Removes all dead (GC'd) entries and returns the count removed.
  int evictDead() {
    final dead = _store.entries
        .where((e) => e.value.target == null)
        .map((e) => e.key)
        .toList();
    for (final key in dead) {
      _store.remove(key);
    }
    return dead.length;
  }

  /// Clears all entries (live and dead) from the cache.
  void clear() => _store.clear();

  /// Number of slots (including potentially GC'd entries).
  int get length => _store.length;

  /// Number of slots currently holding live references.
  int get liveCount => _store.values.where((r) => r.target != null).length;
}

/// Convenience singleton weak cache keyed by [String].
///
/// Useful as a lightweight global context store when you need to cache
/// expensive-to-build objects without leaking them.
class WeakContextCache {
  WeakContextCache._();
  static final WeakContextCache instance = WeakContextCache._();

  final WeakCache<String, Object> _cache = WeakCache();

  void put(String key, Object value) => _cache.put(key, value);
  Object? get(String key) => _cache.get(key);
  bool has(String key) => _cache.containsKey(key);
  void remove(String key) => _cache.remove(key);
  void clear() => _cache.clear();
  int evictDead() => _cache.evictDead();
}
