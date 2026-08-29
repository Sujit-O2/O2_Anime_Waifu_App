/// A single indexed item for Life Search.
class LifeSearchItem {
  final String type; // photos|files|calendar|browser|notes|ltm
  final String title;
  final String snippet;
  final DateTime ts;
  final String uri;

  const LifeSearchItem({
    required this.type,
    required this.title,
    required this.snippet,
    required this.ts,
    required this.uri,
  });

  Map<String, dynamic> toMap() => {
        'type': type,
        'title': title,
        'snippet': snippet,
        'ts': ts.millisecondsSinceEpoch,
        'uri': uri,
      };

  factory LifeSearchItem.fromMap(Map<String, dynamic> m) => LifeSearchItem(
        type: (m['type'] as String?) ?? 'ltm',
        title: (m['title'] as String?) ?? '',
        snippet: (m['snippet'] as String?) ?? '',
        ts: DateTime.fromMillisecondsSinceEpoch((m['ts'] as num? ?? 0).toInt()),
        uri: (m['uri'] as String?) ?? '',
      );
}

/// Pure ranking used by Life Search (BM25-ish + recency decay).
/// Exposed as a top-level function so it can run in an isolate and be unit-tested.
double scoreItem(LifeSearchItem item, List<String> tokens, double nowMs) {
  if (tokens.isEmpty) return 0;
  final hay = '${item.title} ${item.snippet}'.toLowerCase();
  var hits = 0;
  for (final t in tokens) {
    if (t.isNotEmpty && hay.contains(t)) hits++;
  }
  if (hits == 0) return 0;
  final bm25 = hits / (hits + 1.5); // simple saturation
  final typeBoost = switch (item.type) {
    'photos' => 1.2,
    'calendar' => 1.1,
    'browser' => 1.0,
    _ => 0.9,
  };
  final days = (nowMs - item.ts.millisecondsSinceEpoch) / 86400000;
  final decay = days < 0 ? 1.0 : (days / 30).clamp(0.0, 3.0);
  final recency = (1 / (1 + decay)).clamp(0.0, 1.0);
  return bm25 * typeBoost * (0.5 + 0.5 * recency);
}

List<LifeSearchItem> rankItems(List<LifeSearchItem> all, String query) {
  final tokens = query
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((t) => t.isNotEmpty)
      .toList();
  if (tokens.isEmpty) return all;
  final nowMs = DateTime.now().millisecondsSinceEpoch.toDouble();
  final scored = all
      .map((i) => MapEntry(i, scoreItem(i, tokens, nowMs)))
      .where((e) => e.value > 0)
      .toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  return scored.map((e) => e.key).toList();
}
