import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:anime_waifu/core/assets/asset_manifest.dart';
import 'package:anime_waifu/core/assets/asset_budget.dart';
import 'package:anime_waifu/core/assets/asset_validator.dart';
import 'package:anime_waifu/core/assets/media_asset_manager.dart';
import 'package:anime_waifu/core/assets/game_asset_fallback.dart';
import 'package:anime_waifu/services/anime_media/cdn_cache_policy.dart';

void main() {
  group('AssetManifest & Density & Attribution (ASSET-001, ASSET-004, ASSET-006)', () {
    test('serializes and queries manifest records accurately', () {
      final manifest = AssetManifest();
      const entry = AssetManifestEntry(
        id: 'images/characters/zero_two.png',
        kind: 'image',
        format: 'png',
        bytes: 102400,
        sha256: 'abc123hash',
        width: 1080,
        height: 1920,
        attribution: AssetAttribution(
          author: 'Studio Trigger',
          license: 'CC-BY-4.0',
          sourceUrl: 'https://example.com/asset',
        ),
        densityVariants: [
          AssetDensityVariant(ratio: 1.0, path: 'images/characters/zero_two.png', bytes: 102400),
          AssetDensityVariant(ratio: 2.0, path: 'images/characters/2.0x/zero_two.png', bytes: 250000),
          AssetDensityVariant(ratio: 3.0, path: 'images/characters/3.0x/zero_two.png', bytes: 500000),
        ],
      );

      manifest.add(entry);

      expect(manifest.length, 1);
      expect(manifest.contains('images/characters/zero_two.png'), isTrue);
      expect(manifest.get('images/characters/zero_two.png')?.attribution?.author, 'Studio Trigger');
      expect(manifest.get('images/characters/zero_two.png')?.attribution?.license, 'CC-BY-4.0');

      // ASSET-004: Density resolution
      final resolved1x = entry.resolveVariantForDensity(1.0);
      final resolved2x = entry.resolveVariantForDensity(2.1);
      final resolved3x = entry.resolveVariantForDensity(3.5);

      expect(resolved1x, 'images/characters/zero_two.png');
      expect(resolved2x, 'images/characters/2.0x/zero_two.png');
      expect(resolved3x, 'images/characters/3.0x/zero_two.png');

      // Round-trip JSON test
      final json = manifest.toJson();
      final parsed = AssetManifest.fromJson(json);
      expect(parsed.length, 1);
      expect(parsed.get('images/characters/zero_two.png')?.width, 1080);
    });
  });

  group('AssetBudget (ASSET-003)', () {
    test('flags assets and categories exceeding size budgets', () {
      final budget = AssetBudget(
        maxInstallBudget: 5 * 1024 * 1024, // 5MB max
        categoryLimits: {
          'image': const CategoryBudgetLimit(
            maxPerFileBytes: 1 * 1024 * 1024, // 1MB
            maxCategoryTotalBytes: 3 * 1024 * 1024, // 3MB
          ),
        },
      );

      final manifest = AssetManifest();
      // Oversized single file
      manifest.add(const AssetManifestEntry(
        id: 'img/huge.png',
        kind: 'image',
        format: 'png',
        bytes: 2 * 1024 * 1024,
        sha256: 'hash1',
      ));
      // Second large file
      manifest.add(const AssetManifestEntry(
        id: 'img/large2.png',
        kind: 'image',
        format: 'png',
        bytes: 2 * 1024 * 1024,
        sha256: 'hash2',
      ));

      final report = budget.evaluate(manifest);

      expect(report.isWithinBudget, isFalse);
      expect(report.violations.any((v) => v.assetId == 'img/huge.png'), isTrue);
      expect(report.violations.any((v) => v.category == 'image' && v.assetId.contains('category-total')), isTrue);
    });

    test('validates download package limits', () {
      final budget = AssetBudget(maxDownloadPackageBudget: 10 * 1024 * 1024);
      expect(budget.isDownloadPackageWithinBudget(8 * 1024 * 1024), isTrue);
      expect(budget.isDownloadPackageWithinBudget(12 * 1024 * 1024), isFalse);
    });
  });

  group('AssetValidator (ASSET-002, ASSET-005, ASSET-011, ASSET-012)', () {
    test('detects sensitive tokens, duplicates, missing assets, and non-standard audio', () {
      final validator = AssetValidator();
      final manifest = AssetManifest();

      // Sensitive token in filename
      manifest.add(const AssetManifestEntry(
        id: 'config/api_key_staging.json',
        kind: 'data',
        format: 'json',
        bytes: 100,
        sha256: 'hash_secret',
      ));

      // Duplicate asset
      manifest.add(const AssetManifestEntry(
        id: 'img/a.png',
        kind: 'image',
        format: 'png',
        bytes: 1000,
        sha256: 'duplicate_hash',
      ));
      manifest.add(const AssetManifestEntry(
        id: 'img/b.png',
        kind: 'image',
        format: 'png',
        bytes: 1000,
        sha256: 'duplicate_hash',
      ));

      // Audio with nonstandard sample rate and invalid channels
      manifest.add(const AssetManifestEntry(
        id: 'audio/voice.ogg',
        kind: 'audio',
        format: 'ogg',
        bytes: 50000,
        sha256: 'audio_hash',
        sampleRate: 11025, // non-standard
        channels: 5, // invalid for mobile voice
        durationSeconds: 400.0,
      ));

      final result = validator.validate(
        manifest: manifest,
        availableDiskPaths: {'img/a.png', 'img/b.png', 'audio/voice.ogg'}, // 'config/api_key_staging.json' missing from disk
        referencedAssetIds: {'img/a.png', 'audio/voice.ogg'},
      );

      expect(result.isValid, isFalse);
      expect(result.findings.any((f) => f.code == 'sensitive-filename-token'), isTrue);
      expect(result.findings.any((f) => f.code == 'duplicate-asset'), isTrue);
      expect(result.findings.any((f) => f.code == 'missing-asset'), isTrue);
      expect(result.findings.any((f) => f.code == 'audio-nonstandard-samplerate'), isTrue);
      expect(result.findings.any((f) => f.code == 'audio-invalid-channels'), isTrue);
      expect(result.findings.any((f) => f.code == 'unreferenced-asset'), isTrue);
    });
  });

  group('CDN Cache Key Invalidation (ASSET-007)', () {
    test('generates cache keys that change when asset content version increments', () {
      final policy = CdnCachePolicy.instance;
      final key = policy.cacheKeyFor('https://assets.o2anime.app/images/waifu.png');

      expect(key, startsWith('v${CdnCachePolicy.assetContentVersion}::'));
      expect(key, contains('waifu.png'));
    });
  });

  group('MediaAssetManager (ASSET-008, ASSET-009, ASSET-014, ASSET-015)', () {
    test('evicts oldest entries when cache budget is exceeded (LRU)', () {
      final manager = MediaAssetManager(maxCacheBytes: 1000);

      manager.recordCached('asset1', 400);
      manager.recordCached('asset2', 400);
      expect(manager.currentCacheBytes, 800);

      // Access asset1 to refresh its recency
      expect(manager.isCached('asset1'), isTrue);

      // Add asset3 (400 bytes) -> total 1200 > 1000 -> asset2 should be evicted because asset1 was touched
      manager.recordCached('asset3', 400);

      expect(manager.isCached('asset2'), isFalse);
      expect(manager.isCached('asset1'), isTrue);
      expect(manager.isCached('asset3'), isTrue);
      expect(manager.currentCacheBytes, 800);
    });

    test('calculates downsampled dimensions to avoid decoding oversized textures (ASSET-009)', () {
      final resize = TargetResizeDimension.compute(
        sourceWidth: 4000,
        sourceHeight: 3000,
        displayWidth: 400,
        displayHeight: 300,
        devicePixelRatio: 2.0, // needed: 800 x 600
      );

      expect(resize.shouldResize, isTrue);
      expect(resize.targetWidth, 800);
      expect(resize.targetHeight, 600);
    });

    test('manages download progress and controls (ASSET-008)', () {
      final manager = MediaAssetManager();
      manager.enqueueDownload('bg_ocean', 'https://example.com/bg.png', 1000);

      expect(manager.getDownload('bg_ocean')?.state, MediaDownloadState.notStarted);

      manager.updateDownloadProgress('bg_ocean', 500);
      expect(manager.getDownload('bg_ocean')?.state, MediaDownloadState.downloading);
      expect(manager.getDownload('bg_ocean')?.progress, 0.5);

      manager.pauseDownload('bg_ocean');
      expect(manager.getDownload('bg_ocean')?.state, MediaDownloadState.paused);

      manager.updateDownloadProgress('bg_ocean', 1000);
      expect(manager.getDownload('bg_ocean')?.state, MediaDownloadState.completed);
      expect(manager.isCached('bg_ocean'), isTrue);
    });

    test('registers offline availability requirements (ASSET-014)', () {
      final manager = MediaAssetManager();
      manager.registerRequirement(const FeatureMediaRequirement(
        featureKey: 'chat_avatar',
        assetId: 'assets/images/o2_character.png',
        tier: MediaOfflineTier.critical,
        fallbackStrategy: 'bundled_placeholder',
      ));

      final req = manager.getRequirement('chat_avatar');
      expect(req?.tier, MediaOfflineTier.critical);
      expect(req?.fallbackStrategy, 'bundled_placeholder');
    });

    test('audits eager loading during startup (ASSET-015)', () {
      MediaLoadAudit.reset();
      MediaLoadAudit.recordAccess('eager_asset_1');
      MediaLoadAudit.recordAccess('eager_asset_2');

      expect(MediaLoadAudit.eagerLoadedAssetsDuringStartup, contains('eager_asset_1'));

      MediaLoadAudit.markStartupComplete();
      MediaLoadAudit.recordAccess('lazy_asset_3');

      expect(MediaLoadAudit.eagerLoadedAssetsDuringStartup.contains('lazy_asset_3'), isFalse);
    });
  });

  group('GameAssetFallback (ASSET-010, ASSET-013)', () {
    test('detects corrupt file signatures', () {
      final validPng = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x00, 0x00]);
      final corruptPng = Uint8List.fromList([0x00, 0x11, 0x22, 0x33, 0x44]);

      expect(GameAssetFallback.isCorrupt(validPng, 'png'), isFalse);
      expect(GameAssetFallback.isCorrupt(corruptPng, 'png'), isTrue);
      expect(GameAssetFallback.isCorrupt(Uint8List.fromList([1, 2]), 'png'), isTrue); // truncated
    });

    test('resolves default fallback paths by category', () {
      expect(GameAssetFallback.resolveFallback('waifu'), contains('character_placeholder'));
      expect(GameAssetFallback.resolveFallback('background'), contains('default_bg'));
      expect(GameAssetFallback.resolveFallback('audio'), contains('fallback_tap'));
    });

    testWidgets('renders placeholder widget with retry action', (tester) async {
      bool retried = false;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => GameAssetFallback.buildErrorFallbackWidget(
              context: context,
              assetId: 'corrupt_waifu_hd.png',
              errorMessage: 'Checksum verification failed',
              onRetry: () {
                retried = true;
              },
            ),
          ),
        ),
      ));

      expect(find.text('Failed to load asset'), findsOneWidget);
      expect(find.text('Checksum verification failed'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(retried, isTrue);
    });
  });
}
