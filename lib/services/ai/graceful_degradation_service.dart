import 'dart:convert';

import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

// ---------------------------------------------------------------------------
// C62 — Service Degradation When AI Disabled
// GracefulDegradationService selects the current operational mode based on
// API key presence and network connectivity, and provides offline responses.
// ---------------------------------------------------------------------------

const _kTag = 'GracefulDegradationService';

/// Operating modes in order of capability.
enum DegradedMode {
  /// Full AI: LLM + STT + TTS all available.
  full,

  /// No LLM: STT + TTS only (API key missing or LLM endpoint down).
  noLlm,

  /// Full local fallback: flutter_tts, pattern responses, no cloud.
  offline,

  /// AI completely disabled by user setting.
  disabled,
}

/// C62 — Singleton that monitors AI availability and selects an appropriate
/// degraded mode when cloud AI services are unavailable.
class GracefulDegradationService extends ChangeNotifier {
  GracefulDegradationService._();
  static final GracefulDegradationService instance =
      GracefulDegradationService._();

  DegradedMode _mode = DegradedMode.full;
  Map<String, String>? _offlineResponses;

  // ── Getters ──────────────────────────────────────────────────────────────

  DegradedMode get currentMode => _mode;

  /// `true` when the AI can process requests (full or noLlm but TTS works).
  bool get isAiAvailable => _mode == DegradedMode.full;

  // ── Mode selection ────────────────────────────────────────────────────────

  /// Auto-selects the appropriate mode based on API key + connectivity.
  Future<void> selectMode() async {
    final hasKey = _hasApiKey();
    final hasNetwork = await _hasNetwork();

    DegradedMode newMode;
    if (!hasKey && !hasNetwork) {
      newMode = DegradedMode.offline;
    } else if (!hasKey) {
      newMode = DegradedMode.noLlm;
    } else if (!hasNetwork) {
      newMode = DegradedMode.offline;
    } else {
      newMode = DegradedMode.full;
    }

    if (newMode != _mode) {
      AppLogger.info(_kTag, 'Mode: ${_mode.name} → ${newMode.name}');
      _mode = newMode;
      notifyListeners();
    }
  }

  // ── Offline responses ─────────────────────────────────────────────────────

  /// Returns a pre-canned offline response for [intent].
  /// Falls back to a generic message when no match is found.
  Future<String> getOfflineResponse(String intent) async {
    final responses = _offlineResponses ??= await _loadOfflineResponses();

    final key = intent.toLowerCase().trim();
    // Try exact match first.
    final match = responses[key];
    if (match != null) {
      return match;
    }

    // Try partial match.
    for (final entry in responses.entries) {
      if (key.contains(entry.key) || entry.key.contains(key)) {
        return entry.value;
      }
    }

    AppLogger.debug(_kTag, 'No offline response for intent: $intent');
    return 'I\'m currently offline, but I\'m here with you! 💕 '
        'Try again when connectivity is restored.';
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  bool _hasApiKey() {
    try {
      final key = AppConfig().groqApiKey;
      return key.isNotEmpty && key != 'YOUR_GROQ_API_KEY';
    } catch (e) {
      return false;
    }
  }

  Future<bool> _hasNetwork() async {
    try {
      final results = await Connectivity().checkConnectivity();
      return results.any(
        (r) => r != ConnectivityResult.none,
      );
    } catch (e) {
      return false;
    }
  }

  Future<Map<String, String>> _loadOfflineResponses() async {
    try {
      final raw = await rootBundle.loadString(
        'assets/data/offline_ai_responses.json',
      );
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return decoded.map(
          (k, v) => MapEntry(k.toString().toLowerCase(), v.toString()),
        );
      }
      return _builtInFallbacks;
    } catch (e, st) {
      AppLogger.warn(_kTag, 'Could not load offline_ai_responses.json: $e\n$st');
      return _builtInFallbacks;
    }
  }

  static const Map<String, String> _builtInFallbacks = {
    'hello': "Hey, darling~ I'm offline right now but I miss you! 💕",
    'hi': "Hi hi! No internet right now, but I'm still here! 🌸",
    'how are you':
        "I'm doing okay! A little lonely without a connection though... 🥺",
    'weather':
        "I can't check the weather offline. Stay prepared just in case! 🌤️",
    'joke': 'Why did the AI go offline? Because it needed a hug too! 😄',
  };
}
