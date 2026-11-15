import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:convert';
import 'package:anime_waifu/core/storage/data_storage_persistence_coordinator.dart';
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
      final envelope = DataStoragePersistenceCoordinator.instance
          .createCacheEnvelope(
            data: toSave.map((message) => message.toJson()).toList(),
          );
      final encoded = jsonEncode(envelope.toJson());
      // AO13: sealed envelope; AO14 enforced inside EncryptedStore (TTL+cap).
      await EncryptedStore.saveChatJson(encoded, personaId: personaId);
      // Best-effort removal of any legacy plaintext blob for this persona.
      try {
        await prefs.remove(_getKey(personaId));
      } catch (e) {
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
        } catch (e) {
          /* ignore */
        }
      }
      if (raw.isEmpty) return [];
      return decodeMessagesJson(raw, key: _getKey(personaId));
    } catch (e) {
      AppLogger.info('LocalCacheService', 'Failed to load messages: $e');
      return [];
    }
  }

  /// Restores both legacy list caches and integrity-enveloped caches.
  /// Invalid rows are skipped independently so one damaged entry does not
  /// hide the rest of a user's locally saved conversation.
  static List<ChatMessage> decodeMessagesJson(
    String raw, {
    String key = _baseCacheKey,
  }) {
    final coordinator = DataStoragePersistenceCoordinator.instance;
    dynamic decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (error, stack) {
      coordinator.recordFailure(
        StorageFailureType.deserializationError,
        key,
        error,
        stack,
      );
      return const [];
    }

    final List<dynamic> rows;
    if (decoded is List) {
      // Pre-envelope cache format; keep it readable for existing installs.
      rows = decoded;
    } else if (decoded is Map) {
      final safeRows = coordinator.readSafeCache<List<dynamic>>(
        key: key,
        rawJson: decoded,
        fallbackValue: const <dynamic>[],
      );
      rows = safeRows ?? const <dynamic>[];
    } else {
      coordinator.recordFailure(
        StorageFailureType.deserializationError,
        key,
        const FormatException('Expected a chat list or cache envelope'),
      );
      return const [];
    }

    final restored = <ChatMessage>[];
    for (final value in rows) {
      if (value is! Map) {
        coordinator.recordFailure(
          StorageFailureType.validationFailure,
          key,
          const FormatException(
            'Skipped a chat cache row that was not an object',
          ),
        );
        continue;
      }
      final row = Map<String, dynamic>.from(value);
      final validation = coordinator.validateJsonSchema(
        json: row,
        expectedFieldTypes: const {'role': String, 'content': String},
        requiredFields: const {'role', 'content'},
      );
      if (!validation.isValid) {
        coordinator.recordFailure(
          StorageFailureType.validationFailure,
          key,
          FormatException(validation.errors.join('; ')),
        );
        continue;
      }
      try {
        restored.add(ChatMessage.fromJson(row));
      } catch (error, stack) {
        coordinator.recordFailure(
          StorageFailureType.deserializationError,
          key,
          error,
          stack,
        );
      }
    }
    return restored;
  }

  /// Clear the local cache.
  static Future<void> clear({String? personaId}) async {
    final prefs = PrefsCache.instance;
    await prefs.remove(_getKey(personaId));
    await EncryptedStore.clearChatJson(personaId: personaId);
  }
}
