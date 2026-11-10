import 'package:anime_waifu/services/companion/pc_bridge_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('PcBridgeService', () {
    test('initial state is unpaired', () async {
      final service = PcBridgeService.instance;
      await service.load();
      expect(service.isPaired, isFalse);
    });

    test('pair validates token length and host format', () async {
      final service = PcBridgeService.instance;
      expect(
        () => service.pair(
          host: 'insecure-http',
          port: 8765,
          token: 'short_token',
        ),
        throwsA(isA<FormatException>()),
      );

      // Valid pairing
      const validToken = '12345678901234567890123456789012';
      await service.pair(
        host: 'https://companion.local',
        port: 8765,
        token: validToken,
      );
      expect(service.isPaired, isTrue);
      expect(service.host, 'companion.local');
      expect(service.port, 8765);

      await service.unpair();
      expect(service.isPaired, isFalse);
    });

    test('pairFromQr parses valid o2waifu:// pairing URI', () async {
      final service = PcBridgeService.instance;
      const validToken = 'abcdef1234567890abcdef1234567890';
      const qrUri =
          'o2waifu://pair?host=desktop.home&port=8765&token=$validToken';

      await service.pairFromQr(qrUri);
      expect(service.isPaired, isTrue);
      expect(service.host, 'desktop.home');
      expect(service.port, 8765);

      await service.unpair();
    });

    test('pairFromQr parses JSON pairing payload', () async {
      final service = PcBridgeService.instance;
      const validToken = 'abcdef1234567890abcdef1234567890';
      const jsonPayload =
          '{"host":"https://pc.lan","port":8765,"token":"$validToken"}';

      await service.pairFromQr(jsonPayload);
      expect(service.isPaired, isTrue);
      expect(service.host, 'pc.lan');
      expect(service.port, 8765);

      await service.unpair();
    });
  });
}
