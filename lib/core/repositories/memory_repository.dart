import 'package:anime_waifu/core/repositories/waifu_repository.dart';
import 'package:anime_waifu/services/memory_context/memory_service.dart';

/// Repository for memory facts.
class MemoryRepository implements WaifuRepository<Map<String, String>> {
  @override
  Future<Map<String, String>?> get(String id) async {
    final value = await MemoryService.getFact(id);
    if (value == null) return null;
    return {'id': id, 'value': value};
  }

  @override
  Future<List<Map<String, String>>> getAll() async {
    final facts = await MemoryService.getAllFacts();
    return facts.entries
        .map((e) => {'id': e.key, 'value': e.value})
        .toList();
  }

  @override
  Future<void> save(Map<String, String> item) async {
    final id = item['id'];
    final value = item['value'];
    if (id != null && value != null) {
      await MemoryService.saveFact(id, value);
    }
  }

  @override
  Future<void> delete(String id) async {
    await MemoryService.deleteFact(id);
  }
}
