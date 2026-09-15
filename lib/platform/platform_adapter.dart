import 'dart:async';
import 'dart:io';

/// Callback for wake word detection.
typedef WakeWordCallback = void Function(int keywordIndex);

/// Basic app information from the system.
class AppInfo {
  final String name;
  final String packageName;
  final String? iconPath;

  const AppInfo({
    required this.name,
    required this.packageName,
    this.iconPath,
  });
}

/// System information about the current device.
class SystemInfo {
  final double? batteryLevel;
  final bool? isCharging;
  final String? networkType;
  final double? cpuUsage;
  final double? ramUsageMb;
  final String? osVersion;

  const SystemInfo({
    this.batteryLevel,
    this.isCharging,
    this.networkType,
    this.cpuUsage,
    this.ramUsageMb,
    this.osVersion,
  });
}

/// Song information from the music library.
class SongInfo {
  final String title;
  final String? artist;
  final String? album;
  final String filePath;
  final Duration? duration;

  const SongInfo({
    required this.title,
    this.artist,
    this.album,
    required this.filePath,
    this.duration,
  });
}

/// Abstract platform adapter that provides platform-specific functionality.
///
/// Each platform (Android, Linux) implements this interface to provide
/// native features like audio capture, TTS, STT, app launching, etc.
abstract class PlatformAdapter {
  /// Initialize the platform adapter and any required resources.
  Future<void> initialize();

  /// Release all resources held by the adapter.
  Future<void> dispose();

  // ── TTS (Text-to-Speech) ────────────────────────────────────────────────

  /// Convert text to speech and play it through the speaker.
  Future<void> speak(String text);

  /// Whether TTS is currently playing audio.
  Future<bool> get isSpeaking;

  /// Stop any currently playing TTS audio.
  Future<void> stopSpeaking();

  // ── STT (Speech-to-Text) ────────────────────────────────────────────────

  /// Record audio from the microphone for up to [maxDuration].
  /// Returns the recorded audio as a WAV file.
  Future<File> recordAudio({Duration maxDuration = const Duration(seconds: 20)});

  /// Transcribe an audio file to text.
  Future<String> transcribe(File audioFile);

  /// Stream of microphone amplitude levels (0.0 to 1.0).
  Stream<double> get microphoneAmplitude;

  /// Whether the microphone is currently recording.
  bool get isRecording;

  // ── Wake Word ───────────────────────────────────────────────────────────

  /// Start continuous wake word detection.
  /// Calls [callback] when the wake word is detected.
  Future<void> startWakeWordDetection(WakeWordCallback callback);

  /// Stop wake word detection.
  Future<void> stopWakeWordDetection();

  /// Whether wake word detection is currently active.
  bool get isWakeWordActive;

  // ── App Launcher ────────────────────────────────────────────────────────

  /// Launch an app by name. Returns true if successful.
  Future<bool> launchApp(String appName);

  /// Get a list of installed apps on the system.
  Future<List<AppInfo>> getInstalledApps();

  /// Open a URL in the default browser.
  Future<void> openUrl(String url);

  // ── System ──────────────────────────────────────────────────────────────

  /// Get current system information (battery, CPU, RAM, network).
  Future<SystemInfo> getSystemInfo();

  /// Show a desktop notification.
  Future<void> showNotification({
    required String title,
    required String body,
    String? icon,
  });

  /// Copy text to the clipboard.
  Future<void> setClipboard(String text);

  /// Get text from the clipboard.
  Future<String> getClipboard();

  // ── Music ───────────────────────────────────────────────────────────────

  /// Scan the system for music files.
  Future<List<SongInfo>> scanMusicLibrary();

  // ── Permissions (mostly no-op on Linux) ─────────────────────────────────

  /// Check if a permission is granted.
  Future<bool> hasPermission(String permission);

  /// Request a permission from the user.
  Future<void> requestPermission(String permission);
}
