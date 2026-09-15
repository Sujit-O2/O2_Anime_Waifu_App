import 'dart:async';
import 'dart:io';

import '../platform_adapter.dart';
import 'linux_audio_capture.dart';
import 'linux_tts_service.dart';
import 'linux_stt_service.dart';
import 'linux_app_launcher.dart';
import 'linux_notification.dart';
import 'linux_system_info.dart';
import 'linux_music_scanner.dart';
import 'linux_wake_word.dart';

/// Linux desktop implementation of the platform adapter.
///
/// Uses native Linux tools:
/// - TTS: Piper (neural) / flite / espeak-ng
/// - STT: Vosk (real-time offline)
/// - Audio: PipeWire / ALSA via arecord / aplay
/// - App launch: xdg-open + .desktop file scanning
/// - Notifications: D-Bus / notify-send
/// - System info: /proc, pactl, upower
class LinuxAdapter implements PlatformAdapter {
  final _audioCapture = LinuxAudioCapture();
  final _tts = LinuxTtsService();
  final _stt = LinuxSttService();
  final _appLauncher = LinuxAppLauncher();
  final _notifications = LinuxNotificationService();
  final _systemInfo = LinuxSystemInfo();
  final _musicScanner = LinuxMusicScanner();
  final _wakeWord = LinuxWakeWordDetector();

  @override
  Future<void> initialize() async {
    await _tts.initialize();
    await _stt.initialize();
  }

  @override
  Future<void> dispose() async {
    await _audioCapture.dispose();
    await _tts.dispose();
    await _stt.dispose();
    await stopWakeWordDetection();
  }

  // ── TTS ───────────────────────────────────────────────────────────────

  @override
  Future<void> speak(String text) => _tts.speak(text);

  @override
  Future<bool> get isSpeaking async => _tts.isSpeaking;

  @override
  Future<void> stopSpeaking() => _tts.stop();

  // ── STT ───────────────────────────────────────────────────────────────

  @override
  Future<File> recordAudio({Duration maxDuration = const Duration(seconds: 20)}) =>
      _audioCapture.record(maxDuration: maxDuration);

  @override
  Future<String> transcribe(File audioFile) => _stt.transcribe(audioFile);

  @override
  Stream<double> get microphoneAmplitude => _audioCapture.amplitudeStream;

  @override
  bool get isRecording => _audioCapture.isRecording;

  // ── Wake Word ─────────────────────────────────────────────────────────

  @override
  Future<void> startWakeWordDetection(WakeWordCallback callback) async {
    await _wakeWord.startDetection(callback);
  }

  @override
  Future<void> stopWakeWordDetection() async {
    await _wakeWord.stopDetection();
  }

  @override
  bool get isWakeWordActive => _wakeWord.isActive;

  // ── App Launcher ──────────────────────────────────────────────────────

  @override
  Future<bool> launchApp(String appName) => _appLauncher.launch(appName);

  @override
  Future<List<AppInfo>> getInstalledApps() => _appLauncher.getInstalledApps();

  @override
  Future<void> openUrl(String url) => _appLauncher.openUrl(url);

  // ── System ────────────────────────────────────────────────────────────

  @override
  Future<SystemInfo> getSystemInfo() => _systemInfo.getInfo();

  @override
  Future<void> showNotification({required String title, required String body, String? icon}) =>
      _notifications.show(title: title, body: body, icon: icon);

  @override
  Future<void> setClipboard(String text) async {
    final proc = await Process.start('xclip', ['-selection', 'clipboard']);
    proc.stdin.write(text);
    await proc.stdin.close();
    await proc.exitCode;
  }

  @override
  Future<String> getClipboard() async {
    final result = await Process.run('xclip', ['-selection', 'clipboard', '-o']);
    return result.stdout.toString().trim();
  }

  // ── Music ─────────────────────────────────────────────────────────────

  @override
  Future<List<SongInfo>> scanMusicLibrary() => _musicScanner.scan();

  // ── Permissions ───────────────────────────────────────────────────────

  @override
  Future<bool> hasPermission(String permission) async => true;

  @override
  Future<void> requestPermission(String permission) async {}
}
