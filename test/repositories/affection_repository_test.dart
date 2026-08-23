import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/repositories/affection_repository.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';

void main() {
  group('AffectionRepository', () {
    setUp(() {
      AffectionService.instance.reset();
    });

    test('can be instantiated', () {
      expect(AffectionRepository(), isA<AffectionRepository>());
    });

    test('get returns null for unknown id', () async {
      final repo = AffectionRepository();
      final result = await repo.get('unknown');
      expect(result, isNull);
    });

    test('get returns current points for current id', () async {
      final repo = AffectionRepository();
      final result = await repo.get('current');
      expect(result, 0);
    });
  });
}
