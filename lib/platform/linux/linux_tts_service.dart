import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Linux TTS service using Piper (neural) with flite/espeak-ng fallback.
///
/// Piper produces natural-sounding speech using ONNX neural models.
/// Fallback chain: Piper → flite → espeak-ng
class LinuxTtsService {
  static const String _piperModelPath =
      '/home/sujit-02/.local/share/piper-voices/en/en_US/amy/medium/en_US-amy-medium.onnx';

  static const String _tempAudioPath = '/tmp/o2_waifu_tts.wav';

  Process? _currentProcess;
  bool _isSpeaking = false;

  bool get isSpeaking => _isSpeaking;

  Future<void> initialize() async {
    // Verify Piper is available
    final piperExists = await Process.run('which', ['piper']);
    if (piperExists.exitCode != 0) {
      stderr.writeln('[LinuxTts] WARNING: piper not found in PATH');
    }

    // Verify model exists
    final modelFile = File(_piperModelPath);
    if (!await modelFile.exists()) {
      stderr.writeln('[LinuxTts] WARNING: Piper model not found at $_piperModelPath');
    }
  }

  /// Convert text to speech and play it.
  Future<void> speak(String text) async {
    if (text.trim().isEmpty) return;

    // Try Piper first (best quality)
    try {
      await _speakPiper(text);
      return;
    } catch (e) {
      stderr.writeln('[LinuxTts] Piper failed: $e — trying flite');
    }

    // Fallback to flite
    try {
      await _speakFlite(text);
      return;
    } catch (e) {
      stderr.writeln('[LinuxTts] flite failed: $e — trying espeak-ng');
    }

    // Final fallback to espeak-ng
    await _speakEspeak(text);
  }

  /// Stop any currently playing audio.
  Future<void> stop() async {
    if (_currentProcess != null) {
      _currentProcess!.kill(ProcessSignal.sigterm);
      _currentProcess = null;
    }
    // Also kill aplay if running
    await Process.run('pkill', ['-f', 'aplay.*o2_waifu']);
    _isSpeaking = false;
  }

  Future<void> _speakPiper(String text) async {
    _isSpeaking = true;
    try {
      // Write text to temp file (Piper reads from stdin or file)
      final inputFile = File('/tmp/o2_waifu_tts_input.txt');
      await inputFile.writeAsString(text);

      // Run Piper to generate WAV
      final piperProc = await Process.start('piper', [
        '--model', _piperModelPath,
        '--output_file', _tempAudioPath,
      ]);
      // Pipe input file to piper stdin
      piperProc.stdin.addStream(inputFile.openRead());
      await piperProc.stdin.close();
      final piperExitCode = await piperProc.exitCode;
      final stderrOutput = await utf8.decodeStream(piperProc.stderr);

      if (piperExitCode != 0) {
        throw ProcessException('piper', ['--model', _piperModelPath],
            'Exit code $piperExitCode: $stderrOutput');
      }

      // Play the generated audio
      await _playAudio(_tempAudioPath);
    } finally {
      _isSpeaking = false;
    }
  }

  Future<void> _speakFlite(String text) async {
    _isSpeaking = true;
    try {
      final result = await Process.run('flite', [
        '-t', text,
        '-o', _tempAudioPath,
      ]);

      if (result.exitCode != 0) {
        throw ProcessException('flite', ['-t', text],
            'Exit code ${result.exitCode}: ${result.stderr}');
      }

      await _playAudio(_tempAudioPath);
    } finally {
      _isSpeaking = false;
    }
  }

  Future<void> _speakEspeak(String text) async {
    _isSpeaking = true;
    try {
      final result = await Process.run('espeak-ng', [
        '-w', _tempAudioPath,
        text,
      ]);

      if (result.exitCode != 0) {
        throw ProcessException('espeak-ng', ['-w', _tempAudioPath, text],
            'Exit code ${result.exitCode}: ${result.stderr}');
      }

      await _playAudio(_tempAudioPath);
    } finally {
      _isSpeaking = false;
    }
  }

  Future<void> _playAudio(String filePath) async {
    final audioFile = File(filePath);
    if (!await audioFile.exists()) {
      throw FileSystemException('Audio file not found', filePath);
    }

    _currentProcess = await Process.start('aplay', [filePath]);
    await _currentProcess!.exitCode;
    _currentProcess = null;
  }

  Future<void> dispose() async {
    await stop();
  }
}
