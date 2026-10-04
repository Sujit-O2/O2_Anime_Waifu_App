/// Firestore repository interfaces for unit testing.
///
/// Concrete `FirestoreService` (lib/services/database_storage/firestore_service.dart)
/// should implement `IFirestoreRepository` when migrated. No cloud_firestore types
/// are referenced here — only app-level types (String, Map, List) so this file can
/// be imported anywhere without pulling in Firebase.
library;

/// Contract for per-user chat/memory persistence. Implementations must not
/// leak Firestore types; thrown errors should be wrapped in
/// [FirestoreRepositoryException].
abstract class IFirestoreRepository {
  /// Persist the full chat history for [personaId].
  Future<void> saveChatHistory(
    String personaId,
    List<Map<String, dynamic>> messages,
  );

  /// Load the chat history for [personaId]; empty list when none exists.
  Future<List<Map<String, dynamic>>> loadChatHistory(String personaId);

  /// Persist the AI memory facts for [personaId].
  Future<void> saveMemoryFacts(
    String personaId,
    Map<String, dynamic> facts,
  );

  /// Load the AI memory facts for [personaId]; empty map when none exist.
  Future<Map<String, dynamic>> loadMemoryFacts(String personaId);

  /// Delete the entire chat history for [personaId].
  Future<void> deleteChat(String personaId);
}

/// Error thrown by [IFirestoreRepository] implementations.
class FirestoreRepositoryException implements Exception {
  final String message;
  final Object? cause;

  const FirestoreRepositoryException(this.message, {this.cause});

  @override
  String toString() => cause == null
      ? 'FirestoreRepositoryException: $message'
      : 'FirestoreRepositoryException: $message (caused by: $cause)';
}
