import 'package:flutter/material.dart';
import 'package:anime_waifu/core/di/service_locator.dart' as di;
import 'package:anime_waifu/services/ai/voice_response_service.dart';
import 'package:anime_waifu/services/ui/haptic_feedback_service.dart';
import 'package:anime_waifu/services/ui/live2d_service.dart';
import 'package:anime_waifu/services/ai/image_understanding_service.dart';
import 'package:anime_waifu/services/memory_context/memory_consolidation_service.dart';
import 'package:anime_waifu/services/ai_personalization/mood_service.dart';
import 'package:anime_waifu/services/ui/mood_theme_service.dart';
import 'package:anime_waifu/services/social/gift_system_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';

class FeatureInitializer {
  static Future<void> initAll() async {
    await _initAIServices();
    await _initUIServices();
    await _initSocialServices();
    await _initMemoryServices();
  }

  static Future<void> _initAIServices() async {
    // #19 FIX: Use singleton instance getter / service locator instead of `VoiceResponseService()` constructor.
    // Factory already returns singleton, but explicit .instance makes intent clear and allows DI swap.
    // If registered in get_it, prefer locator; fallback to singleton instance.
    final voiceSvc = di.sl.isRegistered<VoiceResponseService>()
        ? di.sl<VoiceResponseService>()
        : VoiceResponseService.instance;
    await voiceSvc.initialize();
    // WakeWordService (ONNX) is fully managed by ChatHomePageState in main.dart.
    // Full init (model load + audio capture) requires the detection callback
    // (_onWakeWordDetected) which only exists there, so we do not call init()
    // here to avoid creating a headless engine with no callback.
    final apiKey = (const bool.hasEnvironment('OPENAI_API_KEY') ? const String.fromEnvironment('OPENAI_API_KEY') : null);
    if (apiKey != null && apiKey.isNotEmpty) {
      // Use explicit singleton accessor
      await di.sl<ImageUnderstandingService>().init(apiKey);
    }
  }

  static Future<void> _initUIServices() async {
    // No Live2D model is bundled, so this reports false rather than claiming a
    // model loaded. Set Live2DService.bundledModelPath once one ships.
    final live2dReady = await Live2DService.instance.init();
    if (!live2dReady) {
      AppLogger.debug(
        'FeatureInitializer',
        'No Live2D model bundled — skipping Live2D init.',
      );
    }
    await HapticFeedbackService.instance.success();
  }

  static Future<void> _initSocialServices() async {
    await GiftSystemService.resetGifts();
  }

  static Future<void> _initMemoryServices() async {
    await MemoryConsolidationService.instance.loadSummaries();
  }
}

class FeatureToggle {
  static const bool voiceResponse = true;
  static const bool wakeWord = true;
  static const bool particles = true;
  static const bool haptics = true;
  static const bool live2d = false;
  static const bool arMode = false;
  static const bool imageUnderstanding = false;
  static const bool sleepTimer = true;
  static const bool gifts = true;
  static const bool dateNight = true;
  static const bool pinboard = true;
}

class MoodListener extends ChangeNotifier {
  // #19: Use explicit singleton accessor via .instance (and DI where registered)
  final MoodService _moodService = MoodService.instance;
  final MoodThemeService _themeService = MoodThemeService.instance;

  WaifuMood get currentMood => _moodService.currentMood.value;

  void updateMood(String message) {
    _moodService.updateMoodFromMessage(message);
    _themeService.updateMood(_moodService.currentMood.value);
    notifyListeners();
  }
}
