import 'package:anime_waifu/core/repositories/waifu_repository.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';

/// Repository for affection/relationship data.
class AffectionRepository implements WaifuRepository<int> {
  AffectionRepository({AffectionService? affectionService})
    : _affectionService = affectionService ?? AffectionService.instance;

  final AffectionService _affectionService;

  @override
  Future<int?> get(String id) async {
    if (id == 'current') return _affectionService.points;
    return null;
  }

  @override
  Future<List<int>> getAll() async => [_affectionService.points];

  @override
  Future<void> save(int item) async {
    await _affectionService.addPoints(item);
  }

  @override
  Future<void> delete(String id) async {
    // Affection history cannot be deleted via repository
  }
}
