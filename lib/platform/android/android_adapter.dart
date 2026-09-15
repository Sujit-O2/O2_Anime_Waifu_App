import 'dart:async';
import 'dart:io';

import '../platform_adapter.dart';

/// Android implementation that wraps existing MethodChannel-based code.
class AndroidAdapter implements PlatformAdapter {
  @override
  Future<void> initialize() async {}

  @override
  Future<void> dispose() async {}

  @override
  Future<void> speak(String text) async {
    // Delegate to existing TTS service (Groq Orpheus / flutter_tts)
    // This is handled in lib/utils/tts.dart
  }

  @override
  Future<bool> get isSpeaking async => false;

  @override
  Future<void> stopSpeaking() async {}

  @override
  Future<File> recordAudio({Duration maxDuration = const Duration(seconds: 20)}) async {
    throw UnsupportedError('Use existing SpeechService for Android recording');
  }

  @override
  Future<String> transcribe(File audioFile) async {
    throw UnsupportedError('Use existing SpeechService for Android transcription');
  }

  @override
  Stream<double> get microphoneAmplitude => const Stream.empty();

  @override
  bool get isRecording => false;

  @override
  Future<void> startWakeWordDetection(WakeWordCallback callback) async {}

  @override
  Future<void> stopWakeWordDetection() async {}

  @override
  bool get isWakeWordActive => false;

  @override
  Future<bool> launchApp(String appName) async {
    // Delegate to existing AndroidBridge / MethodChannel
    return false;
  }

  @override
  Future<List<AppInfo>> getInstalledApps() async => [];

  @override
  Future<void> openUrl(String url) async {}

  @override
  Future<SystemInfo> getSystemInfo() async => const SystemInfo();

  @override
  Future<void> showNotification({required String title, required String body, String? icon}) async {}

  @override
  Future<void> setClipboard(String text) async {}

  @override
  Future<String> getClipboard() async => '';

  @override
  Future<List<SongInfo>> scanMusicLibrary() async => [];

  @override
  Future<bool> hasPermission(String permission) async => true;

  @override
  Future<void> requestPermission(String permission) async {}
}
