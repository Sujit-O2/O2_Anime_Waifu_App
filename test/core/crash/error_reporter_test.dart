import 'package:anime_waifu/core/crash/error_reporter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ErrorReporter', () {
    test('instance reportError runs without throwing', () {
      const reporter = ErrorReporter();
      expect(() => reporter.reportError(), returnsNormally);
      expect(() => reporter.reportError('test error'), returnsNormally);
      expect(
        () => reporter.reportError(
          Exception('oops'),
          StackTrace.current,
        ),
        returnsNormally,
      );
    });

    test('top-level reportError runs without throwing', () {
      expect(() => reportError(), returnsNormally);
      expect(() => reportError('test error'), returnsNormally);
      expect(
        () => reportError(
          Exception('oops'),
          StackTrace.current,
        ),
        returnsNormally,
      );
    });
  });
}
