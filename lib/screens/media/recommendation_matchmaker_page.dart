import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/anime_media/recommendation_engine.dart';

/// FEAT-MEDIA-003 — Companion Recommendation Matchmaker.
///
/// The user picks up to 10 favorite anime (AniList search, same GraphQL
/// pattern as `OpEdPlayerPage`), then [RecommendationEngine] aggregates
/// AniList recommendations across them, ranks by genre/tag similarity, and
/// each result carries a "why Zero Two likes it" companion comment.
/// Favorites are persisted locally via [PrefsCache].
class RecommendationMatchmakerPage extends StatefulWidget {
  const RecommendationMatchmakerPage({super.key});

  @override
  State<RecommendationMatchmakerPage> createState() =>
      _RecommendationMatchmakerPageState();
}

class _RecommendationMatchmakerPageState
    extends State<RecommendationMatchmakerPage> {
  static const int maxFavorites = 10;
  static const String _prefsKey = 'recommendation_matchmaker_favorites_v1';

  final RecommendationEngine _engine = RecommendationEngine();
  final TextEditingController _searchCtrl = TextEditingController();

  List<AnimeProfile> _favorites = const [];
  List<AnimeProfile> _searchResults = const [];
  List<RankedRecommendation> _recommendations = const [];
  bool _searching = false;
  bool _matching = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _loadFavorites() {
    final raw = PrefsCache.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        final parsed = decoded
            .whereType<Map<String, dynamic>>()
            .map(AnimeProfile.fromJson)
            .take(maxFavorites)
            .toList();
        setState(() => _favorites = parsed);
      }
    } catch (_) {
      // Corrupt cache — start fresh rather than crash the page.
    }
  }

  Future<void> _persistFavorites() async {
    await PrefsCache.setString(
      _prefsKey,
      jsonEncode(_favorites.map((f) => f.toJson()).toList()),
    );
  }

  Future<void> _search() async {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) return;
    setState(() {
      _searching = true;
      _error = null;
    });
    try {
      final results = await _engine.searchAnime(q);
      if (!mounted) return;
      setState(() {
        _searchResults = results;
        _searching = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _searching = false;
        _error = 'Search failed: $e';
      });
    }
  }

  void _toggleFavorite(AnimeProfile profile) {
    final isFavorite = _favorites.any((f) => f.id == profile.id);
    if (isFavorite) {
      setState(
        () => _favorites = _favorites.where((f) => f.id != profile.id).toList(),
      );
    } else {
      if (_favorites.length >= maxFavorites) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('10 favorites max — remove one to add another.'),
          ),
        );
        return;
      }
      setState(() => _favorites = [..._favorites, profile]);
    }
    _persistFavorites();
  }

  Future<void> _runMatchmaker() async {
    if (_favorites.isEmpty) return;
    setState(() {
      _matching = true;
      _error = null;
    });
    try {
      final recs = await _engine.recommendFor(_favorites);
      if (!mounted) return;
      setState(() {
        _recommendations = recs;
        _matching = false;
        if (recs.isEmpty) {
          _error = 'No recommendations came back — try different favorites.';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _matching = false;
        _error = 'Matchmaking failed: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Zero Two Matchmaker')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Pick up to 10 favorite anime. Zero Two will dig through AniList '
            'recommendations and rank what you should watch next.',
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Search anime',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => _search(),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _searching ? null : _search,
                child: _searching
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Search'),
              ),
            ],
          ),
          if (_error case final err?) ...[
            const SizedBox(height: 8),
            Text(err, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 12),
          Text(
            'Favorites (${_favorites.length}/$maxFavorites)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (_favorites.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Search above and tap a result to add it here.'),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final fav in _favorites)
                  Chip(
                    label: Text(fav.title),
                    deleteIcon: const Icon(Icons.close, size: 18),
                    onDeleted: () => _toggleFavorite(fav),
                  ),
              ],
            ),
          if (_searchResults.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Search results — tap to add',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            for (final result in _searchResults)
              ListTile(
                key: ValueKey('search-${result.id}'),
                title: Text(result.title),
                subtitle: Text(result.genres.join(', ')),
                trailing: Icon(
                  _favorites.any((f) => f.id == result.id)
                      ? Icons.check_circle
                      : Icons.add_circle_outline,
                ),
                onTap: () => _toggleFavorite(result),
              ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: (_favorites.isEmpty || _matching) ? null : _runMatchmaker,
            icon: _matching
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.favorite),
            label: const Text('Match me'),
          ),
          if (_recommendations.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Zero Two picked these for you',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            for (final rec in _recommendations)
              Card(
                key: ValueKey('rec-${rec.candidate.profile.id}'),
                child: ListTile(
                  title: Text(rec.candidate.profile.title),
                  subtitle: Text(
                    '${rec.commentary}\n'
                    'Match: ${(rec.score * 100).round()}% · '
                    '${rec.sharedGenres.join(', ')}',
                  ),
                  isThreeLine: true,
                ),
              ),
          ],
        ],
      ),
    );
  }
}
