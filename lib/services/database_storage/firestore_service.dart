import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:injectable/injectable.dart';
import 'package:anime_waifu/core/db_clock.dart';
import 'package:anime_waifu/core/error_handler.dart' show ValidationException;
import 'package:anime_waifu/core/firestore/firestore_projection.dart';
import 'package:anime_waifu/services/database_storage/firestore_data_migration_service.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io' show HttpException, SocketException;
import 'dart:math' show Random, min;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:anime_waifu/utils/app_logger.dart';

import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/services/security_privacy/secure_encryption_service.dart';
import 'package:anime_waifu/services/security_privacy/privacy_mode_service.dart';
import 'package:anime_waifu/services/database_storage/local_cache_service.dart';
import 'package:anime_waifu/services/database_storage/chat_history_compatibility.dart';
import 'package:anime_waifu/services/games_gamification/achievements_service.dart';

/// Single cloud-storage service. All per-user data lives here.
/// Collections:
///   chats/{uid}    — chat history
///   vault/{uid}    — secret notes + PIN (XOR-obfuscated)
///   profiles/{uid} — persona, custom rules, prompt override, waifu name
///   affection/{uid}— relationship points, streak, last interaction
///   memory/{uid}   — key-value AI memory facts
///   quests/{uid}   — daily quests + custom quests
///   mood/{uid}     — mood journal entries (last 90)
@lazySingleton
class FirestoreService {
  static final FirestoreService _instance = FirestoreService._internal();
  factory FirestoreService() => _instance;
  FirestoreService._internal();

  late final FirebaseFirestore _db = FirebaseFirestore.instance;
  bool _initialized = false;

  // ── AB1/AB9/AB12/AB17/AB19/AB23: shared backend tuning constants ──────────
  /// AB1: write retry budget and base backoff delay (doubled per attempt).
  static const int _maxWriteRetries = 4;
  static const int _backoffBaseMs = 400;

  /// AB9/AB10: soft document cap kept below Firestore's hard 1MB limit so a
  /// write never fails with "document too large".
  static const int _firestoreDocSoftCapBytes = 900 * 1024;

  /// AB9: messages per chat shard when spilling to subcollections.
  static const int _shardSize = 100;

  /// AB3: legacy single-doc chat cap before archival.
  static const int _chatChunkSize = 500;

  /// AB12: milestones bloat guard.
  static const int _maxMilestoneEntries = 100;
  static const int _maxMilestoneBytes = 100 * 1024;

  /// AB17: profile cache TTL (profile rarely changes).
  static const int _profileCacheTtlMs = 5 * 60 * 1000;

  /// AB23: memory-facts cache TTL (read frequently, written rarely).
  static const int _memoryCacheTtlMs = 2 * 60 * 1000;

  /// AB19: PIN policy.
  static const int _pinMinLength = 4;
  static const int _pinMaxLength = 8;

  /// AB7: vault key version recorded on every vault write.
  static int get vaultKeyVersion => SecureEncryption.currentKeyVersion;

  static final Random _jitter = Random();

  // ── Init ──────────────────────────────────────────────────────────────────

  /// True only when a Firebase Auth user is logged in.
  bool get isSignedIn => FirebaseAuth.instance.currentUser != null;

  /// FEAT-SEC-002: single network gate for all cloud sync in this service.
  /// When zero-telemetry mode is on, sync entry points below return early
  /// (writes become no-ops, reads fall back to local caches / empty).
  bool get _networkBlocked => !PrivacyModeService.instance.shouldUseNetwork();

  Future<void> init() async {
    if (_initialized || _networkBlocked) return;
    try {
      // Enable offline persistence so the app works without internet
      _db.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );
      _initialized = true;
    } catch (e, st) {
      AppLogger.error('Firestore', 'FirestoreService.init error', e, st);
    }
    // AN3: versioned pre-v19 collection/field migration (idempotent, no-op
    // when signed out or already current). Fire-and-forget so init stays fast.
    unawaited(_runDataMigration());
  }

  /// AN3 hook — runs [FirestoreDataMigrationService] once per process.
  static bool _migrationAttempted = false;

  Future<void> _runDataMigration() async {
    if (_migrationAttempted) return;
    _migrationAttempted = true;
    try {
      await FirestoreDataMigrationService().migrateIfNeeded();
    } catch (e, st) {
      AppLogger.error('Firestore', 'data migration hook failed', e, st);
    }
  }

  void resetInit() => _initialized = false;

  // ── Helpers ───────────────────────────────────────────────────────────────

  DocumentReference _doc(String collection) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw StateError('User not authenticated');
    }
    return _db.collection(collection).doc(uid);
  }

  CollectionReference _vaultNotes(String uid) =>
      _db.collection('vault').doc(uid).collection('notes');

  // Uses SecureEncryption for strong encryption
  static String get _encryptionPassword => SecurityConfig.vaultEncryptionKey;

  /// AB16: local-fallback timestamp pair stored next to every
  /// `FieldValue.serverTimestamp()`. While offline the server timestamp
  /// resolves later (or stays pending), so readers that need ordering use
  /// `clientUpdatedAt` until the server value lands.
  static Map<String, dynamic> _localTs() => <String, dynamic>{
    'clientUpdatedAt': DbClock.nowMsUtc(),
    'clientIsoAt': DbClock.nowIsoUtc(),
  };

  // ── AB1: exponential backoff for transient Firestore/network failures ─────

  /// True for failures worth retrying (transient Firestore codes + IO).
  /// Validation / permission / not-found errors fail fast instead.
  static bool _isRetryable(Object e) {
    if (e is FirebaseException) {
      return const {
        'unavailable',
        'deadline-exceeded',
        'network-request-failed',
        'aborted',
        'internal',
        'unknown',
        'resource-exhausted',
        'cancelled',
      }.contains(e.code);
    }
    return e is SocketException || e is HttpException || e is TimeoutException;
  }

  /// AB1: runs [fn] with exponential backoff + jitter on retryable errors.
  /// Non-retryable errors are rethrown immediately (no pointless waiting on
  /// permission-denied / invalid-argument).
  Future<T> _withBackoff<T>(String op, Future<T> Function() fn) async {
    var delayMs = _backoffBaseMs;
    for (var attempt = 1; ; attempt++) {
      try {
        return await fn();
      } catch (e, st) {
        if (attempt >= _maxWriteRetries || !_isRetryable(e)) {
          AppLogger.error(
            'Firestore',
            '$op failed after $attempt attempt(s)',
            e,
            st,
          );
          rethrow;
        }
        final waitMs = delayMs + _jitter.nextInt(250);
        AppLogger.warn(
          'Firestore',
          '$op transient failure (attempt $attempt): $e — retrying in ${waitMs}ms',
        );
        await Future.delayed(Duration(milliseconds: waitMs));
        delayMs *= 2;
      }
    }
  }

  // ── AB4: strict Firestore-safe serialization ──────────────────────────────

  /// AB4: recursively coerces [value] to Firestore-supported primitives
  /// (String/int/double/bool/null/DateTime/Timestamp/GeoPoint/Reference/Blob
  /// + sanitized sentinels, Lists, Maps). Anything else (e.g. decoded nested
  /// objects with unsupported leaves) becomes its `toString()` instead of
  /// crashing the write with an "unsupported type" error.
  static dynamic _sanitizeForFirestore(dynamic value, {int depth = 0}) {
    if (depth > 16) return value.toString();
    if (value == null || value is String || value is bool || value is int) {
      return value;
    }
    if (value is double) return value.isFinite ? value : value.toString();
    if (value is FieldValue) return value; // server-timestamp sentinel: keep
    if (value is DateTime ||
        value is Timestamp ||
        value is GeoPoint ||
        value is DocumentReference ||
        value is Blob) {
      return value;
    }
    if (value is Map) {
      final out = <String, dynamic>{};
      value.forEach((k, v) {
        final key = k.toString();
        if (key.isEmpty || key.length > 256) return;
        out[key] = _sanitizeForFirestore(v, depth: depth + 1);
      });
      return out;
    }
    if (value is Iterable) {
      return value
          .map((e) => _sanitizeForFirestore(e, depth: depth + 1))
          .toList();
    }
    if (value is Enum) return value.name;
    try {
      return jsonDecode(jsonEncode(value));
    } catch (e) {
      return value.toString();
    }
  }

  /// AB4: strict `ChatMessage → Firestore map` conversion. Round-trips
  /// through JSON to drop unsupported nested types, then sanitizes; if a
  /// single message still fails, stores a minimal lossy copy so one bad
  /// message can never fail the whole batch.
  Map<String, dynamic> _messageToFirestoreJson(ChatMessage m) {
    try {
      final raw = m.toJson();
      final roundTripped = jsonDecode(jsonEncode(raw));
      if (roundTripped is Map) {
        final sanitized = _sanitizeForFirestore(
          Map<String, dynamic>.from(roundTripped),
        );
        if (sanitized is Map) return Map<String, dynamic>.from(sanitized);
      }
    } catch (e, st) {
      AppLogger.error(
        'Firestore',
        'message ${m.id} failed strict serialization — storing minimal copy',
        e,
        st,
      );
    }
    return <String, dynamic>{
      'id': m.id,
      'role': m.role,
      'content': m.content,
      'timestamp': m.timestamp.toIso8601String(),
      'isPinned': false,
      'isGhost': false,
    };
  }

  static int _estimateJsonBytes(Object value) {
    try {
      return utf8.encode(jsonEncode(value)).length;
    } catch (e) {
      return 1 << 30; // unserializable ⇒ treat as oversized (AB9/AB10 path)
    }
  }

  // ── AB26: safe casting (never `as Map`) ───────────────────────────────────

  /// AB26: null-safe map cast — returns null instead of throwing on
  /// unexpected Firestore shapes.
  static Map<String, dynamic>? _safeStringMap(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) {
      try {
        return Map<String, dynamic>.from(raw);
      } catch (e) {
        return null;
      }
    }
    return null;
  }

  /// AB26: parses one chat message, skipping (with an error log) corrupt
  /// entries instead of aborting the whole history load.
  static ChatMessage? _safeChatMessage(dynamic raw) {
    final map = _safeStringMap(raw);
    if (map == null) {
      AppLogger.error(
        'Firestore',
        'Skipping chat entry with unexpected shape: ${raw.runtimeType}',
      );
      return null;
    }
    try {
      return ChatMessage.fromJson(map);
    } catch (e, st) {
      AppLogger.error('Firestore', 'Skipping corrupt chat entry', e, st);
      return null;
    }
  }

  // ── AB5: anonymous-fallback guard ──────────────────────────────────────────

  static const String _authEverSignedInKey = 'auth_ever_signed_in_v1';

  /// AB5: resolves the uid for chat sync WITHOUT silently minting a fresh
  /// anonymous account over an expired session (which would orphan the user's
  /// real data under a throwaway uid). A new anonymous account is created
  /// only on genuine first launch (no prior auth ever recorded); if a prior
  /// session existed and is now gone, sync aborts and the caller must
  /// re-authenticate.
  Future<String?> _ensureUidForChat() async {
    // FEAT-SEC-002: never mint an anonymous account over the network.
    if (_networkBlocked) return null;
    final current = FirebaseAuth.instance.currentUser;
    if (current != null) {
      try {
        await PrefsCache.instance.setBool(_authEverSignedInKey, true);
      } catch (e, st) {
        AppLogger.error('Error', '', e, st);
      }
      return current.uid;
    }
    bool everSignedIn = false;
    try {
      everSignedIn = PrefsCache.instance.getBool(_authEverSignedInKey) ?? false;
    } catch (e, st) {
      AppLogger.error('Error', '', e, st);
    }
    if (everSignedIn) {
      AppLogger.error(
        'Firestore',
        'Refusing anonymous fallback: prior session expired — explicit sign-in required before cloud sync',
      );
      return null;
    }
    try {
      final cred = await FirebaseAuth.instance.signInAnonymously();
      final uid = cred.user?.uid;
      if (uid != null) {
        try {
          await PrefsCache.instance.setBool(_authEverSignedInKey, true);
        } catch (e, st) {
          AppLogger.error('Error', '', e, st);
        }
        AppLogger.info(
          'Firestore',
          'Anonymous sign-in successful (first launch)',
        );
        return uid;
      }
    } catch (e, st) {
      AppLogger.error('Firestore', 'Anonymous sign-in failed', e, st);
    }
    return null;
  }

  // ── PIN Rate Limiting (anti-brute-force, persisted across cold starts) ──
  static int _pinAttempts = 0;
  static DateTime? _pinLockoutUntil;
  static const int _maxPinAttempts = 5;
  static const Duration _pinLockoutDuration = Duration(minutes: 5);
  static const String _pinAttemptsKey = 'pin_attempts_v1';
  static const String _pinLockoutKey = 'pin_lockout_until_v1';
  static bool _pinRateLimitLoaded = false;

  // AB22: server-anchored clock offset (serverMs − localMs), calibrated from
  // a server-timestamp round-trip so device-clock manipulation cannot shorten
  // the lockout. 0/fallback = local clock (offline).
  static const String _serverOffsetKey = 'pin_server_offset_ms_v1';
  static int _serverOffsetMs = 0;

  DateTime _serverNowUtc() =>
      DbClock.nowUtc().add(Duration(milliseconds: _serverOffsetMs));

  static Future<void> _loadPinRateLimitState() async {
    if (_pinRateLimitLoaded) return;
    try {
      final prefs = PrefsCache.instance;
      _pinAttempts = prefs.getInt(_pinAttemptsKey) ?? 0;
      _serverOffsetMs = prefs.getInt(_serverOffsetKey) ?? 0;
      final lockoutMs = prefs.getInt(_pinLockoutKey);
      if (lockoutMs != null) {
        // Interpret the stored deadline on the server-anchored clock (AB22).
        final anchorNow = DbClock.nowUtc().add(
          Duration(milliseconds: _serverOffsetMs),
        );
        _pinLockoutUntil = DateTime.fromMillisecondsSinceEpoch(lockoutMs);
        // If lockout expired, reset
        final lockoutDeadline = _pinLockoutUntil;
        if (lockoutDeadline != null && anchorNow.isAfter(lockoutDeadline)) {
          _pinAttempts = 0;
          _pinLockoutUntil = null;
          await prefs.remove(_pinLockoutKey);
        }
      }
      _pinRateLimitLoaded = true;
    } catch (e, st) {
      AppLogger.error('Firestore', '_loadPinRateLimitState failed', e, st);
      _pinRateLimitLoaded = true;
    }
  }

  static Future<void> _savePinRateLimitState() async {
    try {
      final prefs = PrefsCache.instance;
      await prefs.setInt(_pinAttemptsKey, _pinAttempts);
      await prefs.setInt(_serverOffsetKey, _serverOffsetMs);
      final lockoutDeadline = _pinLockoutUntil;
      if (lockoutDeadline != null) {
        await prefs.setInt(
          _pinLockoutKey,
          lockoutDeadline.millisecondsSinceEpoch,
        );
      } else {
        await prefs.remove(_pinLockoutKey);
      }
    } catch (e, st) {
      AppLogger.error('Firestore', '_savePinRateLimitState failed', e, st);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // CHAT HISTORY
  // ─────────────────────────────────────────────────────────────────────────

  // AB2: FIFO queue of pending saves. While a persist is in flight, new
  // requests are appended (never silently dropped); the drain loop persists
  // them in order and coalesces superseded same-persona jobs.
  final List<_QueuedChatSave> _saveQueue = [];
  bool _isSaving = false;

  /// Fire-and-forget badge grant. Never allowed to fail or delay the write path
  /// that triggered it — a missed grant is picked up by the next evaluation of
  /// the same threshold.
  void _grantBadge(String badge) {
    unawaited(() async {
      try {
        await unlockAchievement(badge);
      } catch (e, st) {
        AppLogger.warn('Firestore', 'badge grant $badge failed: $e', e, st);
      }
    }());
  }

  /// Number of messages the *user* actually sent in [messages]. Role-tagged on
  /// the persisted record, so it is a real count rather than a guess, and it
  /// survives relaunches because the snapshot comes from the cloud doc.
  static int userMessageCount(Iterable<ChatMessage> messages) =>
      messages.where((m) => m.role == 'user').length;

  /// AB2: enqueue a chat save; concurrent callers queue instead of hitting
  /// the old silent `if (_isSaving) return;` drop.
  Future<void> saveChatHistory(
    List<ChatMessage> messages, {
    String? personaId,
  }) async {
    if (_networkBlocked) return; // FEAT-SEC-002: local-only mode
    await init();
    _saveQueue.add(
      _QueuedChatSave(List<ChatMessage>.from(messages), personaId),
    );
    if (_isSaving) {
      AppLogger.info(
        'Firestore',
        'saveChatHistory queued (${_saveQueue.length} pending)',
      );
      return;
    }
    await _drainSaveQueue();
    await _syncChatBadges(messages);
  }

  /// Real trigger for the chat badges: the count of user messages that just
  /// reached the cloud, not a prefs counter nobody maintains.
  Future<void> _syncChatBadges(List<ChatMessage> messages) async {
    final sent = userMessageCount(messages);
    if (sent >= 1) _grantBadge('first_message');
    if (sent >= 100) _grantBadge('chat_100');
  }

  Future<void> _drainSaveQueue() async {
    _isSaving = true;
    try {
      while (_saveQueue.isNotEmpty) {
        final job = _saveQueue.removeAt(0);
        // Coalesce: a newer queued job for the same persona supersedes this
        // one (its snapshot is fresher), so skip the stale write.
        final superseded = _saveQueue.any((q) => q.personaId == job.personaId);
        if (superseded) {
          AppLogger.info(
            'Firestore',
            'Skipping superseded chat save (persona=${job.personaId})',
          );
          continue;
        }
        try {
          await _persistChatHistory(job.messages, personaId: job.personaId);
        } catch (e, st) {
          // Persist failures are logged with Crashlytics visibility; the
          // queue keeps draining so one bad batch never wedges sync (AB27).
          AppLogger.error(
            'Firestore',
            'persistChatHistory failed — continuing queue',
            e,
            st,
          );
        }
      }
    } finally {
      _isSaving = false;
    }
  }

  /// AB1+AB3+AB4+AB5+AB9: the actual chat write — guarded auth, strict
  /// serialization, archival, size-aware single-doc vs sharded writes, all
  /// under exponential backoff.
  Future<void> _persistChatHistory(
    List<ChatMessage> messages, {
    String? personaId,
  }) async {
    // AB5: guarded auth (no silent anonymous takeover on session expiry).
    final uid = await _ensureUidForChat();
    if (uid == null) return; // Don't save if auth cannot be established.

    final docName = personaId != null ? 'chats_$personaId' : 'chats';
    // AB4: strict per-message validation.
    final jsonMessages = messages.map(_messageToFirestoreJson).toList();

    // AB3: archive before truncating the legacy single-doc window.
    if (jsonMessages.length > _chatChunkSize) {
      AppLogger.warn(
        'Firestore',
        'Chat history exceeds $_chatChunkSize — archiving older messages',
      );
      final archiveDoc = '${docName}_archive_${DbClock.nowMsUtc()}';
      final olderChunk = jsonMessages.sublist(
        0,
        jsonMessages.length - _chatChunkSize,
      );
      await _withBackoff(
        'archiveChatHistory:$archiveDoc',
        () => _doc(archiveDoc).set({
          'archivedAt': FieldValue.serverTimestamp(),
          ..._localTs(),
          'messages': olderChunk,
          'totalMessages': olderChunk.length,
        }),
      );
    }

    final recentChunk = jsonMessages.length > _chatChunkSize
        ? jsonMessages.sublist(jsonMessages.length - _chatChunkSize)
        : jsonMessages;

    // AB9: spill to subcollections when the payload would approach the 1MB
    // document limit; otherwise do a single-doc write.
    if (_estimateJsonBytes(recentChunk) > _firestoreDocSoftCapBytes) {
      AppLogger.warn(
        'Firestore',
        'Chat payload near 1MB limit — writing via shards for $docName',
      );
      await _writeChatShards(
        docName,
        uid,
        recentChunk,
        total: jsonMessages.length,
      );
      return;
    }

    await _withBackoff(
      'saveChatHistory:$docName',
      () => _doc(docName).set({
        'updatedAt': FieldValue.serverTimestamp(),
        ..._localTs(),
        'sharded': false,
        'messages': recentChunk,
        'totalMessages': jsonMessages.length,
      }),
    );
    // Opportunistic cleanup of stale shards from a previously sharded era.
    unawaited(_deleteChatShards(docName, uid));
    AppLogger.info(
      'Firestore',
      'Saved ${recentChunk.length} messages to $docName',
    );
  }

  /// AB9: splits a large chat array into `chats_*` subcollection shards
  /// (`shard_0000`, …) plus a lightweight manifest on the parent doc, so no
  /// single document ever approaches the 1MB limit.
  Future<void> _writeChatShards(
    String docName,
    String uid,
    List<Map<String, dynamic>> recent, {
    required int total,
  }) async {
    final shards = <List<Map<String, dynamic>>>[];
    for (var i = 0; i < recent.length; i += _shardSize) {
      shards.add(recent.sublist(i, min(i + _shardSize, recent.length)));
    }
    final shardsRef = _db.collection(docName).doc(uid).collection('shards');
    await _withBackoff(
      'saveChatHistory manifest:$docName',
      () => _doc(docName).set({
        'updatedAt': FieldValue.serverTimestamp(),
        ..._localTs(),
        'sharded': true,
        'shardCount': shards.length,
        'totalMessages': total,
        'messages': <dynamic>[],
      }),
    );
    for (var i = 0; i < shards.length; i++) {
      final id = 'shard_${i.toString().padLeft(4, '0')}';
      await _withBackoff(
        'saveChatHistory $id',
        () => shardsRef.doc(id).set({
          'index': i,
          'messages': shards[i],
          'updatedAt': FieldValue.serverTimestamp(),
          ..._localTs(),
        }),
      );
    }
    // Delete surplus shards left over from a previously longer history.
    try {
      final existing = await shardsRef.get();
      for (final d in existing.docs) {
        final idx = int.tryParse(d.id.split('_').last);
        if (idx == null || idx >= shards.length) {
          try {
            await d.reference.delete();
          } catch (e, st) {
            AppLogger.error(
              'Firestore',
              'Failed to delete surplus $docName/${d.id}',
              e,
              st,
            );
          }
        }
      }
    } catch (e, st) {
      AppLogger.error(
        'Firestore',
        'Surplus shard cleanup failed for $docName',
        e,
        st,
      );
    }
  }

  Future<void> _deleteChatShards(String docName, String uid) async {
    try {
      final shardsRef = _db.collection(docName).doc(uid).collection('shards');
      final existing = await shardsRef.get();
      if (existing.docs.isEmpty) return;
      for (final d in existing.docs) {
        try {
          await d.reference.delete();
        } catch (e, st) {
          AppLogger.error(
            'Firestore',
            'Failed to delete stale $docName/${d.id}',
            e,
            st,
          );
        }
      }
    } catch (e, st) {
      AppLogger.error(
        'Firestore',
        'Stale shard cleanup failed for $docName',
        e,
        st,
      );
    }
  }

  /// AB9: reassembles sharded chat in index order.
  Future<List<ChatMessage>> _loadChatShards(
    String docName,
    String uid, {
    int? limit,
  }) async {
    final out = <ChatMessage>[];
    final shardsRef = _db.collection(docName).doc(uid).collection('shards');
    final snap = await shardsRef.orderBy('index').get();
    for (final d in snap.docs) {
      final data = _safeStringMap(d.data());
      final msgs = data?['messages'];
      if (msgs is List) {
        for (final e in msgs) {
          final m = _safeChatMessage(e);
          if (m != null) out.add(m);
          if (limit != null && out.length >= limit) return out;
        }
      }
    }
    return out;
  }

  Future<void> addMessage(ChatMessage message, {String? personaId}) async {
    if (_networkBlocked) return; // FEAT-SEC-002
    await init();
    try {
      final docName = personaId != null ? 'chats_$personaId' : 'chats';
      await _withBackoff(
        'addMessage:$docName',
        () => _doc(docName).set({
          'updatedAt': FieldValue.serverTimestamp(),
          ..._localTs(),
          'messages': FieldValue.arrayUnion([_messageToFirestoreJson(message)]),
        }, SetOptions(merge: true)),
      );
    } catch (e, st) {
      AppLogger.error('Firestore', 'addMessage failed', e, st);
    }
  }

  /// AB8: loads chat history with optional server-friendly pagination.
  /// [limit]/[offset] slice the merged history so callers can page instead of
  /// holding every message in memory. See also [loadChatHistoryPage] and
  /// [watchChatHistory] for realtime updates.
  Future<List<ChatMessage>> loadChatHistory({
    String? personaId,
    int? limit,
    int? offset,
  }) async {
    if (_networkBlocked) return []; // FEAT-SEC-002: caller uses local cache
    await init();
    // AB5: guarded auth (no silent anonymous takeover on session expiry).
    final uid = await _ensureUidForChat();
    if (uid == null) return [];

    try {
      final docName = personaId != null ? 'chats_$personaId' : 'chats';
      final snap = await _doc(docName).get();
      List<ChatMessage> all = const [];
      if (snap.exists) {
        final data = _safeStringMap(snap.data());
        if (data != null) {
          if (data['sharded'] == true) {
            // AB9: reassemble from subcollection shards.
            all = await _loadChatShards(docName, uid);
          } else {
            final msgs = data['messages'];
            if (msgs is List) {
              final parsed = <ChatMessage>[];
              for (final e in msgs) {
                final m = _safeChatMessage(e); // AB26: safe cast per entry
                if (m != null) parsed.add(m);
              }
              all = parsed;
            }
          }
        }
      }
      // AB8: paginate client-side over the merged history.
      final start = (offset ?? 0).clamp(0, all.length);
      var sliced = all.sublist(start);
      if (limit != null && limit >= 0 && limit < sliced.length) {
        sliced = sliced.sublist(0, limit);
      }
      AppLogger.info(
        'Firestore',
        'Loaded ${sliced.length}/${all.length} messages from $docName',
      );
      return sliced;
    } catch (e, st) {
      AppLogger.error('Firestore', 'loadChatHistory failed', e, st);
    }
    return [];
  }

  /// AB8: convenience page loader (`page` is zero-based).
  Future<List<ChatMessage>> loadChatHistoryPage({
    String? personaId,
    int pageSize = 50,
    int page = 0,
  }) => loadChatHistory(
    personaId: personaId,
    limit: pageSize,
    offset: page * pageSize,
  );

  /// AB25: realtime chat stream for multi-device sync.
  Stream<List<ChatMessage>> watchChatHistory({String? personaId, int? limit}) {
    if (_networkBlocked) return Stream.value(const []); // FEAT-SEC-002
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return Stream.value(const []);
    final docName = personaId != null ? 'chats_$personaId' : 'chats';
    return _db.collection(docName).doc(uid).snapshots().asyncMap((snap) async {
      try {
        if (!snap.exists) return <ChatMessage>[];
        final data = _safeStringMap(snap.data());
        if (data == null) return <ChatMessage>[];
        List<ChatMessage> all;
        if (data['sharded'] == true) {
          all = await _loadChatShards(docName, uid, limit: limit);
        } else {
          final msgs = data['messages'];
          all = <ChatMessage>[];
          if (msgs is List) {
            for (final e in msgs) {
              final m = _safeChatMessage(e);
              if (m != null) all.add(m);
            }
          }
        }
        if (limit != null && limit < all.length) {
          return all.sublist(all.length - limit);
        }
        return all;
      } catch (e, st) {
        AppLogger.error('Firestore', 'watchChatHistory event failed', e, st);
        return <ChatMessage>[];
      }
    });
  }

  /// AB25: realtime profile stream for multi-device sync.
  Stream<Map<String, dynamic>> watchProfile() {
    if (_networkBlocked) return Stream.value(const {}); // FEAT-SEC-002
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return Stream.value(const {});
    return _db.collection('profiles').doc(uid).snapshots().map((snap) {
      if (snap.exists) {
        return _safeStringMap(snap.data()) ?? <String, dynamic>{};
      }
      return <String, dynamic>{};
    });
  }

  /// AB25: realtime vault-notes stream for multi-device sync.
  Stream<List<Map<String, String>>> watchSecretNotes() {
    if (_networkBlocked) return Stream.value(const []); // FEAT-SEC-002
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return Stream.value(const []);
    return _vaultNotes(uid).orderBy('clientTs').snapshots().map((snap) {
      final out = <Map<String, String>>[];
      for (final d in snap.docs) {
        try {
          final data = _safeStringMap(d.data());
          final enc = data?['enc'] as String?;
          if (enc == null || enc.isEmpty) continue;
          final dec = SecureEncryption.decrypt(enc, _encryptionPassword);
          if (dec == null || dec.isEmpty) continue;
          final parsed = _safeStringMap(jsonDecode(dec));
          if (parsed == null) continue;
          out.add({
            'id': d.id,
            'title': '${parsed['title'] ?? ''}',
            'content': '${parsed['content'] ?? ''}',
            'ts': '${parsed['ts'] ?? ''}',
          });
        } catch (e, st) {
          AppLogger.error(
            'Firestore',
            'watchSecretNotes: skipping note ${d.id}',
            e,
            st,
          );
        }
      }
      return out;
    });
  }

  Future<void> clearChatHistory({String? personaId}) async {
    await init();
    try {
      final docName = personaId != null ? 'chats_$personaId' : 'chats';
      final uid = FirebaseAuth.instance.currentUser?.uid;
      await _doc(docName).delete();
      if (uid != null) {
        await _deleteChatShards(docName, uid);
      }
      // Also clear local cache to stay in sync
      await LocalCacheService.clear(personaId: personaId);
      AppLogger.info(
        'Firestore',
        'Cleared chat history and local cache for $docName',
      );
    } catch (e, st) {
      AppLogger.error('Firestore', 'clearChatHistory failed', e, st);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // PERSONA DATA MANAGEMENT
  // ─────────────────────────────────────────────────────────────────────────

  /// Delete ALL data for a specific persona (chat history + local cache).
  Future<void> deletePersonaData(String personaId) async {
    await init();
    try {
      // Delete cloud chat history for this persona
      await _doc('chats_$personaId').delete();
      // Delete local cache for this persona
      try {
        final prefs = PrefsCache.instance;
        await prefs.remove('local_chat_cache_v1_$personaId');
      } catch (e, st) {
        AppLogger.error(
          'Firestore',
          'deletePersonaData cache clear failed',
          e,
          st,
        );
      }
      AppLogger.info('Firestore', 'Deleted persona data: $personaId');
    } catch (e, st) {
      AppLogger.error('Firestore', 'deletePersonaData failed', e, st);
    }
  }

  /// AB24: logout cleanup — sweeps every locally cached persona artifact
  /// (chat caches, persona caches, profile/memory snapshots) plus the
  /// in-memory caches, so no cross-account data survives logout.
  Future<void> clearAllCachedPersonas() async {
    try {
      final prefs = PrefsCache.instance;
      final keys = prefs
          .getKeys()
          .where(
            (k) =>
                k.startsWith('local_chat_cache_v1_') ||
                k.startsWith('chat_cache_enc_v1') ||
                k.startsWith('custom_persona_cache') ||
                k == 'profile_cache_v1' ||
                k == 'memory_facts_cache_v1',
          )
          .toList();
      for (final k in keys) {
        try {
          await prefs.remove(k);
        } catch (e, st) {
          AppLogger.error(
            'Firestore',
            'clearAllCachedPersonas: failed to remove $k',
            e,
            st,
          );
        }
      }
      AppLogger.info(
        'Firestore',
        'clearAllCachedPersonas removed ${keys.length} keys',
      );
    } catch (e, st) {
      AppLogger.error(
        'Firestore',
        'clearAllCachedPersonas prefs sweep failed',
        e,
        st,
      );
    }
    _profileCache = null;
    _memoryCache = null;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // CUSTOM PERSONA CLOUD SYNC
  // ─────────────────────────────────────────────────────────────────────────

  /// AB11: validates a custom persona map before any Firestore write.
  /// Throws [ValidationException] on missing/oversized fields so invalid
  /// data fails fast instead of corrupting the shared `personas` array.
  static void validateCustomPersona(
    Map<String, dynamic> persona, {
    required int existingCount,
    required String? selfId,
  }) {
    final id = persona['id']?.toString() ?? '';
    if (id.isEmpty) {
      throw ValidationException(
        message: 'Custom persona requires a non-empty id',
      );
    }
    final name = persona['name']?.toString() ?? '';
    if (name.trim().isEmpty) {
      throw ValidationException(
        message: 'Custom persona requires a non-empty name',
      );
    }
    if (name.length > 100) {
      throw ValidationException(
        message: 'Custom persona name exceeds 100 characters',
      );
    }
    final description = persona['description']?.toString() ?? '';
    if (description.length > 2000) {
      throw ValidationException(
        message: 'Custom persona description exceeds 2000 characters',
      );
    }
    final avatar = persona['avatarUrl']?.toString() ?? '';
    if (avatar.length > 2000) {
      throw ValidationException(
        message: 'Custom persona avatarUrl exceeds 2000 characters',
      );
    }
    final isNew = selfId == null || selfId != id;
    if (isNew && existingCount >= 50) {
      throw ValidationException(message: 'Custom persona limit (50) reached');
    }
    if (_estimateJsonBytesStatic(persona) > 64 * 1024) {
      throw ValidationException(message: 'Custom persona exceeds 64KB');
    }
  }

  static int _estimateJsonBytesStatic(Object value) {
    try {
      return utf8.encode(jsonEncode(value)).length;
    } catch (e) {
      return 1 << 30;
    }
  }

  /// Save a custom persona to Firestore under `custom_personas/{uid}`.
  Future<void> saveCustomPersona(Map<String, dynamic> persona) async {
    if (_networkBlocked) return; // FEAT-SEC-002
    await init();
    // AB11: fail fast on invalid fields (throws ValidationException).
    final existing = await loadCustomPersonas();
    final selfId = persona['id']?.toString();
    validateCustomPersona(
      persona,
      existingCount: existing.length,
      selfId: selfId,
    );
    try {
      final sanitized = _sanitizeForFirestore(
        Map<String, dynamic>.from(persona),
      );
      await _withBackoff(
        'saveCustomPersona',
        () => _doc('custom_personas').set({
          'personas': FieldValue.arrayUnion([sanitized]),
          'updatedAt': FieldValue.serverTimestamp(),
          ..._localTs(),
        }, SetOptions(merge: true)),
      );
    } catch (e, st) {
      AppLogger.error('Firestore', 'saveCustomPersona failed', e, st);
    }
  }

  /// Load all custom personas from Firestore.
  Future<List<Map<String, dynamic>>> loadCustomPersonas() async {
    if (_networkBlocked) return []; // FEAT-SEC-002
    await init();
    try {
      final snap = await _doc('custom_personas').get();
      if (snap.exists) {
        final data = _safeStringMap(snap.data());
        final list = data?['personas'];
        if (list is List) {
          // AB26: safe cast per entry — one corrupt persona no longer
          // kills the whole list.
          final out = <Map<String, dynamic>>[];
          for (final e in list) {
            final m = _safeStringMap(e);
            if (m != null) {
              out.add(m);
            } else {
              AppLogger.error(
                'Firestore',
                'Skipping custom persona with unexpected shape',
              );
            }
          }
          return out;
        }
      }
    } catch (e, st) {
      AppLogger.error('Firestore', 'loadCustomPersonas failed', e, st);
    }
    return [];
  }

  /// Delete a custom persona from Firestore by id.
  Future<void> deleteCustomPersona(
    String personaId, {
    String? remainingPersonasJson,
  }) async {
    await init();
    try {
      final current = await loadCustomPersonas();
      final updated = current.where((p) => p['id'] != personaId).toList();
      await _withBackoff(
        'deleteCustomPersona',
        () => _doc('custom_personas').set({
          'personas': updated,
          'updatedAt': FieldValue.serverTimestamp(),
          ..._localTs(),
        }),
      );

      // Custom companions are also restored at startup from the legacy
      // settings document. Keep that copy in sync or a deleted persona will
      // be written back into SharedPreferences on the next launch.
      if (remainingPersonasJson != null) {
        await saveSetting('customPersonasList', remainingPersonasJson);
      } else {
        final settings = await loadSettings();
        final savedPersonas = settings['customPersonasList'];
        if (savedPersonas != null) {
          try {
            final decoded = savedPersonas is String
                ? jsonDecode(savedPersonas)
                : savedPersonas;
            if (decoded is List) {
              final remaining = decoded.where((entry) {
                final persona = _safeStringMap(entry);
                return persona == null || persona['id'] != personaId;
              }).toList();
              await saveSetting('customPersonasList', jsonEncode(remaining));
            }
          } catch (e, st) {
            AppLogger.error(
              'Firestore',
              'Failed to remove custom persona from settings',
              e,
              st,
            );
          }
        }
      }

      // Also delete persona-specific data (chat history)
      await deletePersonaData(personaId);
    } catch (e, st) {
      AppLogger.error('Firestore', 'deleteCustomPersona failed', e, st);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // LEGACY CHAT MIGRATION
  // ─────────────────────────────────────────────────────────────────────────

  /// Migrate legacy `chats/{uid}` (no personaId) to `chats_{personaId}/{uid}`.
  /// Called once on app startup. Safe to call multiple times (idempotent).
  ///
  /// AB10: estimates the migrated payload first — oversized histories go
  /// through the sharded (subcollection) path instead of failing the
  /// single-doc write against the 1MB limit.
  Future<void> migrateLegacyChats(String defaultPersonaId) async {
    if (_networkBlocked) return; // FEAT-SEC-002
    await init();
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null || uid.isEmpty) return;
      // Check if legacy doc exists
      final legacySnap = await _db.collection('chats').doc(uid).get();
      if (!legacySnap.exists) return;

      final data = _safeStringMap(legacySnap.data());
      final messages = data?['messages'];
      if (messages is! List || messages.isEmpty) return;

      final targetSnap = await _doc('chats_$defaultPersonaId').get();
      var existingTarget = const <ChatMessage>[];
      if (targetSnap.exists) {
        final targetData = _safeStringMap(targetSnap.data());
        if (targetData?['sharded'] == true) {
          existingTarget = await _loadChatShards(
            'chats_$defaultPersonaId',
            uid,
          );
        } else if (targetData?['messages'] is List) {
          existingTarget = (targetData!['messages'] as List)
              .map(_safeChatMessage)
              .whereType<ChatMessage>()
              .toList();
        }
      }

      // Merge into an existing target rather than dropping the legacy chat.
      // Source docs are deleted only after the merged target write succeeds.
      final legacyMessages = messages
          .map(_safeChatMessage)
          .whereType<ChatMessage>()
          .toList();
      final sanitized = ChatHistoryCompatibility.mergeMessages([
        existingTarget,
        legacyMessages,
      ]).map(_messageToFirestoreJson).toList();
      if (sanitized.isEmpty) return;

      // AB10: size-aware copy — sanitize + shard when oversized.
      if (_estimateJsonBytes(sanitized) > _firestoreDocSoftCapBytes) {
        AppLogger.warn(
          'Firestore',
          'migrateLegacyChats: oversized history — migrating via shards',
        );
        await _writeChatShards(
          'chats_$defaultPersonaId',
          uid,
          sanitized,
          total: sanitized.length,
        );
      } else {
        await _withBackoff(
          'migrateLegacyChats',
          () => _doc('chats_$defaultPersonaId').set({
            'updatedAt': FieldValue.serverTimestamp(),
            ..._localTs(),
            'sharded': false,
            'messages': sanitized,
            'totalMessages': sanitized.length,
            'migratedFrom': 'legacy',
          }),
        );
        await _deleteChatShards('chats_$defaultPersonaId', uid);
      }

      // Delete legacy doc
      await _db.collection('chats').doc(uid).delete();

      AppLogger.info(
        'Firestore',
        'Migrated/merged ${sanitized.length} messages into chats_$defaultPersonaId',
      );
    } catch (e, st) {
      AppLogger.error('Firestore', 'migrateLegacyChats failed', e, st);
    }
  }

  /// Delete specific messages by their IDs, then re-save remaining to cloud.
  Future<void> deleteMessages(
    List<ChatMessage> allMessages,
    Set<String> idsToDelete, {
    String? personaId,
  }) async {
    await init();
    try {
      final docName = personaId != null ? 'chats_$personaId' : 'chats';
      // AB6: efficient batched delete via arrayRemove — no read-modify-write
      // of the whole history.
      final toRemove = allMessages
          .where((m) => idsToDelete.contains(m.id))
          .map(_messageToFirestoreJson)
          .toList();

      if (toRemove.isEmpty) return;

      await _withBackoff(
        'deleteMessages:$docName',
        () => _doc(docName).update({
          'updatedAt': FieldValue.serverTimestamp(),
          ..._localTs(),
          'messages': FieldValue.arrayRemove(toRemove),
        }),
      );
      AppLogger.info(
        'Firestore',
        'Deleted ${toRemove.length} messages from $docName',
      );
    } catch (e, st) {
      AppLogger.error('Firestore', 'deleteMessages failed', e, st);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // SECRET VAULT (notes + PIN)
  // ─────────────────────────────────────────────────────────────────────────

  Future<bool> hasPin() async {
    await init();
    try {
      final snap = await _doc('vault').get();
      if (snap.exists) {
        final data = _safeStringMap(snap.data());
        final pin = data?['pin'] as String?;
        return pin != null && pin.isNotEmpty;
      }
    } catch (e, st) {
      AppLogger.error('Firestore', 'hasPin failed', e, st);
    }
    return false;
  }

  /// AB19: strict PIN policy — 4–8 ASCII digits, rejects trivially guessable
  /// values (all-same digit, strictly sequential runs, common PINs). Throws
  /// [ValidationException] before any I/O so weak PINs fail fast.
  static final Set<String> _commonPins = {
    '0000',
    '1111',
    '2222',
    '3333',
    '4444',
    '5555',
    '6666',
    '7777',
    '8888',
    '9999',
    '1234',
    '4321',
    '1212',
    '1004',
    '2000',
    '12345',
    '123456',
  };

  static void validatePinFormat(String pin) {
    if (pin.length < _pinMinLength || pin.length > _pinMaxLength) {
      throw ValidationException(
        message: 'PIN must be $_pinMinLength–$_pinMaxLength digits',
      );
    }
    if (!RegExp(r'^[0-9]+$').hasMatch(pin)) {
      throw ValidationException(message: 'PIN must contain digits only');
    }
    if (pin.split('').toSet().length == 1) {
      throw ValidationException(message: 'PIN must not repeat a single digit');
    }
    var ascending = true;
    var descending = true;
    for (var i = 1; i < pin.length; i++) {
      final delta = pin.codeUnitAt(i) - pin.codeUnitAt(i - 1);
      if (delta != 1) ascending = false;
      if (delta != -1) descending = false;
    }
    if (ascending || descending) {
      throw ValidationException(message: 'PIN must not be sequential');
    }
    if (_commonPins.contains(pin)) {
      throw ValidationException(message: 'PIN is too common — pick another');
    }
  }

  Future<void> setPin(String pin) async {
    await init();
    // AB19: throws ValidationException on weak PINs (never stored).
    validatePinFormat(pin);
    try {
      final encrypted = SecureEncryption.encryptData(pin, _encryptionPassword);
      await _withBackoff(
        'setPin',
        () => _doc('vault').set({
          'pin': encrypted,
          'pin_updated_at': FieldValue.serverTimestamp(),
          ..._localTs(),
          'keyVersion': vaultKeyVersion,
        }, SetOptions(merge: true)),
      );
      await _logAuditEvent('pin_set', {
        'uid': FirebaseAuth.instance.currentUser?.uid,
      });
    } catch (e, st) {
      AppLogger.error('Firestore', 'setPin failed', e, st);
      rethrow;
    }
  }

  Future<bool> verifyPin(String pin) async {
    await _loadPinRateLimitState();

    // AB22: evaluate the lockout on the server-anchored clock so device-clock
    // manipulation cannot bypass the 5-minute lockout.
    final now = _serverNowUtc();
    final lockoutDeadline = _pinLockoutUntil;
    if (lockoutDeadline != null && now.isBefore(lockoutDeadline)) {
      AppLogger.warn(
        'Firestore',
        'verifyPin: locked out — try again in ${lockoutDeadline.difference(now).inSeconds}s',
      );
      return false;
    }
    // Reset lockout if expired
    if (lockoutDeadline != null && !now.isBefore(lockoutDeadline)) {
      _pinAttempts = 0;
      _pinLockoutUntil = null;
      await _savePinRateLimitState();
    }

    await init();
    try {
      final snap = await _doc('vault').get();
      if (snap.exists) {
        final data = _safeStringMap(snap.data());
        // AB22: authoritative server-side deadline wins when present.
        final serverDeadline = data?['pinLockoutUntil'];
        if (serverDeadline is Timestamp &&
            serverDeadline.toDate().isAfter(_serverNowUtc())) {
          AppLogger.warn('Firestore', 'verifyPin: server lockout in effect');
          return false;
        }
        final stored = data?['pin'] as String?;
        if (stored == null || stored.isEmpty) {
          _pinAttempts = 0;
          return true;
        }
        final decrypted = SecureEncryption.decrypt(stored, _encryptionPassword);
        final verified = (decrypted ?? '') == pin;
        if (verified) {
          _pinAttempts = 0; // Reset on success
          await _savePinRateLimitState();
          return true;
        } else {
          _pinAttempts++;
          await _savePinRateLimitState();
          AppLogger.warn(
            'Firestore',
            'verifyPin: failed attempt $_pinAttempts/$_maxPinAttempts',
          );
          if (_pinAttempts >= _maxPinAttempts) {
            // AB22: anchor the lockout deadline to the server clock — write
            // a server timestamp, read it back to calibrate the local offset,
            // and persist the server-derived deadline.
            final deadline = _serverNowUtc().add(_pinLockoutDuration);
            _pinLockoutUntil = deadline;
            await _savePinRateLimitState();
            unawaited(_anchorLockoutToServer(deadline));
            AppLogger.warn(
              'Firestore',
              'verifyPin: LOCKED OUT for $_pinLockoutDuration — $_maxPinAttempts failed attempts',
            );
          }
          await _logAuditEvent('pin_verification_failed', {
            'uid': FirebaseAuth.instance.currentUser?.uid,
            'attempts': _pinAttempts,
            'locked': _pinAttempts >= _maxPinAttempts,
          });
          return false;
        }
      }
    } catch (e, st) {
      AppLogger.error('Firestore', 'verifyPin failed', e, st);
      await _logAuditEvent('pin_verification_error', {'error': e.toString()});
    }
    return false;
  }

  /// AB22: writes the lockout deadline as a Firestore server Timestamp and
  /// calibrates [_serverOffsetMs] from the round-trip, so subsequent
  /// lockout checks run on server time even if the device clock is wrong.
  Future<void> _anchorLockoutToServer(DateTime localDeadline) async {
    try {
      final before = DbClock.nowUtc();
      await _doc('vault').set({
        'pinLockoutUntil': Timestamp.fromDate(localDeadline),
        'pin_lockout_server_mark': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      final snap = await _doc('vault').get();
      final mark = _safeStringMap(snap.data())?['pin_lockout_server_mark'];
      if (mark is Timestamp) {
        final after = DbClock.nowUtc();
        final rttHalved = Duration(
          milliseconds: after.difference(before).inMilliseconds ~/ 2,
        );
        final offset = mark
            .toDate()
            .difference(after.subtract(rttHalved))
            .inMilliseconds;
        if (offset.abs() < 24 * 3600 * 1000) {
          _serverOffsetMs = offset;
          await _savePinRateLimitState();
          AppLogger.info(
            'Firestore',
            'Calibrated server clock offset: ${_serverOffsetMs}ms',
          );
        }
      }
    } catch (e, st) {
      AppLogger.error(
        'Firestore',
        'Server lockout anchoring failed (local fallback kept)',
        e,
        st,
      );
    }
  }

  /// AB15+AB21: reads per-note encrypted docs (each decrypts independently —
  /// one corrupt note no longer ruins the vault), falling back to the legacy
  /// single-blob `notes` field with migration. Malformed payloads are
  /// skipped with error logs, never thrown.
  Future<List<Map<String, String>>> getSecretNotes() async {
    await init();
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return [];
      final out = <Map<String, String>>[];
      // Preferred path: per-note subcollection (AB15).
      try {
        final snap = await _vaultNotes(uid).orderBy('clientTs').get();
        for (final d in snap.docs) {
          final data = _safeStringMap(d.data());
          final enc = data?['enc'] as String?;
          if (enc == null || enc.isEmpty) continue;
          String? decrypted;
          try {
            decrypted = SecureEncryption.decrypt(enc, _encryptionPassword);
          } catch (e, st) {
            AppLogger.error(
              'Firestore',
              'Skipping undecryptable vault note ${d.id}',
              e,
              st,
            );
            continue;
          }
          if (decrypted == null || decrypted.isEmpty) continue;
          try {
            final parsed = _safeStringMap(jsonDecode(decrypted));
            if (parsed == null) continue;
            out.add({
              'id': d.id,
              'title': '${parsed['title'] ?? ''}',
              'content': '${parsed['content'] ?? ''}',
              'ts': '${parsed['ts'] ?? data?['clientTs'] ?? ''}',
            });
          } catch (e, st) {
            // AB21: malformed decryption payload crashes nothing.
            AppLogger.error(
              'Firestore',
              'Skipping malformed vault note ${d.id}',
              e,
              st,
            );
            continue;
          }
        }
        if (out.isNotEmpty || snap.docs.isNotEmpty) return out;
      } catch (e, st) {
        AppLogger.error(
          'Firestore',
          'Per-note vault read failed — trying legacy blob',
          e,
          st,
        );
      }
      // Legacy path: single encrypted JSON blob, migrated forward.
      final snap = await _doc('vault').get();
      if (snap.exists) {
        final data = _safeStringMap(snap.data());
        final raw = data?['notes'] as String?;
        if (raw != null && raw.isNotEmpty) {
          final decrypted =
              SecureEncryption.decrypt(raw, _encryptionPassword) ?? '';
          if (decrypted.isEmpty) return out;
          try {
            final decoded = jsonDecode(decrypted);
            if (decoded is List) {
              for (final e in decoded) {
                final m = _safeStringMap(e);
                if (m == null) continue;
                out.add({
                  'id': '${m['id'] ?? DbClock.nowMsUtc()}',
                  'title': '${m['title'] ?? ''}',
                  'content': '${m['content'] ?? ''}',
                  'ts': '${m['ts'] ?? ''}',
                });
              }
            }
          } catch (e, st) {
            // AB21: malformed decryption crashes nothing.
            AppLogger.error(
              'Firestore',
              'Failed to parse legacy vault blob',
              e,
              st,
            );
            return [];
          }
          // Best-effort forward migration: legacy blob → per-note docs.
          unawaited(_migrateLegacyNotes(out));
        }
      }
      return out;
    } catch (e, st) {
      AppLogger.error('Firestore', 'getSecretNotes failed', e, st);
      return [];
    }
  }

  /// AB15: one-time forward migration from the legacy single-blob format to
  /// independent per-note encrypted docs.
  Future<void> _migrateLegacyNotes(List<Map<String, String>> notes) async {
    if (notes.isEmpty) return;
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;
      final existing = await _vaultNotes(uid).limit(1).get();
      if (existing.docs.isNotEmpty) return; // already migrated
      for (final n in notes) {
        try {
          final encrypted = SecureEncryption.encryptData(
            jsonEncode({
              'title': n['title'] ?? '',
              'content': n['content'] ?? '',
              'ts': n['ts'] ?? DbClock.nowIsoUtc(),
            }),
            _encryptionPassword,
          );
          await _vaultNotes(uid).doc(n['id']).set({
            'enc': encrypted,
            'keyVersion': vaultKeyVersion,
            'createdAt': FieldValue.serverTimestamp(),
            'clientTs': int.tryParse(n['id'] ?? '') ?? DbClock.nowMsUtc(),
          });
        } catch (e, st) {
          AppLogger.error(
            'Firestore',
            'Legacy note migration failed for ${n['id']}',
            e,
            st,
          );
        }
      }
      AppLogger.info(
        'Firestore',
        'Migrated ${notes.length} legacy vault notes to per-note docs',
      );
    } catch (e, st) {
      AppLogger.error('Firestore', 'Legacy vault migration failed', e, st);
    }
  }

  /// AB7: rotates the vault encryption password — re-encrypts the PIN, every
  /// per-note doc, and any legacy blob with [newPassword]. Fails closed: a
  /// note that cannot be decrypted with [oldPassword] aborts rotation before
  /// anything is overwritten.
  Future<void> rotateVaultEncryptionKey({
    required String oldPassword,
    required String newPassword,
  }) async {
    if (oldPassword.isEmpty || newPassword.isEmpty) {
      throw ValidationException(
        message: 'Rotation passwords must not be empty',
      );
    }
    if (newPassword.length < 8) {
      throw ValidationException(
        message: 'New vault password must be at least 8 characters',
      );
    }
    await init();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw StateError('User not authenticated');
    return _enqueueVaultOp(() async {
      // Stage 1 (read-only): decrypt everything with the old password.
      final vaultSnap = await _doc('vault').get();
      final vaultData = _safeStringMap(vaultSnap.data());
      String? newPinEnc;
      final storedPin = vaultData?['pin'] as String?;
      if (storedPin != null && storedPin.isNotEmpty) {
        final pinPlain = SecureEncryption.decrypt(storedPin, oldPassword);
        if (pinPlain == null) {
          throw StateError('rotateVaultEncryptionKey: PIN decrypt failed');
        }
        newPinEnc = SecureEncryption.encryptData(pinPlain, newPassword);
      }
      final noteSnaps = await _vaultNotes(uid).get();
      final rotatedNotes = <String, String>{};
      for (final d in noteSnaps.docs) {
        final enc = _safeStringMap(d.data())?['enc'] as String?;
        if (enc == null || enc.isEmpty) continue;
        rotatedNotes[d.id] = SecureEncryption.rotatePassword(
          enc,
          oldPassword,
          newPassword,
        );
      }
      String? newLegacyEnc;
      final legacy = vaultData?['notes'] as String?;
      if (legacy != null && legacy.isNotEmpty) {
        newLegacyEnc = SecureEncryption.rotatePassword(
          legacy,
          oldPassword,
          newPassword,
        );
      }
      // Stage 2: all decrypts succeeded — commit.
      for (final entry in rotatedNotes.entries) {
        await _vaultNotes(uid).doc(entry.key).set({
          'enc': entry.value,
          'keyVersion': vaultKeyVersion,
          'rotatedAt': FieldValue.serverTimestamp(),
          ..._localTs(),
        }, SetOptions(merge: true));
      }
      final rotationPayload = <String, dynamic>{
        'keyVersion': vaultKeyVersion,
        'key_rotated_at': FieldValue.serverTimestamp(),
        ..._localTs(),
      };
      if (newPinEnc != null) rotationPayload['pin'] = newPinEnc;
      if (newLegacyEnc != null) rotationPayload['notes'] = newLegacyEnc;
      await _doc('vault').set(rotationPayload, SetOptions(merge: true));
      await _logAuditEvent('vault_key_rotated', {
        'uid': uid,
        'keyVersion': vaultKeyVersion,
      });
    });
  }

  // Monotonic tail of the vault-operation chain. Each new op is appended so it
  // runs strictly after the previous one completes, without re-running history.
  static Future<void> _vaultChain = Future<void>.value();

  /// AB20: appends [op] to the serialized vault chain with backoff retries
  /// on transient failures. Non-retryable errors (validation, auth) fail fast
  /// and propagate to the caller; a prior op's failure never poisons the chain.
  Future<void> _enqueueVaultOp(
    Future<void> Function() op, {
    int maxAttempts = 3,
  }) {
    final result = _vaultChain.then((_) async {
      var delayMs = _backoffBaseMs;
      for (var attempt = 1; ; attempt++) {
        try {
          await op();
          return;
        } catch (e, st) {
          final fatal = e is ValidationException || e is StateError;
          if (fatal || attempt >= maxAttempts || !_isRetryable(e)) {
            if (!fatal) {
              AppLogger.error(
                'Firestore',
                'vault op failed after $attempt attempt(s)',
                e,
                st,
              );
            }
            rethrow;
          }
          AppLogger.warn(
            'Firestore',
            'vault op transient failure (attempt $attempt) — retrying in ${delayMs}ms',
          );
          await Future.delayed(Duration(milliseconds: delayMs));
          delayMs *= 2;
        }
      }
    });
    // Swallow a prior op's error on the SHARED chain only, so one failure
    // doesn't permanently poison every future vault operation. The returned
    // [result] still carries the error to its own caller.
    _vaultChain = result.catchError((Object e, StackTrace st) {
      AppLogger.warn('Firestore', 'vault chain op settled with error: $e');
    });
    return result;
  }

  /// AB14+AB15: stores ONE independently-encrypted note doc. Encryption and
  /// write failures are logged AND rethrown (never swallowed) so callers can
  /// surface the data-loss risk instead of silently dropping the note.
  Future<void> saveSecretNote(String title, String content) async {
    await init();
    return _enqueueVaultOp(() async {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) throw StateError('User not authenticated');
      final t = title.trim();
      if (t.isEmpty) {
        throw ValidationException(message: 'Note title must not be empty');
      }
      if (t.length > 200) {
        throw ValidationException(message: 'Note title exceeds 200 characters');
      }
      if (content.isEmpty) {
        throw ValidationException(message: 'Note content must not be empty');
      }
      if (content.length > 20000) {
        throw ValidationException(
          message: 'Note content exceeds 20000 characters',
        );
      }
      String encrypted;
      try {
        encrypted = SecureEncryption.encryptData(
          jsonEncode({
            'title': t,
            'content': content,
            'ts': DbClock.nowIsoUtc(),
          }),
          _encryptionPassword,
        );
      } catch (e, st) {
        // AB14: encryption failure must never be swallowed — the note was
        // NOT saved and the caller must know.
        AppLogger.error(
          'Firestore',
          'saveSecretNote encryption failed — note NOT saved',
          e,
          st,
        );
        await _logAuditEvent('secret_note_encrypt_failed', {'uid': uid});
        rethrow;
      }
      try {
        final id = DbClock.nowMsUtc().toString();
        await _withBackoff(
          'saveSecretNote',
          () => _vaultNotes(uid).doc(id).set({
            'enc': encrypted,
            'keyVersion': vaultKeyVersion,
            'createdAt': FieldValue.serverTimestamp(),
            'clientTs': DbClock.nowMsUtc(),
          }),
        );
        await _doc('vault').set({
          'notes_updated_at': FieldValue.serverTimestamp(),
          ..._localTs(),
          'keyVersion': vaultKeyVersion,
        }, SetOptions(merge: true));
        await _logAuditEvent('secret_note_created', {'uid': uid});
        _grantBadge('first_secret_note');
      } catch (e, st) {
        AppLogger.error('Firestore', 'saveSecretNote write failed', e, st);
        rethrow;
      }
    });
  }

  Future<void> deleteSecretNote(String id) async {
    await init();
    return _enqueueVaultOp(() async {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) throw StateError('User not authenticated');
      try {
        // AB15: delete the independent per-note doc…
        try {
          await _vaultNotes(uid).doc(id).delete();
        } catch (e, st) {
          AppLogger.error(
            'Firestore',
            'deleteSecretNote doc delete failed',
            e,
            st,
          );
          rethrow;
        }
        // …plus best-effort removal from any legacy blob.
        try {
          final snap = await _doc('vault').get();
          final raw = _safeStringMap(snap.data())?['notes'] as String?;
          if (raw != null && raw.isNotEmpty) {
            final decrypted =
                SecureEncryption.decrypt(raw, _encryptionPassword) ?? '';
            if (decrypted.isNotEmpty) {
              try {
                final decoded = jsonDecode(decrypted);
                if (decoded is List) {
                  final remaining = decoded
                      .where((e) => _safeStringMap(e)?['id']?.toString() != id)
                      .toList();
                  if (remaining.length != decoded.length) {
                    final encrypted = SecureEncryption.encryptData(
                      jsonEncode(remaining),
                      _encryptionPassword,
                    );
                    await _doc('vault').set({
                      'notes': encrypted,
                      'notes_updated_at': FieldValue.serverTimestamp(),
                      ..._localTs(),
                    }, SetOptions(merge: true));
                  }
                }
              } catch (e, st) {
                AppLogger.error(
                  'Firestore',
                  'deleteSecretNote legacy blob update failed',
                  e,
                  st,
                );
              }
            }
          }
        } catch (e, st) {
          AppLogger.error(
            'Firestore',
            'deleteSecretNote legacy cleanup failed',
            e,
            st,
          );
        }
        await _logAuditEvent('secret_note_deleted', {
          'uid': uid,
          'note_id': id,
        });
      } catch (e, st) {
        AppLogger.error('Firestore', 'deleteSecretNote failed', e, st);
        rethrow;
      }
    });
  }

  Future<void> clearSecretNotes() async {
    await init();
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) throw StateError('User not authenticated');
      // AB15: delete per-note docs in batches…
      try {
        QuerySnapshot<Map<String, dynamic>> snap;
        do {
          snap =
              await _vaultNotes(uid).limit(400).get()
                  as QuerySnapshot<Map<String, dynamic>>;
          if (snap.docs.isEmpty) break;
          final batch = _db.batch();
          for (final d in snap.docs) {
            batch.delete(d.reference);
          }
          await batch.commit();
        } while (snap.docs.isNotEmpty);
      } catch (e, st) {
        AppLogger.error(
          'Firestore',
          'clearSecretNotes per-note delete failed',
          e,
          st,
        );
        rethrow;
      }
      // …and clear any legacy blob.
      await _doc('vault').set({
        'notes': '',
        'notes_updated_at': FieldValue.serverTimestamp(),
        ..._localTs(),
      }, SetOptions(merge: true));
      await _logAuditEvent('secret_notes_cleared', {'uid': uid});
    } catch (e, st) {
      AppLogger.error('Firestore', 'clearSecretNotes failed', e, st);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // USER PROFILE (persona, custom rules, waifu prompt)
  // ─────────────────────────────────────────────────────────────────────────

  // AB17: in-memory profile snapshot + timestamp (prefs mirror for cold start).
  Map<String, dynamic>? _profileCache;
  int _profileCacheMs = 0;

  /// AB17: cached profile read — profile rarely changes, so fresh snapshots
  /// (TTL 5 min) are served without a Firestore round-trip.
  Future<Map<String, dynamic>> loadProfile() async {
    final nowMs = DbClock.nowMsUtc();
    final profile = _profileCache;
    if (profile != null && nowMs - _profileCacheMs < _profileCacheTtlMs) {
      return Map<String, dynamic>.from(profile);
    }
    // FEAT-SEC-002: skip the network read; fall through to the disk cache.
    if (!_networkBlocked) {
      await init();
      try {
        final snap = await _doc('profiles').get();
        if (snap.exists && snap.data() != null) {
          final data = _safeStringMap(snap.data()) ?? <String, dynamic>{};
          // C26: Strict schema validation and fallback values
          data['persona'] = data['persona'] as String? ?? '';
          data['customRules'] = data['customRules'] as String? ?? '';
          data['promptOverride'] = data['promptOverride'] as String? ?? '';
          _profileCache = Map<String, dynamic>.from(data);
          _profileCacheMs = nowMs;
          unawaited(_persistProfileCache(data, nowMs));
          return data;
        }
      } catch (e, st) {
        AppLogger.error('Firestore', 'loadProfile failed', e, st);
      }
    } // end FEAT-SEC-002 network block
    // Cold-start / offline fallback: last persisted snapshot.
    try {
      final prefs = PrefsCache.instance;
      final raw = prefs.getString('profile_cache_v1');
      if (raw != null && raw.isNotEmpty) {
        final decoded = _safeStringMap(jsonDecode(raw));
        if (decoded != null) {
          _profileCache = Map<String, dynamic>.from(decoded);
          _profileCacheMs = prefs.getInt('profile_cache_ts_v1') ?? 0;
          return Map<String, dynamic>.from(decoded);
        }
      }
    } catch (e, st) {
      AppLogger.error('Firestore', 'profile disk-cache fallback failed', e, st);
    }
    return {};
  }

  Future<void> _persistProfileCache(
    Map<String, dynamic> data,
    int nowMs,
  ) async {
    try {
      final prefs = PrefsCache.instance;
      await prefs.setString('profile_cache_v1', jsonEncode(_jsonSafe(data)));
      await prefs.setInt('profile_cache_ts_v1', nowMs);
    } catch (e, st) {
      AppLogger.error('Firestore', 'profile disk-cache persist failed', e, st);
    }
  }

  /// Converts a Firestore snapshot into JSON-encodable data.
  /// `Timestamp` (and `DateTime`) instances are not encodable by `jsonEncode`
  /// and used to abort the whole profile cache persist.
  static Object? _jsonSafe(Object? value) {
    if (value is Timestamp) return value.toDate().toIso8601String();
    if (value is DateTime) return value.toIso8601String();
    if (value is Map) {
      return value.map((k, v) => MapEntry(k.toString(), _jsonSafe(v)));
    }
    if (value is Iterable) {
      return value.map(_jsonSafe).toList();
    }
    return value;
  }

  void _invalidateProfileCache() => _profileCache = null;

  Future<void> savePersona(String persona) async {
    if (_networkBlocked) return; // FEAT-SEC-002
    await init();
    try {
      await _withBackoff(
        'savePersona',
        () =>
            _doc('profiles').set({'persona': persona}, SetOptions(merge: true)),
      );
      _invalidateProfileCache(); // AB17
    } catch (e, st) {
      AppLogger.error('Firestore', 'savePersona failed', e, st);
    }
  }

  Future<void> saveCustomRules(String rules) async {
    if (_networkBlocked) return; // FEAT-SEC-002
    await init();
    try {
      await _withBackoff(
        'saveCustomRules',
        () => _doc(
          'profiles',
        ).set({'customRules': rules}, SetOptions(merge: true)),
      );
      _invalidateProfileCache(); // AB17
    } catch (e, st) {
      AppLogger.error('Firestore', 'saveCustomRules failed', e, st);
    }
  }

  Future<void> saveWaifuPromptOverride(String prompt) async {
    if (_networkBlocked) return; // FEAT-SEC-002
    await init();
    try {
      await _withBackoff(
        'saveWaifuPromptOverride',
        () => _doc(
          'profiles',
        ).set({'promptOverride': prompt}, SetOptions(merge: true)),
      );
      _invalidateProfileCache(); // AB17
    } catch (e, st) {
      AppLogger.error('Firestore', 'saveWaifuPromptOverride failed', e, st);
    }
  }

  Future<String> loadCustomRules() async =>
      (await loadProfile())['customRules'] as String? ?? '';

  Future<String> loadWaifuPromptOverride() async =>
      (await loadProfile())['promptOverride'] as String? ?? '';

  // ─────────────────────────────────────────────────────────────────────────
  // AFFECTION / RELATIONSHIP
  // ─────────────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> loadAffection() async {
    await init();
    try {
      final snap = await _doc('affection').get();
      if (snap.exists && snap.data() != null) {
        final data = _safeStringMap(snap.data()) ?? {};
        // C26: Strict schema validation and fallback values
        data['points'] = data['points'] is int
            ? data['points']
            : (int.tryParse(data['points']?.toString() ?? '') ?? 0);
        data['streakDays'] = data['streakDays'] is int
            ? data['streakDays']
            : (int.tryParse(data['streakDays']?.toString() ?? '') ?? 0);
        data['lastInteractionMs'] = data['lastInteractionMs'] is int
            ? data['lastInteractionMs']
            : (int.tryParse(data['lastInteractionMs']?.toString() ?? '') ?? 0);
        data['lastStreakDateMs'] = data['lastStreakDateMs'] is int
            ? data['lastStreakDateMs']
            : (int.tryParse(data['lastStreakDateMs']?.toString() ?? '') ?? 0);
        data['levelName'] = data['levelName']?.toString() ?? '';
        data['levelProgress'] = data['levelProgress'] is num
            ? (data['levelProgress'] as num).toDouble()
            : (double.tryParse(data['levelProgress']?.toString() ?? '') ?? 0.0);
        return data;
      }
    } catch (e, st) {
      AppLogger.error('Firestore', 'loadAffection failed', e, st);
    }
    return {};
  }

  Future<void> saveAffection({
    required int points,
    required int streakDays,
    required int lastInteractionMs,
    required int lastStreakDateMs,
    String? levelName,
    double? levelProgress,
  }) async {
    await init();
    try {
      final payload = <String, dynamic>{
        'points': points,
        'streakDays': streakDays,
        'lastInteractionMs': lastInteractionMs,
        'lastStreakDateMs': lastStreakDateMs,
        'updatedAt': FieldValue.serverTimestamp(),
        ..._localTs(), // AB16
      };
      if (levelName != null) payload['levelName'] = levelName;
      if (levelProgress != null) payload['levelProgress'] = levelProgress;
      await _withBackoff(
        'saveAffection',
        () => _doc('affection').set(payload, SetOptions(merge: true)),
      );
    } catch (e, st) {
      AppLogger.error('Firestore', 'saveAffection failed', e, st);
    }
  }

  Future<Map<String, dynamic>> loadRelationshipProgression() async {
    await init();
    try {
      final snap = await _doc('affection').get();
      if (snap.exists && snap.data() != null) {
        final data = _safeStringMap(snap.data()) ?? {};
        // C26: Strict schema validation and fallback values
        return <String, dynamic>{
          'trustScore': data['trustScore'] is int
              ? data['trustScore']
              : (int.tryParse(data['trustScore']?.toString() ?? '') ?? 0),
          'milestones': data['milestones'] is Map
              ? data['milestones']
              : <String, dynamic>{},
          'updatedAtMs': data['relationshipStateUpdatedAtMs'] is int
              ? data['relationshipStateUpdatedAtMs']
              : (int.tryParse(
                      data['relationshipStateUpdatedAtMs']?.toString() ?? '',
                    ) ??
                    0),
        };
      }
    } catch (e, st) {
      AppLogger.error('Firestore', 'loadRelationshipProgression failed', e, st);
    }
    return {};
  }

  /// AB12: validates the `milestones` map before writing — caps entry count
  /// and encoded size so runaway progression data cannot bloat the affection
  /// document toward the 1MB limit.
  static void validateMilestones(Map<String, dynamic> milestones) {
    if (milestones.length > _maxMilestoneEntries) {
      throw ValidationException(
        message:
            'Milestones exceed $_maxMilestoneEntries entries (${milestones.length})',
      );
    }
    for (final key in milestones.keys) {
      if (key.isEmpty || key.length > 128) {
        throw ValidationException(
          message: 'Milestone key must be 1–128 characters',
        );
      }
    }
    if (_estimateJsonBytesStatic(milestones) > _maxMilestoneBytes) {
      throw ValidationException(
        message:
            'Milestones exceed ${_maxMilestoneBytes ~/ 1024}KB encoded size',
      );
    }
  }

  Future<void> saveRelationshipProgression({
    required int trustScore,
    required Map<String, dynamic> milestones,
    required int updatedAtMs,
    String? relationshipStage,
  }) async {
    await init();
    // AB12: fail fast on bloat (throws ValidationException).
    validateMilestones(milestones);
    try {
      final payload = <String, dynamic>{
        'trustScore': trustScore.clamp(0, 100),
        'milestones': _sanitizeForFirestore(
          Map<String, dynamic>.from(milestones),
        ),
        'relationshipStateUpdatedAtMs': updatedAtMs,
        'updatedAt': FieldValue.serverTimestamp(),
        ..._localTs(), // AB16
      };
      if (relationshipStage != null) {
        payload['relationshipStage'] = relationshipStage;
      }
      await _withBackoff(
        'saveRelationshipProgression',
        () => _doc('affection').set(payload, SetOptions(merge: true)),
      );
    } catch (e, st) {
      AppLogger.error('Firestore', 'saveRelationshipProgression failed', e, st);
      if (e is ValidationException) rethrow;
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // MEMORY / FACTS
  // ─────────────────────────────────────────────────────────────────────────

  // AB23: in-memory snapshot (AI memory is read on nearly every reply).
  Map<String, String>? _memoryCache;
  int _memoryCacheMs = 0;

  /// AB23: cached read — serves fresh snapshots (TTL 2 min) without a
  /// Firestore round-trip on every AI turn.
  Future<Map<String, String>> loadMemoryFacts() async {
    final nowMs = DbClock.nowMsUtc();
    final memory = _memoryCache;
    if (memory != null && nowMs - _memoryCacheMs < _memoryCacheTtlMs) {
      return Map<String, String>.from(memory);
    }
    await init();
    try {
      final snap = await _doc('memory').get();
      if (snap.exists) {
        final data = _safeStringMap(snap.data());
        final raw = data?['facts'];
        // C26: Strict schema validation and fallback values
        if (raw == null) {
          return {};
        }
        if (raw is String && raw.isNotEmpty) {
          try {
            final decoded = Map<String, String>.from(
              _safeStringMap(jsonDecode(raw)) ?? {},
            );
            _memoryCache = decoded;
            _memoryCacheMs = nowMs;
            return decoded;
          } catch (e, st) {
            AppLogger.error(
              'Firestore',
              'loadMemoryFacts: corrupt facts payload',
              e,
              st,
            );
            return {};
          }
        }
        // AB18-style forward compat: native map form.
        if (raw is Map) {
          final decoded = <String, String>{
            for (final e in raw.entries) '${e.key}': '${e.value}',
          };
          _memoryCache = decoded;
          _memoryCacheMs = nowMs;
          return decoded;
        }
      }
    } catch (e, st) {
      AppLogger.error('Firestore', 'loadMemoryFacts failed', e, st);
    }
    return {};
  }

  Future<void> saveMemoryFacts(Map<String, String> facts) async {
    await init();
    try {
      await _withBackoff(
        'saveMemoryFacts',
        () => _doc('memory').set({
          'facts': facts,
          'updatedAt': FieldValue.serverTimestamp(),
          ..._localTs(), // AB16
        }),
      );
      _memoryCache = Map<String, String>.from(facts); // AB23
      _memoryCacheMs = DbClock.nowMsUtc();
    } catch (e, st) {
      AppLogger.error('Firestore', 'saveMemoryFacts failed', e, st);
    }
  }

  Future<void> clearMemoryFacts() async {
    await init();
    try {
      await _doc('memory').delete();
      _memoryCache = null; // AB23
    } catch (e, st) {
      AppLogger.error('Firestore', 'clearMemoryFacts failed', e, st);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // QUESTS
  // ─────────────────────────────────────────────────────────────────────────

  /// AB18: normalizes both the native-array form and the legacy JSON-string
  /// form so reads keep working across the migration.
  static List<Map<String, dynamic>> _normalizeQuestList(dynamic raw) {
    List<dynamic>? list;
    if (raw is List) {
      list = raw;
    } else if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) list = decoded;
      } catch (e, st) {
        AppLogger.error('Firestore', 'Quest list legacy parse failed', e, st);
      }
    }
    if (list == null) return [];
    final out = <Map<String, dynamic>>[];
    for (final e in list) {
      final m = _safeStringMap(e);
      if (m != null) {
        out.add(Map<String, dynamic>.from(_sanitizeForFirestore(m) as Map));
      }
    }
    return out;
  }

  Future<Map<String, dynamic>> loadQuests() async {
    await init();
    try {
      final snap = await _doc('quests').get();
      if (snap.exists && snap.data() != null) {
        final data = _safeStringMap(snap.data()) ?? {};
        // C26: Strict schema validation and fallback values for lists
        return {
          ...data,
          // AB18: always surface decoded lists regardless of stored form.
          'dailyQuests': data.containsKey('dailyQuests')
              ? _normalizeQuestList(data['dailyQuests'])
              : [],
          'customQuests': data.containsKey('customQuests')
              ? _normalizeQuestList(data['customQuests'])
              : [],
        };
      }
    } catch (e, st) {
      AppLogger.error('Firestore', 'loadQuests failed', e, st);
    }
    return {};
  }

  Future<void> saveDailyQuests(
    List<Map<String, dynamic>> quests,
    String dateStr,
  ) async {
    await init();
    try {
      // AB18: native Firestore arrays (queryable, no parse round-trip).
      final sanitized = quests
          .map(
            (q) => Map<String, dynamic>.from(
              _sanitizeForFirestore(Map<String, dynamic>.from(q)) as Map,
            ),
          )
          .toList();
      await _withBackoff(
        'saveDailyQuests',
        () => _doc('quests').set({
          'dailyQuests': sanitized,
          'lastQuestDate': dateStr,
          'updatedAt': FieldValue.serverTimestamp(),
          ..._localTs(), // AB16
        }, SetOptions(merge: true)),
      );
    } catch (e, st) {
      AppLogger.error('Firestore', 'saveDailyQuests failed', e, st);
    }
  }

  /// AB18: stores quests as native Firestore arrays instead of JSON strings.
  Future<void> saveCustomQuests(List<Map<String, dynamic>> quests) async {
    await init();
    try {
      final sanitized = quests
          .map(
            (q) => Map<String, dynamic>.from(
              _sanitizeForFirestore(Map<String, dynamic>.from(q)) as Map,
            ),
          )
          .toList();
      await _withBackoff(
        'saveCustomQuests',
        () => _doc('quests').set({
          'customQuests': sanitized,
          'updatedAt': FieldValue.serverTimestamp(),
          ..._localTs(), // AB16
        }, SetOptions(merge: true)),
      );
    } catch (e, st) {
      AppLogger.error('Firestore', 'saveCustomQuests failed', e, st);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // MOOD JOURNAL
  // ─────────────────────────────────────────────────────────────────────────

  /// AB13: reads both the native-array form and the legacy JSON-string form.
  Future<List<Map<String, String>>> loadMoodEntries() async {
    await init();
    try {
      final snap = await _doc('mood').get();
      if (snap.exists) {
        final data = _safeStringMap(snap.data());
        final raw = data?['entries'];
        List<dynamic>? list;
        if (raw is List) {
          list = raw; // AB13: native form preferred
        } else if (raw is String && raw.isNotEmpty) {
          try {
            final decoded = jsonDecode(raw);
            if (decoded is List) list = decoded;
          } catch (e, st) {
            AppLogger.error(
              'Firestore',
              'loadMoodEntries legacy parse failed',
              e,
              st,
            );
            return [];
          }
        }
        if (list != null) {
          final out = <Map<String, String>>[];
          for (final e in list) {
            final m = _safeStringMap(e);
            if (m != null) {
              out.add({
                for (final kv in m.entries)
                  kv.key.toString(): kv.value.toString(),
              });
            }
          }
          return out;
        }
      }
    } catch (e, st) {
      AppLogger.error('Firestore', 'loadMoodEntries failed', e, st);
    }
    return [];
  }

  /// AB13: stores mood entries as native Firestore maps/arrays (queryable,
  /// no JSON string round-trip). Trims to the most recent 500.
  Future<void> saveMoodEntries(List<Map<String, String>> entries) async {
    await init();
    try {
      final trimmed = entries.length > 500
          ? entries.sublist(entries.length - 500)
          : entries;
      final sanitized = trimmed
          .map(
            (e) => Map<String, String>.from(
              _sanitizeForFirestore(Map<String, String>.from(e)) as Map,
            ),
          )
          .toList();
      await _withBackoff(
        'saveMoodEntries',
        () => _doc('mood').set({
          'entries': sanitized,
          'updatedAt': FieldValue.serverTimestamp(),
          ..._localTs(), // AB16
        }),
      );
      // Real trigger: entries that actually reached the cloud, counted from the
      // same trimmed slice that was persisted.
      if (trimmed.length >= 7) _grantBadge('mood_7_entries');
    } catch (e, st) {
      AppLogger.error('Firestore', 'saveMoodEntries failed', e, st);
    }
  }

  Future<void> clearMoodEntries() async {
    await init();
    try {
      await _doc('mood').delete();
    } catch (e, st) {
      AppLogger.error('Firestore', 'clearMoodEntries failed', e, st);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // APP SETTINGS (all SharedPreferences synced to cloud)
  // ─────────────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> loadSettings() async {
    await init();
    try {
      final snap = await _doc('settings').get();
      if (snap.exists && snap.data() != null) {
        return _safeStringMap(snap.data()) ?? {};
      }
    } catch (e, st) {
      AppLogger.error('Firestore', 'loadSettings failed', e, st);
    }
    return {};
  }

  Future<void> saveSettings(Map<String, dynamic> settings) async {
    await init();
    try {
      await _withBackoff(
        'saveSettings',
        () => _doc('settings').set({
          ..._sanitizeForFirestore(Map<String, dynamic>.from(settings))
              as Map<String, dynamic>,
          'updatedAt': FieldValue.serverTimestamp(),
          ..._localTs(), // AB16
        }, SetOptions(merge: true)),
      );
    } catch (e, st) {
      AppLogger.error('Firestore', 'saveSettings failed', e, st);
    }
  }

  Future<void> saveSetting(String key, dynamic value) async {
    await init();
    try {
      await _withBackoff(
        'saveSetting:$key',
        () => _doc('settings').set({
          key: _sanitizeForFirestore(value),
          'updatedAt': FieldValue.serverTimestamp(),
          ..._localTs(), // AB16
        }, SetOptions(merge: true)),
      );
    } catch (e, st) {
      AppLogger.error('Firestore', 'saveSetting $key failed', e, st);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // WAIFU ALARM
  // ─────────────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> loadAlarm() async {
    await init();
    try {
      final snap = await _doc('alarm').get();
      if (snap.exists && snap.data() != null) {
        return _safeStringMap(snap.data()) ?? {};
      }
    } catch (e, st) {
      AppLogger.error('Firestore', 'loadAlarm failed', e, st);
    }
    return {};
  }

  Future<void> saveAlarm(Map<String, dynamic> alarmData) async {
    await init();
    try {
      await _withBackoff(
        'saveAlarm',
        () => _doc('alarm').set({
          ..._sanitizeForFirestore(Map<String, dynamic>.from(alarmData))
              as Map<String, dynamic>,
          'updatedAt': FieldValue.serverTimestamp(),
          ..._localTs(), // AB16
        }),
      );
    } catch (e, st) {
      AppLogger.error('Firestore', 'saveAlarm failed', e, st);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // MINI-GAME HIGH SCORES
  // ─────────────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> loadScores() async {
    await init();
    try {
      final snap = await _doc('scores').get();
      if (snap.exists && snap.data() != null) {
        return _safeStringMap(snap.data()) ?? {};
      }
    } catch (e, st) {
      AppLogger.error('Firestore', 'loadScores failed', e, st);
    }
    return {};
  }

  Future<void> saveScore(String game, int score) async {
    await init();
    try {
      final current = await loadScores();
      final currentBest = (current[game] as int?) ?? 0;
      if (score > currentBest) {
        await _withBackoff(
          'saveScore:$game',
          () => _doc('scores').set({
            game: score,
            '${game}_date': DbClock.nowIsoUtc(),
            'updatedAt': FieldValue.serverTimestamp(),
            ..._localTs(), // AB16
          }, SetOptions(merge: true)),
        );
      }
    } catch (e, st) {
      AppLogger.error('Firestore', 'saveScore failed', e, st);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // ACHIEVEMENTS / BADGES
  // ─────────────────────────────────────────────────────────────────────────

  /// Canonical field on `achievements/{uid}` holding the unlocked badge ids.
  ///
  /// `badges` wins because every production read *and* write goes through this
  /// service, it is what `loadAchievements` already projected (AL40), and it is
  /// the field name the guard's recommended Cloud-Function rules reconcile
  /// against. `unlocked` was written by exactly one page and never read back
  /// here, which is how the two drifted apart (FIREBASE-007).
  static const String achievementsField = 'badges';

  /// Pre-v19 field written by the old gallery page. Folded into
  /// [achievementsField] on read, then deleted — see [_migrateAchievementDoc].
  static const String legacyAchievementsField = 'unlocked';

  /// Union of the canonical and legacy badge lists, canonical order first and
  /// de-duplicated. Pure so the migration can be unit tested without Firestore.
  static List<String> mergeAchievementBadges(Map<String, dynamic>? data) {
    if (data == null) return const <String>[];
    final merged = <String>[];
    final seen = <String>{};
    for (final field in const [achievementsField, legacyAchievementsField]) {
      final raw = data[field];
      if (raw is! List) continue;
      for (final entry in raw) {
        if (entry == null) continue;
        final id = entry.toString();
        if (id.isEmpty) continue;
        if (seen.add(id)) merged.add(id);
      }
    }
    return merged;
  }

  /// True while [legacyAchievementsField] still holds ids the canonical field
  /// is missing — the exact condition that makes gallery counts disagree.
  static bool needsAchievementMigration(Map<String, dynamic>? data) {
    if (data == null) return false;
    final legacy = data[legacyAchievementsField];
    if (legacy is! List || legacy.isEmpty) return false;
    final raw = data[achievementsField];
    final canonicalIds = <String>{
      if (raw is List) ...raw.map((e) => e.toString()),
    };
    return legacy.any((e) => !canonicalIds.contains(e.toString()));
  }

  Future<List<String>> loadAchievements() async {
    await init();
    try {
      final snap = await _doc('achievements').get();
      if (!snap.exists) return [];
      final data = _safeStringMap(snap.data());
      if (data == null) return [];
      final projected = FirestoreProjection.project(data, const {
        achievementsField,
        legacyAchievementsField,
      });
      final merged = mergeAchievementBadges(projected);
      unawaited(_migrateAchievementDoc(projected, merged));
      return merged;
    } catch (e, st) {
      AppLogger.error('Firestore', 'loadAchievements failed', e, st);
    }
    return [];
  }

  /// Idempotently unions [legacyAchievementsField] into [achievementsField].
  ///
  /// Order matters: the canonical field is written *first* and the legacy field
  /// is only deleted once that write has landed, so a crash or a rejected write
  /// can never lose a badge. Re-running is a no-op because the union is
  /// computed from the union.
  Future<void> _migrateAchievementDoc(
    Map<String, dynamic> data,
    List<String> merged,
  ) async {
    if (!needsAchievementMigration(data)) return;
    try {
      await _withBackoff(
        'migrateAchievementBadges',
        () => _doc('achievements').set({
          achievementsField: FieldValue.arrayUnion(merged),
          'updatedAt': FieldValue.serverTimestamp(),
          ..._localTs(), // AB16
        }, SetOptions(merge: true)),
      );
    } catch (e, st) {
      AppLogger.warn(
        'Firestore',
        'achievement migration deferred, legacy `$legacyAchievementsField` '
            'kept: $e',
        e,
        st,
      );
      return;
    }
    try {
      await _withBackoff(
        'dropLegacyAchievementField',
        () => _doc(
          'achievements',
        ).update({legacyAchievementsField: FieldValue.delete()}),
      );
      AppLogger.info(
        'Firestore',
        'migrated `$legacyAchievementsField` into `$achievementsField` '
            '(${merged.length} badges)',
      );
    } catch (e, st) {
      AppLogger.warn(
        'Firestore',
        'legacy `$legacyAchievementsField` not removed yet: $e',
        e,
        st,
      );
    }
  }

  /// The single choke point for badge unlocks (AL10).
  ///
  /// Delegates to [AchievementsService.unlock] so the allow-list and the
  /// burst throttle always apply, no matter which of the many call sites asks
  /// and no matter how a future sixth call site is written.
  Future<bool> unlockAchievement(String badge) =>
      AchievementsService.instance.unlock(badge);

  /// Raw `badges` write. Bypasses [AchievementGuard] on purpose — only
  /// [AchievementsService.unlock] may call this; every other unlock path goes
  /// through [unlockAchievement].
  Future<bool> writeAchievementUnlock(String badge) async {
    await init();
    try {
      final existing = await loadAchievements();
      if (existing.contains(badge)) return false; // already unlocked
      await _withBackoff(
        'unlockAchievement',
        () => _doc('achievements').set({
          achievementsField: FieldValue.arrayUnion([badge]),
          'updatedAt': FieldValue.serverTimestamp(),
          ..._localTs(), // AB16
        }, SetOptions(merge: true)),
      );
      return true; // newly unlocked
    } catch (e, st) {
      AppLogger.error('Firestore', 'unlockAchievement failed', e, st);
      return false;
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // USER PROFILE (display name, photo URL, anniversary)
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> saveUserProfile({
    String? displayName,
    String? photoUrl,
    String? anniversaryDate, // ISO date string of first launch
  }) async {
    await init();
    final map = <String, dynamic>{
      'updatedAt': FieldValue.serverTimestamp(),
      ..._localTs(), // AB16
    };
    if (displayName != null) map['displayName'] = displayName;
    if (photoUrl != null) map['photoUrl'] = photoUrl;
    if (anniversaryDate != null) map['anniversaryDate'] = anniversaryDate;
    try {
      await _withBackoff(
        'saveUserProfile',
        () => _doc('profiles').set(map, SetOptions(merge: true)),
      );
      _invalidateProfileCache(); // AB17
    } catch (e, st) {
      AppLogger.error('Firestore', 'saveUserProfile failed', e, st);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // COUPLES MODE (shared partner sync)
  // ─────────────────────────────────────────────────────────────────────────

  /// Generates a short 6-char invite code.
  static String _generateCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rng = DbClock.nowUtc().microsecondsSinceEpoch;
    return List.generate(
      6,
      (_) => chars[rng.hashCode.abs() % chars.length],
    ).join();
  }

  /// Creates a new couple room. Returns the invite code.
  Future<String> createCoupleRoom({
    required String partner1Name,
    String? anniversary,
  }) async {
    await init();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw StateError('Not signed in');
    final code = _generateCode();
    await _withBackoff(
      'createCoupleRoom',
      () => _db.collection('couples').doc(code).set({
        'partner1Uid': uid,
        'partner1Name': partner1Name,
        'partner2Uid': null,
        'partner2Name': null,
        'anniversary': anniversary,
        'loveStreak': 0,
        'sharedNotes': <String>[],
        'thinkingOfYou': <Map<String, dynamic>>[],
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        ..._localTs(), // AB16
      }),
    );
    // Also save the room code on the user's profile so we can look it up
    await _db.collection('profiles').doc(uid).set({
      'coupleRoomCode': code,
    }, SetOptions(merge: true));
    return code;
  }

  /// Joins an existing couple room using the invite code.
  /// Returns the room data, or null if invalid.
  Future<Map<String, dynamic>?> joinCoupleRoom(
    String code,
    String myName,
  ) async {
    await init();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw StateError('Not signed in');
    final docRef = _db.collection('couples').doc(code.toUpperCase());
    final snap = await docRef.get();
    if (!snap.exists) return null;
    final data = _safeStringMap(snap.data());
    if (data == null) return null;
    // Reject if already full by a different user
    if (data['partner2Uid'] != null && data['partner2Uid'] != uid) {
      return null;
    }
    await _withBackoff(
      'joinCoupleRoom',
      () => docRef.set({
        'partner2Uid': uid,
        'partner2Name': myName,
        'updatedAt': FieldValue.serverTimestamp(),
        ..._localTs(), // AB16
      }, SetOptions(merge: true)),
    );
    await _db.collection('profiles').doc(uid).set({
      'coupleRoomCode': code.toUpperCase(),
    }, SetOptions(merge: true));
    return data;
  }

  /// Looks up the current user's couple room code from their profile.
  Future<String?> getCoupleRoomCode() async {
    await init();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    try {
      final snap = await _db.collection('profiles').doc(uid).get();
      if (snap.exists) {
        return (_safeStringMap(snap.data())?['coupleRoomCode']) as String?;
      }
    } catch (e, st) {
      AppLogger.error('Firestore', 'getCoupleRoomCode failed', e, st);
    }
    return null;
  }

  /// Real-time stream of couple room data.
  Stream<Map<String, dynamic>>? watchCoupleRoom(String roomCode) {
    if (!_initialized) unawaited(init());
    return _db.collection('couples').doc(roomCode).snapshots().map((snap) {
      if (snap.exists && snap.data() != null) {
        return _safeStringMap(snap.data()) ?? <String, dynamic>{};
      }
      return <String, dynamic>{};
    });
  }

  /// Saves full couple data to the shared room document.
  Future<void> saveCoupleData(
    String roomCode,
    Map<String, dynamic> data,
  ) async {
    await init();
    try {
      await _withBackoff(
        'saveCoupleData',
        () => _db.collection('couples').doc(roomCode).set({
          ..._sanitizeForFirestore(Map<String, dynamic>.from(data))
              as Map<String, dynamic>,
          'updatedAt': FieldValue.serverTimestamp(),
          ..._localTs(), // AB16
        }, SetOptions(merge: true)),
      );
    } catch (e, st) {
      AppLogger.error('Firestore', 'saveCoupleData failed', e, st);
    }
  }

  /// Sends a "thinking of you" message to the shared room.
  Future<void> sendThinkingOfYou(
    String roomCode,
    String fromName,
    String message,
  ) async {
    await init();
    try {
      await _withBackoff(
        'sendThinkingOfYou',
        () => _db.collection('couples').doc(roomCode).set({
          'thinkingOfYou': FieldValue.arrayUnion([
            {'message': message, 'from': fromName, 'time': DbClock.nowMsUtc()},
          ]),
          'loveStreak': FieldValue.increment(1),
          'updatedAt': FieldValue.serverTimestamp(),
          ..._localTs(), // AB16
        }, SetOptions(merge: true)),
      );
    } catch (e, st) {
      AppLogger.error('Firestore', 'sendThinkingOfYou failed', e, st);
    }
  }

  /// Adds a shared note to the couple room.
  Future<void> addSharedNote(String roomCode, String note) async {
    await init();
    try {
      await _withBackoff(
        'addSharedNote',
        () => _db.collection('couples').doc(roomCode).set({
          'sharedNotes': FieldValue.arrayUnion([note]),
          'updatedAt': FieldValue.serverTimestamp(),
          ..._localTs(), // AB16
        }, SetOptions(merge: true)),
      );
    } catch (e, st) {
      AppLogger.error('Firestore', 'addSharedNote failed', e, st);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // AUDIT LOGGING (Security & Compliance)
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _logAuditEvent(
    String event,
    Map<String, dynamic> details,
  ) async {
    await init();
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;

      await _db.collection('audit_logs').add({
        'uid': uid,
        'event': event,
        'details': _sanitizeForFirestore(Map<String, dynamic>.from(details)),
        'timestamp': FieldValue.serverTimestamp(),
        ..._localTs(), // AB16
        'ip': 'mobile_app',
      });
    } catch (e, st) {
      AppLogger.error('Firestore', '_logAuditEvent failed', e, st);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // DATA DELETION & RETENTION (GDPR Compliance)
  // ─────────────────────────────────────────────────────────────────────────

  /// Cascade delete all user data. Called when account is deleted.
  Future<void> deleteAllUserData() async {
    await init();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    try {
      // List of all user-scoped collections to delete
      final collections = [
        'chats',
        'vault',
        'profiles',
        'affection',
        'memory',
        'quests',
        'mood',
        'settings',
        'alarm',
        'scores',
        'achievements',
        'dreams',
        'gratitude',
        'habits',
        'bucket',
        'zt_diary',
        'pinned_messages',
        'scheduled_messages',
        'user_data_sync',
        'checked',
      ];

      // Batch delete top-level user collections in parallel
      await Future.wait(
        collections.map((collection) async {
          try {
            await _db.collection(collection).doc(uid).delete();
          } catch (e, st) {
            AppLogger.error('Firestore', 'Error deleting $collection', e, st);
          }
        }),
      );

      // Delete nested documents under /users/{uid}
      try {
        final userRef = _db.collection('users').doc(uid);
        final nestedCollections = [
          'feature_data',
          'moodEntries',
          'conversationSummaries',
          'personality',
          'dreamInterpretations',
          'coupleChallenge',
          'emotional_memories',
          'memory_facts',
          'life_events',
          'ai_content',
        ];

        // Delete nested sub-collection docs using WriteBatch for speed
        for (final nestedCol in nestedCollections) {
          try {
            final docs = await userRef.collection(nestedCol).get();
            if (docs.docs.isNotEmpty) {
              final batch = _db.batch();
              for (final doc in docs.docs) {
                batch.delete(doc.reference);
              }
              await batch.commit();
            }
          } catch (e, st) {
            AppLogger.error(
              'Firestore',
              'Error deleting nested $nestedCol',
              e,
              st,
            );
          }
        }

        // Delete user profile (but keep basic public info for friend lists, etc)
        await userRef.update({
          'email': FieldValue.delete(),
          'emailVerified': FieldValue.delete(),
          'phone': FieldValue.delete(),
          'lastLogin': FieldValue.delete(),
          'deletedAt': FieldValue.serverTimestamp(),
          ..._localTs(), // AB16
        });
      } catch (e, st) {
        AppLogger.error('Firestore', 'Error deleting user document', e, st);
      }

      await _logAuditEvent('account_deleted', {'uid': uid});
    } catch (e, st) {
      AppLogger.error('Firestore', 'deleteAllUserData error', e, st);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // DATA EXPORT (User Data Portability)
  // ─────────────────────────────────────────────────────────────────────────

  /// Export all user data as JSON. Used for GDPR data portability.
  Future<String> exportUserData() async {
    await init();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return '{}';

    try {
      final export = <String, dynamic>{};

      final collections = [
        'chats',
        'profiles',
        'affection',
        'memory',
        'quests',
        'mood',
        'settings',
        'alarm',
        'scores',
        'achievements',
      ];

      for (final collection in collections) {
        try {
          final snap = await _db.collection(collection).doc(uid).get();
          if (snap.exists) {
            export[collection] = snap.data();
          }
        } catch (e, st) {
          AppLogger.error('Firestore', 'Error exporting $collection', e, st);
        }
      }

      export['exported_at'] = DbClock.nowIsoUtc();
      export['exported_by'] = uid;

      return jsonEncode(export);
    } catch (e, st) {
      AppLogger.error('Firestore', 'exportUserData error', e, st);
      return '{"error": "$e"}';
    }
  }
}

/// AB2: one queued chat-save job (message snapshot + target persona).
class _QueuedChatSave {
  final List<ChatMessage> messages;
  final String? personaId;
  _QueuedChatSave(this.messages, this.personaId);
}
