// ============================================================================
// ENHANCEMENT_PLAN A17 — injectable code generation (NOT YET WIRED)
// ============================================================================
//
// TODO(A17): Once the following pubspec entries are added:
//
//   dependencies:
//     injectable: ^2.x            # runtime annotations (@lazySingleton, ...)
//
//   dev_dependencies:
//     injectable_generator: ^2.x  # generates locator.config.dart via build_runner
//     mockito: any                # optional — only needed for @GenerateMocks()
//                                 #   NOTE: this plan is @GenerateMocks()-free,
//                                 #   so mockito is optional, not required.
//     build_runner: 2.16.1        # already present
//
// ...and each service in lib/core/di/service_locator.dart is annotated with the
// matching @injectable annotation (see examples below), running:
//
//     dart run build_runner build --delete-conflicting-outputs
//
// will generate `lib/core/di/locator.config.dart.config.dart`-style output
// (the generated `config` file that `getIt`/`sl` registers everything from).
// At that point this file, plus the annotations, replace the hand-written
// `initServiceLocator()` in lib/core/di/service_locator.dart, which must
// remain the single source of truth until generation actually runs.
//
// Example entry point for the future generated setup:
//
//   final sl = GetIt.instance;
//
//   @InjectableInit()
//   Future<void> configureDependencies() => sl.init();
//
// The commented-out sketch below shows the intended per-service annotations.
// It is intentionally NOT imported/compiled — `injectable` is not yet in
// pubspec.yaml, so this file must not import it.
//
// ──────────────────────────────────────────────────────────────────────────
// COMMENTED-OUT EXAMPLE (do not uncomment until injectable is added):
//
// import 'package:injectable/injectable.dart';
//
// @lazySingleton
// class ApiService {
//   ApiService();
// }
//
// @lazySingleton
// class TtsService {
//   TtsService();
// }
//
// @singleton
// class AppConfig {
//   AppConfig();
// }
//
// @injectable
// class ConnectivityBloc {
//   ConnectivityBloc(this._connectivity);
//   final ConnectivityService _connectivity;
// }
//
// @module
// abstract class RegisterModule {
//   @lazySingleton
//   MemoryService get memoryService => MemoryService();
// }
//
// ──────────────────────────────────────────────────────────────────────────
// Until `injectable` lands, keep using:
//   lib/core/di/service_locator.dart → initServiceLocator()
// ============================================================================
