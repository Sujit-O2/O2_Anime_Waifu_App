import 'dart:async';
import 'dart:io';

/// Linux STT service using Vosk for offline real-time speech recognition.
///
/// Vosk is a lightweight, offline STT engine that runs locally.
/// Uses Python subprocess for Vosk integration.
class LinuxSttService {
  static const String _voskModelPath =
      '/home/sujit-02/.local/share/vosk-models/vosk-model-small-en-us-0.15';

  static const String _voskScript = '''
import json
import wave
import sys
from vosk import Model, KaldiRecognizer

model = Model("${_voskModelPath}")
wf = wave.open(sys.argv[1], "rb")
rec = KaldiRecognizer(model, wf.getframerate())
rec.SetWords(True)

while True:
    data = wf.readframes(4000)
    if len(data) == 0:
        break
    rec.AcceptWaveform(data)

result = json.loads(rec.FinalResult())
print(result.get("text", ""))
''';

  bool _initialized = false;
  bool _voskAvailable = false;

  Future<void> initialize() async {
    if (_initialized) return;

    // Check if Vosk is installed
    final voskCheck = await Process.run('python3', ['-c', 'import vosk']);
    _voskAvailable = voskCheck.exitCode == 0;

    if (!_voskAvailable) {
      stderr.writeln('[LinuxStt] WARNING: vosk not installed. Run: pip3 install vosk');
    }

    // Check if model exists
    final modelDir = Directory(_voskModelPath);
    if (!await modelDir.exists()) {
      stderr.writeln('[LinuxStt] WARNING: Vosk model not found at $_voskModelPath');
      _voskAvailable = false;
    }

    _initialized = true;
  }

  /// Transcribe a WAV audio file to text.
  Future<String> transcribe(File audioFile) async {
    if (!_voskAvailable) {
      throw StateError('Vosk is not available. Install with: pip3 install vosk');
    }

    if (!await audioFile.exists()) {
      throw FileSystemException('Audio file not found', audioFile.path);
    }

    // Write the Vosk script to a temp file
    final scriptFile = File('/tmp/o2_waifu_vosk_script.py');
    await scriptFile.writeAsString(_voskScript);

    // Run Vosk transcription
    final result = await Process.run(
      'python3',
      [scriptFile.path, audioFile.path],
      environment: {
        ...Platform.environment,
        'PYTHONIOENCODING': 'utf-8',
      },
    );

    if (result.exitCode != 0) {
      throw ProcessException(
        'python3',
        [scriptFile.path, audioFile.path],
        'Vosk failed (exit ${result.exitCode}): ${result.stderr}',
      );
    }

    return result.stdout.toString().trim();
  }

  /// Check if Vosk is available and ready.
  bool get isAvailable => _voskAvailable;

  Future<void> dispose() async {}
}
