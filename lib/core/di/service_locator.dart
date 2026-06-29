import 'package:get_it/get_it.dart';
import 'package:anime_waifu/services/user_profile/relationship_progression_service.dart';
import 'package:anime_waifu/services/ai_personalization/mood_service.dart';
import 'package:anime_waifu/services/ai_personalization/ai_copilot_service.dart';
import 'package:anime_waifu/services/security/secure_key_service.dart';

final sl = GetIt.instance;

Future<void> initServiceLocator() async {
  // Core singletons
  sl.registerLazySingleton<MoodService>(() => MoodService());
  sl.registerLazySingleton<AICopilotService>(() => AICopilotService());
  sl.registerLazySingleton<SecureKeyService>(() => SecureKeyService.instance);
  sl.registerLazySingleton<RelationshipProgressionService>(
    () => RelationshipProgressionService.instance,
  );
}
