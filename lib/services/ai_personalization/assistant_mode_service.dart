import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/services.dart';
import 'package:anime_waifu/utils/app_logger.dart';

class AssistantModeService {
  static const MethodChannel _channel = MethodChannel(
    'anime_waifu/assistant_mode',
  );

  Future<T?> _invoke<T>(String method, [Object? arguments]) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on PlatformException catch (e) {
      if (kDebugMode)
        AppLogger.debug(
          'Auto',
          'AssistantModeService.$method failed: ${e.message}',
        );
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<void> start({
    String? apiKey,
    String? apiUrl,
    String? model,
    String? systemPrompt,
    String? ttsApiKey,
    String? ttsModel,
    String? ttsVoice,
    double? ttsSpeed,
    int? intervalMs,
    bool? proactiveRandomEnabled,
    bool? requireMicrophone,
  }) async {
    await _invoke('start', {
      'apiKey': apiKey,
      'apiUrl': apiUrl,
      'model': model,
      'systemPrompt': systemPrompt,
      'ttsApiKey': ttsApiKey,
      'ttsModel': ttsModel,
      'ttsVoice': ttsVoice,
      'ttsSpeed': ttsSpeed,
      'intervalMs': intervalMs,
      'proactiveRandomEnabled': proactiveRandomEnabled,
      'requireMicrophone': requireMicrophone,
    });
  }

  Future<void> stop() async {
    await _invoke('stop');
  }

  Future<bool> isRunning() async {
    final result = await _invoke<bool>('isRunning');
    return result ?? false;
  }

  Future<void> bringToFront() async {
    await _invoke('bringToFront');
  }

  Future<bool> showAssistantOverlay() async {
    final result = await _invoke<bool>('showAssistantOverlay');
    return result ?? false;
  }

  Future<bool> canDrawOverlays() async {
    final result = await _invoke<bool>('canDrawOverlays');
    return result ?? false;
  }

  Future<void> requestOverlayPermission() async {
    await _invoke('requestOverlayPermission');
  }

  Future<void> showOverlay({
    required String status,
    required String transcript,
  }) async {
    await _invoke('showOverlay', {'status': status, 'transcript': transcript});
  }

  Future<void> updateOverlay({
    required String status,
    required String transcript,
  }) async {
    await _invoke('updateOverlay', {
      'status': status,
      'transcript': transcript,
    });
  }

  Future<void> hideOverlay() async {
    await _invoke('hideOverlay');
  }

  /// Immediately removes the floating assistant for a secure payment handoff.
  /// The native activity restores it after the user returns to this app.
  Future<void> beginPaymentHandoff() async {
    await _invoke<bool>('beginPaymentHandoff');
  }

  /// Cancels a payment handoff when no external UPI app could be opened.
  Future<void> endPaymentHandoff() async {
    await _invoke<bool>('endPaymentHandoff');
  }

  Future<bool> canPostNotifications() async {
    final result = await _invoke<bool>('canPostNotifications');
    return result ?? true;
  }

  Future<void> requestNotificationPermission() async {
    await _invoke('requestNotificationPermission');
  }

  Future<void> showListeningNotification({
    required String status,
    required String transcript,
    bool pulse = false,
  }) async {
    await _invoke('showListeningNotification', {
      'status': status,
      'transcript': transcript,
      'pulse': pulse,
    });
  }

  Future<void> setAssistantIdleNotification() async {
    await _invoke('setAssistantIdleNotification');
  }

  Future<void> setProactiveMode(bool enabled) async {
    await _invoke('setProactiveMode', {'enabled': enabled});
  }

  Future<void> setWakeMode(bool enabled) async {
    await _invoke('setWakeMode', {'enabled': enabled});
  }

  Future<void> openNotificationSettings() async {
    await _invoke('openNotificationSettings');
  }

  Future<bool> isIgnoringBatteryOptimizations() async {
    final result = await _invoke<bool>('isIgnoringBatteryOptimizations');
    return result ?? true;
  }

  Future<void> requestIgnoreBatteryOptimizations() async {
    await _invoke('requestIgnoreBatteryOptimizations');
  }

  Future<bool> setLauncherIconVariant({required bool useNew}) async {
    final result = await _invoke<bool>('setLauncherIconVariant', {
      'variant': useNew ? 'new' : 'old',
    });
    return result ?? false;
  }

  Future<String> getLauncherIconVariant() async {
    final result = await _invoke<String>('getLauncherIconVariant');
    return result ?? 'old';
  }
}
