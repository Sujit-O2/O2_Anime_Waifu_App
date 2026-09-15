import 'dart:async';
import 'dart:io';

/// Linux audio capture using ALSA/PipeWire via arecord.
class LinuxAudioCapture {
  Process? _currentProcess;
  final _amplitudeController = StreamController<double>.broadcast();
  bool _isRecording = false;

  Stream<double> get amplitudeStream => _amplitudeController.stream;
  bool get isRecording => _isRecording;

  /// Record audio from the default microphone.
  ///
  /// Records 16kHz mono WAV format suitable for STT processing.
  /// Stops after [maxDuration] or when the process is killed.
  Future<File> record({Duration maxDuration = const Duration(seconds: 20)}) async {
    if (_isRecording) {
      throw StateError('Already recording');
    }

    final outputPath = '/tmp/o2_waifu_recording.wav';

    // Remove old recording if it exists
    final outFile = File(outputPath);
    if (await outFile.exists()) await outFile.delete();

    _isRecording = true;

    try {
      // Use arecord for 16kHz mono WAV recording
      _currentProcess = await Process.start('arecord', [
        '-f', 'S16_LE',       // 16-bit signed little-endian
        '-r', '16000',        // 16kHz sample rate (standard for STT)
        '-c', '1',            // Mono
        '-t', 'wav',          // WAV format
        '-d', maxDuration.inSeconds.toString(),
        '-D', 'default',      // Default PulseAudio/ALSA device
        outputPath,
      ]);

      // Monitor recording process
      _currentProcess!.stdout.listen((_) {});
      _currentProcess!.stderr.listen((_) {});

      // Wait for recording to complete or timeout
      await _currentProcess!.exitCode.timeout(
        maxDuration + const Duration(seconds: 2),
        onTimeout: () {
          _currentProcess?.kill(ProcessSignal.sigterm);
          return -1;
        },
      );
    } finally {
      _isRecording = false;
      _currentProcess = null;
    }

    // Verify the file was created
    if (!await outFile.exists()) {
      throw FileSystemException('Recording failed — output file not created');
    }

    return outFile;
  }

  /// Stop recording early.
  void stop() {
    if (_isRecording && _currentProcess != null) {
      _currentProcess!.kill(ProcessSignal.sigterm);
    }
  }

  /// Dispose resources.
  Future<void> dispose() async {
    stop();
    await _amplitudeController.close();
  }
}
