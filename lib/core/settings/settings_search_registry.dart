import 'package:flutter/material.dart';

@immutable
class SettingsSearchEntry {
  const SettingsSearchEntry({
    required this.section,
    required this.title,
    required this.description,
    required this.keywords,
    required this.icon,
    this.route,
    this.sectionAnchor,
  }) : assert(
          route != null || sectionAnchor != null,
          'A settings search entry needs a route or a section anchor',
        );

  final String section;
  final String title;
  final String description;
  final List<String> keywords;
  final IconData icon;
  final String? route;
  final String? sectionAnchor;

  bool get opensSection => sectionAnchor != null;

  String get subtitle => sectionAnchor == null ? section : 'In $section';
}

@immutable
class SettingsSearchResult {
  const SettingsSearchResult(this.entry, this.score);

  final SettingsSearchEntry entry;
  final int score;
}

class SettingsSearchRegistry {
  SettingsSearchRegistry(Iterable<SettingsSearchEntry> entries)
      : _entries = List<SettingsSearchEntry>.unmodifiable(entries);

  final List<SettingsSearchEntry> _entries;

  List<SettingsSearchEntry> get entries => _entries;

  List<SettingsSearchResult> search(String input) {
    final query = input.trim().toLowerCase();
    if (query.isEmpty) return const <SettingsSearchResult>[];

    final tokens = query.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    final results = <SettingsSearchResult>[];

    for (final entry in _entries) {
      var total = 0;
      var matchedAll = true;
      for (final token in tokens) {
        final score = _scoreToken(entry, token);
        if (score == 0) {
          matchedAll = false;
          break;
        }
        total += score;
      }
      if (matchedAll) results.add(SettingsSearchResult(entry, total));
    }

    results.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      return a.entry.title.toLowerCase().compareTo(b.entry.title.toLowerCase());
    });
    return results;
  }

  int _scoreToken(SettingsSearchEntry entry, String token) {
    final title = entry.title.toLowerCase();
    final description = entry.description.toLowerCase();
    final section = entry.section.toLowerCase();

    if (title == token) return 8;
    if (entry.keywords.any((k) => k.toLowerCase() == token)) return 6;
    if (title.startsWith(token)) return 5;
    if (entry.keywords.any((k) => k.toLowerCase().startsWith(token))) return 4;
    if (title.contains(token)) return 3;
    if (section.contains(token)) return 2;
    if (description.contains(token)) return 2;
    return 0;
  }
}
