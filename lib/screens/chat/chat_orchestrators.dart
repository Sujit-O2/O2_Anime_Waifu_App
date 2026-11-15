import 'dart:async';
import 'package:flutter/material.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/utils/load_wakeword_code.dart';
import 'package:anime_waifu/services/ai_personalization/assistant_mode_service.dart';

/// Callback invoked when a wake-word is detected by [ChatVoiceWakeCoordinator].
typedef OnWakeWordTriggered = void Function(int keywordIndex);

/// Coordinates wake-word listening, model lifecycle, and audio state transitions (C10).
/// Extracted from `_ChatHomePageState` to decouple hardware/model management from the UI.
class ChatVoiceWakeCoordinator {
  final WakeWordService? _service;
  bool _wakeWordEnabledByUser;
  bool _wakeWordReady = false;
  bool _wakeInitInProgress = false;
  bool _strictMode = false;
  DateTime? _lastDetectionTime;

  ChatVoiceWakeCoordinator({
    WakeWordService? service,
    bool initialEnabled = true,
    bool strictMode = false,
  })  : _service = service,
        _wakeWordEnabledByUser = initialEnabled,
        _strictMode = strictMode;

  bool get isEnabled => _wakeWordEnabledByUser;
  bool get isReady => _wakeWordReady;
  bool get isInitInProgress => _wakeInitInProgress;
  bool get isStrictMode => _strictMode;
  DateTime? get lastDetectionTime => _lastDetectionTime;

  bool get isRunning => _service?.isRunning ?? false;

  void setStrictMode(bool strict) {
    _strictMode = strict;
    _service?.setStrictMode(strict);
  }

  void configureAccessKey(String accessKey) {
    _service?.configure(accessKeyOverride: accessKey);
  }

  /// Initializes the wake-word engine if enabled and not already running.
  Future<bool> initialize({
    required OnWakeWordTriggered onDetected,
    bool hasMicrophonePermission = true,
  }) async {
    if (_wakeInitInProgress || _wakeWordReady) {
      AppLogger.debug(
        'ChatVoiceWakeCoordinator',
        'Init skipped: ready=$_wakeWordReady, inProgress=$_wakeInitInProgress',
      );
      return _wakeWordReady;
    }

    if (!_wakeWordEnabledByUser || !hasMicrophonePermission) {
      AppLogger.info(
        'ChatVoiceWakeCoordinator',
        'Wake word disabled by user or missing mic permission',
      );
      return false;
    }

    _wakeInitInProgress = true;
    try {
      if (_service != null) {
        await _service.init((int keywordIndex) {
          _lastDetectionTime = DateTime.now();
          onDetected(keywordIndex);
        });
        _service.setStrictMode(_strictMode);
      }
      _wakeWordReady = true;
      AppLogger.info('ChatVoiceWakeCoordinator', 'Wake word initialized successfully');
      return true;
    } catch (e, st) {
      AppLogger.error('ChatVoiceWakeCoordinator', 'Wake word init failed: $e', e, st);
      _wakeWordReady = false;
      return false;
    } finally {
      _wakeInitInProgress = false;
    }
  }

  /// Starts listening for the wake word.
  Future<bool> startListening() async {
    if (!_wakeWordEnabledByUser || !_wakeWordReady) {
      return false;
    }
    try {
      if (_service != null && !_service.isRunning) {
        await _service.start();
      }
      return true;
    } catch (e, st) {
      AppLogger.warn('ChatVoiceWakeCoordinator', 'Failed to start wake listening: $e', e, st);
      return false;
    }
  }

  /// Stops listening for the wake word.
  Future<void> stopListening() async {
    try {
      if (_service != null && _service.isRunning) {
        await _service.stop();
      }
    } catch (e, st) {
      AppLogger.warn('ChatVoiceWakeCoordinator', 'Failed to stop wake listening: $e', e, st);
    }
  }

  /// Toggles wake word enabled status.
  Future<bool> toggleEnabled() async {
    _wakeWordEnabledByUser = !_wakeWordEnabledByUser;
    if (!_wakeWordEnabledByUser) {
      _wakeWordReady = false;
      await stopListening();
    }
    return _wakeWordEnabledByUser;
  }

  /// Disposes wake word resources.
  Future<void> dispose() async {
    _wakeWordReady = false;
    try {
      await stopListening();
      if (_service != null) {
        await _service.dispose();
      }
    } catch (e) {
      AppLogger.debug('ChatVoiceWakeCoordinator', 'Error during dispose: $e');
    }
  }
}

/// Coordinates floating overlay, background service mode, and platform assistant channels (C10).
/// Extracted from `_ChatHomePageState` to isolate system service interop.
class ChatAssistantModeCoordinator {
  final AssistantModeService? _service;
  bool _assistantModeEnabled;

  ChatAssistantModeCoordinator({
    AssistantModeService? service,
    bool initialEnabled = false,
  })  : _service = service,
        _assistantModeEnabled = initialEnabled;

  bool get isEnabled => _assistantModeEnabled;

  /// Starts or updates assistant service state.
  Future<void> startService({
    String? apiKey,
    String? apiUrl,
    String? model,
    String? systemPrompt,
    bool? requireMicrophone,
    bool? proactiveRandomEnabled,
  }) async {
    if (!_assistantModeEnabled) return;
    try {
      if (_service != null) {
        await _service.start(
          apiKey: apiKey,
          apiUrl: apiUrl,
          model: model,
          systemPrompt: systemPrompt,
          requireMicrophone: requireMicrophone,
          proactiveRandomEnabled: proactiveRandomEnabled,
        );
      }
    } catch (e, st) {
      AppLogger.warn('ChatAssistantModeCoordinator', 'Failed to start assistant service: $e', e, st);
    }
  }

  /// Stops the assistant service.
  Future<void> stopService() async {
    try {
      if (_service != null) {
        await _service.stop();
      }
    } catch (e, st) {
      AppLogger.warn('ChatAssistantModeCoordinator', 'Failed to stop assistant service: $e', e, st);
    }
  }

  /// Sets proactive mode flag on the background service.
  Future<void> setProactiveMode(bool enabled) async {
    if (_service != null) {
      await _service.setProactiveMode(enabled);
    }
  }

  /// Sets wake word mode flag on the background service.
  Future<void> setWakeMode(bool enabled) async {
    if (_service != null) {
      await _service.setWakeMode(enabled);
    }
  }

  /// Shows floating overlay if enabled and permitted.
  Future<bool> showAssistantOverlay() async {
    if (!_assistantModeEnabled) return false;
    try {
      if (_service != null) {
        return await _service.showAssistantOverlay();
      }
      return false;
    } catch (e) {
      AppLogger.warn('ChatAssistantModeCoordinator', 'Overlay show failed: $e');
      return false;
    }
  }

  /// Brings the host app or overlay to front.
  Future<void> bringToFront() async {
    try {
      if (_service != null) {
        await _service.bringToFront();
      }
    } catch (e) {
      AppLogger.debug('ChatAssistantModeCoordinator', 'bringToFront error: $e');
    }
  }

  /// Toggles assistant mode state.
  Future<bool> toggleAssistantMode({
    Future<bool> Function()? requestPermissions,
  }) async {
    final next = !_assistantModeEnabled;
    if (next) {
      if (requestPermissions != null) {
        final granted = await requestPermissions();
        if (!granted) return false;
      }
      _assistantModeEnabled = true;
    } else {
      await setWakeMode(false);
      await setProactiveMode(false);
      await stopService();
      _assistantModeEnabled = false;
    }
    return _assistantModeEnabled;
  }
}

/// Coordinates proactive companion check-ins, idle tracking, and quiet-hours compliance (C10).
/// Extracted from `_ChatHomePageState` to separate autonomous scheduling from UI rendering.
class ChatProactiveEngagementCoordinator {
  bool _proactiveEnabled;
  final Duration _checkInInterval;
  final int _quietHoursStartHour;
  final int _quietHoursEndHour;
  DateTime _lastUserInteractionTime;
  DateTime? _lastCheckInTime;
  Timer? _timer;

  ChatProactiveEngagementCoordinator({
    bool initialEnabled = true,
    Duration checkInInterval = const Duration(minutes: 45),
    int quietHoursStartHour = 23,
    int quietHoursEndHour = 7,
    DateTime? now,
  })  : _proactiveEnabled = initialEnabled,
        _checkInInterval = checkInInterval,
        _quietHoursStartHour = quietHoursStartHour,
        _quietHoursEndHour = quietHoursEndHour,
        _lastUserInteractionTime = now ?? DateTime.now();

  bool get isEnabled => _proactiveEnabled;
  Duration get checkInInterval => _checkInInterval;
  DateTime get lastUserInteractionTime => _lastUserInteractionTime;
  DateTime? get lastCheckInTime => _lastCheckInTime;
  bool get isTimerRunning => _timer?.isActive ?? false;

  void recordUserInteraction({DateTime? now}) {
    _lastUserInteractionTime = now ?? DateTime.now();
  }

  /// Checks if the given time falls within quiet hours (e.g. 23:00 to 07:00).
  bool isQuietHours(DateTime now) {
    final hour = now.hour;
    if (_quietHoursStartHour > _quietHoursEndHour) {
      // Overnight span: 23:00 to 07:00
      return hour >= _quietHoursStartHour || hour < _quietHoursEndHour;
    } else {
      // Daytime span
      return hour >= _quietHoursStartHour && hour < _quietHoursEndHour;
    }
  }

  /// Determines if a proactive check-in should be dispatched based on idle duration and quiet hours.
  bool shouldTriggerCheckIn({DateTime? now, bool isAppInForeground = true}) {
    if (!_proactiveEnabled) return false;

    final current = now ?? DateTime.now();
    if (isQuietHours(current)) return false;

    // Minimum idle duration since last user action
    final idleTime = current.difference(_lastUserInteractionTime);
    if (idleTime < _checkInInterval) return false;

    // Throttle repeated check-ins
    final lastCheckIn = _lastCheckInTime;
    if (lastCheckIn != null) {
      final sinceLastCheckIn = current.difference(lastCheckIn);
      if (sinceLastCheckIn < _checkInInterval) return false;
    }

    return true;
  }

  /// Starts the recurring proactive evaluation timer.
  void startTimer({
    required Future<void> Function() onCheckInTriggered,
    Duration tickFrequency = const Duration(minutes: 5),
  }) {
    _timer?.cancel();
    _timer = Timer.periodic(tickFrequency, (_) async {
      if (shouldTriggerCheckIn()) {
        _lastCheckInTime = DateTime.now();
        await onCheckInTriggered();
      }
    });
  }

  /// Cancels any active proactive timer.
  void stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  /// Toggles proactive engagement on or off.
  bool toggleEnabled() {
    _proactiveEnabled = !_proactiveEnabled;
    if (!_proactiveEnabled) {
      stopTimer();
    }
    return _proactiveEnabled;
  }

  /// Formulates an appropriate check-in greeting prompt.
  String generateCheckInPrompt({
    required String userName,
    required String companionName,
  }) {
    return 'Hey $userName! It has been a little while since we chatted. How has your day been going?';
  }
}

/// Orchestrates app-wide lifecycle transitions for chat services, voice, and assistant modes (C10).
class ChatLifecycleOrchestrator {
  bool _isInForeground = true;
  AppLifecycleState _lastLifecycleState = AppLifecycleState.resumed;

  bool get isInForeground => _isInForeground;
  AppLifecycleState get lastLifecycleState => _lastLifecycleState;

  /// Handles AppLifecycleState transitions and coordinates child services.
  Future<void> handleLifecycleTransition(
    AppLifecycleState state, {
    required ChatVoiceWakeCoordinator voiceWake,
    required ChatAssistantModeCoordinator assistantMode,
    required ChatProactiveEngagementCoordinator proactive,
    Future<void> Function()? onAppResumed,
    Future<void> Function()? onAppBackgrounded,
  }) async {
    _lastLifecycleState = state;
    switch (state) {
      case AppLifecycleState.resumed:
        _isInForeground = true;
        if (voiceWake.isEnabled && voiceWake.isReady) {
          await voiceWake.startListening();
        }
        if (assistantMode.isEnabled) {
          await assistantMode.setProactiveMode(false);
        }
        if (onAppResumed != null) {
          await onAppResumed();
        }
        break;

      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        _isInForeground = false;
        if (voiceWake.isEnabled) {
          // Native background wake will take over if configured, stop UI-bound listener
          await voiceWake.stopListening();
        }
        if (assistantMode.isEnabled) {
          // Enable background proactive notifications
          await assistantMode.setProactiveMode(proactive.isEnabled);
        }
        if (onAppBackgrounded != null) {
          await onAppBackgrounded();
        }
        break;

      case AppLifecycleState.detached:
        _isInForeground = false;
        await voiceWake.stopListening();
        proactive.stopTimer();
        break;
    }
  }
}
