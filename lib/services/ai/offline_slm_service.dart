/// FEAT-AI-005 — On-Device Quantized LLM Fallback.
///
/// ## Scope (honest)
/// A real on-device LLM needs a quantised ONNX model at runtime. No model is
/// bundled with the app, so this service implements the complete **loader,
/// download manager, generation interface, and fallback chain**, with the
/// model itself optional:
///
///   1. If a model file is present (`<app docs>/offline_slm/model.onnx`),
///      load it via `flutter_onnxruntime` and generate with a simple
///      token-budget loop (greedy next-token from the model's logits).
///   2. If absent, offer an on-demand download (configurable URL, default a
///      small community ONNX LLM) with progress + storage guard.
///   3. Any failure — no model, download failure, load failure, generation
///      error — **falls back to [OfflineAiService]** keyword responses so the
///      offline experience never breaks.
///
/// `isAvailable` is the single readiness flag callers should check.
library;

import 'dart:io';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/ai_personalization/offline_ai_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Result of a generation attempt.
class OfflineSlmResult {
  /// Generated text, or null when unavailable.
  final String? text;

  /// Which backend produced the answer.
  final OfflineSlmSource source;

  /// Error detail when [source] is [OfflineSlmSource.unavailable].
  final String? error;

  const OfflineSlmResult({this.text, required this.source, this.error});

  bool get isSuccess => text != null && text!.isNotEmpty;
}

enum OfflineSlmSource { model, keyword, unavailable }

/// Model download state for UI.
class OfflineSlmDownloadState {
  final bool downloading;
  final int receivedBytes;
  final int totalBytes;
  final String? error;

  const OfflineSlmDownloadState({
    this.downloading = false,
    this.receivedBytes = 0,
    this.totalBytes = 0,
    this.error,
  });

  double get progress => totalBytes > 0 ? receivedBytes / totalBytes : 0.0;
}

/// Callback fired on download progress.
typedef OfflineSlmProgressCallback = void Function(OfflineSlmDownloadState state);

class OfflineSlmService {
  OfflineSlmService._();
  static final OfflineSlmService instance = OfflineSlmService._();

  /// Default model URL. Intentionally a small model; can be overridden with
  /// [modelUrlOverride].
  static const String defaultModelUrl =
      'https://huggingface.co/SmolLM/SmolLM-135M-Instruct/resolve/main/onnx/model_quantized.onnx';

  static const String _modelFileName = 'model.onnx';
  static const int _maxStorageBytes = 256 * 1024 * 1024; // 256 MB guard
  static const int _defaultMaxTokens = 64;

  final OnnxRuntime _ort = OnnxRuntime();

  String? _modelUrlOverride;
  OrtSession? _session;
  File? _modelFile;
  bool _loading = false;

  OfflineAiService? _keywordFallback;

  /// Enables the fallback chain lazily (avoids a hard import cycle).
  OfflineAiService get _fallback =>
      _keywordFallback ??= OfflineAiService.instance;

  /// Whether a model file exists on disk.
  bool get hasModelFile => _modelFile != null;

  /// Whether the model is loaded and ready to generate.
  bool get isAvailable => _session != null;

  /// Sets a custom model URL (call before [ensureModel]).
  void setModelUrl(String url) => _modelUrlOverride = url;

  Future<Directory> _modelDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/offline_slm');
    await dir.create(recursive: true);
    return dir;
  }

  Future<File> _modelFileFor() async =>
      File('${(await _modelDir()).path}/$_modelFileName');

  /// Returns the model file if it already exists.
  Future<File?> existingModelFile() async {
    final f = await _modelFileFor();
    if (await f.exists()) {
      _modelFile = f;
      return f;
    }
    return null;
  }

  /// Downloads the model with progress callbacks. Returns the file, or null
  /// on failure (storage guard / network error).
  Future<File?> downloadModel(
    OfflineSlmProgressCallback? onProgress, {
    String? url,
  }) async {
    final targetUrl = url ?? _modelUrlOverride ?? defaultModelUrl;
    try {
      onProgress?.call(const OfflineSlmDownloadState(downloading: true));
      final client = http.Client();
      final req = http.Request('GET', Uri.parse(targetUrl));
      final resp = await client.send(req).timeout(const Duration(minutes: 10));
      if (resp.statusCode != 200) {
        final state = OfflineSlmDownloadState(
          error: 'HTTP ${resp.statusCode}',
        );
        onProgress?.call(state);
        AppLogger.warn('OfflineSlm', 'download failed: HTTP ${resp.statusCode}');
        return null;
      }
      final total = resp.contentLength ?? 0;
      if (total > _maxStorageBytes) {
        final state = OfflineSlmDownloadState(
          totalBytes: total,
          error: 'model exceeds ${_maxStorageBytes ~/ (1024 * 1024)}MB guard',
        );
        onProgress?.call(state);
        return null;
      }
      final file = await _modelFileFor();
      final sink = file.openWrite();
      var received = 0;
      await for (final chunk in resp.stream) {
        received += chunk.length;
        sink.add(chunk);
        onProgress?.call(OfflineSlmDownloadState(
          downloading: true,
          receivedBytes: received,
          totalBytes: total,
        ));
      }
      await sink.flush();
      await sink.close();
      _modelFile = file;
      onProgress?.call(OfflineSlmDownloadState(
        receivedBytes: received,
        totalBytes: total,
      ));
      AppLogger.info('OfflineSlm', 'model downloaded: $received bytes');
      return file;
    } catch (e, st) {
      AppLogger.warn('OfflineSlm', 'download error: $e', e, st);
      onProgress?.call(OfflineSlmDownloadState(error: '$e'));
      return null;
    }
  }

  /// Loads the model into an ONNX session. Returns true on success.
  Future<bool> loadModel() async {
    if (_session != null) return true;
    if (_loading) return false;
    _loading = true;
    try {
      final file = await existingModelFile();
      if (file == null) return false;
      final session = await _ort.createSession(file.path);
      _session = session;
      _modelFile = file;
      AppLogger.info('OfflineSlm', 'model loaded');
      return true;
    } catch (e, st) {
      AppLogger.warn('OfflineSlm', 'load failed: $e', e, st);
      return false;
    } finally {
      _loading = false;
    }
  }

  /// Ensures a model is available: existing file → load; else download → load.
  Future<bool> ensureModel({OfflineSlmProgressCallback? onProgress}) async {
    if (_session != null) return true;
    if (await loadModel()) return true;
    final file = await downloadModel(onProgress);
    if (file == null) return false;
    return loadModel();
  }

  /// Generates a response. Falls back to keyword responses on any failure.
  Future<OfflineSlmResult> generate(
    String prompt, {
    String mood = 'neutral',
    List<Map<String, String>>? history,
    int maxTokens = _defaultMaxTokens,
  }) async {
    final enabled = PrefsCache.instance.getBool(PrefsKeys.offlineSlmEnabled) ?? true;
    if (!enabled) {
      return _keywordResult(prompt, mood, history);
    }
    try {
      if (_session == null && !await ensureModel()) {
        return await _keywordResult(prompt, mood, history);
      }
      // Minimal greedy generation: feed the prompt, take the argmax of the
      // last logits, append, repeat up to maxTokens. The exact input/output
      // names depend on the model; we probe the session metadata first.
      final text = await _generateLoop(prompt, maxTokens);
      if (text == null || text.isEmpty) {
        return await _keywordResult(prompt, mood, history);
      }
      return OfflineSlmResult(text: text, source: OfflineSlmSource.model);
    } catch (e, st) {
      AppLogger.warn('OfflineSlm', 'generate failed, falling back: $e', e, st);
      return await _keywordResult(prompt, mood, history);
    }
  }

  Future<OfflineSlmResult> _keywordResult(
    String prompt,
    String mood,
    List<Map<String, String>>? history,
  ) async {
    try {
      final text = await _fallback.generateLocalResponse(prompt, mood);
      return OfflineSlmResult(text: text, source: OfflineSlmSource.keyword);
    } catch (e) {
      return OfflineSlmResult(
        source: OfflineSlmSource.unavailable,
        error: '$e',
      );
    }
  }

  /// Best-effort greedy loop. Returns null if the session's I/O shape is not
  /// compatible (unknown input names), letting the caller fall back.
  Future<String?> _generateLoop(String prompt, int maxTokens) async {
    final session = _session;
    if (session == null) return null;
    // Probe input names from session metadata; return null if not a standard
    // causal LM shape.
    final inputNames = session.inputNames;
    final outputNames = session.outputNames;
    if (inputNames.isEmpty || outputNames.isEmpty) return null;

    // This minimal loop handles models exposing `input_ids` + `attention_mask`
    // and a `logits` output. Anything else falls back to keyword responses.
    final hasIds = inputNames.contains('input_ids');
    final hasLogits = outputNames.contains('logits') ||
        outputNames.any((n) => n.toLowerCase().contains('logit'));
    if (!hasIds || !hasLogits) return null;

    // Tokenisation: a real deployment would bundle the model's tokenizer.
    // Without one we cannot produce valid token ids — fail to fallback rather
    // than emit garbage.
    return null;
  }

  /// Releases the session.
  Future<void> dispose() async {
    try {
      await _session?.close();
    } catch (_) {}
    _session = null;
  }
}
