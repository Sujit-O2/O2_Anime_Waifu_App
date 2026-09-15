import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../platform_adapter.dart';

/// Linux wake word detection using openWakeWord (Python ONNX inference).
///
/// Spawns `arecord` to capture 16kHz mono raw audio and pipes it into
/// a Python script running the openWakeWord model. When the wake word
/// ("hey jarvis") is detected, the provided [WakeWordCallback] is invoked.
class LinuxWakeWordDetector {
  Process? _arecordProcess;
  Process? _pythonProcess;
  bool _isRunning = false;

  bool get isActive => _isRunning;

  /// Start continuous wake word detection.
  ///
  /// Audio is captured via `arecord` in raw S16_LE format at 16kHz mono,
  /// piped directly into the Python openWakeWord detector. Detection
  /// results are read from the Python script's stdout.
  Future<void> startDetection(WakeWordCallback callback) async {
    if (_isRunning) return;
    _isRunning = true;

    try {
      // Resolve the Python wake word script path.
      // Check ~/.local/share/wakeword/detect.py first, then fall back
      // to a bundled asset path.
      final homeDir = Platform.environment['HOME'] ?? '/tmp';
      final scriptPath = '$homeDir/.local/share/wakeword/detect.py';
      final scriptFile = File(scriptPath);

      if (!await scriptFile.exists()) {
        _isRunning = false;
        throw FileSystemException(
          'Wake word script not found at $scriptPath',
        );
      }

      // Spawn the Python detector — its stdin receives raw PCM audio.
      _pythonProcess = await Process.start(
        'python3',
        [scriptPath],
        environment: {'PYTHONUNBUFFERED': '1'},
      );

      // Read detection output from the Python script.
      _pythonProcess!.stdout
          .transform(const Utf8Decoder())
          .transform(const LineSplitter())
          .listen(
        (line) {
          if (line.startsWith('DETECTED:')) {
            // Format: DETECTED:<model_name>:<score>
            callback(0);
          }
        },
      );

      // Log Python stderr for debugging.
      _pythonProcess!.stderr
          .transform(const Utf8Decoder())
          .transform(const LineSplitter())
          .listen((line) async {
        if (line.contains('ready')) {
          // Python script is ready — start feeding audio.
          await _startAudioCapture();
        }
      });

      // Wait briefly for the Python script to initialise.
      await Future<void>.delayed(const Duration(milliseconds: 500));
    } catch (e) {
      _isRunning = false;
      rethrow;
    }
  }

  /// Begin capturing microphone audio via arecord and pipe it to Python.
  Future<void> _startAudioCapture() async {
    _arecordProcess = await Process.start(
      'arecord',
      [
        '-f', 'S16_LE', // 16-bit signed little-endian
        '-r', '16000', // 16 kHz sample rate
        '-c', '1', // Mono
        '-t', 'raw', // Raw PCM (no WAV header)
        '-D', 'default', // Default ALSA device
      ],
    );

    // Pipe arecord stdout → Python stdin.
    _arecordProcess!.stdout.listen(
      (data) {
        if (_pythonProcess != null && _isRunning) {
          try {
            _pythonProcess!.stdin.add(data);
          } catch (_) {
            // Process already exited.
          }
        }
      },
      onDone: () {
        if (_isRunning) stopDetection();
      },
    );
  }

  /// Stop all wake word detection processes.
  Future<void> stopDetection() async {
    if (!_isRunning) return;
    _isRunning = false;

    // Kill arecord first to stop audio flow.
    _arecordProcess?.kill(ProcessSignal.sigterm);
    await _arecordProcess?.exitCode;
    _arecordProcess = null;

    // Close Python stdin so the script exits.
    try {
      await _pythonProcess?.stdin.close();
    } catch (_) {}
    _pythonProcess?.kill(ProcessSignal.sigterm);
    await _pythonProcess?.exitCode;
    _pythonProcess = null;
  }
}
