import 'package:anime_waifu/core/repositories/waifu_repository.dart';
import 'package:anime_waifu/services/memory_context/memory_service.dart';

/// Repository for memory facts.
class MemoryRepository implements WaifuRepository<Map<String, dynamic>> {
  @override
  Future<Map<String, dynamic>?> get(String id) async {
    final value = await MemoryService.getFact(id);
    if (value == null) return null;
    return {'id': id, 'value': value};
  }

  @override
  Future<List<Map<String, dynamic>>> getAll() async {
    final facts = await MemoryService.getAllFacts();
    return facts.entries.map((e) => {'id': e.key, 'value': e.value}).toList();
  }

  @override
  Future<void> save(Map<String, dynamic> item) async {
    await MemoryService.saveFact(item['id'] as String, item['value'] as String);
  }

  @override
  Future<void> delete(String id) async {
    await MemoryService.deleteFact(id);
  }
}
