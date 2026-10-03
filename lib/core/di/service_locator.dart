import 'package:anime_waifu/core/repositories/user_settings_repository.dart';
import 'package:anime_waifu/core/app_config.dart';
import 'package:get_it/get_it.dart';
import 'package:anime_waifu/services/user_profile/relationship_progression_service.dart';
import 'package:anime_waifu/services/ai_personalization/mood_service.dart';
import 'package:anime_waifu/services/ai_personalization/ai_copilot_service.dart';
import 'package:anime_waifu/services/security/secure_key_service.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/services/user_profile/jealousy_service.dart';
import 'package:anime_waifu/services/memory_context/memory_service.dart';
import 'package:anime_waifu/services/database_storage/firestore_service.dart';
import 'package:anime_waifu/services/notifications_email/smart_notification_service.dart';
import 'package:anime_waifu/services/analytics_monitoring/performance_monitoring_service.dart';
import 'package:anime_waifu/services/anime_media/anime_service.dart';
import 'package:anime_waifu/utils/api_call.dart';
import 'package:anime_waifu/utils/tts.dart';
import 'package:anime_waifu/utils/stt.dart';

/// #62 Global mutable service locator — intentional singleton for DI.
///
/// Testing pattern: In tests, reset via `sl.reset()` or `GetIt.asNewInstance()`.
/// Example:
/// ```dart
/// setUp(() async {
///   await sl.reset();
///   // register mocks:
///   sl.registerLazySingleton<ApiService>(() => MockApiService());
///   sl.registerLazySingleton<TtsService>(() => MockTtsService());
/// });
/// tearDown(() async => await sl.reset());
/// ```
/// Alternatively, use `GetIt.asNewInstance()` to create an isolated container per test.
/// Production code accesses via `sl<T>()` or `GetIt.I<T>()`. The global is mutable
/// only during bootstrap and test setup; after `initServiceLocator()` it is effectively read-only.
final sl = GetIt.instance;

/// Initializes the get_it service locator with all core singletons.
/// Call once during app bootstrap before runApp.
Future<void> initServiceLocator() async {
  sl.registerLazySingleton<UserSettingsRepository>(() => UserSettingsRepository());
  sl.registerSingleton<AppConfig>(AppConfig());
  // ── Core singletons (lazy — created on first access) ──────────────────
  sl.registerLazySingleton<ApiService>(() => ApiService());
  sl.registerLazySingleton<TtsService>(() => TtsService());
  sl.registerLazySingleton<SpeechService>(() => SpeechService());
  sl.registerSingleton<AffectionService>(AffectionService.instance);
  sl.registerSingleton<JealousyService>(JealousyService.instance);
  sl.registerLazySingleton<MemoryService>(() => MemoryService());
  sl.registerSingleton<FirestoreService>(FirestoreService());
  sl.registerLazySingleton<MoodService>(() => MoodService());
  sl.registerLazySingleton<AICopilotService>(() => AICopilotService());
  sl.registerSingleton<SecureKeyService>(SecureKeyService.instance);
  sl.registerSingleton<RelationshipProgressionService>(RelationshipProgressionService.instance);
  sl.registerSingleton<SmartNotificationService>(SmartNotificationService.instance);
  sl.registerLazySingleton<PerformanceMonitoringService>(
    () => PerformanceMonitoringService(),
  );
  // #181: AnimeService no longer keeps a mutable static source.
  sl.registerLazySingleton<AnimeService>(() => AnimeService());
}
