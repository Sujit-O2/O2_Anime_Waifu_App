// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:anime_waifu/core/app_config.dart' as _i502;
import 'package:anime_waifu/core/connectivity_bloc.dart' as _i363;
import 'package:anime_waifu/core/connectivity_service.dart' as _i858;
import 'package:anime_waifu/core/di/service_locator.dart' as _i1047;
import 'package:anime_waifu/core/repositories/user_settings_repository.dart'
    as _i356;
import 'package:anime_waifu/services/ai/image_understanding_service.dart'
    as _i224;
import 'package:anime_waifu/services/ai_personalization/ai_copilot_service.dart'
    as _i164;
import 'package:anime_waifu/services/ai_personalization/attention_focus_system.dart'
    as _i1003;
import 'package:anime_waifu/services/ai_personalization/attention_strategy.dart'
    as _i186;
import 'package:anime_waifu/services/ai_personalization/emotional_moment_engine.dart'
    as _i514;
import 'package:anime_waifu/services/ai_personalization/mood_service.dart'
    as _i230;
import 'package:anime_waifu/services/ai_personalization/personal_world_builder.dart'
    as _i738;
import 'package:anime_waifu/services/ai_personalization/personality_engine.dart'
    as _i818;
import 'package:anime_waifu/services/ai_personalization/real_world_presence_engine.dart'
    as _i283;
import 'package:anime_waifu/services/ai_personalization/self_initiated_topics.dart'
    as _i145;
import 'package:anime_waifu/services/ai_personalization/self_reflection_service.dart'
    as _i49;
import 'package:anime_waifu/services/ai_personalization/simulated_life_loop.dart'
    as _i357;
import 'package:anime_waifu/services/analytics_monitoring/performance_monitoring_service.dart'
    as _i810;
import 'package:anime_waifu/services/anime_media/anime_service.dart' as _i799;
import 'package:anime_waifu/services/anime_providers/amvstrm_provider.dart'
    as _i229;
import 'package:anime_waifu/services/anime_providers/anilist_provider.dart'
    as _i282;
import 'package:anime_waifu/services/anime_providers/hanime_provider.dart'
    as _i885;
import 'package:anime_waifu/services/anime_providers/hentai_heaven_provider.dart'
    as _i590;
import 'package:anime_waifu/services/anime_providers/hianime_provider.dart'
    as _i707;
import 'package:anime_waifu/services/database_storage/firestore_service.dart'
    as _i1020;
import 'package:anime_waifu/services/memory_context/conversation_thread_memory.dart'
    as _i413;
import 'package:anime_waifu/services/memory_context/memory_service.dart'
    as _i394;
import 'package:anime_waifu/services/notifications_email/smart_notification_service.dart'
    as _i76;
import 'package:anime_waifu/services/search/life_search_service.dart' as _i266;
import 'package:anime_waifu/services/security/secure_key_service.dart' as _i393;
import 'package:anime_waifu/services/user_profile/affection_service.dart'
    as _i15;
import 'package:anime_waifu/services/user_profile/habit_life_service.dart'
    as _i825;
import 'package:anime_waifu/services/user_profile/jealousy_service.dart'
    as _i330;
import 'package:anime_waifu/services/user_profile/relationship_progression_service.dart'
    as _i281;
import 'package:anime_waifu/services/utilities_core/master_state_object.dart'
    as _i919;
import 'package:anime_waifu/utils/api_call.dart' as _i45;
import 'package:anime_waifu/utils/stt.dart' as _i382;
import 'package:anime_waifu/utils/tts.dart' as _i568;
import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final registerModule = _$RegisterModule();
    gh.lazySingleton<_i502.AppConfig>(() => _i502.AppConfig());
    gh.lazySingleton<_i15.AffectionService>(
      () => registerModule.affectionService,
    );
    gh.lazySingleton<_i330.JealousyService>(
      () => registerModule.jealousyService,
    );
    gh.lazySingleton<_i393.SecureKeyService>(
      () => registerModule.secureKeyService,
    );
    gh.lazySingleton<_i281.RelationshipProgressionService>(
      () => registerModule.relationshipProgressionService,
    );
    gh.lazySingleton<_i76.SmartNotificationService>(
      () => registerModule.smartNotificationService,
    );
    gh.lazySingleton<_i858.ConnectivityService>(
      () => registerModule.connectivityService,
    );
    gh.lazySingleton<_i266.LifeSearchService>(
      () => registerModule.lifeSearchService,
    );
    gh.lazySingleton<_i363.ConnectivityBloc>(
      () => registerModule.connectivityBloc,
    );
    gh.lazySingleton<_i356.UserSettingsRepository>(
      () => _i356.UserSettingsRepository(),
    );
    gh.lazySingleton<_i224.ImageUnderstandingService>(
      () => _i224.ImageUnderstandingService(),
    );
    gh.lazySingleton<_i164.AICopilotService>(() => _i164.AICopilotService());
    gh.lazySingleton<_i230.MoodService>(() => _i230.MoodService());
    gh.lazySingleton<_i810.PerformanceMonitoringService>(
      () => _i810.PerformanceMonitoringService(),
    );
    gh.lazySingleton<_i1020.FirestoreService>(() => _i1020.FirestoreService());
    gh.lazySingleton<_i394.MemoryService>(() => _i394.MemoryService());
    gh.lazySingleton<_i45.ApiService>(() => _i45.ApiService());
    gh.lazySingleton<_i382.SpeechService>(() => _i382.SpeechService());
    gh.lazySingleton<_i568.TtsService>(() => _i568.TtsService());
    gh.lazySingleton<_i799.AnimeService>(
      () => _i799.AnimeService(
        initialSource: gh<_i799.AnimeSource>(),
        amvstrm: gh<_i229.AmvstrmProvider>(),
        anilist: gh<_i282.AniListProvider>(),
        legacyStreamProvider: gh<_i707.HiAnimeProvider>(),
        hentaiHeaven: gh<_i590.HentaiHeavenProvider>(),
        hanime: gh<_i885.HanimeProvider>(),
      ),
    );
    gh.lazySingleton<_i919.MasterStateObject>(
      () => _i919.MasterStateObject(
        pe: gh<_i818.PersonalityEngine>(),
        affSvc: gh<_i15.AffectionService>(),
        lifeSvc: gh<_i357.SimulatedLifeLoop>(),
        attn: gh<_i1003.AttentionFocusSystem>(),
        presence: gh<_i283.RealWorldPresenceEngine>(),
        world: gh<_i738.PersonalWorldBuilder>(),
        habit: gh<_i825.HabitLifeService>(),
        emotion: gh<_i514.EmotionalMomentEngine>(),
        threads: gh<_i413.ConversationThreadMemory>(),
        selfReflection: gh<_i49.SelfReflectionService>(),
        presenceSvc: gh<_i514.ConversationPresenceService>(),
        initiatedTopics: gh<_i145.SelfInitiatedTopicsService>(),
        attentionStrategy: gh<_i186.AttentionStrategy>(),
      ),
    );
    return this;
  }
}

class _$RegisterModule extends _i1047.RegisterModule {}
