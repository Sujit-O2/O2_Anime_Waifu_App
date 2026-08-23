import 'package:anime_waifu/utils/app_logger.dart';

/// Exception thrown when a requested service is not found
class ServiceNotFoundException implements Exception {
  final String message;
  ServiceNotFoundException(this.message);
  @override
  String toString() => message;
}

/// DEPRECATED: Use `lib/core/di/service_locator.dart` (get_it) instead.
/// This legacy map-based locator is kept only for backward compatibility
/// and will be removed in a future refactor.
@Deprecated('Use sl from core/di/service_locator.dart instead')
class ServiceLocator {
  static final ServiceLocator _instance = ServiceLocator._internal();

  factory ServiceLocator() {
    return _instance;
  }

  ServiceLocator._internal();

  // Service storage — keyed by string to allow multiple registrations per type
  final Map<String, dynamic> _services = {};

  /// Register a singleton service
  void registerSingleton<T>(T instance) {
    _services[T.toString()] = instance;
  }

  /// Get a service by type
  T get<T>() {
    final service = _services[T.toString()];
    if (service == null) {
      throw ServiceNotFoundException('Service of type $T not found in locator');
    }
    return service as T;
  }

  /// Check if service is registered
  bool has<T>() {
    return _services.containsKey(T.toString());
  }

  /// Reset all services
  void reset() {
    _services.clear();
  }
}

/// Global service locator instance (deprecated)
@Deprecated('Use sl from core/di/service_locator.dart instead')
final locator = ServiceLocator();

/// Initialize all services
@Deprecated('Use initServiceLocator from core/di/service_locator.dart instead')
Future<void> setupServiceLocator() async {
  AppLogger.warn('ServiceLocator', 'setupServiceLocator is deprecated — use di.initServiceLocator() instead');
}


