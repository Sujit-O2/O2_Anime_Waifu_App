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

  /// Fetches structured top headlines (title, source, real URL, publishedAt)
  /// from a free NewsAPI mirror (no key required). Returns an empty list on
  /// failure so callers can show a proper empty state.
  static Future<List<Map<String, dynamic>>> getTopHeadlinesData({
    int limit = 5,
  }) async {
    try {
      final uri = Uri.parse(
        'https://saurav.tech/NewsAPI/top-headlines/category/general/us.json',
      );
      final response = await secureHttpClient
          .get(uri)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final articles = (data['articles'] as List?) ?? const [];
        return articles
            .take(limit)
            .map<Map<String, dynamic>>(
              (a) => {
                'title': (a['title'] ?? '').toString(),
                'source': (a['source']?['name'] ?? 'News').toString(),
                'url': (a['url'] ?? '').toString(),
                'publishedAt': (a['publishedAt'] ?? '').toString(),
              },
            )
            .where((m) => (m['title'] as String).isNotEmpty)
            .toList();
      }
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[NewsService] getTopHeadlinesData failed: $e');
    }
    return [];
  }

  /// Fetches top headlines from a free mock NewsAPI endpoint (no key required).
  static Future<String?> getTopHeadlines() async {
    try {
      final uri = Uri.parse(
        'https://saurav.tech/NewsAPI/top-headlines/category/general/us.json',
      );
      final response = await secureHttpClient
          .get(uri)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final articles = data['articles'] as List;

        if (articles.isEmpty) return null;

        // Take top 5 news articles
        final top5 = articles
            .take(5)
            .map((a) {
              final title = a['title'] ?? 'No title';
              final source = a['source']?['name'] ?? 'Unknown';
              return '• $title ($source)';
            })
            .join('\n');

        return top5;
      }
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[NewsService] getTopHeadlines failed: $e');
    }
    return _fallbackHeadlines.join('\n');
  }
}
