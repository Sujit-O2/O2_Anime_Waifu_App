import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Supported search scopes (DISC-001).
enum SearchScope {
  all,
  characters,
  chat,
  routines,
  memories,
  settings,
}

/// An individual search result with rich metadata (DISC-008, DISC-009).
class AppSearchResult {
  final String id;
  final SearchScope scope;
  final String title;
  final String snippet;
  final String deepLink;
  final bool isFavorite;
  final DateTime? lastAccessed;
  final bool isPrivate;
  final double score;

  const AppSearchResult({
    required this.id,
    required this.scope,
    required this.title,
    required this.snippet,
    required this.deepLink,
    this.isFavorite = false,
    this.lastAccessed,
    this.isPrivate = false,
    this.score = 0.0,
  });

  /// Accessible description of the search result for screen readers (DISC-008).
  String get accessibilityDescription {
    final fav = isFavorite ? ', marked as favorite' : '';
    final scopeLabel = scope.name;
    return '$scopeLabel result: $title. $snippet$fav';
  }
}

/// Recovery advice when no results match the user's query (DISC-003).
class SearchRecoverySuggestion {
  final String query;
  final List<String> didYouMean;
  final List<SearchScope> suggestedScopes;
  final List<String> popularKeywords;

  const SearchRecoverySuggestion({
    required this.query,
    this.didYouMean = const [],
    this.suggestedScopes = const [],
    this.popularKeywords = const [],
  });
}

/// DISC-001, DISC-002, DISC-003, DISC-007, DISC-008, DISC-009, DISC-012, DISC-014:
/// Unified search coordinator managing scoping, stability, stale response dropping,
/// multi-tier ranking, and privacy filters.
class AppSearchCoordinator {
  int _latestQuerySequence = 0;
  List<AppSearchResult> _lastStableResults = [];
  String _lastCommittedQuery = '';

  List<AppSearchResult> get stableResults => List.unmodifiable(_lastStableResults);
  String get lastCommittedQuery => _lastCommittedQuery;

  /// Executes search with out-of-order drop and scope filtering (DISC-001, DISC-007).
  Future<List<AppSearchResult>> executeSearch({
    required String query,
    required List<AppSearchResult> searchCorpus,
    SearchScope scope = SearchScope.all,
    bool includePrivateChat = false, // DISC-012: Off by default
  }) async {
    final currentSeq = ++_latestQuerySequence;
    final cleanQuery = query.trim().toLowerCase();

    if (cleanQuery.isEmpty) {
      _lastStableResults = [];
      _lastCommittedQuery = '';
      return [];
    }

    // Small async yield to simulate index lookup
    await Future<void>.delayed(const Duration(milliseconds: 5));

    // Stale check (DISC-007): If a newer query was issued while this was running, drop result
    if (currentSeq != _latestQuerySequence) {
      AppLogger.info('AppSearch', 'Dropped stale search result for sequence $currentSeq (latest is $_latestQuerySequence)');
      return _lastStableResults;
    }

    final scored = <AppSearchResult>[];

    for (final item in searchCorpus) {
      // 1. Scope filter (DISC-001)
      if (scope != SearchScope.all && item.scope != scope) {
        continue;
      }

      // 2. Private content filter (DISC-012)
      if (item.isPrivate && !includePrivateChat) {
        continue;
      }

      final titleLower = item.title.toLowerCase();
      final snippetLower = item.snippet.toLowerCase();

      if (titleLower.contains(cleanQuery) || snippetLower.contains(cleanQuery)) {
        final score = _calculateRankingScore(
          query: cleanQuery,
          title: titleLower,
          snippet: snippetLower,
          isFavorite: item.isFavorite,
          lastAccessed: item.lastAccessed,
        );

        scored.add(AppSearchResult(
          id: item.id,
          scope: item.scope,
          title: item.title,
          snippet: item.snippet,
          deepLink: item.deepLink,
          isFavorite: item.isFavorite,
          lastAccessed: item.lastAccessed,
          isPrivate: item.isPrivate,
          score: score,
        ));
      }
    }

    // Sort descending by score (DISC-009)
    scored.sort((a, b) => b.score.compareTo(a.score));

    // DISC-002: Commit stable snapshot
    _lastStableResults = scored;
    _lastCommittedQuery = query;

    return scored;
  }

  /// Multi-tier ranking: exact matches > favorites > recency > snippet match (DISC-009).
  double _calculateRankingScore({
    required String query,
    required String title,
    required String snippet,
    required bool isFavorite,
    required DateTime? lastAccessed,
  }) {
    double score = 0.0;

    // Exact title match
    if (title == query) {
      score += 1.0;
    } else if (title.startsWith(query)) {
      score += 0.8;
    } else if (title.contains(query)) {
      score += 0.6;
    } else if (snippet.contains(query)) {
      score += 0.4;
    }

    // Favorites boost (DISC-009)
    if (isFavorite) {
      score += 0.2;
    }

    // Recency boost within past 7 days (DISC-009)
    if (lastAccessed != null) {
      final daysAgo = DateTime.now().difference(lastAccessed).inDays;
      if (daysAgo < 7) {
        score += 0.1 * (1.0 - (daysAgo / 7.0));
      }
    }

    return score;
  }

  /// Suggests recovery options when search query produces 0 results (DISC-003).
  SearchRecoverySuggestion generateRecoverySuggestion({
    required String query,
    required List<String> knownKeywords,
  }) {
    final suggestions = <String>[];

    for (final kw in knownKeywords) {
      if (levenshteinDistance(query, kw) <= 2) {
        suggestions.add(kw);
      }
    }

    return SearchRecoverySuggestion(
      query: query,
      didYouMean: suggestions.take(3).toList(),
      suggestedScopes: const [SearchScope.characters, SearchScope.routines, SearchScope.settings],
      popularKeywords: const ['Zero Two', 'Morning routine', 'Voice settings', 'Affection'],
    );
  }

  static int levenshteinDistance(String a, String b) {
    final s1 = a.toLowerCase().replaceAll(' ', '');
    final s2 = b.toLowerCase().replaceAll(' ', '');
    if (s1 == s2) return 0;
    if (s1.isEmpty) return s2.length;
    if (s2.isEmpty) return s1.length;

    List<int> v0 = List<int>.generate(s2.length + 1, (i) => i);
    List<int> v1 = List<int>.filled(s2.length + 1, 0);

    for (int i = 0; i < s1.length; i++) {
      v1[0] = i + 1;
      for (int j = 0; j < s2.length; j++) {
        final cost = (s1[i] == s2[j]) ? 0 : 1;
        v1[j + 1] = [
          v1[j] + 1,
          v0[j + 1] + 1,
          v0[j] + cost,
        ].reduce((min, val) => val < min ? val : min);
      }
      for (int j = 0; j < v0.length; j++) {
        v0[j] = v1[j];
      }
    }
    return v1[s2.length];
  }

  @visibleForTesting
  void reset() {
    _latestQuerySequence = 0;
    _lastStableResults = [];
    _lastCommittedQuery = '';
  }
}
