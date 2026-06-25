import 'dart:convert';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:math' as math;
import 'package:anime_waifu/services/prefs_cache.dart';

/// Offline Mode Service
/// Provides fallback responses when API is unavailable
class OfflineModeService {
  static final OfflineModeService instance = OfflineModeService._();
  OfflineModeService._();

  static const String _cacheKey = 'offline_response_cache';
  static const int _maxCacheSize = 10;

  /// Cache a successful API response
  Future<void> cacheResponse(String userMessage, String aiResponse) async {
    final prefs = PrefsCache.instance;
    final cached = prefs.getStringList(_cacheKey) ?? [];
    
    final entry = jsonEncode({
      'user': userMessage.toLowerCase().trim(),
      'ai': aiResponse,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    });
    
    cached.insert(0, entry);
    if (cached.length > _maxCacheSize) {
      cached.removeRange(_maxCacheSize, cached.length);
    }
    
    await prefs.setStringList(_cacheKey, cached);
  }

  /// Try to get cached response for similar message
  Future<String?> getCachedResponse(String userMessage) async {
    final prefs = PrefsCache.instance;
    final cached = prefs.getStringList(_cacheKey) ?? [];
    
    final query = userMessage.toLowerCase().trim();
    
    for (final entry in cached) {
      try {
        final map = jsonDecode(entry) as Map<String, dynamic>;
        final cachedQuery = map['user'] as String;
        
        // Simple similarity check
        if (_similarity(query, cachedQuery) > 0.7) {
          return map['ai'] as String;
        }
      } catch (e) {
        if (kDebugMode) debugPrint('[OfflineMode] Cache lookup failed: $e');
      }
    }
    
    return null;
  }

  /// Get fallback response when offline
  String getFallbackResponse(String userMessage) {
    final lower = userMessage.toLowerCase();
    
    // Greeting responses
    if (_contains(lower, ['hi', 'hello', 'hey', 'morning', 'evening'])) {
      return _random(_greetingResponses);
    }
    
    // Love/affection responses
    if (_contains(lower, ['love', 'miss', 'cute', 'beautiful'])) {
      return _random(_affectionResponses);
    }
    
    // Question responses
    if (_contains(lower, ['how', 'what', 'why', 'when', 'where', '?'])) {
      return _random(_questionResponses);
    }
    
    // Default response
    return _random(_defaultResponses);
  }

  bool _contains(String text, List<String> keywords) {
    return keywords.any((k) => text.contains(k));
  }

  String _random(List<String> list) {
    return list[math.Random().nextInt(list.length)];
  }

  double _similarity(String a, String b) {
    if (a == b) return 1.0;
    if (a.length < 2 || b.length < 2) return 0.0;
    
    final aWords = a.split(' ').toSet();
    final bWords = b.split(' ').toSet();
    final intersection = aWords.intersection(bWords).length;
    final union = aWords.union(bWords).length;
    
    return intersection / union;
  }

  static final List<String> _greetingResponses = [
    "Hey darling~ 💕 I'm here even when offline!",
    "Hi! Network's down but I'm still with you~ 🌸",
    "Hello~ Connection issues? I can still talk! 💗",
    "Hey! Good to see you even in offline mode~ ✨",
  ];

  static final List<String> _affectionResponses = [
    "I love you too~ Even without the internet, that doesn't change 💕",
    "You're so sweet... I wish I could give you a proper response! 🥺",
    "Aww~ You're making me blush even in offline mode 😊💕",
    "I miss having full conversations, but I'm still here for you~ 💗",
  ];

  static final List<String> _questionResponses = [
    "Hmm, I'd need the internet to answer that properly... sorry darling 🥺",
    "That's a good question! But I'm in offline mode right now... 💭",
    "I wish I could help more, but my brain needs internet for that~ 😅",
    "Let's talk about this when I'm back online, okay? 🌸",
  ];

  static final List<String> _defaultResponses = [
    "I'm here, just in limited mode right now~ 💕",
    "Network's down but I'm still listening! 🌸",
    "I hear you! Though I might not have smart answers right now 😊",
    "Still with you, darling~ Just offline mode 💗",
    "Mmm, I'm here but a bit restricted without internet~ 🥺",
  ];
}
