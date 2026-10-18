/// Abstract service contracts used by get_it for dependency injection, so
/// tests can register mocks without reaching for real singletons (A24).
///
/// Concrete services keep their existing implementations; they only need to
/// declare `implements IXyzService` when a consumer needs the abstraction.
library;

/// Contract for services that perform a one-time startup initialization.
abstract class IInitializableService {
  Future<void> init();
}

/// Contract for speech-to-text services.
abstract class ISttService extends IInitializableService {
  Future<String?> transcribe(String audioPath);
}

/// Contract for text-to-speech services.
abstract class ITtSService {
  Future<void> speak(String text);
  Future<void> stop();
  Future<void> dispose();
}

/// Contract for search services with an incremental index.
abstract class ISearchService extends IInitializableService {
  Future<List<dynamic>> search(String query, {int limit = 20});
}

/// Contract for image-analysis / vision services.
abstract class IImageUnderstandingService extends IInitializableService {
  Future<dynamic> analyzeImage(List<int> bytes);
}
