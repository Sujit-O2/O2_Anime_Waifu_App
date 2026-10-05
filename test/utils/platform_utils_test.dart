import 'package:anime_waifu/utils/platform_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('PlatformUtils provides boolean platform flags', () {
    expect(PlatformUtils.isAndroid, isA<bool>());
    expect(PlatformUtils.isIOS, isA<bool>());
  });
}
