import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';

class NewsService {
  static const List<String> _fallbackHeadlines = [
    '- Keep showing up for the people and projects that matter to you.',
    '- Protect your focus by finishing one meaningful task before chasing the next.',
    '- Small habits compound faster than dramatic one-day bursts.',
    '- Rest is part of good performance, not the opposite of it.',
    '- Reach out to one person today and make their day lighter.',
  ];

  static const String _endpoint =
      'https://api.rss2json.com/v1/api.json?rss_url=https%3A%2F%2Fnews.google.com%2Frss%3Fhl%3Den-US%26gl%3DUS%26ceid%3DUS%3Aen';

  /// Fetches structured top headlines (title, source, real URL, publishedAt)
  /// from Google News via rss2json (no key required). Returns an empty list
  /// on failure so callers can show a proper empty state.
  static Future<List<Map<String, dynamic>>> getTopHeadlinesData({
    int limit = 5,
  }) async {
    try {
      final uri = Uri.parse(_endpoint);
      final response = await secureHttpClient
          .get(uri)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is Map && data['status'] == 'ok') {
          final items = (data['items'] as List?) ?? const [];
          return items
              .whereType<Map<dynamic, dynamic>>()
              .take(limit)
              .map<Map<String, dynamic>>((a) {
            final m = Map<String, dynamic>.from(a);
            final title = (m['title'] ?? '').toString();
            // Google News titles often end with " - Source".
            String source = (m['author'] ?? '').toString();
            if (source.isEmpty && title.contains(' - ')) {
              source = title.substring(title.lastIndexOf(' - ') + 3).trim();
            }
            if (source.isEmpty) source = 'News';
            final cleanTitle = title.contains(' - ')
                ? title.substring(0, title.lastIndexOf(' - ')).trim()
                : title;
            return {
              'title': cleanTitle.isNotEmpty ? cleanTitle : title,
              'source': source,
              'url': (m['link'] ?? '').toString(),
              'publishedAt': (m['pubDate'] ?? '').toString(),
            };
          }).where((m) => (m['title'] as String).isNotEmpty).toList();
        }
      }
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[NewsService] getTopHeadlinesData failed: $e');
    }
    return [];
  }

  /// Fetches top headlines as a plain string.
  static Future<String?> getTopHeadlines() async {
    try {
      final data = await getTopHeadlinesData(limit: 5);
      if (data.isEmpty) return null;
      return data
          .map((m) => '• ${m['title']} (${m['source']})')
          .join('\n');
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[NewsService] getTopHeadlines failed: $e');
    }
    return _fallbackHeadlines.join('\n');
  }
}
