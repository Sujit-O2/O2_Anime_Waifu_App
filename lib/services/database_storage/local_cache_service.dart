import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:convert';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/services/security/encrypted_store.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// LocalCacheService caches the last 100 chat messages to SharedPreferences
/// so they can be restored if Firestore is unreachable.
/// AO13/AO14: payloads are AES-256-GCM sealed via [EncryptedStore] (never
/// plaintext prefs) with TTL + count eviction.
class LocalCacheService {
  static const String _baseCacheKey = 'local_chat_cache_v1';
  static const int _maxMessages = 100;

  static String _getKey(String? personaId) =>
      personaId != null ? '${_baseCacheKey}_$personaId' : _baseCacheKey;

  /// Save messages to local device cache (AO13 encrypted, AO14 evicted).
  static Future<void> saveMessages(
    List<ChatMessage> messages, {
    String? personaId,
  }) async {
    try {
      final prefs = PrefsCache.instance;
      final toSave = messages.length > _maxMessages
          ? messages.sublist(messages.length - _maxMessages)
          : messages;
      final encoded = jsonEncode(toSave.map((m) => m.toJson()).toList());
      // AO13: sealed envelope; AO14 enforced inside EncryptedStore (TTL+cap).
      await EncryptedStore.saveChatJson(encoded, personaId: personaId);
      // Best-effort removal of any legacy plaintext blob for this persona.
      try {
        await prefs.remove(_getKey(personaId));
      } catch (_) {
        /* ignore */
      }
    } catch (e) {
      AppLogger.info('LocalCacheService', 'Failed to save messages: $e');
    }
  }

  /// Load messages from local device cache (AO13 decrypt, AO14 TTL).
  static Future<List<ChatMessage>> loadMessages({String? personaId}) async {
    try {
      // Prefer sealed cache; fall back to legacy plaintext once then migrate.
      final sealed = await EncryptedStore.loadChatJson(personaId: personaId);
      var raw = sealed;
      if (raw == null) {
        final prefs = PrefsCache.instance;
        final legacy = prefs.getString(_getKey(personaId));
        if (legacy == null || legacy.isEmpty) return [];
        raw = legacy;
        // Opportunistic AO28-style upgrade: re-seal then drop plaintext.
        try {
          await EncryptedStore.saveChatJson(legacy, personaId: personaId);
          await prefs.remove(_getKey(personaId));
        } catch (_) {
          /* ignore */
        }
      }
      if (raw.isEmpty) return [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((m) => ChatMessage.fromJson(m as Map<String, dynamic>))
          .toList();
    } catch (e) {
      AppLogger.info('LocalCacheService', 'Failed to load messages: $e');
      return [];
    }
  }

  /// Clear the local cache.
  static Future<void> clear({String? personaId}) async {
    final prefs = PrefsCache.instance;
    await prefs.remove(_getKey(personaId));
    await EncryptedStore.clearChatJson(personaId: personaId);
  }
}
