import 'dart:convert';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/services/prefs_cache.dart';

/// LocalCacheService caches the last 100 chat messages to SharedPreferences
/// so they can be restored if Firestore is unreachable.
class LocalCacheService {
  static const String _baseCacheKey = 'local_chat_cache_v1';
  static const int _maxMessages = 100;

  static String _getKey(String? personaId) => 
      personaId != null ? '${_baseCacheKey}_$personaId' : _baseCacheKey;

  /// Save messages to local device cache.
  static Future<void> saveMessages(List<ChatMessage> messages, {String? personaId}) async {
    try {
      final prefs = PrefsCache.instance;
      final toSave = messages.length > _maxMessages
          ? messages.sublist(messages.length - _maxMessages)
          : messages;
      final encoded = jsonEncode(toSave.map((m) => m.toJson()).toList());
      await prefs.setString(_getKey(personaId), encoded);
    } catch (e) {
      AppLogger.info('LocalCacheService', 'Failed to save messages: $e');
    }
  }

  /// Load messages from local device cache.
  static Future<List<ChatMessage>> loadMessages({String? personaId}) async {
    try {
      final prefs = PrefsCache.instance;
      final raw = prefs.getString(_getKey(personaId));
      if (raw == null || raw.isEmpty) return [];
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
  }
}


