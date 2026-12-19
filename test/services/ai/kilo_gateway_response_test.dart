import 'package:anime_waifu/services/ai/kilo_gateway_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Kilo completion parsing', () {
    test('reasoning-only response has empty content and length finish', () {
      const body =
          '{"choices":[{"finish_reason":"length","message":'
          '{"content":null,"reasoning":"thinking..."}}]}';

      expect(KiloGatewayService.extractContentForTest(body), isEmpty);
      expect(KiloGatewayService.extractFinishReasonForTest(body), 'length');
    });

    test('normal response exposes content and stop reason', () {
      const body =
          '{"choices":[{"finish_reason":"stop","message":'
          '{"content":"Hello there"}}]}';

      expect(KiloGatewayService.extractContentForTest(body), 'Hello there');
      expect(KiloGatewayService.extractFinishReasonForTest(body), 'stop');
    });

    test('malformed response is treated as empty', () {
      expect(KiloGatewayService.extractContentForTest('not json'), isEmpty);
      expect(KiloGatewayService.extractFinishReasonForTest('not json'), isEmpty);
    });
  });
}
