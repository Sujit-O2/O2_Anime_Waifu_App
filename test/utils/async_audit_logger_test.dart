import 'package:anime_waifu/utils/async_audit_logger.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AsyncAuditLogger (Epic C31)', () {
    test('supports static logRaceCondition', () {
      expect(() => AsyncAuditLogger.logRaceCondition(), returnsNormally);
      expect(
        () => AsyncAuditLogger.logRaceCondition('race detected'),
        returnsNormally,
      );
    });

    test('supports instance logRaceCondition', () {
      const logger = AsyncAuditLogger();
      expect(() => logger.logRaceCondition(), returnsNormally);
      expect(
        () => logger.logRaceCondition({'scope': 'network'}),
        returnsNormally,
      );
    });

    test('supports top-level logRaceCondition', () {
      expect(() => logRaceCondition(), returnsNormally);
      expect(() => logRaceCondition('error detail'), returnsNormally);
    });
  });
}
