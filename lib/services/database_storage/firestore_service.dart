import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:anime_waifu/utils/app_logger.dart';

import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/services/security_privacy/secure_encryption_service.dart';
import 'package:anime_waifu/services/database_storage/local_cache_service.dart';

/// Single cloud-storage service. All per-user data lives here.
/// Collections:
///   chats/{uid}    — chat history
///   vault/{uid}    — secret notes + PIN (XOR-obfuscated)
///   profiles/{uid} — persona, custom rules, prompt override, waifu name
///   affection/{uid}— relationship points, streak, last interaction
///   memory/{uid}   — key-value AI memory facts
///   quests/{uid}   — daily quests + custom quests
///   mood/{uid}     — mood journal entries (last 90)
class FirestoreService {
  static final FirestoreService _instance = FirestoreService._internal();
  factory FirestoreService() => _instance;
  FirestoreService._internal();

  static bool get _isLinux => Platform.isLinux;
  FirebaseFirestore? _db;
  bool _initialized = false;

  /// Safe accessor — only call after _isLinux/null checks.
  FirebaseFirestore get _dbSafe => _db!;

  // ── Init ──────────────────────────────────────────────────────────────────

  /// True only when a Firebase Auth user is logged in.
  bool get isSignedIn {
    if (_isLinux) return false;
    try {
      return FirebaseAuth.instance.currentUser != null;
    } catch (_) {
      return false;
    }
  }

  Future<void> init() async {
    if (_initialized) return;
    if (_isLinux) {
      _initialized = true;
      return;
    }
    try {
      _db = FirebaseFirestore.instance;
      // Enable offline persistence so the app works without internet
      _db!.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );
      _initialized = true;
    } catch (e) {
      AppLogger.debug('General', 'FirestoreService.init error: $e');
    }
  }

  void resetInit() => _initialized = false;

  // ── Helpers ───────────────────────────────────────────────────────────────

  DocumentReference? _doc(String collection) {
    if (_isLinux || _db == null) return null;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return _db!.collection(collection).doc(uid);
  }

  Future<DocumentSnapshot?> _docGet(String collection) async {
    final ref = _doc(collection);
    if (ref == null) return null;
    return ref.get();
  }

  Future<void> _docSet(String collection, Map<String, dynamic> data, {bool merge = false}) async {
    final ref = _doc(collection);
    if (ref == null) return;
    await ref.set(data, merge ? SetOptions(merge: true) : null);
  }

  Future<void> _docDelete(String collection) async {
    final ref = _doc(collection);
    if (ref == null) return;
    await ref.delete();
  }

  // Uses SecureEncryption for strong encryption
  static String get _encryptionPassword => SecurityConfig.vaultEncryptionKey;

  // ── PIN Rate Limiting (anti-brute-force, persisted across cold starts) ──
  static int _pinAttempts = 0;
  static DateTime? _pinLockoutUntil;
  static const int _maxPinAttempts = 5;
  static const Duration _pinLockoutDuration = Duration(minutes: 5);
  static const String _pinAttemptsKey = 'pin_attempts_v1';
  static const String _pinLockoutKey = 'pin_lockout_until_v1';
  static bool _pinRateLimitLoaded = false;

  static Future<void> _loadPinRateLimitState() async {
    if (_pinRateLimitLoaded) return;
    try {
      final prefs = PrefsCache.instance;
      _pinAttempts = prefs.getInt(_pinAttemptsKey) ?? 0;
      final lockoutMs = prefs.getInt(_pinLockoutKey);
      if (lockoutMs != null) {
        _pinLockoutUntil = DateTime.fromMillisecondsSinceEpoch(lockoutMs);
        // If lockout expired, reset
        if (DateTime.now().isAfter(_pinLockoutUntil!)) {
          _pinAttempts = 0;
          _pinLockoutUntil = null;
          await prefs.remove(_pinLockoutKey);
        }
      }
      _pinRateLimitLoaded = true;
    } catch (e) {
      AppLogger.debug('Firestore', '_loadPinRateLimitState failed: $e');
      _pinRateLimitLoaded = true;
    }
  }

  static Future<void> _savePinRateLimitState() async {
    try {
      final prefs = PrefsCache.instance;
      await prefs.setInt(_pinAttemptsKey, _pinAttempts);
      if (_pinLockoutUntil != null) {
        await prefs.setInt(_pinLockoutKey, _pinLockoutUntil!.millisecondsSinceEpoch);
      } else {
        await prefs.remove(_pinLockoutKey);
      }
    } catch (e) {
      AppLogger.debug('Firestore', '_savePinRateLimitState failed: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // CHAT HISTORY
  // ─────────────────────────────────────────────────────────────────────────

  bool _isSaving = false;
  
  Future<void> saveChatHistory(List<ChatMessage> messages, {String? personaId}) async {
    if (_isSaving) return;
    _isSaving = true;
    try {
      if (Platform.isLinux) {
        await LocalCacheService.saveMessages(messages, personaId: personaId);
        return;
      }
      await init();
      
      // Auto-authenticate if user is not signed in
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        AppLogger.debug('Firestore', 'No user signed in for save, attempting anonymous auth...');
        try {
          await FirebaseAuth.instance.signInAnonymously();
          AppLogger.debug('Firestore', 'Anonymous sign-in successful for save');
        } catch (authError) {
          AppLogger.debug('Firestore', 'Anonymous auth failed on save: $authError');
          return; // Don't save if auth fails
        }
      }
      
      final docName = personaId != null ? 'chats_$personaId' : 'chats';
      const chunkSize = 500;
      final jsonMessages = messages.map((m) => m.toJson()).toList();
      if (jsonMessages.length > chunkSize) {
        AppLogger.debug('General', '⚠️ Chat history truncated');
      }
      final recentChunk = jsonMessages.length > chunkSize
          ? jsonMessages.sublist(jsonMessages.length - chunkSize)
          : jsonMessages;
      await _docSet(docName, {
        'updatedAt': FieldValue.serverTimestamp(),
        'messages': recentChunk,
        'totalMessages': jsonMessages.length,
      });
      AppLogger.debug('Firestore', 'Saved ${recentChunk.length} messages to $docName');
    } catch (e) {
      AppLogger.debug('General', 'saveChatHistory: $e');
    } finally {
      _isSaving = false;
    }
  }

  Future<void> addMessage(ChatMessage message, {String? personaId}) async {
    await init();
    try {
      final docName = personaId != null ? 'chats_$personaId' : 'chats';
      await _docSet(docName, {
        'updatedAt': FieldValue.serverTimestamp(),
        'messages': FieldValue.arrayUnion([message.toJson()]),
      }, merge: true);
    } catch (e) {
      AppLogger.debug('General', 'addMessage: $e');
    }
  }

  Future<List<ChatMessage>> loadChatHistory({String? personaId}) async {
    if (Platform.isLinux) {
      try {
        return await LocalCacheService.loadMessages(personaId: personaId);
      } catch (_) {
        return [];
      }
    }
    await init();
    try {
      // Auto-authenticate if user is not signed in
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        AppLogger.debug('Firestore', 'No user signed in, attempting anonymous auth...');
        try {
          await FirebaseAuth.instance.signInAnonymously();
          AppLogger.debug('Firestore', 'Anonymous sign-in successful');
        } catch (authError) {
          AppLogger.debug('Firestore', 'Anonymous auth failed: $authError');
          return []; // Return empty if auth fails
        }
      }
      
      final docName = personaId != null ? 'chats_$personaId' : 'chats';
      final snap = await _docGet(docName);
      if (snap != null && snap.exists) {
        final data = snap.data() as Map<String, dynamic>?;
        final msgs = data?['messages'] as List<dynamic>?;
        if (msgs != null) {
          AppLogger.debug('Firestore', 'Loaded ${msgs.length} messages from $docName');
          return msgs
              .map((e) => Map<String, dynamic>.from(e as Map))
              .map(ChatMessage.fromJson)
              .toList();
        }
      }
      AppLogger.debug('Firestore', 'No data found in $docName');
    } catch (e) {
      AppLogger.debug('General', 'loadChatHistory: $e');
    }
    return [];
  }

  Future<void> clearChatHistory({String? personaId}) async {
    await init();
    try {
      final docName = personaId != null ? 'chats_$personaId' : 'chats';
      await _docDelete(docName);
      // Also clear local cache to stay in sync
      await LocalCacheService.clear(personaId: personaId);
      AppLogger.debug('Firestore', 'Cleared chat history and local cache for $docName');
    } catch (e) {
      AppLogger.debug('General', 'clearChatHistory: $e');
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
      await _docDelete('chats_$personaId');
      // Delete local cache for this persona
      try {
        final prefs = PrefsCache.instance;
        await prefs.remove('local_chat_cache_v1_$personaId');
      } catch (_) {}
      AppLogger.debug('General', 'Deleted persona data: $personaId');
    } catch (e) {
      AppLogger.debug('General', 'deletePersonaData: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // CUSTOM PERSONA CLOUD SYNC
  // ─────────────────────────────────────────────────────────────────────────

  /// Save a custom persona to Firestore under `custom_personas/{uid}`.
  Future<void> saveCustomPersona(Map<String, dynamic> persona) async {
    await init();
    try {
      await _docSet('custom_personas', {
        'personas': FieldValue.arrayUnion([persona]),
        'updatedAt': FieldValue.serverTimestamp(),
      }, merge: true);
    } catch (e) {
      AppLogger.debug('General', 'saveCustomPersona: $e');
    }
  }

  /// Load all custom personas from Firestore.
  Future<List<Map<String, dynamic>>> loadCustomPersonas() async {
    await init();
    try {
      final snap = await _docGet('custom_personas');
      if (snap != null && snap.exists) {
        final data = snap.data() as Map<String, dynamic>?;
        final list = data?['personas'] as List<dynamic>?;
        if (list != null) {
          return list
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
        }
      }
    } catch (e) {
      AppLogger.debug('General', 'loadCustomPersonas: $e');
    }
    return [];
  }

  /// Delete a custom persona from Firestore by id.
  Future<void> deleteCustomPersona(String personaId) async {
    await init();
    try {
      final current = await loadCustomPersonas();
      final updated = current.where((p) => p['id'] != personaId).toList();
      await _docSet('custom_personas', {
        'personas': updated,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      // Also delete persona-specific data (chat history)
      await deletePersonaData(personaId);
    } catch (e) {
      AppLogger.debug('General', 'deleteCustomPersona: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // LEGACY CHAT MIGRATION
  // ─────────────────────────────────────────────────────────────────────────

  /// Migrate legacy `chats/{uid}` (no personaId) to `chats_{personaId}/{uid}`.
  /// Called once on app startup. Safe to call multiple times (idempotent).
  Future<void> migrateLegacyChats(String defaultPersonaId) async {
    if (_isLinux || _db == null) return;
    await init();
    try {
      // Check if legacy doc exists
      final legacySnap = await _dbSafe
          .collection('chats')
          .doc(FirebaseAuth.instance.currentUser?.uid ?? '')
          .get();
      if (!legacySnap.exists) return;

      final data = legacySnap.data();
      final messages = data?['messages'] as List<dynamic>?;
      if (messages == null || messages.isEmpty) return;

      // Check if already migrated (target doc exists)
      final targetSnap = await _docGet('chats_$defaultPersonaId');
      if (targetSnap != null && targetSnap.exists) {
        // Already migrated — delete legacy
        await _dbSafe
            .collection('chats')
            .doc(FirebaseAuth.instance.currentUser?.uid ?? '')
            .delete();
        return;
      }

      // Copy legacy messages to persona-specific doc
      await _docSet('chats_$defaultPersonaId', {
        'updatedAt': FieldValue.serverTimestamp(),
        'messages': messages,
        'totalMessages': messages.length,
        'migratedFrom': 'legacy',
      });

      // Delete legacy doc
      await _dbSafe
          .collection('chats')
          .doc(FirebaseAuth.instance.currentUser?.uid ?? '')
          .delete();

      AppLogger.debug('General',
          'Migrated legacy chats to chats_$defaultPersonaId (${messages.length} messages)');
    } catch (e) {
      AppLogger.debug('General', 'migrateLegacyChats: $e');
    }
  }

  /// Delete specific messages by their IDs, then re-save remaining to cloud.
  Future<void> deleteMessages(
      List<ChatMessage> allMessages, Set<String> idsToDelete, {String? personaId}) async {
    await init();
    try {
      final remaining =
          allMessages.where((m) => !idsToDelete.contains(m.id)).toList();
      await saveChatHistory(remaining, personaId: personaId);
    } catch (e) {
      AppLogger.debug('General', 'deleteMessages: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // SECRET VAULT (notes + PIN)
  // ─────────────────────────────────────────────────────────────────────────

  Future<bool> hasPin() async {
    await init();
    try {
      final snap = await _docGet('vault');
      if (snap != null && snap.exists) {
        final data = snap.data() as Map<String, dynamic>?;
        final pin = data?['pin'] as String?;
        return pin != null && pin.isNotEmpty;
      }
    } catch (e) {
      AppLogger.debug('General', 'hasPin: $e');
    }
    return false;
  }

  Future<void> setPin(String pin) async {
    await init();
    try {
      final encrypted = SecureEncryption.encryptData(pin, _encryptionPassword);
      await _docSet('vault', {
        'pin': encrypted,
        'pin_updated_at': FieldValue.serverTimestamp(),
      }, merge: true);
      await _logAuditEvent(
          'pin_set', {'uid': FirebaseAuth.instance.currentUser?.uid});
    } catch (e) {
      AppLogger.debug('General', 'setPin: $e');
    }
  }

  Future<bool> verifyPin(String pin) async {
    await _loadPinRateLimitState();

    // Check if currently locked out from too many failed attempts
    if (_pinLockoutUntil != null && DateTime.now().isBefore(_pinLockoutUntil!)) {
      AppLogger.debug('General', 'verifyPin: locked out — try again in ${_pinLockoutUntil!.difference(DateTime.now()).inSeconds}s');
      return false;
    }
    // Reset lockout if expired
    if (_pinLockoutUntil != null && DateTime.now().isAfter(_pinLockoutUntil!)) {
      _pinAttempts = 0;
      _pinLockoutUntil = null;
      await _savePinRateLimitState();
    }

    await init();
    try {
      final snap = await _docGet('vault');
      if (snap != null && snap.exists) {
        final data = snap.data() as Map<String, dynamic>?;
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
          AppLogger.debug('General', 'verifyPin: failed attempt $_pinAttempts/$_maxPinAttempts');
          if (_pinAttempts >= _maxPinAttempts) {
            _pinLockoutUntil = DateTime.now().add(_pinLockoutDuration);
            await _savePinRateLimitState();
            AppLogger.debug('General', 'verifyPin: LOCKED OUT for $_pinLockoutDuration — $_maxPinAttempts failed attempts');
          }
          await _logAuditEvent('pin_verification_failed', {
            'uid': FirebaseAuth.instance.currentUser?.uid,
            'attempts': _pinAttempts,
            'locked': _pinAttempts >= _maxPinAttempts,
          });
          return false;
        }
      }
    } catch (e) {
      AppLogger.debug('General', 'verifyPin: $e');
      await _logAuditEvent('pin_verification_error', {'error': e.toString()});
    }
    return false;
  }

  Future<List<Map<String, String>>> getSecretNotes() async {
    await init();
    try {
      final snap = await _docGet('vault');
      if (snap != null && snap.exists) {
        final data = snap.data() as Map<String, dynamic>?;
        final raw = data?['notes'] as String?;
        if (raw != null && raw.isNotEmpty) {
          final decrypted =
              SecureEncryption.decrypt(raw, _encryptionPassword) ?? '';
          if (decrypted.isEmpty) return [];
          try {
            return List<Map<String, String>>.from(
                (jsonDecode(decrypted) as List)
                    .map((e) => Map<String, String>.from(e as Map)));
          } catch (_) {
            AppLogger.debug('General', 'getSecretNotes: corrupt JSON data');
            return [];
          }
        }
      }
    } catch (e) {
      AppLogger.debug('General', 'getSecretNotes: $e');
    }
    return [];
  }

  // Monotonic tail of the vault-operation chain. Each new op is appended so it
  // runs strictly after the previous one completes, without re-running history.
  static Future<void> _vaultChain = Future<void>.value();

  Future<void> _enqueueVaultOp(Future<void> Function() op) {
    // Append to the chain; swallow a prior op's error so one failure doesn't
    // permanently poison every future vault operation.
    final result = _vaultChain.then((_) => op());
    _vaultChain = result.catchError((_) {});
    return result;
  }

  Future<void> saveSecretNote(String title, String content) async {
    await init();
    return _enqueueVaultOp(() async {
      try {
        final notes = await getSecretNotes();
        notes.add({
          'id': DateTime.now().millisecondsSinceEpoch.toString(),
          'title': title,
          'content': content,
          'ts': DateTime.now().toIso8601String(),
        });
        final encrypted =
            SecureEncryption.encryptData(jsonEncode(notes), _encryptionPassword);
        await _docSet('vault', {
          'notes': encrypted,
          'notes_updated_at': FieldValue.serverTimestamp(),
        }, merge: true);
        await _logAuditEvent(
            'secret_note_created', {'uid': FirebaseAuth.instance.currentUser?.uid});
      } catch (e) {
        AppLogger.debug('General', 'saveSecretNote: $e');
      }
    });
  }

  Future<void> deleteSecretNote(String id) async {
    await init();
    return _enqueueVaultOp(() async {
      try {
        final notes = await getSecretNotes();
        notes.removeWhere((n) => n['id'] == id);
        final encrypted =
            SecureEncryption.encryptData(jsonEncode(notes), _encryptionPassword);
        await _docSet('vault', {
          'notes': encrypted,
          'notes_updated_at': FieldValue.serverTimestamp(),
        }, merge: true);
        await _logAuditEvent('secret_note_deleted',
            {'uid': FirebaseAuth.instance.currentUser?.uid, 'note_id': id});
      } catch (e) {
        AppLogger.debug('General', 'deleteSecretNote: $e');
      }
    });
  }

  Future<void> clearSecretNotes() async {
    await init();
    await _docSet('vault', {
      'notes': '',
      'notes_updated_at': FieldValue.serverTimestamp(),
    }, merge: true);
    await _logAuditEvent('secret_notes_cleared',
        {'uid': FirebaseAuth.instance.currentUser?.uid});
  }

  // ─────────────────────────────────────────────────────────────────────────
  // USER PROFILE (persona, custom rules, waifu prompt)
  // ─────────────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> loadProfile() async {
    await init();
    try {
      final snap = await _docGet('profiles');
      if (snap != null && snap.exists && snap.data() != null) {
        return snap.data() as Map<String, dynamic>;
      }
    } catch (e) {
      AppLogger.debug('General', 'loadProfile: $e');
    }
    return {};
  }

  Future<void> savePersona(String persona) async {
    await init();
    await _docSet('profiles', {'persona': persona}, merge: true);
  }

  Future<void> saveCustomRules(String rules) async {
    await init();
    await _docSet('profiles', {'customRules': rules}, merge: true);
  }

  Future<void> saveWaifuPromptOverride(String prompt) async {
    await init();
    await _docSet('profiles',
        {'promptOverride': prompt}, merge: true);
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
      final snap = await _docGet('affection');
      if (snap != null && snap.exists && snap.data() != null) {
        return snap.data() as Map<String, dynamic>;
      }
    } catch (e) {
      AppLogger.debug('General', 'loadAffection: $e');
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
      };
      if (levelName != null) payload['levelName'] = levelName;
      if (levelProgress != null) payload['levelProgress'] = levelProgress;
      await _docSet('affection', payload, merge: true);
    } catch (e) {
      AppLogger.debug('General', 'saveAffection: $e');
    }
  }

  Future<Map<String, dynamic>> loadRelationshipProgression() async {
    await init();
    try {
      final snap = await _docGet('affection');
      if (snap != null && snap.exists && snap.data() != null) {
        final data = snap.data() as Map<String, dynamic>;
        return <String, dynamic>{
          if (data.containsKey('trustScore')) 'trustScore': data['trustScore'],
          if (data.containsKey('milestones')) 'milestones': data['milestones'],
          if (data.containsKey('relationshipStateUpdatedAtMs'))
            'updatedAtMs': data['relationshipStateUpdatedAtMs'],
        };
      }
    } catch (e) {
      AppLogger.debug('General', 'loadRelationshipProgression: $e');
    }
    return {};
  }

  Future<void> saveRelationshipProgression({
    required int trustScore,
    required Map<String, dynamic> milestones,
    required int updatedAtMs,
    String? relationshipStage,
  }) async {
    await init();
    try {
      final payload = <String, dynamic>{
        'trustScore': trustScore,
        'milestones': milestones,
        'relationshipStateUpdatedAtMs': updatedAtMs,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (relationshipStage != null) {
        payload['relationshipStage'] = relationshipStage;
      }
      await _docSet('affection', payload, merge: true);
    } catch (e) {
      AppLogger.debug('General', 'saveRelationshipProgression: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // MEMORY / FACTS
  // ─────────────────────────────────────────────────────────────────────────

  Future<Map<String, String>> loadMemoryFacts() async {
    await init();
    try {
      final snap = await _docGet('memory');
      if (snap != null && snap.exists) {
        final data = snap.data() as Map<String, dynamic>?;
        final raw = data?['facts'] as String?;
        if (raw != null && raw.isNotEmpty) {
          return Map<String, String>.from(jsonDecode(raw) as Map);
        }
      }
    } catch (e) {
      AppLogger.debug('General', 'loadMemoryFacts: $e');
    }
    return {};
  }

  Future<void> saveMemoryFacts(Map<String, String> facts) async {
    await init();
    try {
      await _docSet('memory', {
        'facts': jsonEncode(facts),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      AppLogger.debug('General', 'saveMemoryFacts: $e');
    }
  }

  Future<void> clearMemoryFacts() async {
    await init();
    try {
      await _docDelete('memory');
    } catch (e) {
      AppLogger.debug('General', 'clearMemoryFacts: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // QUESTS
  // ─────────────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> loadQuests() async {
    await init();
    try {
      final snap = await _docGet('quests');
      if (snap != null && snap.exists && snap.data() != null) {
        return snap.data() as Map<String, dynamic>;
      }
    } catch (e) {
      AppLogger.debug('General', 'loadQuests: $e');
    }
    return {};
  }

  Future<void> saveDailyQuests(
      List<Map<String, dynamic>> quests, String dateStr) async {
    await init();
    try {
      await _docSet('quests', {
        'dailyQuests': jsonEncode(quests),
        'lastQuestDate': dateStr,
      }, merge: true);
    } catch (e) {
      AppLogger.debug('General', 'saveDailyQuests: $e');
    }
  }

  Future<void> saveCustomQuests(List<Map<String, dynamic>> quests) async {
    await init();
    try {
      await _docSet('quests', {
        'customQuests': jsonEncode(quests),
      }, merge: true);
    } catch (e) {
      AppLogger.debug('General', 'saveCustomQuests: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // MOOD JOURNAL
  // ─────────────────────────────────────────────────────────────────────────

  Future<List<Map<String, String>>> loadMoodEntries() async {
    await init();
    try {
      final snap = await _docGet('mood');
      if (snap != null && snap.exists) {
        final data = snap.data() as Map<String, dynamic>?;
        final raw = data?['entries'] as String?;
        if (raw != null && raw.isNotEmpty) {
          return List<Map<String, String>>.from((jsonDecode(raw) as List)
              .map((e) => Map<String, String>.from(e as Map)));
        }
      }
    } catch (e) {
      AppLogger.debug('General', 'loadMoodEntries: $e');
    }
    return [];
  }

  Future<void> saveMoodEntries(List<Map<String, String>> entries) async {
    await init();
    try {
      await _docSet('mood', {
        'entries': jsonEncode(entries),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      AppLogger.debug('General', 'saveMoodEntries: $e');
    }
  }

  Future<void> clearMoodEntries() async {
    await init();
    try {
      await _docDelete('mood');
    } catch (e) {
      AppLogger.debug('General', 'clearMoodEntries: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // APP SETTINGS (all SharedPreferences synced to cloud)
  // ─────────────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> loadSettings() async {
    await init();
    try {
      final snap = await _docGet('settings');
      if (snap != null && snap.exists && snap.data() != null) {
        return snap.data() as Map<String, dynamic>;
      }
    } catch (e) {
      AppLogger.debug('General', 'loadSettings: $e');
    }
    return {};
  }

  Future<void> saveSettings(Map<String, dynamic> settings) async {
    await init();
    try {
      await _docSet('settings', {
        ...settings,
        'updatedAt': FieldValue.serverTimestamp(),
      }, merge: true);
    } catch (e) {
      AppLogger.debug('General', 'saveSettings: $e');
    }
  }

  Future<void> saveSetting(String key, dynamic value) async {
    await init();
    try {
      await _docSet('settings', {
        key: value,
        'updatedAt': FieldValue.serverTimestamp(),
      }, merge: true);
    } catch (e) {
      AppLogger.debug('General', 'saveSetting $key: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // WAIFU ALARM
  // ─────────────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> loadAlarm() async {
    await init();
    try {
      final snap = await _docGet('alarm');
      if (snap != null && snap.exists && snap.data() != null) {
        return snap.data() as Map<String, dynamic>;
      }
    } catch (e) {
      AppLogger.debug('General', 'loadAlarm: $e');
    }
    return {};
  }

  Future<void> saveAlarm(Map<String, dynamic> alarmData) async {
    await init();
    try {
      await _docSet('alarm', {
        ...alarmData,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      AppLogger.debug('General', 'saveAlarm: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // MINI-GAME HIGH SCORES
  // ─────────────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> loadScores() async {
    await init();
    try {
      final snap = await _docGet('scores');
      if (snap != null && snap.exists && snap.data() != null) {
        return snap.data() as Map<String, dynamic>;
      }
    } catch (e) {
      AppLogger.debug('General', 'loadScores: $e');
    }
    return {};
  }

  Future<void> saveScore(String game, int score) async {
    await init();
    try {
      final current = await loadScores();
      final currentBest = (current[game] as int?) ?? 0;
      if (score > currentBest) {
        await _docSet('scores', {
          game: score,
          '${game}_date': DateTime.now().toIso8601String(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, merge: true);
      }
    } catch (e) {
      AppLogger.debug('General', 'saveScore: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // ACHIEVEMENTS / BADGES
  // ─────────────────────────────────────────────────────────────────────────

  Future<List<String>> loadAchievements() async {
    await init();
    try {
      final snap = await _docGet('achievements');
      if (snap != null && snap.exists) {
        final data = snap.data() as Map<String, dynamic>?;
        final list = data?['badges'] as List<dynamic>?;
        return list?.cast<String>() ?? [];
      }
    } catch (e) {
      AppLogger.debug('General', 'loadAchievements: $e');
    }
    return [];
  }

  Future<bool> unlockAchievement(String badge) async {
    await init();
    try {
      final existing = await loadAchievements();
      if (existing.contains(badge)) return false; // already unlocked
      await _docSet('achievements', {
        'badges': FieldValue.arrayUnion([badge]),
        'updatedAt': FieldValue.serverTimestamp(),
      }, merge: true);
      return true; // newly unlocked
    } catch (e) {
      AppLogger.debug('General', 'unlockAchievement: $e');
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
    };
    if (displayName != null) map['displayName'] = displayName;
    if (photoUrl != null) map['photoUrl'] = photoUrl;
    if (anniversaryDate != null) map['anniversaryDate'] = anniversaryDate;
    try {
      await _docSet('profiles', map, merge: true);
    } catch (e) {
      AppLogger.debug('General', 'saveUserProfile: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // COUPLES MODE (shared partner sync)
  // ─────────────────────────────────────────────────────────────────────────

  /// Generates a short 6-char invite code.
  static String _generateCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rng = DateTime.now().microsecondsSinceEpoch;
    return List.generate(6, (_) => chars[rng.hashCode.abs() % chars.length]).join();
  }

  /// Creates a new couple room. Returns the invite code.
  Future<String> createCoupleRoom({
    required String partner1Name,
    String? anniversary,
  }) async {
    if (_isLinux || _db == null) return '';
    await init();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw StateError('Not signed in');
    final code = _generateCode();
    await _dbSafe.collection('couples').doc(code).set({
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
    });
    // Also save the room code on the user's profile so we can look it up
    await _dbSafe.collection('profiles').doc(uid).set({
      'coupleRoomCode': code,
    }, SetOptions(merge: true));
    return code;
  }

  /// Joins an existing couple room using the invite code.
  /// Returns the room data, or null if invalid.
  Future<Map<String, dynamic>?> joinCoupleRoom(String code, String myName) async {
    if (_isLinux || _db == null) return null;
    await init();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw StateError('Not signed in');
    final docRef = _dbSafe.collection('couples').doc(code.toUpperCase());
    final snap = await docRef.get();
    if (!snap.exists) return null;
    final data = snap.data()!;
    // Reject if already full by a different user
    if (data['partner2Uid'] != null && data['partner2Uid'] != uid) {
      return null;
    }
    await docRef.set({
      'partner2Uid': uid,
      'partner2Name': myName,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await _dbSafe.collection('profiles').doc(uid).set({
      'coupleRoomCode': code.toUpperCase(),
    }, SetOptions(merge: true));
    return data;
  }

  /// Looks up the current user's couple room code from their profile.
  Future<String?> getCoupleRoomCode() async {
    if (_isLinux || _db == null) return null;
    await init();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    final snap = await _dbSafe.collection('profiles').doc(uid).get();
    if (snap.exists) {
      return (snap.data()?['coupleRoomCode']) as String?;
    }
    return null;
  }

  /// Real-time stream of couple room data.
  Stream<Map<String, dynamic>>? watchCoupleRoom(String roomCode) {
    if (_isLinux || _db == null) return null;
    if (!_initialized) init();
    return _dbSafe.collection('couples').doc(roomCode).snapshots().map((snap) {
      if (snap.exists && snap.data() != null) {
        return snap.data()!;
      }
      return <String, dynamic>{};
    });
  }

  /// Saves full couple data to the shared room document.
  Future<void> saveCoupleData(String roomCode, Map<String, dynamic> data) async {
    if (_isLinux || _db == null) return;
    await init();
    try {
      await _dbSafe.collection('couples').doc(roomCode).set({
        ...data,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      AppLogger.debug('Firestore', 'saveCoupleData: $e');
    }
  }

  /// Sends a "thinking of you" message to the shared room.
  Future<void> sendThinkingOfYou(String roomCode, String fromName, String message) async {
    if (_isLinux || _db == null) return;
    await init();
    try {
      await _dbSafe.collection('couples').doc(roomCode).set({
        'thinkingOfYou': FieldValue.arrayUnion([{
          'message': message,
          'from': fromName,
          'time': DateTime.now().millisecondsSinceEpoch,
        }]),
        'loveStreak': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      AppLogger.debug('Firestore', 'sendThinkingOfYou: $e');
    }
  }

  /// Adds a shared note to the couple room.
  Future<void> addSharedNote(String roomCode, String note) async {
    if (_isLinux || _db == null) return;
    await init();
    try {
      await _dbSafe.collection('couples').doc(roomCode).set({
        'sharedNotes': FieldValue.arrayUnion([note]),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      AppLogger.debug('Firestore', 'addSharedNote: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // AUDIT LOGGING (Security & Compliance)
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _logAuditEvent(
      String event, Map<String, dynamic> details) async {
    if (_isLinux || _db == null) return;
    await init();
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;

      await _dbSafe.collection('audit_logs').add({
        'uid': uid,
        'event': event,
        'details': details,
        'timestamp': FieldValue.serverTimestamp(),
        'ip': 'mobile_app',
      });
    } catch (e) {
      AppLogger.debug('General', '_logAuditEvent: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // DATA DELETION & RETENTION (GDPR Compliance)
  // ─────────────────────────────────────────────────────────────────────────

  /// Cascade delete all user data. Called when account is deleted.
  Future<void> deleteAllUserData() async {
    if (_isLinux || _db == null) return;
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
            await _dbSafe.collection(collection).doc(uid).delete();
          } catch (e) {
            AppLogger.debug('General', 'Error deleting $collection: $e');
          }
        }),
      );

      // Delete nested documents under /users/{uid}
      try {
        final userRef = _dbSafe.collection('users').doc(uid);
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
              final batch = _dbSafe.batch();
              for (final doc in docs.docs) {
                batch.delete(doc.reference);
              }
              await batch.commit();
            }
          } catch (e) {
            AppLogger.debug('General', 'Error deleting nested $nestedCol: $e');
          }
        }

        // Delete user profile (but keep basic public info for friend lists, etc)
        await userRef.update({
          'email': FieldValue.delete(),
          'emailVerified': FieldValue.delete(),
          'phone': FieldValue.delete(),
          'lastLogin': FieldValue.delete(),
          'deletedAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        AppLogger.debug('General', 'Error deleting user document: $e');
      }

      await _logAuditEvent('account_deleted', {'uid': uid});
    } catch (e) {
      AppLogger.debug('General', 'deleteAllUserData error: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // DATA EXPORT (User Data Portability)
  // ─────────────────────────────────────────────────────────────────────────

  /// Export all user data as JSON. Used for GDPR data portability.
  Future<String> exportUserData() async {
    if (_isLinux || _db == null) return '{}';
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
          final snap = await _dbSafe.collection(collection).doc(uid).get();
          if (snap.exists) {
            export[collection] = snap.data();
          }
        } catch (e) {
          AppLogger.debug('General', 'Error exporting $collection: $e');
        }
      }

      export['exported_at'] = DateTime.now().toIso8601String();
      export['exported_by'] = uid;

      return jsonEncode(export);
    } catch (e) {
      AppLogger.debug('General', 'exportUserData error: $e');
      return '{"error": "$e"}';
    }
  }
}
