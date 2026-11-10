import 'dart:io';
import 'dart:typed_data';

import 'package:anime_waifu/services/ar/ar_compatibility_checker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    ArCompatibilityChecker.clearCache();
  });

  tearDown(() {
    ArCompatibilityChecker.clearCache();
  });

  group('ArCompatibilityChecker', () {
    test('validates glTF 2.0 / VRM header magic bytes', () {
      final validHeader = Uint8List.fromList([
        0x67, 0x6C, 0x54, 0x46, // 'glTF'
        0x02, 0x00, 0x00, 0x00, // Version 2
        0x00, 0x10, 0x00, 0x00, // Length
      ]);
      expect(ArCompatibilityChecker.isValidGltfOrVrmHeader(validHeader), isTrue);

      final invalidHeader = Uint8List.fromList([
        0x00, 0x00, 0x00, 0x00,
        0x00, 0x00, 0x00, 0x00,
        0x00, 0x00, 0x00, 0x00,
      ]);
      expect(ArCompatibilityChecker.isValidGltfOrVrmHeader(invalidHeader), isFalse);

      final tooShort = Uint8List.fromList([0x67, 0x6C, 0x54]);
      expect(ArCompatibilityChecker.isValidGltfOrVrmHeader(tooShort), isFalse);
    });

    test('validates bundled o2_waifu.vrm asset format', () {
      final vrmFile = File('assets/vrm/o2_waifu.vrm');
      expect(vrmFile.existsSync(), isTrue, reason: 'Bundled VRM asset must exist');
      final bytes = vrmFile.readAsBytesSync();
      expect(bytes.length, greaterThan(1024));
      expect(ArCompatibilityChecker.isValidGltfOrVrmHeader(bytes), isTrue);
    });

    test('probes device AR compatibility safely without throwing', () async {
      final result = await ArCompatibilityChecker.check();
      expect(ArCompatibility.values.contains(result), isTrue);
      // Ensure result is cached
      final cachedResult = await ArCompatibilityChecker.check();
      expect(cachedResult, equals(result));
    });
  });
}
