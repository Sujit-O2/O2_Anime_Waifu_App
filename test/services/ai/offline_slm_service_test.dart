import 'package:anime_waifu/core/ai/tokenizer/tokenizer.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/services/ai/offline_slm_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late OfflineSlmService service;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    PrefsCache.reset();
    await PrefsCache.ensureInitialized();
    service = OfflineSlmService.instance;
  });

  group('OfflineSlmService', () {
    test('initial state handles missing model session gracefully', () {
      expect(service.isAvailable, isFalse);
    });

    test('accepts injected tokenizer and reports hasTokenizer', () {
      final tokenizer = RegexTokenizer();
      service.setTokenizer(tokenizer);
      expect(service.hasTokenizer, isTrue);
    });

    test('generate falls back to keyword responses when ONNX model is not present', () async {
      final result = await service.generate(
        'Hello waifu!',
        mood: 'happy',
      );

      expect(result.isSuccess, isTrue);
      expect(result.text, isNotNull);
      expect(result.text, isNotEmpty);
      expect(result.source, OfflineSlmSource.keyword);
    });

    test('generate honors disabled setting in PrefsCache', () async {
      await PrefsCache.instance.setBool(PrefsKeys.offlineSlmEnabled, false);

      final result = await service.generate('Tell me a story');
      expect(result.isSuccess, isTrue);
      expect(result.source, OfflineSlmSource.keyword);
    });

    test('OfflineSlmResult properties report correct status', () {
      const resSuccess = OfflineSlmResult(text: 'Hello!', source: OfflineSlmSource.model);
      expect(resSuccess.isSuccess, isTrue);
      expect(resSuccess.text, 'Hello!');
      expect(resSuccess.error, isNull);

      const resFail = OfflineSlmResult(source: OfflineSlmSource.unavailable, error: 'Model error');
      expect(resFail.isSuccess, isFalse);
      expect(resFail.text, isNull);
      expect(resFail.error, 'Model error');
    });

    test('OfflineSlmDownloadState computes correct progress ratio', () {
      const state1 = OfflineSlmDownloadState(receivedBytes: 50, totalBytes: 100);
      expect(state1.progress, 0.5);

      const stateEmpty = OfflineSlmDownloadState(receivedBytes: 0, totalBytes: 0);
      expect(stateEmpty.progress, 0.0);
    });
  });
}
