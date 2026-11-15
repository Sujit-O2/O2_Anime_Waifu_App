import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:convert';
import 'dart:math' as math;
import 'package:anime_waifu/services/security/encrypted_store.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// RagEmbeddingService — True Vector Embedding RAG for AI Chat
///
/// Pipeline:
///   1. INGEST: User/assistant messages → OpenAI text-embedding-3-small → vector
///   2. STORE:  Vectors saved locally as JSON in SharedPreferences
///   3. SEARCH: On each query → embed query → cosine similarity → top-K results
///   4. INJECT: Format top-K chunks into a context block for the AI system prompt
///
/// OPTIMIZED for minimal API usage:
///   • Single API call per message (reuses query embedding for storage)
///   • 30-second cooldown between RAG calls (skips if too frequent)
///   • Skips messages under 15 chars
///   • Caches embeddings in memory to avoid re-embedding
///   • Only embeds every 3rd assistant message (user messages always embedded)
///
/// Uses the same API key the user configured for their AI model.
/// Falls back gracefully if API is unreachable.
/// ─────────────────────────────────────────────────────────────────────────────
class RagEmbeddingService {
  static final RagEmbeddingService instance = RagEmbeddingService._();
  RagEmbeddingService._();

  static const String _storageKey = 'rag_vector_store_v1';
  static const int _maxStoredChunks = 200;
  static const int _topK = 5;
  static const int _embeddingDimensions = 384;
  static const double _minSimilarity = 0.18;
  static const int _cooldownSeconds =
      300; // Min seconds between RAG calls (PERF-007: 5-min)
  static const int _minTextLength =
      50; // Skip tiny messages (PERF-007: only embed >50 chars)

  // In-memory cache
  List<RagChunk>? _cache;
  DateTime? _lastRagCall;
  int _assistantMsgCount = 0; // Counter to skip some assistant messages

  // ── MAIN ENTRY: Search + Ingest in ONE API call ────────────────────────────
  /// Replaces separate search() + ingestMessage() to use only 1 embedding call.
  /// Call this from _refreshPhase2Extras().
  Future<String> buildRagContextBlock(String currentMessage) async {
    // Skip if message too short
    if (currentMessage.trim().length < _minTextLength) return '';

    // Cooldown: skip if last call was too recent
    final lastCall = _lastRagCall;
    if (lastCall != null) {
      final elapsed = DateTime.now().difference(lastCall).inSeconds;
      if (elapsed < _cooldownSeconds) {
        AppLogger.debug(
          'General',
          'RAG: skipping (cooldown ${_cooldownSeconds - elapsed}s remaining)',
        );
        return '';
      }
    }

    try {
      final queryEmbedding = _embed(currentMessage);

      _lastRagCall = DateTime.now();

      // ── SEARCH: cosine similarity against stored vectors ───────────────
      final store = await _loadStore();
      final results = <RagResult>[];

      for (final chunk in store) {
        if (chunk.embedding.isEmpty) continue;
        final sim = _cosineSimilarity(queryEmbedding, chunk.embedding);
        if (sim >= _minSimilarity) {
          results.add(RagResult(chunk: chunk, similarity: sim));
        }
      }

      results.sort((a, b) => b.similarity.compareTo(a.similarity));
      final topResults = results.take(_topK).toList();

      // ── REUSE EMBEDDING FOR INGEST (no extra API call!) ────────────────
      final chunk = RagChunk(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        text: currentMessage.length > 300
            ? currentMessage.substring(0, 300)
            : currentMessage,
        source: 'user',
        embedding: queryEmbedding,
        timestamp: DateTime.now(),
      );

      store.add(chunk);
      if (store.length > _maxStoredChunks) {
        store.removeRange(0, store.length - _maxStoredChunks);
      }
      await _saveStore(store);
      _cache = store;

      // ── FORMAT RESULTS ─────────────────────────────────────────────────
      if (topResults.isEmpty) return '';

      final buf = StringBuffer(
        '\n// [RAG Memory Retrieval — locally matched past conversations]:\n',
      );
      for (final r in topResults) {
        final age = DateTime.now().difference(r.chunk.timestamp);
        final ageStr = age.inDays == 0
            ? 'today'
            : age.inDays == 1
            ? 'yesterday'
            : '${age.inDays}d ago';
        final simPct = (r.similarity * 100).toStringAsFixed(0);
        buf.writeln(
          '  [${r.chunk.source}, $ageStr, $simPct% match]: "${r.chunk.text}"',
        );
      }
      buf.writeln();
      return buf.toString();
    } catch (e) {
      AppLogger.debug('General', 'RAG context build failed: $e');
      return '';
    }
  }

  // ── INGEST ASSISTANT RESPONSE (only every 3rd to save API calls) ────────────
  /// Call after receiving AI response. Only embeds every 3rd assistant message.
  Future<void> ingestAssistantMessage(String text) async {
    if (text.trim().length < _minTextLength) return;

    _assistantMsgCount++;
    if (_assistantMsgCount % 3 != 0) return; // Skip 2 out of 3

    try {
      final embedding = _embed(text);

      final store = await _loadStore();
      store.add(
        RagChunk(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          text: text.length > 300 ? text.substring(0, 300) : text,
          source: 'assistant',
          embedding: embedding,
          timestamp: DateTime.now(),
        ),
      );

      if (store.length > _maxStoredChunks) {
        store.removeRange(0, store.length - _maxStoredChunks);
      }
      await _saveStore(store);
      _cache = store;
    } catch (e) {
      AppLogger.debug('General', 'RAG assistant ingest failed: $e');
    }
  }

  /// Bulk ingest (e.g., memories on first run). Rate limited internally.
  Future<void> ingestBulk(List<String> texts, String source) async {
    for (final text in texts) {
      if (text.trim().length < _minTextLength) continue;
      try {
        final store = await _loadStore();
        final textHash = text.hashCode.toString();
        if (store.any((c) => c.id == textHash)) continue;

        final embedding = _embed(text);

        store.add(
          RagChunk(
            id: textHash,
            text: text.length > 300 ? text.substring(0, 300) : text,
            source: source,
            embedding: embedding,
            timestamp: DateTime.now(),
          ),
        );

        if (store.length > _maxStoredChunks) {
          store.removeRange(0, store.length - _maxStoredChunks);
        }
        await _saveStore(store);
        _cache = store;

        await Future.delayed(const Duration(milliseconds: 300));
      } catch (e) {
        AppLogger.debug('General', 'RAG bulk ingest error: $e');
      }
    }
  }

  List<double> _embed(String text) {
    final vector = List<double>.filled(_embeddingDimensions, 0);
    final tokens = <List<int>>[];
    for (final rawToken in text.toLowerCase().split(RegExp(r'\s+'))) {
      final runes = rawToken.runes.where(_isWordRune).toList();
      if (runes.isEmpty) continue;
      tokens.add(runes);
      _addFeature(vector, runes, 1.5);
      for (var size = 2; size <= 3; size++) {
        if (runes.length < size) continue;
        for (var start = 0; start <= runes.length - size; start++) {
          _addFeature(vector, runes.sublist(start, start + size), 1);
        }
      }
    }
    for (var i = 1; i < tokens.length; i++) {
      _addFeature(vector, [...tokens[i - 1], 32, ...tokens[i]], 0.5);
    }
    return vector;
  }

  bool _isWordRune(int rune) {
    if ((rune >= 48 && rune <= 57) ||
        (rune >= 65 && rune <= 90) ||
        (rune >= 97 && rune <= 122)) {
      return true;
    }
    return (rune >= 0x00c0 && rune <= 0x02ff) ||
        (rune >= 0x0300 && rune <= 0x052f) ||
        (rune >= 0x0590 && rune <= 0x08ff) ||
        (rune >= 0x0900 && rune <= 0x0dff) ||
        (rune >= 0x0e00 && rune <= 0x0eff) ||
        (rune >= 0x3040 && rune <= 0x30ff) ||
        (rune >= 0x3400 && rune <= 0x9fff) ||
        (rune >= 0xac00 && rune <= 0xd7af);
  }

  void _addFeature(List<double> vector, List<int> runes, double weight) {
    var hash = 0x811c9dc5;
    for (final rune in runes) {
      hash = ((hash ^ rune) * 0x01000193) & 0xffffffff;
    }
    final index = hash % _embeddingDimensions;
    vector[index] += (hash & 0x80000000) == 0 ? weight : -weight;
  }

  // ── COSINE SIMILARITY ──────────────────────────────────────────────────────
  double _cosineSimilarity(List<double> a, List<double> b) {
    if (a.length != b.length || a.isEmpty) return 0.0;
    double dot = 0, magA = 0, magB = 0;
    for (int i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
      magA += a[i] * a[i];
      magB += b[i] * b[i];
    }
    final magnitude = math.sqrt(magA) * math.sqrt(magB);
    return magnitude > 0 ? dot / magnitude : 0.0;
  }

  /// Evaluates cosine similarity between two embedding vectors.
  double computeSimilarity(List<double> a, List<double> b) =>
      _cosineSimilarity(a, b);

  /// Generates a deterministic 384-dimensional character n-gram feature hashing vector.
  List<double> computeEmbedding(String text) => _embed(text);

  /// Search the vector store directly with top-K cosine ranking.
  Future<List<RagResult>> search(
    String query, {
    int topK = _topK,
    double minSimilarity = _minSimilarity,
  }) async {
    final queryEmbedding = _embed(query);
    final store = await _loadStore();
    final results = <RagResult>[];

    for (final chunk in store) {
      if (chunk.embedding.isEmpty) continue;
      final sim = _cosineSimilarity(queryEmbedding, chunk.embedding);
      if (sim >= minSimilarity) {
        results.add(RagResult(chunk: chunk, similarity: sim));
      }
    }

    results.sort((a, b) => b.similarity.compareTo(a.similarity));
    return results.take(topK).toList();
  }

  /// Resets cooldown (used in tests or manual forced refresh).
  void resetCooldown() {
    _lastRagCall = null;
  }

  // ── LOCAL STORAGE (Encrypted at rest with fallback) ─────────────────────────
  Future<List<RagChunk>> _loadStore() async {
    final cached = _cache;
    if (cached != null) return cached;
    try {
      final prefs = PrefsCache.instance;
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return [];

      String decodedJson = raw;
      try {
        final unsealed = await EncryptedStore.open(raw);
        if (unsealed != null && unsealed.isNotEmpty) {
          decodedJson = unsealed;
        }
      } catch (_) {
        // Fall back to raw string (unencrypted legacy or test environment)
      }

      final list = jsonDecode(decodedJson) as List;
      final loaded = list
          .map((j) => RagChunk.fromJson(j as Map<String, dynamic>))
          .map(
            (chunk) => chunk.embedding.length == _embeddingDimensions
                ? chunk
                : RagChunk(
                    id: chunk.id,
                    text: chunk.text,
                    source: chunk.source,
                    embedding: _embed(chunk.text),
                    timestamp: chunk.timestamp,
                  ),
          )
          .toList();
      _cache = loaded;
      return loaded;
    } catch (e) {
      AppLogger.debug('General', 'RAG store load failed: $e');
      return [];
    }
  }

  Future<void> _saveStore(List<RagChunk> store) async {
    try {
      final prefs = PrefsCache.instance;
      final json = jsonEncode(store.map((c) => c.toJson()).toList());
      String toStore = json;
      try {
        toStore = await EncryptedStore.seal(json);
      } catch (e) {
        AppLogger.debug('General', 'RAG encrypted store seal failed, fallback to raw: $e');
      }
      await prefs.setString(_storageKey, toStore);
    } catch (e) {
      AppLogger.debug('General', 'RAG store save failed: $e');
    }
  }

  // ── STATS ──────────────────────────────────────────────────────────────────
  Future<int> getStoredChunkCount() async {
    final store = await _loadStore();
    return store.length;
  }

  Future<void> clearStore() async {
    _cache = null;
    final prefs = PrefsCache.instance;
    await prefs.remove(_storageKey);
  }
}

// ── Data Models ──────────────────────────────────────────────────────────────

class RagChunk {
  final String id;
  final String text;
  final String source;
  final List<double> embedding;
  final DateTime timestamp;

  RagChunk({
    required this.id,
    required this.text,
    required this.source,
    required this.embedding,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    'source': source,
    'embedding': embedding,
    'timestamp': timestamp.toIso8601String(),
  };

  factory RagChunk.fromJson(Map<String, dynamic> j) => RagChunk(
    id: j['id'] ?? '',
    text: j['text'] ?? '',
    source: j['source'] ?? 'unknown',
    embedding:
        (j['embedding'] as List?)
            ?.map<double>((e) => (e as num).toDouble())
            .toList() ??
        [],
    timestamp: DateTime.tryParse(j['timestamp'] ?? '') ?? DateTime.now(),
  );
}

class RagResult {
  final RagChunk chunk;
  final double similarity;
  const RagResult({required this.chunk, required this.similarity});
}
