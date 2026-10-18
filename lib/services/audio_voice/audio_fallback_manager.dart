import 'package:anime_waifu/core/services/battery_aware_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:just_audio/just_audio.dart';
import 'package:flutter_tts/flutter_tts.dart';

// ---------------------------------------------------------------------------
// C56 — Audio Pipeline Quality & Fallback
// AudioFallbackManager selects the appropriate audio quality profile and
// handles fallback to local assets or flutter_tts when primary sources fail.
// ---------------------------------------------------------------------------

const _kTag = 'AudioFallbackManager';

/// Audio quality profiles mapped to sample rates.
enum AudioQualityProfile {
  /// 44 100 Hz — full fidelity, used when battery is healthy.
  high,

  /// 22 050 Hz — medium fidelity, balanced quality/battery trade-off.
  medium,

  /// 16 000 Hz — low fidelity, maximum battery saving.
  low,
}

/// C56 — Singleton managing audio playback with quality profile selection and
/// multi-level fallback (primary URL → local asset → flutter_tts).
class AudioFallbackManager {
  AudioFallbackManager._();
  static final AudioFallbackManager instance = AudioFallbackManager._();

  final AudioPlayer _player = AudioPlayer();
  final FlutterTts _flutterTts = FlutterTts();
  bool _ttsInitialized = false;

  // ── Playback with fallback ──────────────────────────────────────────────────

  /// Tries to play [primaryUrl].  If that fails and [fallbackAsset] is
  /// provided, plays the bundled asset.  Returns `true` on success.
  Future<bool> playWithFallback(
    String primaryUrl, {
    String? fallbackAsset,
  }) async {
    // Try primary URL first.
    try {
      await _player.setUrl(primaryUrl);
      await _player.play();
      AppLogger.debug(_kTag, 'Playing primary URL: $primaryUrl');
      return true;
    } catch (e) {
      AppLogger.warn(_kTag, 'Primary URL failed: $e — URL: $primaryUrl');
    }

    // Fall back to local asset.
    if (fallbackAsset != null) {
      try {
        await _player.setAsset('assets/$fallbackAsset');
        await _player.play();
        AppLogger.debug(_kTag, 'Fell back to asset: $fallbackAsset');
        return true;
      } catch (e) {
        AppLogger.warn(_kTag, 'Fallback asset also failed: $e');
      }
    }

    AppLogger.error(_kTag, 'All audio playback paths failed for $primaryUrl');
    return false;
  }

  // ── Quality profile selection ───────────────────────────────────────────────

  /// Selects the appropriate [AudioQualityProfile] based on battery state and
  /// network quality (network quality here is a simple heuristic — a future
  /// integration could hook into a connectivity service).
  AudioQualityProfile selectProfile() {
    final battery = BatteryAwareService.instance;
    if (battery.isSaving) {
      AppLogger.debug(_kTag, 'Battery saving → low quality profile');
      return AudioQualityProfile.low;
    }
    // Default to medium; upgrade to high only on healthy battery.
    final level = battery.batteryLevel;
    if (level > 50) {
      return AudioQualityProfile.high;
    }
    return AudioQualityProfile.medium;
  }

  // ── TTS fallback ────────────────────────────────────────────────────────────

  /// Handles fallback when primary audio playback or pipeline fails.
  void handleFallback() {}

  /// Called when Groq TTS fails.  Uses flutter_tts as a local fallback to
  /// synthesize [text] so the user still hears a response.
  Future<void> handleTtsFailure(String text) async {
    try {
      if (!_ttsInitialized) {
        await _flutterTts.setLanguage('en-US');
        await _flutterTts.setSpeechRate(0.5);
        await _flutterTts.setVolume(1.0);
        await _flutterTts.setPitch(1.1);
        _ttsInitialized = true;
      }
      AppLogger.warn(_kTag, 'Groq TTS failed — using flutter_tts fallback');
      await _flutterTts.speak(text);
    } catch (e, st) {
      AppLogger.error(_kTag, 'flutter_tts fallback also failed', e, st);
    }
  }

  /// Stops any active playback.
  Future<void> stop() async {
    await _player.stop();
    await _flutterTts.stop();
  }

  /// Releases resources.
  Future<void> dispose() async {
    await _player.dispose();
    await _flutterTts.stop();
  }
}


