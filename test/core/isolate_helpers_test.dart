import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/isolates/isolate_helpers.dart';

void main() {
  group('isolate_helpers (PERF-005)', () {
    test('decodeJsonObject round-trips a JSON object', () {
      final map = decodeJsonObject('{"a":1,"b":"x","c":[1,2]}');
      expect(map['a'], 1);
      expect(map['b'], 'x');
      expect(map['c'], [1, 2]);
    });

    test('decodeJsonList / decodeJsonValue / encodeJsonValue', () {
      expect(decodeJsonList('[1,"a",true]'), [1, 'a', true]);
      expect(decodeJsonValue('"hi"'), 'hi');
      expect(encodeJsonValue({'k': 'v'}), '{"k":"v"}');
    });

    test('sha256HexOf matches known digest', () {
      expect(
        sha256HexOf('abc'),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
    });

    test('shouldOffloadToIsolate respects 32KB threshold', () {
      expect(shouldOffloadToIsolate('x' * 100), isFalse);
      expect(shouldOffloadToIsolate('x' * (kIsolateThresholdBytes + 1)), isTrue);
    });

    test('compute(decodeJsonObject) works in an isolate', () async {
      final payload = '{"n":42,"s":"${'y' * 40000}"}';
      final result = await compute(decodeJsonObject, payload);
      expect(result['n'], 42);
      expect((result['s'] as String).length, 40000);
    });
  });
}
