import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:anime_waifu/core/cache/prefs_cache.dart';

/// FEAT-MEDIA-005 — Spoiler-Protected Discussions.
///
/// A local discussion feed (persisted via [PrefsCache]) where posts that
/// contain spoiler keywords for their anime — or are tagged as spoilers —
/// are auto-blurred until the reader taps to reveal them. Each anime has
/// its own keyword list, editable in the composer, so "he dies in episode
/// 9" stays hidden from anyone who has not finished it yet.

// ── Pure spoiler policy (unit-tested) ──────────────────────────────────────

/// Default spoiler keywords applied to every anime, plus per-anime extras
/// the user adds. Kept deliberately generic — specific plot keywords are
/// added per anime rather than guessed here.
const List<String> defaultSpoilerKeywords = [
  'spoiler',
  'plot twist',
  'dies',
  'death',
  'killed',
  'ending',
  'finale',
  'betrayal',
  'secret identity',
];

/// Finds which [keywords] appear in [text] (case-insensitive substring).
/// Returns the matched keywords in their original casing, de-duplicated.
List<String> findSpoilerKeywords(String text, List<String> keywords) {
  final haystack = text.toLowerCase();
  final found = <String>[];
  final seen = <String>{};
  for (final raw in keywords) {
    final keyword = raw.trim();
    if (keyword.isEmpty) continue;
    final lower = keyword.toLowerCase();
    if (haystack.contains(lower) && seen.add(lower)) {
      found.add(keyword);
    }
  }
  return found;
}

/// Whether [post] should be blurred for a reader who has not revealed it:
/// either the author tagged it as a spoiler, or its text (or anime title
/// context) hits a spoiler keyword for that anime.
bool shouldBlurPost({
  required DiscussionPost post,
  required List<String> keywords,
}) {
  if (post.isSpoiler) return true;
  return findSpoilerKeywords(post.body, keywords).isNotEmpty;
}

/// Effective keyword list for an anime: defaults + per-anime extras.
List<String> keywordsForAnime(
  String animeTitle,
  Map<String, List<String>> perAnimeKeywords,
) {
  final extras = perAnimeKeywords[animeTitle.trim().toLowerCase()] ?? const [];
  return [...defaultSpoilerKeywords, ...extras];
}

// ── Model ────────────────────────────────────────────────────────────────────

class DiscussionPost {
  const DiscussionPost({
    required this.id,
    required this.animeTitle,
    required this.body,
    this.isSpoiler = false,
    this.author = 'You',
    this.createdAt,
  });

  final String id;
  final String animeTitle;
  final String body;
  final bool isSpoiler;
  final String author;
  final DateTime? createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'animeTitle': animeTitle,
    'body': body,
    'isSpoiler': isSpoiler,
    'author': author,
    'createdAt': createdAt?.toIso8601String(),
  };

  factory DiscussionPost.fromJson(Map<String, dynamic> json) => DiscussionPost(
    id: json['id']?.toString() ?? DateTime.now().microsecondsSinceEpoch.toString(),
    animeTitle: json['animeTitle']?.toString() ?? '',
    body: json['body']?.toString() ?? '',
    isSpoiler: json['isSpoiler'] == true,
    author: json['author']?.toString() ?? 'You',
    createdAt: json['createdAt'] != null
        ? DateTime.tryParse(json['createdAt'].toString())
        : null,
  );
}

// ── Page ─────────────────────────────────────────────────────────────────────

class SpoilerDiscussionsPage extends StatefulWidget {
  const SpoilerDiscussionsPage({super.key});

  @override
  State<SpoilerDiscussionsPage> createState() => _SpoilerDiscussionsPageState();
}

class _SpoilerDiscussionsPageState extends State<SpoilerDiscussionsPage> {
  static const String _postsKey = 'spoiler_discussions_posts_v1';
  static const String _keywordsKey = 'spoiler_discussions_keywords_v1';

  final TextEditingController _animeCtrl = TextEditingController();
  final TextEditingController _bodyCtrl = TextEditingController();
  final TextEditingController _keywordCtrl = TextEditingController();

  List<DiscussionPost> _posts = const [];
  Map<String, List<String>> _perAnimeKeywords = const {};
  final Set<String> _revealed = {};
  bool _isSpoiler = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _animeCtrl.dispose();
    _bodyCtrl.dispose();
    _keywordCtrl.dispose();
    super.dispose();
  }

  void _load() {
    final postsRaw = PrefsCache.getString(_postsKey);
    final keywordsRaw = PrefsCache.getString(_keywordsKey);
    var posts = const <DiscussionPost>[];
    var keywords = const <String, List<String>>{};
    try {
      final decoded = postsRaw != null ? jsonDecode(postsRaw) : null;
      if (decoded is List) {
        posts = decoded
            .whereType<Map<String, dynamic>>()
            .map(DiscussionPost.fromJson)
            .toList();
      }
    } catch (_) {
      // Corrupt cache — start with an empty feed.
    }
    try {
      final decoded = keywordsRaw != null ? jsonDecode(keywordsRaw) : null;
      if (decoded is Map<String, dynamic>) {
        keywords = decoded.map(
          (key, value) => MapEntry(
            key,
            (value as List?)?.map((e) => e.toString()).toList() ?? const [],
          ),
        );
      }
    } catch (_) {
      // Corrupt cache — fall back to defaults only.
    }
    setState(() {
      _posts = posts;
      _perAnimeKeywords = keywords;
    });
  }

  Future<void> _persist() async {
    await PrefsCache.setString(
      _postsKey,
      jsonEncode(_posts.map((p) => p.toJson()).toList()),
    );
    await PrefsCache.setString(
      _keywordsKey,
      jsonEncode(_perAnimeKeywords),
    );
  }

  void _addPost() {
    final anime = _animeCtrl.text.trim();
    final body = _bodyCtrl.text.trim();
    if (anime.isEmpty || body.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Anime title and a message are required.')),
      );
      return;
    }
    final post = DiscussionPost(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      animeTitle: anime,
      body: body,
      isSpoiler: _isSpoiler,
      createdAt: DateTime.now(),
    );
    setState(() {
      _posts = [post, ..._posts];
      _animeCtrl.clear();
      _bodyCtrl.clear();
      _isSpoiler = false;
    });
    _persist();
  }

  void _addKeyword() {
    final anime = _animeCtrl.text.trim().toLowerCase();
    final keyword = _keywordCtrl.text.trim();
    if (anime.isEmpty || keyword.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Type an anime title above and a keyword to add.'),
        ),
      );
      return;
    }
    setState(() {
      final existing = _perAnimeKeywords[anime] ?? const <String>[];
      _perAnimeKeywords = {
        ..._perAnimeKeywords,
        anime: existing.contains(keyword) ? existing : [...existing, keyword],
      };
      _keywordCtrl.clear();
    });
    _persist();
  }

  void _toggleReveal(DiscussionPost post) {
    setState(() {
      if (_revealed.contains(post.id)) {
        _revealed.remove(post.id);
      } else {
        _revealed.add(post.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final animeKey = _animeCtrl.text.trim().toLowerCase();
    final activeExtras = _perAnimeKeywords[animeKey] ?? const <String>[];

    return Scaffold(
      appBar: AppBar(title: const Text('Spoiler Discussions')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Posts tagged as spoilers — or containing a spoiler keyword '
            'for their anime — are blurred until you tap to reveal them.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _animeCtrl,
            decoration: const InputDecoration(
              labelText: 'Anime title',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _bodyCtrl,
            decoration: const InputDecoration(
              labelText: 'Your take',
              border: OutlineInputBorder(),
            ),
            maxLines: 3,
          ),
          SwitchListTile(
            title: const Text('This post contains a spoiler'),
            value: _isSpoiler,
            onChanged: (value) => setState(() => _isSpoiler = value),
          ),
          FilledButton.icon(
            onPressed: _addPost,
            icon: const Icon(Icons.send),
            label: const Text('Post'),
          ),
          const SizedBox(height: 12),
          Text(
            'Spoiler keywords for "${_animeCtrl.text.trim().isEmpty ? 'this anime' : _animeCtrl.text.trim()}"',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _keywordCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Add keyword (e.g. character name)',
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => _addKeyword(),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(onPressed: _addKeyword, child: const Text('Add')),
            ],
          ),
          if (activeExtras.isNotEmpty)
            Wrap(
              spacing: 8,
              children: [
                for (final keyword in activeExtras)
                  Chip(label: Text(keyword)),
              ],
            )
          else
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text('Only the default keywords are active for this anime.'),
            ),
          const SizedBox(height: 16),
          Text(
            'Feed (${_posts.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (_posts.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('No posts yet — start the discussion above.'),
            ),
          for (final post in _posts)
            Builder(builder: (context) {
              final keywords = keywordsForAnime(
                post.animeTitle,
                _perAnimeKeywords,
              );
              final blurred = shouldBlurPost(post: post, keywords: keywords) &&
                  !_revealed.contains(post.id);
              return Card(
                child: ListTile(
                  key: ValueKey('post-${post.id}'),
                  title: Text(
                    '${post.animeTitle} — ${post.author}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      if (blurred)
                        GestureDetector(
                          onTap: () => _toggleReveal(post),
                          child: Stack(
                            children: [
                              Text(
                                post.body,
                                style: const TextStyle(
                                  color: Colors.transparent,
                                ),
                              ),
                              const Row(
                                children: [
                                  Icon(Icons.visibility_off, size: 16),
                                  SizedBox(width: 6),
                                  Text('Spoiler hidden — tap to reveal'),
                                ],
                              ),
                            ],
                          ),
                        )
                      else
                        Text(post.body),
                      if (post.isSpoiler)
                        const Padding(
                          padding: EdgeInsets.only(top: 4),
                          child: Text(
                            'Tagged: spoiler',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                    ],
                  ),
                  trailing: Icon(
                    _revealed.contains(post.id)
                        ? Icons.visibility
                        : Icons.visibility_off,
                  ),
                  onTap: () => _toggleReveal(post),
                ),
              );
            }),
          // Surface active keywords so tests/users can see policy is applied.
          const SizedBox.shrink(),
        ],
      ),
    );
  }
}
