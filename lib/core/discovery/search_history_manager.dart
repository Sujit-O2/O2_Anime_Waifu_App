import 'package:flutter/foundation.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// DISC-004, DISC-005: Manages search query history and suggestion caches
/// respecting user-visible privacy controls.
class SearchHistoryManager {
  static final SearchHistoryManager instance = SearchHistoryManager();

  bool isHistoryEnabled;
  final List<String> _recentQueries = [];
  final Set<String> _cachedSuggestionTokens = {};
  final int maxHistoryItems;

  SearchHistoryManager({
    this.isHistoryEnabled = true,
    this.maxHistoryItems = 15,
  });

  List<String> get recentQueries => List.unmodifiable(_recentQueries);
  Set<String> get cachedSuggestionTokens => Set.unmodifiable(_cachedSuggestionTokens);

  /// Saves a search term if privacy history is enabled (DISC-004).
  void recordSearch(String query) {
    final clean = query.trim();
    if (!isHistoryEnabled || clean.isEmpty) return;

    _recentQueries.remove(clean);
    _recentQueries.insert(0, clean);

    if (_recentQueries.length > maxHistoryItems) {
      _recentQueries.removeLast();
    }

    // Tokenize query for fast suggestions
    for (final token in clean.split(RegExp(r'\s+'))) {
      if (token.length >= 2) {
        _cachedSuggestionTokens.add(token.toLowerCase());
      }
    }
  }

  /// Sets history preservation preference (DISC-004).
  void setHistoryEnabled(bool enabled) {
    isHistoryEnabled = enabled;
    if (!enabled) {
      clearHistory();
    }
    AppLogger.info('SearchHistory', 'Search history enabled: $enabled');
  }

  /// Clears recent searches and purged cached suggestions (DISC-005).
  void clearHistory() {
    _recentQueries.clear();
    _cachedSuggestionTokens.clear();
    AppLogger.info('SearchHistory', 'Search history and cached suggestion tokens cleared completely.');
  }

  /// Returns cached suggestions matching a prefix.
  List<String> getSuggestions(String prefix) {
    if (!isHistoryEnabled || prefix.trim().isEmpty) return const [];
    final lower = prefix.trim().toLowerCase();
    return _cachedSuggestionTokens
        .where((token) => token.startsWith(lower))
        .take(5)
        .toList();
  }

  @visibleForTesting
  void reset() {
    _recentQueries.clear();
    _cachedSuggestionTokens.clear();
    isHistoryEnabled = true;
  }
}
