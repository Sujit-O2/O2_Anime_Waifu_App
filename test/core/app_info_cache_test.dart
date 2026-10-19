import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:anime_waifu/core/router/app_info_cache.dart';

void main() {
  setUp(() {
    resetAppInfoCacheForTesting();
    PackageInfo.setMockInitialValues(
      appName: 'Anime Waifu',
      packageName: 'anime_waifu',
      version: '20.0.2',
      buildNumber: '7',
      buildSignature: '',
    );
  });

  tearDown(resetAppInfoCacheForTesting);

  test('appPackageInfo memoises the lookup and shares one future', () async {
    final first = appPackageInfo();
    final second = appPackageInfo();

    expect(identical(first, second), isTrue);
    expect((await first).version, '20.0.2');
    // Reading it again after completion must not re-run the lookup.
    expect(identical(appPackageInfo(), first), isTrue);
  });

  test('warmAppInfo starts the lookup without awaiting it', () async {
    warmAppInfo();
    expect((await appPackageInfo()).buildNumber, '7');
  });
}
