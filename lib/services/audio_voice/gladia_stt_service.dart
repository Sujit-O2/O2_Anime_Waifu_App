import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'dart:io';
import 'package:anime_waifu/services/audio_voice/voice_emotion_service.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';

/// Gladia streaming STT service.
///
/// Flow:
///   1. POST /v2/live  →  get WebSocket URL
///   2. Open WebSocket →  stream raw audio chunks
///   3. Receive partial + final transcripts
///
/// Multi-key rotation for load-balancing / rate-limit resilience.
class GladiaSttService {
  final AudioRecorder _recorder = AudioRecorder();
  static final Random _rng = Random();

  Function(String)? onStatus;
  Function(String)? onError;
  Function(String, bool)? onResult;

  /// FEAT-AI-004: emotion detected in the final recorded WAV (16 kHz mono PCM,
  /// analyzed before the temp file is deleted). Null when the clip was too
  /// short/silent to classify. [onEmotion] fires with the same value.
  VoiceEmotion? lastEmotion;
  Function(VoiceEmotion)? onEmotion;

  bool listening = false;
  bool _available = false;
  bool _starting = false;
  bool _stopping = false;

  WebSocketChannel? _ws;
  StreamSubscription<dynamic>? _wsSub;
  Timer? _maxDurationTimer;
  Timer? _silenceTimer;
  String? _currentPath;
  DateTime? _startAt;
  DateTime? _lastTranscriptAt;

  // Accumulated transcript from partials
  String _accumulatedText = '';

  static const Duration _maxListenDuration = Duration(seconds: 50);
  static const Duration _silenceStopAfter = Duration(milliseconds: 2000);
  static const String _gladiaLiveUrl = 'https://api.gladia.io/v2/live';

  /// Returns all Gladia API keys from .env (comma-separated).
  List<String> get _allKeys {
    const raw = (bool.hasEnvironment('GladiaSTT') ? String.fromEnvironment('GladiaSTT') : null) ?? '';
    return raw
        .split(',')
        .map((k) => k.trim())
        .where((k) => k.isNotEmpty)
        .toList();
  }

  Future<void> init() async {
    _available = await _recorder.hasPermission();
  }

  Future<bool> startListening() async {
    if (listening || _starting || _stopping) return false;

    _starting = true;
    if (!_available) await init();
    if (!_available) {
      _starting = false;
      onError?.call('record_permission_denied');
      return false;
    }

    final keys = _allKeys;
    if (keys.isEmpty) {
      _starting = false;
      onError?.call('gladia_no_api_key');
      return false;
    }

    // Try each key until one works
    final startIdx = _rng.nextInt(keys.length);
    String? wsUrl;

    for (int attempt = 0; attempt < keys.length; attempt++) {
      final key = keys[(startIdx + attempt) % keys.length];
      wsUrl = await _initSession(key);
      if (wsUrl != null) break;
    }

    if (wsUrl == null) {
      _starting = false;
      onError?.call('gladia_session_init_failed');
      return false;
    }

    try {
      // Connect WebSocket
      final ws = WebSocketChannel.connect(Uri.parse(wsUrl));
      _ws = ws;
      await ws.ready;

      // Start recording PCM audio to stream
      final dir = await getTemporaryDirectory();
      final ts = DateTime.now().millisecondsSinceEpoch;
      final wavPath = '${dir.path}${Platform.pathSeparator}gladia_$ts.wav';
      _currentPath = wavPath;

      // Record as WAV 16kHz mono for streaming
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
          bitRate: 256000,
          echoCancel: true,
          noiseSuppress: true,
        ),
        path: wavPath,
      );

      listening = true;
      _starting = false;
      _startAt = DateTime.now();
      _lastTranscriptAt = DateTime.now();
      _accumulatedText = '';
      onStatus?.call('listening');

      // Listen for WebSocket messages
      _wsSub = ws.stream.listen(
        _handleWsMessage,
        onError: (error) {
          if (kDebugMode) {
            AppLogger.debug('Auto', '[GladiaSTT] WebSocket error: $error');
          }
          onError?.call('gladia_ws_error: $error');
        },
        onDone: () {
          if (kDebugMode)
            AppLogger.debug('Auto', '[GladiaSTT] WebSocket closed');
          if (listening) {
            // Server closed the connection — finalize
            _finalizeTranscription();
          }
        },
        cancelOnError: false,
      );

      // Stream audio chunks to WebSocket every 250ms
      _startAudioStreaming(wavPath);

      // Silence auto-stop: if no transcripts received for a while
      _silenceTimer?.cancel();
      _silenceTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
        if (!listening || _stopping) return;
        final now = DateTime.now();
        final lastActivity = _lastTranscriptAt ?? _startAt ?? now;
        if (now.difference(lastActivity) >= _silenceStopAfter) {
          stopListening();
        }
      });

      // Hard max-duration guard
      _maxDurationTimer?.cancel();
      _maxDurationTimer = Timer(_maxListenDuration, () {
        if (listening && !_stopping) stopListening();
      });

      return true;
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', '[GladiaSTT] Start error: $e');
      listening = false;
      _starting = false;
      onError?.call('gladia_start_failed: $e');
      return false;
    }
  }

  /// Initialise a Gladia live session and return the WebSocket URL.
  Future<String?> _initSession(String apiKey) async {
    try {
      final requestBody = jsonEncode({
        'encoding': 'wav/pcm',
        'sample_rate': 16000,
        'bit_depth': 16,
        'channels': 1,
        'model': 'fast',
        'language_config': {
          'languages': ['en'],
        },
      });

      final response = await secureHttpClient
          .post(
            Uri.parse(_gladiaLiveUrl),
            headers: {
              'Content-Type': 'application/json',
              'x-gladia-key': apiKey,
            },
            body: requestBody,
          )
          .timeout(const Duration(seconds: 8));
      final body = response.body;

      if (response.statusCode == 201 || response.statusCode == 200) {
        final decoded = jsonDecode(body);
        if (decoded is Map) {
          final url = decoded['url']?.toString();
          if (url != null && url.isNotEmpty) {
            if (kDebugMode)
              AppLogger.debug(
                'Auto',
                '[GladiaSTT] Session created, WebSocket URL obtained',
              );
            return url;
          }
        }
      }

      if (kDebugMode)
        AppLogger.debug(
          'Auto',
          '[GladiaSTT] Session init failed: ${response.statusCode} $body',
        );
      return null;
    } on TimeoutException {
      if (kDebugMode)
        AppLogger.debug('Auto', '[GladiaSTT] Session init timed out');
      return null;
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[GladiaSTT] Session init error: $e');
      return null;
    }
  }

  /// Periodically reads the growing WAV file and streams new bytes to WebSocket.
  void _startAudioStreaming(String wavPath) {
    // We'll read audio data from the file periodically and send chunks.
    // WAV header is 44 bytes — we skip it on first read.
    int bytesSent = 44; // Skip WAV header

    Timer.periodic(const Duration(milliseconds: 250), (timer) async {
      if (!listening || _stopping || _ws == null) {
        timer.cancel();
        return;
      }

      try {
        final file = File(wavPath);
        if (!await file.exists()) return;

        final length = await file.length();
        if (length <= bytesSent) return; // No new data

        // Read new chunk
        final raf = await file.open(mode: FileMode.read);
        await raf.setPosition(bytesSent);
        final newBytes = await raf.read(length - bytesSent);
        await raf.close();

        if (newBytes.isNotEmpty) {
          // Send as base64 JSON message
          _ws?.sink.add(
            jsonEncode({
              'type': 'audio_chunk',
              'data': {'chunk': base64Encode(newBytes)},
            }),
          );
          bytesSent = length;
        }
      } catch (e) {
        // File might be locked by recorder — just retry next cycle
      }
    });
  }

  void _handleWsMessage(dynamic message) {
    try {
      final textMsg = message is String
          ? message
          : (message is List<int>
              ? utf8.decode(message)
              : message?.toString() ?? '');
      if (textMsg.isEmpty) return;
      final decoded = jsonDecode(textMsg);
      if (decoded is! Map) return;
      final data = Map<String, dynamic>.from(decoded);
      final type = data['type'] as String? ?? '';

      if (type == 'transcript') {
        final rawTranscription = data['data'];
        final transcription = rawTranscription is Map
            ? Map<String, dynamic>.from(rawTranscription)
            : <String, dynamic>{};
        final isFinal = transcription['is_final'] as bool? ?? false;

        String text = '';
        final utterance = transcription['utterance'];
        if (utterance is String) {
          text = utterance;
        } else if (utterance is Map) {
          text = utterance['text']?.toString() ?? '';
        } else {
          text = transcription['transcript']?.toString() ?? '';
        }
        text = text.trim();

        if (text.isNotEmpty) {
          _lastTranscriptAt = DateTime.now();

          if (isFinal) {
            if (_accumulatedText.isNotEmpty) {
              _accumulatedText += ' $text';
            } else {
              _accumulatedText = text;
            }
            // Emit partial update with accumulated text
            onResult?.call(_accumulatedText.trim(), false);
          } else {
            // Partial — show accumulated + current partial
            final display = _accumulatedText.isNotEmpty
                ? '${_accumulatedText.trim()} $text'
                : text;
            onResult?.call(display.trim(), false);
          }
        }
      } else if (type == 'error') {
        final errorMsg =
            data['data']?['message'] ?? data['message'] ?? 'Unknown error';
        if (kDebugMode)
          AppLogger.debug('Auto', '[GladiaSTT] Server error: $errorMsg');
        onError?.call('gladia_server_error: $errorMsg');
      }
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', '[GladiaSTT] Parse error: $e');
    }
  }

  Future<void> stopListening() async {
    if (!listening || _stopping) return;
    _stopping = true;

    _silenceTimer?.cancel();
    _maxDurationTimer?.cancel();

    // Send stop signal
    try {
      _ws?.sink.add(jsonEncode({'type': 'stop_recording'}));
      // Give server a moment to send final transcript          await Future.delayed(const Duration(milliseconds: 500));
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[GladiaSTT] stop signal failed: $e');
    }

    // Stop recording
    try {
      await _recorder.stop();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[GladiaSTT] Recorder stop error: $e');
    }

    _finalizeTranscription();
  }

  void _finalizeTranscription() {
    listening = false;
    _stopping = false;
    _starting = false;
    onStatus?.call('done');

    // Close WebSocket
    _wsSub?.cancel();
    _wsSub = null;
    try {
      _ws?.sink.close();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[GladiaSTT] finalize ws close failed: $e');
    }
    _ws = null;

    // FEAT-AI-004: analyze the recorded WAV (16 kHz mono PCM) for emotion
    // before the temp file is deleted, so chat can prefix the AI message
    // with a comforting/enthusiastic tone and show the emotion chip.
    _analyzeEmotionFromFile();

    // Emit final result
    final finalText = _accumulatedText.trim();
    onResult?.call(finalText, true);
    _accumulatedText = '';

    // Cleanup temp file
    if (_currentPath case final path?) {
      _deleteFile(path);
      _currentPath = null;
    }
    _startAt = null;
    _lastTranscriptAt = null;
  }

  Future<void> cancel() async {
    _silenceTimer?.cancel();
    _maxDurationTimer?.cancel();
    unawaited(_wsSub?.cancel());
    _wsSub = null;

    try {
      unawaited(_ws?.sink.close());
    } catch (e) {
      if (kDebugMode) {
        AppLogger.debug('Auto', '[GladiaSTT] cancel ws close failed: $e');
      }
    }
    _ws = null;

    try {
      if (listening) await _recorder.stop();
    } catch (e) {
      if (kDebugMode) {
        AppLogger.debug('Auto', '[GladiaSTT] cancel recorder stop failed: $e');
      }
    }

    listening = false;
    _starting = false;
    _stopping = false;
    _accumulatedText = '';

    if (_currentPath case final path?) {
      _deleteFile(path);
      _currentPath = null;
    }
    _startAt = null;
    _lastTranscriptAt = null;

    onStatus?.call('notListening');
  }

  Future<bool> recover() async {
    await cancel();
    await init();
    return _available;
  }

  /// Reads the current WAV file and runs [VoiceEmotionService] on its PCM.
  /// Best-effort: any failure (missing/locked file) leaves [lastEmotion]
  /// null and never disturbs transcription.
  void _analyzeEmotionFromFile() {
    final path = _currentPath;
    if (path == null || path.isEmpty) return;
    try {
      final bytes = File(path).readAsBytesSync();
      final emotion = VoiceEmotionService.analyzeWavBytes(bytes);
      if (emotion != null) {
        lastEmotion = emotion;
        onEmotion?.call(emotion);
      }
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[GladiaSTT] emotion analysis failed: $e');
    }
  }

  void _deleteFile(String path) {
    () async {
      try {
        final f = File(path);
        if (await f.exists()) await f.delete();
      } catch (e) {
        if (kDebugMode)
          AppLogger.debug('Auto', '[GladiaSTT] _deleteFile failed: $e');
      }
    }();
  }
}
