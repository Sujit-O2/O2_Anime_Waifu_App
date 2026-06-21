import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/services/security_privacy/secure_encryption_service.dart';
import 'package:anime_waifu/services/prefs_cache.dart';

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

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  bool _initialized = false;

  // ── Init ──────────────────────────────────────────────────────────────────

  /// True only when a Firebase Auth user is logged in.
  bool get isSignedIn => FirebaseAuth.instance.currentUser != null;

  Future<void> init() async {
    if (_initialized) return;
    try {
      // Enable offline persistence so the app works without internet
      _db.settings = const Settings(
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

  DocumentReference _doc(String collection) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw StateError('User not authenticated');
    }
    return _db.collection(collection).doc(uid);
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

  DateTime _lastSaveAt = DateTime(2000);
  
  Future<void> saveChatHistory(List<ChatMessage> messages) async {
    // Rate-limit writes: max once per 3 seconds to reduce Firestore costs
    final now = DateTime.now();
    if (now.difference(_lastSaveAt).inSeconds < 3) return;
    await init();
    _lastSaveAt = now;
    try {
      // Chunk messages to avoid 1 MiB Firestore document limit
      const chunkSize = 500;
      final jsonMessages = messages.map((m) => m.toJson()).toList();
      // Save only the most recent chunk as the main document
      if (jsonMessages.length > chunkSize) {
        AppLogger.debug('General', '⚠️ Chat history truncated: keeping last $chunkSize of ${jsonMessages.length} messages');
      }
      final recentChunk = jsonMessages.length > chunkSize
          ? jsonMessages.sublist(jsonMessages.length - chunkSize)
          : jsonMessages;
      await _doc('chats').set({
        'updatedAt': FieldValue.serverTimestamp(),
        'messages': recentChunk,
        'totalMessages': jsonMessages.length,
      });
    } catch (e) {
      AppLogger.debug('General', 'saveChatHistory: $e');
    }
  }

  Future<void> addMessage(ChatMessage message) async {
    await init();
    try {
      await _doc('chats').set({
        'updatedAt': FieldValue.serverTimestamp(),
        'messages': FieldValue.arrayUnion([message.toJson()]),
      }, SetOptions(merge: true));
    } catch (e) {
      AppLogger.debug('General', 'addMessage: $e');
    }
  }

  Future<List<ChatMessage>> loadChatHistory() async {
    await init();
    try {
      final snap = await _doc('chats').get();
      if (snap.exists) {
        final data = snap.data() as Map<String, dynamic>?;
        final msgs = data?['messages'] as List<dynamic>?;
        if (msgs != null) {
          return msgs
              .map((e) => Map<String, dynamic>.from(e as Map))
              .map(ChatMessage.fromJson)
              .toList();
        }
      }
    } catch (e) {
      AppLogger.debug('General', 'loadChatHistory: $e');
    }
    return [];
  }

  Future<void> clearChatHistory() async {
    await init();
    try {
      await _doc('chats').delete();
    } catch (e) {
      AppLogger.debug('General', 'clearChatHistory: $e');
    }
  }

  /// Delete specific messages by their IDs, then re-save remaining to cloud.
  Future<void> deleteMessages(
      List<ChatMessage> allMessages, Set<String> idsToDelete) async {
    await init();
    try {
      final remaining =
          allMessages.where((m) => !idsToDelete.contains(m.id)).toList();
      await saveChatHistory(remaining);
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
      final snap = await _doc('vault').get();
      if (snap.exists) {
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
      await _doc('vault').set({
        'pin': encrypted,
        'pin_updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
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
      final snap = await _doc('vault').get();
      if (snap.exists) {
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
      final snap = await _doc('vault').get();
      if (snap.exists) {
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

  static int _vaultQueue = 0; // 0 = idle, >0 = operations queued
  static Future<void> Function()? _nextVaultOp;

  Future<void> _enqueueVaultOp(Future<void> Function() op) async {
    // Chain operations so they never overlap
    final prev = _nextVaultOp;
    final completer = Completer<void>();
    _nextVaultOp = () async {
      if (prev != null) await prev();
      await op();
      completer.complete();
    };
    if (prev == null) {
      unawaited(_nextVaultOp!());
    }
    return completer.future;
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
        await _doc('vault').set({
          'notes': encrypted,
          'notes_updated_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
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
        await _doc('vault').set({
          'notes': encrypted,
          'notes_updated_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        await _logAuditEvent('secret_note_deleted',
            {'uid': FirebaseAuth.instance.currentUser?.uid, 'note_id': id});
      } catch (e) {
        AppLogger.debug('General', 'deleteSecretNote: $e');
      }
    });
  }

  Future<void> clearSecretNotes() async {
    await init();
    await _doc('vault').set({
      'notes': '',
      'notes_updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await _logAuditEvent('secret_notes_cleared',
        {'uid': FirebaseAuth.instance.currentUser?.uid});
  }

  // ─────────────────────────────────────────────────────────────────────────
  // USER PROFILE (persona, custom rules, waifu prompt)
  // ─────────────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> loadProfile() async {
    await init();
    try {
      final snap = await _doc('profiles').get();
      if (snap.exists && snap.data() != null) {
        return snap.data() as Map<String, dynamic>;
      }
    } catch (e) {
      AppLogger.debug('General', 'loadProfile: $e');
    }
    return {};
  }

  Future<void> savePersona(String persona) async {
    await init();
    await _doc('profiles').set({'persona': persona}, SetOptions(merge: true));
  }

  Future<void> saveCustomRules(String rules) async {
    await init();
    await _doc('profiles').set({'customRules': rules}, SetOptions(merge: true));
  }

  Future<void> saveWaifuPromptOverride(String prompt) async {
    await init();
    await _doc('profiles')
        .set({'promptOverride': prompt}, SetOptions(merge: true));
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
      await _doc('affection').set(payload, SetOptions(merge: true));
    } catch (e) {
      AppLogger.debug('General', 'saveAffection: $e');
    }
  }

  Future<Map<String, dynamic>> loadRelationshipProgression() async {
    await init();
    try {
      final snap = await _doc('affection').get();
      if (snap.exists && snap.data() != null) {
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
      await _doc('affection').set(payload, SetOptions(merge: true));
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
      final snap = await _doc('memory').get();
      if (snap.exists) {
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
      await _doc('memory').set({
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
      await _doc('memory').delete();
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
      final snap = await _doc('quests').get();
      if (snap.exists && snap.data() != null) {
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
      await _doc('quests').set({
        'dailyQuests': jsonEncode(quests),
        'lastQuestDate': dateStr,
      }, SetOptions(merge: true));
    } catch (e) {
      AppLogger.debug('General', 'saveDailyQuests: $e');
    }
  }

  Future<void> saveCustomQuests(List<Map<String, dynamic>> quests) async {
    await init();
    try {
      await _doc('quests').set({
        'customQuests': jsonEncode(quests),
      }, SetOptions(merge: true));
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
      final snap = await _doc('mood').get();
      if (snap.exists) {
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
      await _doc('mood').set({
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
      await _doc('mood').delete();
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
      final snap = await _doc('settings').get();
      if (snap.exists && snap.data() != null) {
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
      await _doc('settings').set({
        ...settings,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      AppLogger.debug('General', 'saveSettings: $e');
    }
  }

  Future<void> saveSetting(String key, dynamic value) async {
    await init();
    try {
      await _doc('settings').set({
        key: value,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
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
      final snap = await _doc('alarm').get();
      if (snap.exists && snap.data() != null) {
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
      await _doc('alarm').set({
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
      final snap = await _doc('scores').get();
      if (snap.exists && snap.data() != null) {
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
        await _doc('scores').set({
          game: score,
          '${game}_date': DateTime.now().toIso8601String(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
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
      final snap = await _doc('achievements').get();
      if (snap.exists) {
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
      await _doc('achievements').set({
        'badges': FieldValue.arrayUnion([badge]),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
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
      await _doc('profiles').set(map, SetOptions(merge: true));
    } catch (e) {
      AppLogger.debug('General', 'saveUserProfile: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // AUDIT LOGGING (Security & Compliance)
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _logAuditEvent(
      String event, Map<String, dynamic> details) async {
    await init();
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;

      await _db.collection('audit_logs').add({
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
          } catch (e) {
            AppLogger.debug('General', 'Error deleting $collection: $e');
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
