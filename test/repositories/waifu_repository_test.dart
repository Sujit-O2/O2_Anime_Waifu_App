import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/repositories/waifu_repository.dart';
import 'package:anime_waifu/core/repositories/memory_repository.dart';

void main() {
  group('WaifuRepository contract', () {
    test('concrete implementation satisfies interface', () {
      final repo = MemoryRepository();
      expect(repo, isA<WaifuRepository<Map<String, dynamic>>>());
    });
  });
}
