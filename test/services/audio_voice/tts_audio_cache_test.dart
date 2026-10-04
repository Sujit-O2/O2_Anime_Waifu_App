import 'dart:convert';
import 'dart:io';

import 'package:anime_waifu/services/audio_voice/tts_audio_cache.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory tempDir;
  late TtsAudioCache cache;

  const voice = 'autumn';
  const model = 'canopylabs/orpheus-v1-english';

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('o2_tts_cache_test');
    cache = TtsAudioCache(directory: tempDir);
  });

  tearDown(() async {
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  String keyFor(String text, {String v = voice, String m = model}) =>
      TtsAudioCache.keyFor(text: text, voice: v, model: m);

  group('keyFor', () {
    test('is stable for identical input', () {
      expect(keyFor('hello there'), keyFor('hello there'));
    });

    test('normalises whitespace and case', () {
      expect(keyFor('  Hello   There '), keyFor('hello there'));
    });

    test('differs per text, voice and model', () {
      final base = keyFor('hello');
      expect(keyFor('goodbye'), isNot(base));
      expect(keyFor('hello', v: 'aisha'), isNot(base));
      expect(keyFor('hello', m: 'canopylabs/orpheus-arabic-saudi'),
          isNot(base));
    });

    test('is a sha256 hex digest', () {
      expect(keyFor('hello'), matches(RegExp(r'^[0-9a-f]{64}$')));
    });
  });

  group('read / store', () {
    test('miss on an unknown key returns null', () async {
      expect(await cache.read(keyFor('never synthesised')), isNull);
    });

    test('store then read returns the same bytes', () async {
      final bytes = utf8.encode('RIFF-fake-wav-payload');
      final key = keyFor('cache me');

      final file = await cache.store(key, bytes);
      expect(file, isNotNull);
      expect(await file!.readAsBytes(), bytes);

      final hit = await cache.read(key);
      expect(hit, isNotNull);
      expect(await hit!.readAsBytes(), bytes);
    });

    test('store is atomic — no .tmp leftovers', () async {
      await cache.store(keyFor('atomic'), utf8.encode('payload'));
      final leftovers = await tempDir
          .list()
          .where((e) => e.path.endsWith('.tmp'))
          .toList();
      expect(leftovers, isEmpty);
    });

    test('empty payload is not cached', () async {
      expect(await cache.store(keyFor('empty'), const <int>[]), isNull);
      expect(await cache.entryCount(), 0);
    });

    test('a zero-length entry is treated as a miss and reaped', () async {
      final key = keyFor('corrupt');
      final file = cache.fileForKey(key);
      await file.parent.create(recursive: true);
      await file.writeAsBytes(const <int>[]);

      expect(await cache.read(key), isNull);
      expect(await file.exists(), isFalse);
    });

    test('separate cache instances over the same dir agree', () async {
      await cache.store(keyFor('shared'), utf8.encode('x'));
      final other = TtsAudioCache(directory: tempDir);
      expect(await other.read(keyFor('shared')), isNotNull);
    });
  });

  group('eviction', () {
    test('enforces the entry-count bound, evicting least-recently-used',
        () async {
      final small = TtsAudioCache(directory: tempDir, maxEntries: 3);
      final keys = [
        for (var i = 0; i < 5; i++) keyFor('line $i'),
      ];
      for (final key in keys) {
        await small.store(key, utf8.encode('payload-$key'));
        // Space out mtimes so "least recently used" is unambiguous.
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }

      expect(await small.entryCount(), 3);
      // Newest three survive, oldest two are gone.
      expect(await small.read(keys[4]), isNotNull);
      expect(await small.read(keys[3]), isNotNull);
      expect(await small.read(keys[2]), isNotNull);
      expect(await small.read(keys[0]), isNull);
      expect(await small.read(keys[1]), isNull);
    });

    test('a read refreshes recency so a hot line survives', () async {
      final small = TtsAudioCache(directory: tempDir, maxEntries: 2);
      final hot = keyFor('hot line');
      await small.store(hot, utf8.encode('hot'));
      await Future<void>.delayed(const Duration(milliseconds: 5));

      final cold = keyFor('cold line');
      await small.store(cold, utf8.encode('cold'));
      await Future<void>.delayed(const Duration(milliseconds: 5));

      // Touching the hot key promotes it above `cold` in the LRU order…
      expect(await small.read(hot), isNotNull);
      await Future<void>.delayed(const Duration(milliseconds: 5));

      // …so pushing the count over the bound evicts `cold`, not `hot`.
      await small.store(keyFor('new line'), utf8.encode('new'));

      expect(await small.read(hot), isNotNull);
      expect(await small.read(cold), isNull);
      expect(await small.entryCount(), 2);
    });

    test('enforces the total-bytes bound', () async {
      final tiny = TtsAudioCache(
        directory: tempDir,
        maxEntries: 100,
        maxBytes: 10,
      );
      await tiny.store(keyFor('a'), List<int>.filled(8, 1));
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await tiny.store(keyFor('b'), List<int>.filled(8, 2));

      // Only the newest fits in a 10-byte budget.
      expect(await tiny.read(keyFor('a')), isNull);
      expect(await tiny.read(keyFor('b')), isNotNull);
    });

    test('prune is fail-open when the directory is unusable', () async {
      final broken = TtsAudioCache(
        directory: Directory('${tempDir.path}/does/not/exist/yet'),
      );
      // Storing recreates the directory, so this must simply succeed.
      expect(await broken.store(keyFor('recovers'), utf8.encode('v')),
          isNotNull);
    });
  });
}
