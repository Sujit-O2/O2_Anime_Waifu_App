import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:injectable/injectable.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/services/app_log.dart';
import 'package:anime_waifu/services/ai/response_gate.dart';
import 'package:anime_waifu/services/ai/ai_request_context_limiter.dart';
import 'package:anime_waifu/services/ai/kilo_gateway_service.dart';
import 'package:anime_waifu/services/ai/nvidia_nim_service.dart';
import 'package:anime_waifu/services/ai/ai_horde_service.dart';
import 'package:anime_waifu/services/ai/openai_sse_stream.dart';
import 'package:anime_waifu/services/ai/openrouter_service.dart';
import 'package:anime_waifu/services/ai/offline_slm_service.dart';
import 'package:anime_waifu/services/ai_personalization/offline_ai_service.dart';
import 'package:anime_waifu/services/database_storage/long_term_memory_db.dart';
import 'package:anime_waifu/services/email/email_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:http/http.dart' as http;
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/services/profile/profile_context_builder.dart';
import 'package:anime_waifu/services/profile/profile_service.dart';

/// Self-refreshing HTTP client manager.
///
/// Keeps a single [CertificatePinningClient] alive for connection reuse.
/// If a request fails with a connection-closed / socket error, it
/// automatically disposes the stale client and creates a fresh one so the
/// next request (or the current retry) gets a healthy connection.
class _HttpClientManager {
  http.Client _client = CertificatePinningClient();
  DateTime _createdAt = DateTime.now();
  static const Duration _maxAge = Duration(minutes: 10);

  http.Client get client {
    // Proactively refresh the client every 10 minutes to avoid stale sockets.
    if (DateTime.now().difference(_createdAt) > _maxAge) {
      _refresh('max-age exceeded');
    }
    return _client;
  }

  /// Call this when a request fails with a socket/connection error so the
  /// next request gets a brand-new TCP connection.
  void refresh() => _refresh('connection error detected');

  void _refresh(String reason) {
    AppLogger.debug('HttpClient', 'Refreshing HTTP client — $reason');
    try {
      _client.close();
    } catch (e, st) {
      AppLogger.debug('HttpClient', 'Client close failed: $e');
      AppLogger.error('HttpClient', 'Client close failed', e, st);
    }
    _client = CertificatePinningClient();
    _createdAt = DateTime.now();
  }
}

final _HttpClientManager _clientManager = _HttpClientManager();

/// #267: release the shared HTTP client (and its pinned-certificate engine)
/// when the app is torn down, so sockets aren't leaked. Call from the app's
/// lifecycle `dispose()`.
void disposeHttpClient() => _clientManager._refresh('app dispose');

class _CachedResponse {
  final String content;
  final DateTime time;

  const _CachedResponse(this.content, this.time);
}

/// Groq API
@lazySingleton
class ApiService {
  static final _secureRandom = Random.secure();

  /// C54 / AI-012 — honest sentinel for "the provider answered, but the model
  /// produced NO text". Kept as a named constant (return contract of
  /// [sendConversation] is unchanged) so call sites and tests can refer to it
  /// instead of hard-coding a magic string. The empty-content path that
  /// yields it now routes through [ResponseGate] so the condition is
  /// classified and logged instead of silently pretending the model replied.
  static const String emptyResponseSentinel =
      ResponseGate.emptyResponseSentinel;

  static const ResponseGate _responseGate = ResponseGate();

  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  final _defaultUrl = ApiConfig.defaultApiUrl;
  // Dynamic timeout handled by _getDynamicTimeout

  Duration _getDynamicTimeout(String modelName, {Duration? minimumTimeout}) {
    final base = minimumTimeout ?? _baseTimeoutFor(modelName);
    // AB83: adaptive timeouts — scale the per-model base by the rolling
    // average of real request latencies (tighten when fast, widen when slow,
    // clamped to [6 s, 2× base]) instead of trusting fixed 6–8 s guesses.
    if (_responseLatencyMs.isEmpty) return base;
    final avg =
        _responseLatencyMs.reduce((a, b) => a + b) / _responseLatencyMs.length;
    final minMs = minimumTimeout == null ? 6000 : base.inMilliseconds;
    final scaled = (base.inMilliseconds * (avg / 4000)).round().clamp(
      minMs,
      base.inMilliseconds * 2,
    );
    return Duration(milliseconds: scaled);
  }

  Duration _baseTimeoutFor(String modelName) {
    final lower = modelName.toLowerCase();
    if (lower.contains('120b') ||
        lower.contains('70b') ||
        lower.contains('opus') ||
        lower.contains('pro')) {
      return const Duration(seconds: 35);
    } else if (lower.contains('32b') || lower.contains('sonnet')) {
      return const Duration(seconds: 20);
    }
    return const Duration(seconds: 12);
  }

  /// AB83: rolling window of completed request latencies driving [_getDynamicTimeout].
  final List<int> _responseLatencyMs = <int>[];
  static const int _kLatencyWindow = 20;

  void _recordLatency(int ms) {
    _responseLatencyMs.add(ms);
    if (_responseLatencyMs.length > _kLatencyWindow) {
      _responseLatencyMs.removeAt(0);
    }
  }

  /// Simple response cache — prevents duplicate API calls for identical
  /// messages sent within 30 seconds (e.g., double-tap send)
  // LinkedHashMap used for O(1) LRU eviction.
  final Map<String, _CachedResponse> _responseCache = {};
  static const int _maxCacheSize = 10;
  static const Duration _cacheTtl = Duration(seconds: 30);
  String _apiKeyOverride = '';
  String _modelOverride = '';
  String _urlOverride = '';

  String get _effectiveApiKey {
    if (_apiKeyOverride.trim().isNotEmpty) return _apiKeyOverride.trim();
    return AppConfig().groqApiKey.trim();
  }

  String get _effectiveModel {
    if (_modelOverride.trim().isNotEmpty) return _modelOverride.trim();
    return 'openai/gpt-oss-120b';
  }

  String get _effectiveUrl {
    if (_urlOverride.trim().isNotEmpty) return _urlOverride.trim();
    return _defaultUrl;
  }

  bool get hasApiKey =>
      _effectiveApiKey.isNotEmpty ||
      AppConfig().preferKiloGateway ||
      AppConfig().hasNvidiaApiKey ||
      OpenRouterService.instance.isConfigured;

  void configure({
    String? apiKeyOverride,
    String? modelOverride,
    String? urlOverride,
    String? brevoApiKeyOverride,
    String? resendApiKeyOverride,
  }) {
    if (apiKeyOverride != null) {
      _apiKeyOverride = apiKeyOverride;
    }
    if (modelOverride != null) {
      _modelOverride = modelOverride;
    }
    if (urlOverride != null) {
      _urlOverride = urlOverride;
    }
    // Keep EmailService in sync
    EmailService.instance.configure(
      brevoApiKeyOverride: brevoApiKeyOverride,
      resendApiKeyOverride: resendApiKeyOverride,
    );
  }

  Future<String> sendConversation(
    List<Map<String, dynamic>> messages, {
    String? modelOverride,
    bool includeCompanionContext = true,
    Duration? requestTimeout,
  }) async {
    final reply = await AppLog.withCorrelationId<String>(
      () => _sendConversation(
        messages,
        modelOverride: modelOverride,
        includeCompanionContext: includeCompanionContext,
        requestTimeout: requestTimeout,
      ),
    );
    return enforceReplyLength(sanitizeAssistantReply(reply));
  }

  static const List<String> _groqFallbackModels = [
    'openai/gpt-oss-120b',
    'openai/gpt-oss-20b',
    'meta-llama/llama-4-maverick-17b-128e-instruct',
    'meta-llama/llama-4-scout-17b-16e-instruct',
    'llama-3.3-70b-versatile',
    'qwen/qwen3-32b',
    'moonshotai/kimi-k2-instruct',
  ];

  static bool _isShortModeEnabled() {
    try {
      return (PrefsCache.instance.getString('response_length_mode_v1') ??
              'Normal') ==
          'Short';
    } catch (_) {
      return false;
    }
  }

  /// Streams assistant text chunks. Groq is the default provider; Kilo is
  /// tried first only for an explicit `AI_PROVIDER=kilo`, otherwise Kilo is
  /// the keyless fallback after Groq.
  Stream<String> streamConversation(
    List<Map<String, dynamic>> messages, {
    String? modelOverride,
    bool includeCompanionContext = true,
    Duration? requestTimeout,
    bool Function()? isCancelled,
  }) async* {
    if (messages.isEmpty) {
      throw Exception('No messages provided for conversation');
    }
    if (isCancelled?.call() == true) return;

    final prep = await _prepareMessages(
      messages,
      includeCompanionContext: includeCompanionContext,
    );
    final preparedMessages = prep.messages;
    final offlineMood = prep.offlineMood;

    if (await _isOffline()) {
      final offlineReply = await _generateOfflineReply(
        preparedMessages,
        offlineMood,
      );
      final cleaned = enforceReplyLength(sanitizeAssistantReply(offlineReply));
      if (cleaned.isNotEmpty) yield cleaned;
      return;
    }

    final cacheKey = _cacheKeyFor(preparedMessages);
    final cached = _readCache(cacheKey);
    if (cached != null) {
      final cleaned = enforceReplyLength(sanitizeAssistantReply(cached));
      if (cleaned.isNotEmpty) yield cleaned;
      return;
    }

    final keys = _parseKeys();
    final config = AppConfig();

    Future<void> recordSuccess(String fullReply) async {
      final cleaned = fullReply.trim();
      if (cleaned.isEmpty) return;
      final userMsg = preparedMessages.last['content']?.toString() ?? '';
      if (userMsg.isNotEmpty) {
        unawaited(_updateBrainArchitecture(userMsg));
        unawaited(LongTermMemoryDb.extractAndSave(userMsg, cleaned));
      }
      _writeCache(cacheKey, cleaned);
    }

    Stream<String> tryOpenRouter() => OpenRouterService.instance.streamComplete(
      preparedMessages,
      isCancelled: isCancelled,
    );

    Stream<String> tryKilo() => KiloGatewayService.instance.streamComplete(
      preparedMessages,
      isCancelled: isCancelled,
    );

    final shortMode = _isShortModeEnabled();
    final shortBuf = StringBuffer();
    bool shortLimitReached() {
      if (!shortMode) return false;
      final s = shortBuf.toString();
      if (s.length >= 180) return true;
      final sentenceCount = RegExp(r'[.!?](?:\s|$)').allMatches(s).length;
      return sentenceCount >= 2;
    }

    if (config.preferOpenRouter && OpenRouterService.instance.isConfigured) {
      final buf = StringBuffer();
      await for (final chunk in tryOpenRouter()) {
        if (isCancelled?.call() == true) return;
        buf.write(chunk);
        shortBuf.write(chunk);
        yield chunk;
        if (shortLimitReached()) break;
      }
      if (buf.isNotEmpty) {
        await recordSuccess(buf.toString());
        return;
      }
    }

    // Groq is the default: Kilo streams first only when explicitly chosen.
    // In Groq mode Kilo is attempted after the Groq block below (and also
    // covers the no-key case, since the Groq block is skipped then).
    if (config.preferKiloGateway) {
      final buf = StringBuffer();
      await for (final chunk in tryKilo()) {
        if (isCancelled?.call() == true) return;
        buf.write(chunk);
        shortBuf.write(chunk);
        yield chunk;
        if (shortLimitReached()) break;
      }
      if (buf.isNotEmpty) {
        await recordSuccess(buf.toString());
        return;
      }
      AppLogger.warn('API', 'Kilo Gateway stream unavailable');
    }

    // Direct NVIDIA NIM (key-based) is the fallback after an explicitly
    // chosen Kilo. In Groq-default mode NIM runs after Groq below.
    if (config.preferKiloGateway && config.hasNvidiaApiKey) {
      final buf = StringBuffer();
      await for (final chunk in NvidiaNimService.instance.streamComplete(
        preparedMessages,
        model: modelOverride ?? NvidiaNimService.inkling2Small,
        isCancelled: isCancelled,
      )) {
        if (isCancelled?.call() == true) return;
        buf.write(chunk);
        shortBuf.write(chunk);
        yield chunk;
        if (shortLimitReached()) break;
      }
      if (buf.isNotEmpty) {
        await recordSuccess(buf.toString());
        return;
      }
      AppLogger.warn('API', 'NVIDIA NIM stream unavailable');
    }

    // OpenRouter fallback now runs after Groq (below) so Groq stays the
    // default ahead of it in Groq mode.
    if (keys.isNotEmpty) {
      final groqPrep = await _buildGroqPayload(
        preparedMessages,
        modelOverride: modelOverride,
      );
      final basePayload = groqPrep.payload;
      final lastUserMsg = groqPrep.lastUserMsg;
      final startIdx = _secureRandom.nextInt(keys.length);
      for (int attempt = 0; attempt < keys.length; attempt++) {
        if (isCancelled?.call() == true) return;
        final idx = (startIdx + attempt) % keys.length;
        final apiKey = keys[idx];
        if (attempt > 0) {
          final backoffMs = (200 * (1 << (attempt - 1))).clamp(0, 3000);
          await Future.delayed(Duration(milliseconds: backoffMs));
        }
        var emittedAny = false;
        final buf = StringBuffer();
        try {
          final timeout = _getDynamicTimeout(
            basePayload['model'].toString(),
            minimumTimeout: requestTimeout,
          );
          final sw = Stopwatch()..start();
          final stream = OpenAiSseStream.streamChat(
            client: _clientManager.client,
            uri: Uri.parse(_effectiveUrl),
            headers: {
              'Authorization': 'Bearer $apiKey',
              'Content-Type': 'application/json',
            },
            payload: basePayload,
            connectTimeout: timeout,
            isCancelled: isCancelled,
          );
          await for (final chunk in stream) {
            emittedAny = true;
            buf.write(chunk);
            shortBuf.write(chunk);
            yield chunk;
            if (shortLimitReached()) break;
          }
          sw.stop();
          if (emittedAny) {
            _recordLatency(sw.elapsedMilliseconds);
            final full = buf.toString().trim();
            if (lastUserMsg.isNotEmpty && full.isNotEmpty) {
              unawaited(LongTermMemoryDb.extractAndSave(lastUserMsg, full));
            }
            _writeCache(cacheKey, full);
            return;
          }
        } on OpenAiSseHttpException catch (e) {
          if (emittedAny) return;
          if (e.statusCode == 429) {
            final retryAfter = e.headers['retry-after'];
            final seconds = retryAfter != null
                ? int.tryParse(retryAfter)
                : null;
            if (seconds != null && seconds > 0) {
              await Future.delayed(Duration(seconds: seconds.clamp(1, 5)));
            }
          }
          AppLogger.error(
            'API',
            'Stream request failed ${e.statusCode}',
            e.body,
          );
        } catch (e, st) {
          if (emittedAny) {
            AppLogger.warn('API', 'Groq stream interrupted mid-reply: $e');
            return;
          }
          if (_isConnectionError(e) || e is TimeoutException) {
            _clientManager.refresh();
          }
          AppLogger.error('API', 'Stream key ${idx + 1} failed', e, st);
        }
      }

      // Fallback models for Groq streaming.
      final usedModel = modelOverride ?? _effectiveModel;
      for (final fallback in _groqFallbackModels) {
        if (isCancelled?.call() == true) return;
        if (fallback == usedModel) continue;
        final fallbackPayload = _buildFallbackPayload(basePayload, fallback);
        final apiKey = keys[_secureRandom.nextInt(keys.length)];
        var emittedAny = false;
        final buf = StringBuffer();
        try {
          final stream = OpenAiSseStream.streamChat(
            client: _clientManager.client,
            uri: Uri.parse(_effectiveUrl),
            headers: {
              'Authorization': 'Bearer $apiKey',
              'Content-Type': 'application/json',
            },
            payload: fallbackPayload,
            connectTimeout: _getDynamicTimeout(fallback),
            isCancelled: isCancelled,
          );
          await for (final chunk in stream) {
            emittedAny = true;
            buf.write(chunk);
            shortBuf.write(chunk);
            yield chunk;
            if (shortLimitReached()) break;
          }
          if (emittedAny) {
            _writeCache(cacheKey, buf.toString().trim());
            return;
          }
        } catch (e, st) {
          if (emittedAny) return;
          if (_isConnectionError(e) || e is TimeoutException) {
            _clientManager.refresh();
          }
          AppLogger.error('API', 'Fallback stream $fallback failed', e, st);
        }
      }
    }

    // Groq-default fallbacks: keyless Kilo first, then NIM, then OpenRouter.
    if (!config.preferKiloGateway) {
      final buf = StringBuffer();
      await for (final chunk in tryKilo()) {
        if (isCancelled?.call() == true) return;
        buf.write(chunk);
        shortBuf.write(chunk);
        yield chunk;
        if (shortLimitReached()) break;
      }
      if (buf.isNotEmpty) {
        await recordSuccess(buf.toString());
        return;
      }
      AppLogger.warn('API', 'Kilo Gateway stream unavailable');
    }

    if (!config.preferKiloGateway && config.hasNvidiaApiKey) {
      final buf = StringBuffer();
      await for (final chunk in NvidiaNimService.instance.streamComplete(
        preparedMessages,
        model: modelOverride ?? NvidiaNimService.inkling2Small,
        isCancelled: isCancelled,
      )) {
        if (isCancelled?.call() == true) return;
        buf.write(chunk);
        shortBuf.write(chunk);
        yield chunk;
        if (shortLimitReached()) break;
      }
      if (buf.isNotEmpty) {
        await recordSuccess(buf.toString());
        return;
      }
      AppLogger.warn('API', 'NVIDIA NIM stream unavailable');
    }

    if (!config.preferOpenRouter && OpenRouterService.instance.isConfigured) {
      final buf = StringBuffer();
      await for (final chunk in tryOpenRouter()) {
        if (isCancelled?.call() == true) return;
        buf.write(chunk);
        shortBuf.write(chunk);
        yield chunk;
        if (shortLimitReached()) break;
      }
      if (buf.isNotEmpty) {
        await recordSuccess(buf.toString());
        return;
      }
    }

    if (isCancelled?.call() == true) return;
    final hordeReply = await AiHordeService.instance.complete(preparedMessages);
    if (hordeReply != null && hordeReply.isNotEmpty) {
      await recordSuccess(hordeReply);
      yield enforceReplyLength(sanitizeAssistantReply(hordeReply));
      return;
    }

    if (isCancelled?.call() == true) return;
    final offlineReply = await _generateOfflineReply(
      preparedMessages,
      offlineMood,
    );
    if (offlineReply.isNotEmpty) {
      yield enforceReplyLength(sanitizeAssistantReply(offlineReply));
    }
  }

  static final RegExp _actionAsterisks = RegExp(r'\*[^*]*\*', dotAll: true);
  static final RegExp _actionParentheses = RegExp(r'\([^()]*\)');

  /// Hard enforcement of the no-actions rule: free models (notably Kilo)
  /// ignore the prompt directive and emit `*actions*` / `(actions)`.
  /// Strip those spans deterministically instead of relying on obedience.
  static String sanitizeAssistantReply(String reply) =>
      _sanitizeAssistantReply(reply);

  static String _sanitizeAssistantReply(String reply) {
    var text = reply.trim();
    if (text.isEmpty) return text;
    text = text.replaceAll(_actionAsterisks, ' ');
    text = text.replaceAll(_actionParentheses, ' ');
    text = text.replaceAll('*', '');
    text = text.replaceAll(RegExp(r'[ \t]{2,}'), ' ');
    text = text.replaceAll(RegExp(r'\s+([,.!?])'), r'$1');
    text = text.replaceAll(RegExp(r'\n{3,}'), '\n\n');
    return text.trim();
  }

  /// Hard enforcement of Short response-length mode: keep at most two
  /// sentences (~180 chars) regardless of how long the model rambled.
  static String enforceReplyLength(String reply) => _enforceReplyLength(reply);

  static String _enforceReplyLength(String reply) {
    String mode;
    try {
      mode =
          PrefsCache.instance.getString('response_length_mode_v1') ?? 'Normal';
    } catch (_) {
      return reply;
    }
    if (mode != 'Short' || reply.isEmpty) return reply;
    final sentences = RegExp(r'[^.!?]+[.!?]*')
        .allMatches(reply)
        .map((m) => m.group(0)!.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    var out = sentences.take(2).join(' ');
    if (out.length > 180) {
      out = out.substring(0, 180);
      final lastSpace = out.lastIndexOf(' ');
      if (lastSpace > 100) out = out.substring(0, lastSpace);
      if (!out.endsWith('.') && !out.endsWith('!') && !out.endsWith('?')) {
        out += '...';
      }
    }
    return out.trim();
  }

  Future<({List<Map<String, dynamic>> messages, String offlineMood})>
  _prepareMessages(
    List<Map<String, dynamic>> messages, {
    required bool includeCompanionContext,
  }) async {
    var offlineMood = 'Normal';
    var nextMessages = messages;
    if (includeCompanionContext && messages.isNotEmpty) {
      try {
        final activeProfile = await ProfileService.instance.getActiveProfile();
        if (activeProfile != null) {
          offlineMood = activeProfile.personality.name;
          nextMessages = ProfileContextBuilder.addConversationStyle(
            messages,
            activeProfile,
          );
        }
      } catch (e, st) {
        AppLogger.warn('ApiCall', 'Profile context unavailable: $e', e, st);
      }
    }
    return (
      messages: AiRequestContextLimiter.limitConversationText(nextMessages),
      offlineMood: offlineMood,
    );
  }

  Future<bool> _isOffline() async {
    try {
      final connectivityResult = await Connectivity().checkConnectivity();
      return connectivityResult.contains(ConnectivityResult.none) ||
          connectivityResult.isEmpty;
    } catch (e, st) {
      AppLogger.warn('ApiCall', 'Caught: $e', e, st);
      return false;
    }
  }

  Future<String> _generateOfflineReply(
    List<Map<String, dynamic>> messages,
    String offlineMood,
  ) async {
    final lastUserMsg = messages.isNotEmpty
        ? messages.last['content']?.toString() ?? ''
        : '';
    final slm = await OfflineSlmService.instance.generate(
      lastUserMsg,
      mood: offlineMood,
    );
    final slmText = slm.text;
    if (slm.isSuccess && slmText != null) return slmText;
    return OfflineAiService.instance.generateLocalResponse(
      lastUserMsg,
      offlineMood,
    );
  }

  String _cacheKeyFor(List<Map<String, dynamic>> messages) {
    String contentForKey(Object? content) {
      if (content is String) return content;
      if (content is List) {
        return content
            .whereType<Map<String, dynamic>>()
            .map((part) {
              if (part['type'] == 'text') return part['text']?.toString() ?? '';
              if (part['type'] == 'image_url') return '[image]';
              return '';
            })
            .where((part) => part.isNotEmpty)
            .join('\n');
      }
      return content?.toString() ?? '';
    }

    final conversationContext = messages
        .map(
          (message) =>
              '${message['role'] ?? ''}:${contentForKey(message['content'])}',
        )
        .join('\n');
    if (conversationContext.trim().isEmpty) return '';

    final modelKey = AppConfig().preferGroqGateway
        ? 'groq:${AppConfig().aiModel}'
        : 'kilo:${KiloGatewayService.instance.effectiveModel}';
    return '${conversationContext.hashCode}_${modelKey.hashCode}';
  }

  String? _readCache(String cacheKey) {
    if (cacheKey.isEmpty) return null;
    final cached = _responseCache[cacheKey];
    if (cached != null && DateTime.now().difference(cached.time) < _cacheTtl) {
      AppLogger.debug('API', 'Cache hit for duplicate message');
      return cached.content;
    }
    return null;
  }

  void _writeCache(String cacheKey, String content) {
    if (cacheKey.isEmpty || content.isEmpty) return;
    _responseCache[cacheKey] = _CachedResponse(content, DateTime.now());
    if (_responseCache.length > _maxCacheSize) {
      final oldest = _responseCache.entries.reduce(
        (a, b) => a.value.time.isBefore(b.value.time) ? a : b,
      );
      _responseCache.remove(oldest.key);
    }
  }

  List<String> _parseKeys() {
    return _effectiveApiKey
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  Future<({Map<String, dynamic> payload, String lastUserMsg})>
  _buildGroqPayload(
    List<Map<String, dynamic>> messages, {
    String? modelOverride,
  }) async {
    var historyMessages = messages.where((m) => m['role'] != 'system').toList();
    int totalChars = 0;
    final List<Map<String, dynamic>> truncatedHistory = [];
    for (final m in historyMessages.reversed) {
      final msgChars = m['content']?.toString().length ?? 0;
      if (totalChars + msgChars > 16000 && truncatedHistory.isNotEmpty) break;
      totalChars += msgChars;
      truncatedHistory.insert(0, m);
    }
    historyMessages = truncatedHistory;
    final payloadMessages = List<Map<String, dynamic>>.from(historyMessages);
    if (messages.isNotEmpty && messages.first['role'] == 'system') {
      payloadMessages.insert(0, {
        'role': 'system',
        'content': messages.first['content'].toString(),
      });
    } else {
      payloadMessages.insert(0, {'role': 'system', 'content': ''});
    }

    String lastUserMsg = '';
    if (messages.isNotEmpty && messages.last['role'] == 'user') {
      lastUserMsg = messages.last['content'].toString();
      unawaited(_updateBrainArchitecture(lastUserMsg));
    }

    if (lastUserMsg.isNotEmpty) {
      try {
        final facts = await LongTermMemoryDb.getRelevantContext(lastUserMsg);
        if (facts.isNotEmpty) {
          final factStr = '\n[LONG-TERM MEMORY MATCH: ${facts.join(" | ")}]';
          payloadMessages.first['content'] =
              payloadMessages.first['content'].toString() + factStr;
          if (kDebugMode) {
            AppLogger.debug('MemoryVault', 'Injected context: $factStr');
          }
        }
      } catch (e) {
        AppLogger.error('MemoryVault', 'Override error', e);
      }
    }

    return (
      payload: <String, dynamic>{
        'model': modelOverride ?? _effectiveModel,
        'messages': payloadMessages,
        'temperature': 0.8,
        'max_completion_tokens': 720,
        'top_p': 1,
      },
      lastUserMsg: lastUserMsg,
    );
  }

  Map<String, dynamic> _buildFallbackPayload(
    Map<String, dynamic> basePayload,
    String fallbackModel,
  ) {
    final fallbackPayload = Map<String, dynamic>.from(basePayload);
    fallbackPayload['model'] = fallbackModel;
    final fallbackMessages = (fallbackPayload['messages'] as List).map((m) {
      if (m is Map && m['content'] is List) {
        final textParts = (m['content'] as List)
            .where((p) => p is Map && p['type'] == 'text')
            .map((p) => p['text'].toString())
            .join(' ');
        return {'role': m['role'], 'content': textParts};
      }
      return m;
    }).toList();
    fallbackPayload['messages'] = fallbackMessages;
    return fallbackPayload;
  }

  Future<String> _sendConversation(
    List<Map<String, dynamic>> messages, {
    String? modelOverride,
    required bool includeCompanionContext,
    Duration? requestTimeout,
  }) async {
    final prepared = await _prepareMessages(
      messages,
      includeCompanionContext: includeCompanionContext,
    );
    messages = prepared.messages;
    final offlineMood = prepared.offlineMood;
    // CIRCUIT BREAKER: Short-circuit to OfflineAiService if no network detected
    try {
      final connectivityResult = await Connectivity().checkConnectivity();
      if (connectivityResult.contains(ConnectivityResult.none) ||
          connectivityResult.isEmpty) {
        if (kDebugMode)
          AppLogger.warn(
            'API',
            'No network detected. Circuit breaker tripped -> OfflineAiService',
          );
        final lastUserMsg = messages.isNotEmpty
            ? messages.last['content']?.toString() ?? ''
            : '';
        // FEAT-AI-005: try the on-device SLM first, then keyword fallback.
        final slm = await OfflineSlmService.instance.generate(
          lastUserMsg,
          mood: offlineMood,
        );
        final slmText = slm.text;
        if (slm.isSuccess && slmText != null) return slmText;
        return await OfflineAiService.instance.generateLocalResponse(
          lastUserMsg,
          offlineMood,
        );
      }
    } catch (e, st) {
      AppLogger.warn('ApiCall', 'Caught: $e', e, st);
    }

    // Check response cache for duplicate rapid-fire requests
    // Use a content hash of the last user message + model to avoid collisions
    final lastContent = messages.isNotEmpty
        ? messages.last['content']?.toString() ?? ''
        : '';
    final systemContext = messages
        .where((message) => message['role'] == 'system')
        .map((message) => message['content']?.toString() ?? '')
        .join('\n');
    final modelKey = AppConfig().preferGroqGateway
        ? 'groq:${modelOverride ?? _effectiveModel}'
        : KiloGatewayService.instance.effectiveModel;
    final cacheKey = lastContent.isNotEmpty
        ? '${lastContent.hashCode}_${systemContext.hashCode}_${modelKey.hashCode}'
        : '';
    if (cacheKey.isNotEmpty) {
      final cached = _responseCache[cacheKey];
      if (cached != null &&
          DateTime.now().difference(cached.time) < _cacheTtl) {
        AppLogger.debug('API', 'Cache hit for duplicate message');
        return cached.content;
      }
    }

    final apiKeySource = _effectiveApiKey;

    var keys = apiKeySource
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    if (messages.isEmpty) {
      throw Exception('No messages provided for conversation');
    }

    final config = AppConfig();

    Future<String?> viaOpenRouter() async {
      if (!OpenRouterService.instance.isConfigured) return null;
      final reply = await OpenRouterService.instance.complete(messages);
      if (reply == null || reply.isEmpty) return null;
      final userMsg = messages.last['content']?.toString() ?? '';
      if (userMsg.isNotEmpty) {
        unawaited(_updateBrainArchitecture(userMsg));
        unawaited(LongTermMemoryDb.extractAndSave(userMsg, reply));
      }
      if (cacheKey.isNotEmpty) {
        _responseCache[cacheKey] = _CachedResponse(reply, DateTime.now());
      }
      return reply;
    }

    // AI_PROVIDER=openrouter puts Dolphin (Venice edition) first; otherwise
    // Groq is the default and Kilo is the keyless fallback after Groq (and
    // after Horde when no Groq key is configured). An explicit
    // AI_PROVIDER=kilo keeps the old Kilo-first chain below.
    if (config.preferOpenRouter) {
      final orReply = await viaOpenRouter();
      if (orReply != null) return orReply;
    }

    if (config.preferKiloGateway) {
      final kiloReply = await KiloGatewayService.instance.complete(messages);
      if (kiloReply != null && kiloReply.isNotEmpty) {
        final userMsg = messages.last['content']?.toString() ?? '';
        if (userMsg.isNotEmpty) {
          unawaited(_updateBrainArchitecture(userMsg));
          unawaited(LongTermMemoryDb.extractAndSave(userMsg, kiloReply));
        }
        if (cacheKey.isNotEmpty) {
          _responseCache[cacheKey] = _CachedResponse(kiloReply, DateTime.now());
        }
        return kiloReply;
      }
      AppLogger.warn('API', 'Kilo Gateway unavailable');
    }

    // Direct NVIDIA NIM (key-based) is the fallback after an explicitly
    // chosen Kilo: accurate but slower, so it only runs when Kilo produced
    // nothing. In Groq-default mode NIM runs after Groq below.
    if (config.preferKiloGateway && config.hasNvidiaApiKey) {
      final nimReply = await NvidiaNimService.instance.complete(
        messages,
        model: modelOverride ?? NvidiaNimService.inkling2Small,
      );
      if (nimReply != null && nimReply.isNotEmpty) {
        final userMsg = messages.last['content']?.toString() ?? '';
        if (userMsg.isNotEmpty) {
          unawaited(_updateBrainArchitecture(userMsg));
          unawaited(LongTermMemoryDb.extractAndSave(userMsg, nimReply));
        }
        if (cacheKey.isNotEmpty) {
          _responseCache[cacheKey] = _CachedResponse(nimReply, DateTime.now());
        }
        return nimReply;
      }
      AppLogger.warn('API', 'NVIDIA NIM unavailable');
    }

    if (config.preferKiloGateway) {
      final openRouterReply = await viaOpenRouter();
      if (openRouterReply != null) return openRouterReply;
    }

    // Keyless cloud resort before the Groq block only when Groq cannot run
    // (no key) or Kilo was explicitly chosen. With a Groq key present the
    // Groq block below runs first and Horde is retried after it.
    if (keys.isEmpty || config.preferKiloGateway) {
      // No Groq key: keyless Kilo is the first fallback (Groq cannot run).
      if (keys.isEmpty && !config.preferKiloGateway) {
        final kiloReply = await KiloGatewayService.instance.complete(messages);
        if (kiloReply != null && kiloReply.isNotEmpty) {
          final userMsg = messages.last['content']?.toString() ?? '';
          if (userMsg.isNotEmpty) {
            unawaited(_updateBrainArchitecture(userMsg));
            unawaited(LongTermMemoryDb.extractAndSave(userMsg, kiloReply));
          }
          if (cacheKey.isNotEmpty) {
            _responseCache[cacheKey] = _CachedResponse(
              kiloReply,
              DateTime.now(),
            );
          }
          return kiloReply;
        }
        AppLogger.warn('API', 'Kilo Gateway unavailable');
      }
      final hordeReply = await AiHordeService.instance.complete(messages);
      if (hordeReply != null && hordeReply.isNotEmpty) {
        final userMsg = messages.last['content']?.toString() ?? '';
        if (userMsg.isNotEmpty) {
          unawaited(_updateBrainArchitecture(userMsg));
          unawaited(LongTermMemoryDb.extractAndSave(userMsg, hordeReply));
        }
        if (cacheKey.isNotEmpty) {
          _responseCache[cacheKey] = _CachedResponse(
            hordeReply,
            DateTime.now(),
          );
        }
        return hordeReply;
      }
    }

    if (keys.isEmpty) {
      final lastUserMsg = messages.last['content']?.toString() ?? '';
      AppLogger.debug('API', 'No API keys configured — using offline fallback');
      // FEAT-AI-005: on-device SLM first, keyword fallback second.
      final slm = await OfflineSlmService.instance.generate(
        lastUserMsg,
        mood: offlineMood,
      );
      final slmText = slm.text;
      if (slm.isSuccess && slmText != null) return slmText;
      return OfflineAiService.instance.generateLocalResponse(
        lastUserMsg,
        offlineMood,
      );
    }

    // Extract the valid user/assistant history
    var historyMessages = messages.where((m) => m['role'] != 'system').toList();

    // Smart token-aware history truncation (approx 4 chars per token).
    // Target max context ~4000 tokens (16,000 characters) to prevent overflow.
    int totalChars = 0;
    final List<Map<String, dynamic>> truncatedHistory = [];
    for (final m in historyMessages.reversed) {
      final msgChars = m['content']?.toString().length ?? 0;
      if (totalChars + msgChars > 16000 && truncatedHistory.isNotEmpty) break;
      totalChars += msgChars;
      truncatedHistory.insert(0, m);
    }
    historyMessages = truncatedHistory;

    final payloadMessages = List<Map<String, dynamic>>.from(historyMessages);

    // Re-insert or create the system message at the top
    if (messages.isNotEmpty && messages.first['role'] == 'system') {
      payloadMessages.insert(0, {
        'role': 'system',
        'content': messages.first['content'].toString(),
      });
    } else {
      payloadMessages.insert(0, {'role': 'system', 'content': ''});
    }

    // Phase 1: Brain Architecture Auto-Increase
    String lastUserMsg = '';
    if (messages.isNotEmpty && messages.last['role'] == 'user') {
      lastUserMsg = messages.last['content'].toString();
      unawaited(_updateBrainArchitecture(lastUserMsg));
    }

    // Phase 3: Deep Vector Long-Term Memory Injection
    if (lastUserMsg.isNotEmpty) {
      try {
        final facts = await LongTermMemoryDb.getRelevantContext(lastUserMsg);
        if (facts.isNotEmpty) {
          final factStr = '\n[LONG-TERM MEMORY MATCH: ${facts.join(" | ")}]';
          payloadMessages.first['content'] =
              payloadMessages.first['content'].toString() + factStr;
          if (kDebugMode)
            AppLogger.debug('MemoryVault', 'Injected context: $factStr');
        }
      } catch (e) {
        AppLogger.error('MemoryVault', 'Override error', e);
      }
    }

    final payload = {
      'model': modelOverride ?? _effectiveModel,
      'messages': payloadMessages,
      'temperature': 0.8,
      'max_completion_tokens': 720,
      'top_p': 1,
    };

    List<Exception> errors = [];

    // #284: pick a uniform random start index. The previous
    // `(millisSinceEpoch % keys.length)` modulo was biased because the range
    // (1000ms) isn't divisible by the key count, favouring earlier keys.
    final startIdx = _secureRandom.nextInt(keys.length);
    for (int attempt = 0; attempt < keys.length; attempt++) {
      final idx = (startIdx + attempt) % keys.length;
      final apiKey = keys[idx];
      // Exponential backoff: wait before retry (skip first attempt)
      if (attempt > 0) {
        final backoffMs = (200 * (1 << (attempt - 1))).clamp(0, 3000);
        await Future.delayed(Duration(milliseconds: backoffMs));
      }
      try {
        final reqSw = Stopwatch()..start();
        final timeout = _getDynamicTimeout(
          payload['model'].toString(),
          minimumTimeout: requestTimeout,
        );
        final res = await AppLogger.measure<http.Response>(
          category: 'network',
          operation: 'ai_provider.request',
          budget: timeout,
          isCancellation: (error) {
            final type = error.runtimeType.toString().toLowerCase();
            return type.contains('cancel') || type.contains('abort');
          },
          action: () => _clientManager.client
              .post(
                Uri.parse(_effectiveUrl),
                headers: {
                  'Authorization': 'Bearer $apiKey',
                  'Content-Type': 'application/json',
                },
                body: jsonEncode(payload),
              )
              .timeout(timeout),
        );
        reqSw.stop();
        _recordLatency(reqSw.elapsedMilliseconds);

        if (kDebugMode) {
          AppLogger.debug(
            'API',
            'Response Status: ${res.statusCode} (key ${idx + 1}/${keys.length})',
          );
        }

        if (res.statusCode != 200) {
          // E8: Parse HTTP 429 Retry-After header
          if (res.statusCode == 429) {
            final retryAfter = res.headers['retry-after'];
            if (retryAfter != null) {
              final seconds = int.tryParse(retryAfter);
              if (seconds != null && seconds > 0) {
                AppLogger.warn(
                  'API',
                  'Rate limited. Waiting ${seconds}s based on Retry-After header',
                );
                await Future.delayed(Duration(seconds: seconds));
              }
            }
          }

          // #266: do not leak the raw response body into a user-facing
          // exception (it can contain provider messages / PII). Log it
          // internally and surface only the status code.
          AppLogger.error('API', 'Request failed ${res.statusCode}', res.body);
          throw Exception('API error: ${res.statusCode}');
        }

        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final choices = data['choices'];
        if (choices is! List || choices.isEmpty) {
          throw Exception("API response missing 'choices' field");
        }

        final first = choices.first;
        if (first is! Map<String, dynamic>) {
          throw Exception("API response 'choices[0]' format invalid");
        }

        final msg = first['message'];
        if (msg is! Map<String, dynamic>) {
          throw Exception("API response missing 'message' in choice");
        }

        final content = (msg['content'] ?? '').toString().trim();
        if (content.isEmpty) {
          // C54 / AI-012 guard: HTTP 200 with no model text. Validate the
          // content through [ResponseGate] and record a diagnostic via the
          // file's existing logger pattern, then return the named sentinel.
          // Behavior-compatible: callers still see 'No response'.
          final verdict = _responseGate.classify(content);
          AppLogger.warn(
            'API',
            'ResponseGate(${verdict.kind.name}): provider returned no text — '
                'returning emptyResponseSentinel. ${_responseGate.honestFallback(verdict.issues.join('; '))}',
          );
          return emptyResponseSentinel;
        }

        if (lastUserMsg.isNotEmpty) {
          unawaited(LongTermMemoryDb.extractAndSave(lastUserMsg, content));
        }

        // Cache this response for dedup protection
        if (cacheKey.isNotEmpty) {
          _responseCache[cacheKey] = _CachedResponse(content, DateTime.now());
          // Evict oldest entries if cache is full
          if (_responseCache.length > _maxCacheSize) {
            final oldest = _responseCache.entries.reduce(
              (a, b) => a.value.time.isBefore(b.value.time) ? a : b,
            );
            _responseCache.remove(oldest.key);
          }
        }
        return content; // Return success immediately
      } on TimeoutException catch (e) {
        if (kDebugMode)
          AppLogger.warn('API', 'Key ${idx + 1}/${keys.length} timeout: $e');
        AppLogger.error('API', 'Key ${idx + 1}/${keys.length} timeout', e);
        // Timeout can leave socket in bad state — refresh to reconnect
        _clientManager.refresh();
        errors.add(Exception('Timeout with key ${idx + 1}'));
      } on SocketException catch (e, st) {
        AppLogger.warn(
          'API',
          'Key ${idx + 1}/${keys.length} SocketException: $e',
        );
        AppLogger.error('API', 'Socket error', e, st);
        // If it's a socket/connection error, refresh the client so the next
        // attempt or the next user message gets a clean TCP connection.
        if (_isConnectionError(e)) {
          AppLogger.debug(
            'API',
            'Connection error detected — refreshing HTTP client for reconnect',
          );
          _clientManager.refresh();
        }
        errors.add(e);
      } on HttpException catch (e, st) {
        AppLogger.warn(
          'API',
          'Key ${idx + 1}/${keys.length} HttpException: $e',
        );
        AppLogger.error('API', 'HTTP error', e, st);
        // If it's a socket/connection error, refresh the client so the next
        // attempt or the next user message gets a clean TCP connection.
        if (_isConnectionError(e)) {
          AppLogger.debug(
            'API',
            'Connection error detected — refreshing HTTP client for reconnect',
          );
          _clientManager.refresh();
        }
        errors.add(e);
      } on FormatException catch (e, st) {
        AppLogger.warn(
          'API',
          'Key ${idx + 1}/${keys.length} FormatException: $e',
        );
        AppLogger.error('API', 'Response format error', e, st);
        // If it's a socket/connection error, refresh the client so the next
        // attempt or the next user message gets a clean TCP connection.
        if (_isConnectionError(e)) {
          AppLogger.debug(
            'API',
            'Connection error detected — refreshing HTTP client for reconnect',
          );
          _clientManager.refresh();
        }
        errors.add(e);
      } catch (e, st) {
        AppLogger.warn(
          'API',
          'Key ${idx + 1}/${keys.length} failed: ${e.runtimeType}: $e',
        );
        AppLogger.error('API', 'Request failed', e, st);
        // If it's a socket/connection error, refresh the client so the next
        // attempt or the next user message gets a clean TCP connection.
        if (_isConnectionError(e)) {
          AppLogger.debug(
            'API',
            'Connection error detected — refreshing HTTP client for reconnect',
          );
          _clientManager.refresh();
        }
        errors.add(e is Exception ? e : Exception(e.toString()));
      }
    }

    // --- Model Fallback: try backup model before going offline ---
    final usedModel = modelOverride ?? _effectiveModel;
    const fallbackModels = [
      'openai/gpt-oss-120b',
      'openai/gpt-oss-20b',
      'meta-llama/llama-4-maverick-17b-128e-instruct',
      'meta-llama/llama-4-scout-17b-16e-instruct',
      'llama-3.3-70b-versatile',
      'qwen/qwen3-32b',
      'moonshotai/kimi-k2-instruct',
    ];
    for (final fallback in fallbackModels) {
      if (fallback == usedModel) continue; // skip the one that already failed
      AppLogger.debug('API', 'Trying fallback model: $fallback');
      try {
        final fallbackPayload = Map<String, dynamic>.from(payload);
        fallbackPayload['model'] = fallback;
        // Strip image content for non-vision fallback models
        final fallbackMessages = (fallbackPayload['messages'] as List).map((m) {
          if (m is Map && m['content'] is List) {
            // Multimodal content — extract text only for text-only models
            final textParts = (m['content'] as List)
                .where((p) => p is Map && p['type'] == 'text')
                .map((p) => p['text'].toString())
                .join(' ');
            return {'role': m['role'], 'content': textParts};
          }
          return m;
        }).toList();
        fallbackPayload['messages'] = fallbackMessages;

        final apiKey = keys[_secureRandom.nextInt(keys.length)];
        final fbSw = Stopwatch()..start();
        final res = await _clientManager.client
            .post(
              Uri.parse(_effectiveUrl),
              headers: {
                'Authorization': 'Bearer $apiKey',
                'Content-Type': 'application/json',
              },
              body: jsonEncode(fallbackPayload),
            )
            .timeout(_getDynamicTimeout(fallbackPayload['model'].toString()));
        fbSw.stop();
        _recordLatency(fbSw.elapsedMilliseconds);

        if (res.statusCode == 200) {
          final data = jsonDecode(res.body) as Map<String, dynamic>;
          final choices = data['choices'];
          if (choices is List && choices.isNotEmpty) {
            final firstChoice = choices.first;
            if (firstChoice is Map<String, dynamic>) {
              final msg = firstChoice['message'];
              if (msg is Map<String, dynamic>) {
                final content = (msg['content'] ?? '').toString().trim();
                if (content.isNotEmpty) {
                  AppLogger.info('API', 'Fallback model $fallback succeeded!');
                  return content;
                }
              }
            }
          }
        }
      } on TimeoutException catch (e, st) {
        if (_isConnectionError(e)) _clientManager.refresh();
        AppLogger.error(
          'API',
          'Fallback model $fallback TimeoutException',
          e,
          st,
        );
      } on SocketException catch (e, st) {
        if (_isConnectionError(e)) _clientManager.refresh();
        AppLogger.error(
          'API',
          'Fallback model $fallback SocketException',
          e,
          st,
        );
      } on FormatException catch (e, st) {
        if (_isConnectionError(e)) _clientManager.refresh();
        AppLogger.error(
          'API',
          'Fallback model $fallback FormatException',
          e,
          st,
        );
      } catch (e, st) {
        if (_isConnectionError(e)) _clientManager.refresh();
        AppLogger.error('API', 'Fallback model $fallback failed', e, st);
      }
    }

    // Groq-default fallbacks after every Groq key/model failed: keyless
    // Kilo, then NIM, then OpenRouter, then Horde (skipped where already
    // tried above on the explicit-Kilo / no-key paths).
    Future<String?> rememberFallbackReply(String? reply) async {
      if (reply == null || reply.isEmpty) return null;
      final userMsg = messages.last['content']?.toString() ?? '';
      if (userMsg.isNotEmpty) {
        unawaited(_updateBrainArchitecture(userMsg));
        unawaited(LongTermMemoryDb.extractAndSave(userMsg, reply));
      }
      if (cacheKey.isNotEmpty) {
        _responseCache[cacheKey] = _CachedResponse(reply, DateTime.now());
      }
      return reply;
    }

    if (!config.preferKiloGateway) {
      final kiloReply = await rememberFallbackReply(
        await KiloGatewayService.instance.complete(messages),
      );
      if (kiloReply != null) return kiloReply;
      AppLogger.warn('API', 'Kilo Gateway unavailable');

      if (config.hasNvidiaApiKey) {
        final nimReply = await rememberFallbackReply(
          await NvidiaNimService.instance.complete(
            messages,
            model: modelOverride ?? NvidiaNimService.inkling2Small,
          ),
        );
        if (nimReply != null) return nimReply;
        AppLogger.warn('API', 'NVIDIA NIM unavailable');
      }
    }

    if (!config.preferOpenRouter) {
      final openRouterReply = await viaOpenRouter();
      if (openRouterReply != null) return openRouterReply;
    }

    if (keys.isNotEmpty && !config.preferKiloGateway) {
      final hordeReply = await rememberFallbackReply(
        await AiHordeService.instance.complete(messages),
      );
      if (hordeReply != null) return hordeReply;
    }

    // --- Offline AI Fallback ---
    // If all models and keys failed, use local fallback
    if (kDebugMode) {
      AppLogger.warn(
        'API',
        'All models and keys failed. Triggering Offline AI Mode fallback.',
      );
    }
    try {
      final lastUserMsg = messages.isNotEmpty
          ? messages.last['content'].toString()
          : '';
      final slm = await OfflineSlmService.instance.generate(
        lastUserMsg,
        mood: offlineMood,
      );
      final slmText = slm.text;
      if (slm.isSuccess && slmText != null) return slmText;
      return await OfflineAiService.instance.generateLocalResponse(
        lastUserMsg,
        offlineMood,
      );
    } catch (fallbackErr, st) {
      AppLogger.error('API', 'Offline fallback failed', fallbackErr, st);
      throw Exception(
        'All ${keys.length} API keys failed. Last error: ${errors.last}. Offline fallback also failed: $fallbackErr',
      );
    }
  }

  /// Sends a styled email notification via Brevo.
  /// Delegates to [EmailService] which handles the provider fallback chain.
  Future<String> sendMail(String mailId, String body, String head) async {
    final result = await EmailService.instance.sendMail(
      to: mailId,
      subject: head,
      body: body,
    );
    return result.message;
  }

  /// Sends a test email to verify the email service is working.
  Future<String> sendTestMail() async {
    final result = await EmailService.instance.sendTestMail();
    return result.message;
  }

  /// Auto-feeds user interactions into the Memory Stack.
  /// Uses defensive decoding to prevent corrupt JSON from breaking the app.
  Future<void> _updateBrainArchitecture(String userMessage) async {
    if (userMessage.trim().isEmpty) return;
    try {
      final prefs = PrefsCache.instance;

      // Update Memory Stack (Short-term)
      final memData = prefs.getString(PrefsKeys.memoryStackData);
      Map<String, dynamic> memories = {
        'short': <Map<String, dynamic>>[],
        'long': <Map<String, dynamic>>[],
        'emotional': <Map<String, dynamic>>[],
        'project': <Map<String, dynamic>>[],
      };
      if (memData != null && memData.isNotEmpty) {
        try {
          final decoded = jsonDecode(memData);
          if (decoded is Map<String, dynamic>) {
            for (final key in ['short', 'long', 'emotional', 'project']) {
              final list = decoded[key];
              if (list is List) {
                memories[key] = list.whereType<Map<String, dynamic>>().toList();
              }
            }
          }
        } on FormatException catch (e, st) {
          // Corrupt stored JSON — reset gracefully
          AppLogger.warn('BrainArch', 'Corrupt memory data, resetting: $e');
          AppLogger.error('BrainArch', 'Memory JSON FormatException', e, st);
        } catch (e, st) {
          // Corrupt stored JSON — reset gracefully
          AppLogger.warn('BrainArch', 'Corrupt memory data, resetting: $e');
          AppLogger.error('BrainArch', 'Memory decode error', e, st);
        }
      }

      final shortMem = memories['short'] as List<Map<String, dynamic>>;
      shortMem.insert(0, {
        'text': userMessage.length > 50
            ? '${userMessage.substring(0, 50)}...'
            : userMessage,
        'time': DateTime.now().toIso8601String(),
        'importance': 'low',
      });
      // Cap at 20 entries
      if (shortMem.length > 20) {
        memories['short'] = shortMem.sublist(0, 20);
      }
      await prefs.setString(PrefsKeys.memoryStackData, jsonEncode(memories));
    } catch (e, st) {
      AppLogger.error('BrainArch', 'Sync Error', e, st);
    }
  }
}

/// Returns true if [error] is a network connectivity / socket error that
/// indicates the TCP connection was closed or reset. When this is true the
/// HTTP client should be refreshed so the next attempt gets a new connection.
bool _isConnectionError(Object error) {
  final msg = error.toString().toLowerCase();
  return error is SocketException ||
      msg.contains('connection closed') ||
      msg.contains('connection reset') ||
      msg.contains('broken pipe') ||
      msg.contains('socket') ||
      msg.contains('connection refused') ||
      msg.contains('failed host lookup') ||
      msg.contains('network is unreachable');
}
