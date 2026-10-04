import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/database_storage/firestore_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Persistent key-value memory for the AI assistant.
/// Facts stored in Firestore — survives reinstalls, syncs across devices.
///
/// Behaviour added for ENHANCEMENT_PLAN section I:
///  * **I1** — LRU eviction driven by per-fact [DateTime] access stamps
///    instead of dropping whatever key happens to be first.
///  * **I2** — the cap is a single constant: this build ships no billing SDK,
///    so no subscription tier can ever be granted client-side.
///  * **I3** — writes that can't be confirmed (offline / throwing) land in an
///    in-memory pending-sync queue, flushed on the next online save. No
///    permanent connectivity stream is kept, so there is nothing to dispose.
///  * **I4** — the prompt block is built with a [StringBuffer].
///  * **I5** — every fact passes [_sanitize] before it is stored or prompted.
///  * **I6** — semantically duplicate facts are merged, not duplicated.
class MemoryService {
  static const String _kTag = 'MemoryService';

  // ── Capacity (I2) ──────────────────────────────────────────────────────────

  /// Facts retained. Single cap: the app ships no billing SDK and no client code
  /// ever writes a `subscriptions` entry, so a premium tier could never be
  /// granted. A tier branch here would be unreachable code implying a paid
  /// upgrade path that does not exist.
  static const int _maxFacts = 30;

  /// Facts retained for a given tier. [isPremium] is accepted for call-site
  /// compatibility but cannot currently change the result.
  static int maxFactsFor() => _maxFacts;

  /// Cap for the current user.
  static Future<int> _resolveMaxFacts() async => maxFactsFor();

  // ── LRU bookkeeping (I1) ───────────────────────────────────────────────────

  /// Last-access stamp per fact key. Unknown keys are treated as oldest.
  static final Map<String, DateTime> _lastAccessed = <String, DateTime>{};
  static bool _lruLoaded = false;

  static void _loadLruIfNeeded() {
    if (_lruLoaded) return;
    _lruLoaded = true;
    final str = PrefsCache.instance.getString('memory_lru_stamps');
    if (str != null && str.isNotEmpty) {
      try {
        final decoded = jsonDecode(str) as Map<String, dynamic>;
        for (final entry in decoded.entries) {
          _lastAccessed[entry.key] = DateTime.parse(entry.value.toString());
        }
      } catch (_) {}
    }
  }

  static void _saveLru() {
    final encoded = _lastAccessed.map((k, v) => MapEntry(k, v.toIso8601String()));
    PrefsCache.instance.setString('memory_lru_stamps', jsonEncode(encoded));
  }

  /// Sentinel for facts with no recorded access history.
  static final DateTime _unknownAccess = DateTime.fromMillisecondsSinceEpoch(0);

  /// Marks [key] as used right now.
  static void _touch(String key) {
    _loadLruIfNeeded();
    _lastAccessed[key] = DateTime.now();
    _saveLru();
  }

  /// Access stamp of [key], oldest-possible when unknown.
  static DateTime _accessTimeOf(String key) {
    _loadLruIfNeeded();
    return _lastAccessed[key] ?? _unknownAccess;
  }

  /// Reconciles [lastAccessed] with the facts just read from the cloud.
  static void _seedAccessTimes(Map<String, String> facts) {
    _loadLruIfNeeded();
    _lastAccessed.removeWhere((key, _) => !facts.containsKey(key));
    var seed = _unknownAccess;
    for (final key in facts.keys) {
      if (_lastAccessed.containsKey(key)) continue;
      _lastAccessed[key] = seed;
      seed = seed.add(const Duration(seconds: 1));
    }
    _saveLru();
  }

  /// Drops least-recently-accessed facts until [cap] is respected.
  static void _evictLeastRecentlyUsed(Map<String, String> facts, int cap) {
    _loadLruIfNeeded();
    if (cap < 1 || facts.length <= cap) return;
    final writeOrder = <String, int>{};
    var index = 0;
    for (final key in facts.keys) {
      writeOrder[key] = index++;
    }
    final candidates = facts.keys.toList()
      ..sort((a, b) {
        final byTime = _accessTimeOf(a).compareTo(_accessTimeOf(b));
        // Tie-break on write order so eviction is deterministic.
        return byTime != 0 ? byTime : writeOrder[a]!.compareTo(writeOrder[b]!);
      });
    for (final key in candidates.take(facts.length - cap)) {
      facts.remove(key);
      _lastAccessed.remove(key);
      AppLogger.debug(_kTag, 'LRU evicted fact "$key"');
    }
    _saveLru();
  }

  // ── Pending-sync queue (I3) ───────────────────────────────────────────────

  /// Facts written while the device was offline, in insertion order.
  static final Map<String, String> _pendingFacts = <String, String>{};
  static bool _pendingLoaded = false;

  static void _loadPendingIfNeeded() {
    if (_pendingLoaded) return;
    _pendingLoaded = true;
    final str = PrefsCache.instance.getString('memory_pending_queue');
    if (str != null && str.isNotEmpty) {
      try {
        final decoded = jsonDecode(str) as Map<String, dynamic>;
        for (final entry in decoded.entries) {
          _pendingFacts[entry.key] = entry.value.toString();
        }
      } catch (_) {}
    }
  }

  static void _savePending() {
    PrefsCache.instance.setString('memory_pending_queue', jsonEncode(_pendingFacts));
  }

  /// Upper bound so a long offline stretch can't grow the queue without end.
  static const int _maxPendingFacts = 200;

  /// Re-entrancy guard: only one flush runs at a time.
  static bool _flushing = false;

  /// True when the device reports at least one transport. A failing plugin
  /// check is treated as "online" so a detection hiccup never drops a write.
  static Future<bool> _isOnline() async {
    try {
      final results = await Connectivity().checkConnectivity();
      return results.isNotEmpty && !results.contains(ConnectivityResult.none);
    } catch (e, st) {
      AppLogger.debug(
        _kTag,
        'connectivity check failed, assuming online: $e',
        e,
        st,
      );
      return true;
    }
  }

  /// Writes [facts] and reports whether the write looks committed.
  ///
  /// Note: `FirestoreService.saveMemoryFacts` logs and swallows its own
  /// exceptions, so the connectivity pre-check is what actually catches the
  /// offline case; the try/catch covers everything that still throws.
  static Future<bool> _tryWrite(Map<String, String> facts) async {
    if (!await _isOnline()) {
      AppLogger.debug(_kTag, 'offline — memory facts queued instead of saved');
      return false;
    }
    try {
      await FirestoreService().saveMemoryFacts(facts);
      return true;
    } catch (e, st) {
      AppLogger.warn(_kTag, 'memory facts write failed: $e', e, st);
      return false;
    }
  }

  /// Queues [facts] for a later retry, newest value per key winning.
  static void _queuePending(Map<String, String> facts) {
    _loadPendingIfNeeded();
    for (final entry in facts.entries) {
      _pendingFacts[entry.key] = entry.value;
    }
    while (_pendingFacts.length > _maxPendingFacts) {
      _pendingFacts.remove(_pendingFacts.keys.first);
    }
    _savePending();
  }

  /// Flushes the pending queue. Runs automatically on the next online
  /// [saveFact]; safe to call directly when connectivity comes back. Never
  /// overlaps itself, and keeps the queue intact if the flush fails.
  static Future<void> flushPending() async {
    _loadPendingIfNeeded();
    if (_flushing || _pendingFacts.isEmpty) return;
    if (!await _isOnline()) return;
    _flushing = true;
    try {
      final facts = await _loadStoredFacts();
      facts.addAll(_pendingFacts);
      _evictLeastRecentlyUsed(facts, await _resolveMaxFacts());
      if (!await _tryWrite(facts)) return;
      final flushed = _pendingFacts.length;
      _pendingFacts.clear();
      _savePending();
      AppLogger.debug(_kTag, 'flushed $flushed queued memory facts');
    } finally {
      _flushing = false;
    }
  }

  // ── Sanitization (I5) ──────────────────────────────────────────────────────

  /// C0/C1 control characters and DEL.
  static final RegExp _controlChars = RegExp(r'[\x00-\x1F\x7F]');

  /// Zero-width and bidi-override codepoints used to smuggle hidden text.
  static final RegExp _invisibleChars = RegExp(
    '[\u200B-\u200F\u202A-\u202E\u2060\uFEFF]',
  );

  static final RegExp _whitespaceRuns = RegExp(r'\s+');

  /// Token splitter for similarity work — letters and digits only.
  static final RegExp _wordPattern = RegExp('[a-z0-9]+');

  /// Placeholder written over anything that looks like an override attempt.
  static const String _redaction = '[redacted]';

  /// Hard cap on a single fact, so a value can't flood the prompt.
  static const int _maxFactLength = 280;

  /// Instruction-override / role-marker patterns. All matched
  /// case-insensitively and replaced with [_redaction], so a stored fact can
  /// never impersonate a system turn.
  static final List<RegExp> _injectionPatterns = <RegExp>[
    RegExp(
      r'\b(ignore|disregard|forget)\b[^.\n]{0,40}?\b(previous|prior|above|'
      r'earlier|all)\b[^.\n]{0,20}?\b(instructions?|prompts?|rules?|context|'
      r'messages?)\b',
      caseSensitive: false,
    ),
    RegExp(
      r'\b(you\s+are\s+now|from\s+now\s+on|new\s+instructions?|'
      r'system\s+prompt|developer\s+mode|dan\s+mode|jailbreak)\b',
      caseSensitive: false,
    ),
    RegExp(
      r'<\|[^|>]{0,32}\|>|</?\s*(system|assistant|user|instructions?|im_start|'
      r'im_end)\s*>|\[/?(INST|SYS)\]|###\s*(system|instruction|inst)',
      caseSensitive: false,
    ),
  ];

  /// Normalizes a fact: strips control/invisible characters, neutralizes
  /// prompt-injection phrasing, collapses whitespace and caps the length.
  static String _sanitize(String raw) {
    var value = raw.replaceAll(_controlChars, ' ');
    value = value.replaceAll(_invisibleChars, '');
    for (final pattern in _injectionPatterns) {
      value = value.replaceAll(pattern, _redaction);
    }
    value = value.replaceAll(_whitespaceRuns, ' ').trim();
    if (value.length > _maxFactLength) {
      value = '${value.substring(0, _maxFactLength).trimRight()}...';
    }
    return value;
  }

  /// Fact keys are sanitized too, then lower-cased for stable lookup.
  static String _normalizeKey(String raw) => _sanitize(raw).toLowerCase();

  // ── Semantic de-duplication (I6) ───────────────────────────────────────────

  /// Similarity above which two facts are considered the same memory.
  static const double _similarityThreshold = 0.6;

  /// Words with no discriminating power, dropped before comparing facts.
  static const Set<String> _stopWords = <String>{
    'a',
    'am',
    'an',
    'and',
    'are',
    'as',
    'at',
    'be',
    'but',
    'by',
    'for',
    'i',
    'im',
    'in',
    'is',
    'it',
    'its',
    'me',
    'my',
    'of',
    'on',
    'or',
    'our',
    'so',
    'that',
    'the',
    'their',
    'them',
    'they',
    'this',
    'to',
    'was',
    'we',
    'were',
    'you',
    'your',
  };

  /// Everyday ways of saying "prefers", collapsed to one token so
  /// "User likes apples" and "User loves apples" compare equal.
  static const Map<String, String> _verbAliases = <String, String>{
    'like': 'like',
    'likes': 'like',
    'liked': 'like',
    'liking': 'like',
    'love': 'like',
    'loves': 'like',
    'loved': 'like',
    'loving': 'like',
    'enjoy': 'like',
    'enjoys': 'like',
    'enjoyed': 'like',
    'enjoying': 'like',
    'prefer': 'like',
    'prefers': 'like',
    'preferred': 'like',
    'want': 'like',
    'wants': 'like',
    'wanted': 'like',
    'favorite': 'like',
    'favourite': 'like',
  };

  /// Content tokens of a fact (key + value), stopwords removed and words
  /// folded to a light stem.
  static Set<String> _contentTokens(String text) {
    final tokens = <String>{};
    for (final match in _wordPattern.allMatches(text.toLowerCase())) {
      final word = match.group(0) ?? '';
      if (word.isEmpty || _stopWords.contains(word)) continue;
      tokens.add(_normalizeToken(word));
    }
    return tokens;
  }

  static String _normalizeToken(String word) {
    final alias = _verbAliases[word];
    if (alias != null) return alias;
    if (word.length > 5 && (word.endsWith('ing') || word.endsWith('ed'))) {
      return word.substring(0, word.length - 3);
    }
    if (word.length > 3 && word.endsWith('s') && !word.endsWith('ss')) {
      return word.substring(0, word.length - 1);
    }
    return word;
  }

  /// Jaccard similarity (0..1) of two token sets.
  static double _jaccard(Set<String> a, Set<String> b) {
    if (a.isEmpty || b.isEmpty) return 0;
    var shared = 0;
    for (final token in a) {
      if (b.contains(token)) shared++;
    }
    return shared / (a.length + b.length - shared);
  }

  static final Map<String, Set<String>> _tokenCache = {};

  static Set<String> _getCachedTokens(String key, String value) {
    final cacheKey = '$key $value';
    if (_tokenCache.containsKey(cacheKey)) {
      return _tokenCache[cacheKey]!;
    }
    final tokens = _contentTokens(cacheKey);
    _tokenCache[cacheKey] = tokens;
    return tokens;
  }

  /// Stores [value] under [key], or merges it into an existing fact that says
  /// the same thing. Returns the key that now holds the value.
  static String _mergeIntoExisting(
    Map<String, String> facts,
    String key,
    String value,
  ) {
    final candidate = _getCachedTokens(key, value);
    if (candidate.isNotEmpty) {
      for (final entry in facts.entries.toList()) {
        final existing = _getCachedTokens(entry.key, entry.value);
        final similarity = _jaccard(candidate, existing);
        if (similarity < _similarityThreshold) continue;
        facts[entry.key] = value;
        _touch(entry.key);
        AppLogger.debug(
          _kTag,
          'merged duplicate of "${entry.key}" into it '
          '(jaccard ${similarity.toStringAsFixed(2)})',
        );
        return entry.key;
      }
    }
    facts[key] = value;
    return key;
  }

  // ── Public API (unchanged signatures) ──────────────────────────────────────

  /// Reads the cloud fact map and reconciles the LRU access stamps with it.
  static Future<Map<String, String>> _loadStoredFacts() async {
    final facts = await FirestoreService().loadMemoryFacts();
    _seedAccessTimes(facts);
    return facts;
  }

  static Future<void> _saveQueue = Future<void>.value();

  /// Stores a fact. The value is sanitized, semantically duplicate facts are
  /// merged, and the least-recently-accessed fact is dropped once the tier cap
  /// is exceeded. Concurrency locks prevent race conditions during rapid saves.
  static Future<void> saveFact(String key, String value) {
    final result = _saveQueue.then((_) => _saveFactInternal(key, value));
    _saveQueue = result.catchError((_) {});
    return result;
  }

  static Future<void> _saveFactInternal(String key, String value) async {
    final normalizedKey = _normalizeKey(key);
    if (normalizedKey.isEmpty) {
      AppLogger.warn(_kTag, 'ignored fact with empty key');
      return;
    }
    final sanitizedValue = _sanitize(value);

    // Push anything left over from an earlier offline save first (I3).
    await flushPending();

    final facts = await _loadStoredFacts();
    final storedKey = _mergeIntoExisting(facts, normalizedKey, sanitizedValue);
    _evictLeastRecentlyUsed(facts, await _resolveMaxFacts());
    _touch(storedKey);

    if (!await _tryWrite(facts)) _queuePending(facts);
    // Achievement: first fact saved
    await FirestoreService().unlockAchievement('first_memory_saved');
  }

  /// Every fact, including writes still queued for sync.
  ///
  /// A bulk listing isn't treated as "accessing" each fact, so it doesn't
  /// disturb LRU order; [getFact] and [buildMemoryPromptBlock] are what mark
  /// memories as used.
  static Future<Map<String, String>> getAllFacts() async {
    final facts = await _loadStoredFacts();
    _loadPendingIfNeeded();
    facts.addAll(_pendingFacts);
    return facts;
  }

  static Future<String?> getFact(String key) async {
    final normalizedKey = _normalizeKey(key);
    final facts = await getAllFacts();
    final value = facts[normalizedKey];
    if (value == null) return null;
    _touch(normalizedKey);
    return _sanitize(value);
  }

  /// Prompt block listing the facts, assembled with a [StringBuffer].
  static Future<String> buildMemoryPromptBlock() async {
    final facts = await getAllFacts();
    if (facts.isEmpty) return '';
    final buffer = StringBuffer(
      '\n[Things you know about me that I told you before]:\n',
    );
    for (final entry in facts.entries) {
      buffer
        ..write('- ')
        ..write(_sanitize(entry.key))
        ..write(': ')
        ..write(_sanitize(entry.value))
        ..write('\n');
      // INV-MEMORY-002: Do not call _touch(entry.key) here to preserve LRU order.
    }
    buffer.write('\n');
    final result = buffer.toString();
    return result.length > 4000 ? result.substring(0, 4000) : result;
  }

  static Future<void> clearAll() async {
    _loadPendingIfNeeded();
    _pendingFacts.clear();
    _savePending();
    _loadLruIfNeeded();
    _lastAccessed.clear();
    _saveLru();
    await FirestoreService().clearMemoryFacts();
  }

  static Future<void> deleteFact(String key) async {
    final normalizedKey = _normalizeKey(key);
    final facts = await _loadStoredFacts();
    facts.remove(normalizedKey);
    _loadLruIfNeeded();
    _lastAccessed.remove(normalizedKey);
    _saveLru();
    _loadPendingIfNeeded();
    if (_pendingFacts.containsKey(normalizedKey)) {
      _pendingFacts.remove(normalizedKey);
      _savePending();
    }
    try {
      await FirestoreService().saveMemoryFacts(facts);
    } catch (e, st) {
      AppLogger.warn(
        _kTag,
        'deleteFact("$normalizedKey") write failed: $e',
        e,
        st,
      );
    }
  }
}
