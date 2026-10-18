// test/core/core_coverage_test.dart
// AI11 — Comprehensive tests for lib/core/extensions.dart and
//         lib/core/error_handler.dart to raise coverage.

import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/error_handler.dart';
import 'package:anime_waifu/core/extensions.dart';

void main() {
  // ─── AppException hierarchy ────────────────────────────────────────────────
  group('AppException', () {
    test('toString returns message', () {
      final ex = AppException(message: 'test error');
      expect(ex.toString(), equals('test error'));
    });

    test('NetworkException has default message', () {
      final ex = NetworkException();
      expect(ex.message, isNotEmpty);
    });

    test('TimeoutException has default message', () {
      final ex = TimeoutException();
      expect(ex.message, isNotEmpty);
    });

    test('AppException carries original error', () {
      final original = Exception('original');
      final ex = AppException(message: 'wrapped', originalError: original);
      expect(ex.originalError, equals(original));
    });

    test('AppException carries stack trace', () {
      final st = StackTrace.current;
      final ex = AppException(message: 'with-stack', stackTrace: st);
      expect(ex.stackTrace, isNotNull);
    });
  });

  // ─── String extensions ────────────────────────────────────────────────────
  group('String extensions', () {
    test('capitalize first letter', () {
      expect('hello'.capitalize, equals('Hello'));
    });

    test('capitalize empty string returns empty', () {
      expect(''.capitalize, equals(''));
    });

    test('isNullOrEmpty on empty string', () {
      expect(''.isNullOrEmpty, isTrue);
    });

    test('isNullOrEmpty on non-empty string', () {
      expect('hello'.isNullOrEmpty, isFalse);
    });

    test('truncate short string unchanged', () {
      const s = 'hi';
      expect(s.truncate(10), equals('hi'));
    });

    test('truncate long string adds ellipsis', () {
      const s = 'hello world long text here';
      final result = s.truncate(10);
      expect(result.length, lessThanOrEqualTo(13)); // 10 + '...'
    });
  });

  // ─── DateTime extensions ──────────────────────────────────────────────────
  group('DateTime extensions', () {
    test('isToday returns true for today', () {
      expect(DateTime.now().isToday, isTrue);
    });

    test('isToday returns false for yesterday', () {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      expect(yesterday.isToday, isFalse);
    });

    test('toReadable returns non-empty string', () {
      final dt = DateTime(2026, 10, 4, 14, 30);
      expect(dt.toReadable(), isNotEmpty);
    });
  });

  // ─── List extensions ──────────────────────────────────────────────────────
  group('List extensions', () {
    test('safeFirst returns first element', () {
      expect([1, 2, 3].safeFirst, equals(1));
    });

    test('safeFirst returns null for empty list', () {
      expect(<int>[].safeFirst, isNull);
    });

    test('safeLast returns last element', () {
      expect([1, 2, 3].safeLast, equals(3));
    });

    test('safeLast returns null for empty list', () {
      expect(<int>[].safeLast, isNull);
    });
  });
}
