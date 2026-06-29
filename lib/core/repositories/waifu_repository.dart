/// Base repository interface for the Waifu domain.
abstract class WaifuRepository<T> {
  Future<T?> get(String id);
  Future<List<T>> getAll();
  Future<void> save(T item);
  Future<void> delete(String id);
}
