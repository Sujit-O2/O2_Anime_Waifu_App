import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:async';

/// Lazy-loads services in background to not block UI thread
class LazyServiceLoader {
  static final Map<String, Future<void> Function()> _services = {};
  static final Set<String> _initialized = {};

  /// #264: in-flight initialization futures keyed by service name. Without
  /// this, concurrent `init(name)` calls each ran the loader independently
  /// (double-init / racing writes). Now callers share one future.
  static final Map<String, Future<void>> _pending = {};

  /// Register a service that should be lazy-loaded
  static void register(String name, Future<void> Function() loader) {
    _services[name] = loader;
  }

  /// Initialize a specific service
  static Future<void> init(String name) async {
    if (_initialized.contains(name)) return;
    // Already loading — join the in-flight future instead of starting another.
    final inFlight = _pending[name];
    if (inFlight != null) return inFlight;

    final loader = _services[name];
    if (loader == null) return;

    final future = (() async {
      try {
        await loader();
        _initialized.add(name);
      } catch (e) {
        AppLogger.error('LazyLoader', 'Failed to load service $name', e);
        rethrow;
      }
    })();
    _pending[name] = future;
    try {
      await future;
    } finally {
      unawaited(_pending.remove(name));
    }
  }

  /// Initialize all critical services first, then load the rest in background
  static Future<void> initCritical(List<String> criticalServices) async {
    // Load critical services immediately
    for (final service in criticalServices) {
      await init(service);
    }

    // Load remaining services in background
    unawaited(
      Future.wait(
            _services.keys
                .where((s) => !_initialized.contains(s))
                .map((s) => init(s)),
            eagerError: false,
          )
          .then((_) {
            AppLogger.info('LazyLoader', 'All services loaded');
          })
          .catchError((e) {
            AppLogger.error(
              'LazyLoader',
              'Background service loading error',
              e,
            );
          }),
    );
  }
}
