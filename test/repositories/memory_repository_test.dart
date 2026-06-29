import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/repositories/memory_repository.dart';

void main() {
  group('MemoryRepository', () {
    test('can be instantiated', () {
      expect(MemoryRepository(), isA<MemoryRepository>());
    });

    test('getAll returns empty list initially', () async {
      final repo = MemoryRepository();
      final all = await repo.getAll();
      expect(all, isEmpty);
    });
  });
}
