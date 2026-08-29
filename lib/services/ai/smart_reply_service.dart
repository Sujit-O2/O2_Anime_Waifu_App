// TODO(#150) Duplicate SmartReplyService — this lightweight Groq-based
// static service (lib/services/ai/smart_reply_service.dart) overlaps with
// lib/services/ai_personalization/smart_reply_service.dart (context-aware,
// learned, singleton). Consolidate into single service; consider deprecating
// this file in favor of the ai_personalization variant or merging the Groq
// fallback into it. Barrel export candidate:
//   export 'package:anime_waifu/services/ai_personalization/smart_reply_service.dart';
import 'dart:convert';

import 'package:anime_waifu/utils/app_logger.dart';
import 'package:http/http.dart' as http;
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/core/constants.dart';

// TODO(#150) Duplicate SmartReplyService — see file header; prefer ai_personalization variant for learned replies
@Deprecated('Use SmartReplyService from package:anime_waifu/services/ai_personalization/smart_reply_service.dart or consolidate')
class SmartReplyService {
  static final _defaultUrl = ApiConfig.groqChatUrl;
  static final http.Client _client = CertificatePinningClient();

  static Future<List<String>> generateSmartReplies({
    required String lastMessageText,
    required String apiKey,
  }) async {
    final trimmedKey = apiKey.trim();
    if (trimmedKey.isEmpty) {
      return _getFallbackReplies(lastMessageText);
    }

    try {
      return await _generateWithAI(lastMessageText, trimmedKey);
    } catch (e) {
      AppLogger.warn('SmartReply', 'AI generation failed: $e');
      return _getFallbackReplies(lastMessageText);
    }
  }

  static List<String> _getFallbackReplies(String messageText) {
    final lowerText = messageText.toLowerCase();
    
    if (lowerText.contains('hello') || lowerText.contains('hi')) {
      return ["I'm fine, thanks!", 'How about you?', 'Nice to hear from you!'];
    }
    if (lowerText.contains('how') || lowerText.contains('doing')) {
      return ["What's on your mind?", 'Tell me more about that.', "I'm listening."];
    }
    if (lowerText.contains('great') || lowerText.contains('good') || lowerText.contains('nice')) {
      return ['That sounds great!', "I'd love to hear more.", 'Thanks for sharing.'];
    }
    return ['I understand.', 'That means a lot.', "You're amazing."];
  }

  static Future<List<String>> _generateWithAI(String text, String apiKey) async {
    try {
      final url = Uri.parse(_defaultUrl);
      final prompt =
          'Generate exactly 3 short, casual chat reply suggestions (each 8 words or less) for this message: "$text". '
          'Return only a JSON array of strings, no explanation. Example: ["Sure!", "Maybe later", "Sounds good"]';

      final response = await _client
          .post(
            url,
            headers: {
              'Authorization': 'Bearer $apiKey',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'model': 'openai/gpt-oss-120b',
              'messages': [
                {'role': 'user', 'content': prompt}
              ],
              'max_tokens': 120,
              'temperature': 0.7,
            }),
          )
          .timeout(const Duration(seconds: 12));

      if (response.statusCode != 200) {
        AppLogger.warn('SmartReply', 'API returned ${response.statusCode}');
        return _getFallbackReplies(text);
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final content =
          data['choices']?[0]?['message']?['content']?.toString() ?? '';

      final cleaned = content
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();

      final parsed = jsonDecode(cleaned);
      if (parsed is List && parsed.length >= 3) {
        return parsed.take(3).map((e) => e.toString()).toList();
      }

      return _getFallbackReplies(text);
    } on FormatException {
      return _getFallbackReplies(text);
    } catch (e) {
      return _getFallbackReplies(text);
    }
  }
}