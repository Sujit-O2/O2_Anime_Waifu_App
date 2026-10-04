import 'package:connectivity_plus/connectivity_plus.dart';

import 'package:anime_waifu/services/database_storage/firestore_service.dart';
import 'package:anime_waifu/services/utilities_core/monetization_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Persistent key-value memory for the AI assistant.
/// Facts stored in Firestore — survives reinstalls, syncs across devices.
///
/// Behaviour added for ENHANCEMENT_PLAN section I:
///  * **I1** — LRU eviction driven by per-fact [DateTime] access stamps
///    instead of dropping whatever key happens to be first.
///  * **I2** — the cap is resolved from the user's subscription tier
///    ([MonetizationService]) rather than being hardcoded.
///  * **I3** — writes that can't be confirmed (offline / throwing) land in an
///    in-memory pending-sync queue, flushed on the next online save. No
///    permanent connectivity stream is kept, so there is nothing to dispose.
///  * **I4** — the prompt block is built with a [StringBuffer].
///  * **I5** — every fact passes [_sanitize] before it is stored or prompted.
///  * **I6** — semantically duplicate facts are merged, not duplicated.
class MemoryService {
  static const String _kTag = 'MemoryService';

  // ── Capacity (I2) ──────────────────────────────────────────────────────────

  /// Free-tier cap — same budget the service shipped with.
  static const int _freeMaxFacts = 30;

  /// Premium-tier cap (`premium` or `pro` subscription).
  static const int _premiumMaxFacts = 120;

  /// Facts retained for a given tier. Premium subscribers get a deeper memory
  /// so LRU eviction bites far less often.
  static int maxFactsFor({bool isPremium = false}) =>
      isPremium ? _premiumMaxFacts : _freeMaxFacts;

  /// Cap for the current user, read from the active subscription.
  ///
  /// Falls back to the free tier when monetization has not been initialized
  /// yet (nothing is stored in prefs) or the lookup throws — the previous
  /// fixed behaviour is the safe default.
  static Future<int> _resolveMaxFacts() async {
    try {
      final monetization = MonetizationService();
      final premium = await monetization.getActiveSubscription('premium');
      final pro = await monetization.getActiveSubscription('pro');
      return maxFactsFor(isPremium: premium != null || pro != null);
    } catch (e, st) {
      AppLogger.debug(
        _kTag,
        'premium lookup failed, using free cap: $e',
        e,
        st,
      );
      return maxFactsFor();
    }
  }

  // ── LRU bookkeeping (I1) ───────────────────────────────────────────────────

  /// Last-access stamp per fact key. Unknown keys are treated as oldest.
  static final Map<String, DateTime> _lastAccessed = <String, DateTime>{};

  /// Sentinel for facts with no recorded access history.
  static final DateTime _unknownAccess = DateTime.fromMillisecondsSinceEpoch(0);

  /// Marks [key] as used right now.
  static void _touch(String key) => _lastAccessed[key] = DateTime.now();

  /// Access stamp of [key], oldest-possible when unknown.
  static DateTime _accessTimeOf(String key) =>
      _lastAccessed[key] ?? _unknownAccess;

  /// Reconciles [lastAccessed] with the facts just read from the cloud.
  ///
  /// Stamps for keys that no longer exist are dropped (no unbounded growth),
  /// and facts without history get monotonically increasing stamps in write
  /// order so the first eviction after a cold start still drops the fact that
  /// has gone untouched the longest.
  static void _seedAccessTimes(Map<String, String> facts) {
    _lastAccessed.removeWhere((key, _) => !facts.containsKey(key));
    var seed = _unknownAccess;
    for (final key in facts.keys) {
      if (_lastAccessed.containsKey(key)) continue;
      _lastAccessed[key] = seed;
      seed = seed.add(const Duration(seconds: 1));
    }
  }

  /// Drops least-recently-accessed facts until [cap] is respected.
  static void _evictLeastRecentlyUsed(Map<String, String> facts, int cap) {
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
  }

  // ── Pending-sync queue (I3) ───────────────────────────────────────────────

  /// Facts written while the device was offline, in insertion order.
  static final Map<String, String> _pendingFacts = <String, String>{};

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
    for (final entry in facts.entries) {
      _pendingFacts[entry.key] = entry.value;
    }
    while (_pendingFacts.length > _maxPendingFacts) {
      _pendingFacts.remove(_pendingFacts.keys.first);
    }
  }

  /// Flushes the pending queue. Runs automatically on the next online
  /// [saveFact]; safe to call directly when connectivity comes back. Never
  /// overlaps itself, and keeps the queue intact if the flush fails.
  static Future<void> flushPending() async {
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

  /// Stores [value] under [key], or merges it into an existing fact that says
  /// the same thing. Returns the key that now holds the value.
  static String _mergeIntoExisting(
    Map<String, String> facts,
    String key,
    String value,
  ) {
    final candidate = _contentTokens('$key $value');
    if (candidate.isNotEmpty) {
      for (final entry in facts.entries.toList()) {
        final existing = _contentTokens('${entry.key} ${entry.value}');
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

  /// Stores a fact. The value is sanitized, semantically duplicate facts are
  /// merged, and the least-recently-accessed fact is dropped once the tier cap
  /// is exceeded.
  static Future<void> saveFact(String key, String value) async {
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
      _touch(entry.key);
    }
    buffer.write('\n');
    return buffer.toString();
  }

  static Future<void> clearAll() async {
    _pendingFacts.clear();
    _lastAccessed.clear();
    await FirestoreService().clearMemoryFacts();
  }

  static Future<void> deleteFact(String key) async {
    final normalizedKey = _normalizeKey(key);
    final facts = await _loadStoredFacts();
    facts.remove(normalizedKey);
    _lastAccessed.remove(normalizedKey);
    _pendingFacts.remove(normalizedKey);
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
