import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/memory_context/rag_embedding_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late RagEmbeddingService rag;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    PrefsCache.reset();
    await PrefsCache.ensureInitialized();
    rag = RagEmbeddingService.instance;
    await rag.clearStore();
    rag.resetCooldown();
  });

  group('RagEmbeddingService — Zero-Network Local RAG', () {
    test('computes deterministic 384-dimensional character n-gram embeddings', () {
      const text = 'Waifu loves eating spicy miso ramen in the evening.';
      final vec1 = rag.computeEmbedding(text);
      final vec2 = rag.computeEmbedding(text);

      expect(vec1.length, 384);
      expect(vec2.length, 384);
      expect(vec1, equals(vec2));
    });

    test('search quality: semantically/lexically related texts have higher similarity than unrelated', () {
      final queryVec = rag.computeEmbedding('favorite food ramen noodles');
      final relatedVec = rag.computeEmbedding('She loves hot ramen noodles and soup');
      final unrelatedVec = rag.computeEmbedding('Quantum mechanics quantum teleportation physics formula');

      final relatedSim = rag.computeSimilarity(queryVec, relatedVec);
      final unrelatedSim = rag.computeSimilarity(queryVec, unrelatedVec);

      expect(relatedSim, greaterThan(unrelatedSim));
      expect(relatedSim, greaterThan(0.20));
    });

    test('ingestBulk and search top-K retrieval without network access', () async {
      await rag.ingestBulk([
        'We went to the beach during summer vacation and built sandcastles.',
        'My favorite programming language is Dart and Flutter framework.',
        'The companion prefers green tea over coffee every morning.',
      ], 'user');

      expect(await rag.getStoredChunkCount(), 3);

      final results = await rag.search('beach summer vacation sandcastles', topK: 1);
      expect(results, isNotEmpty);
      expect(results.first.chunk.text, contains('beach'));
      expect(results.first.similarity, greaterThan(0.25));
    });

    test('context block generation formats retrieved chunks correctly', () async {
      await rag.ingestBulk([
        'Remember that my birthday is on September 15th every year.',
      ], 'user');

      rag.resetCooldown();
      final block = await rag.buildRagContextBlock(
        'What should we celebrate on September 15th birthday?',
      );

      expect(block, contains('RAG Memory Retrieval'));
      expect(block, contains('September 15th'));
    });

    test('clearStore empties all cached and persisted chunks', () async {
      await rag.ingestBulk([
        'Note about upcoming conference presentation and keynote speech details for the team.',
      ], 'user');

      expect(await rag.getStoredChunkCount(), 1);
      await rag.clearStore();
      expect(await rag.getStoredChunkCount(), 0);
    });
  });
}
