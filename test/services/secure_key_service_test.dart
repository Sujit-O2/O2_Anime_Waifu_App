import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/services/security/secure_key_service.dart';

void main() {
  group('SecureKeyService', () {
    test('instance is a singleton', () {
      final a = SecureKeyService.instance;
      final b = SecureKeyService.instance;
      expect(identical(a, b), true);
    });

    test('service can be accessed without throwing', () {
      expect(SecureKeyService.instance, isNotNull);
    });
  });
}
