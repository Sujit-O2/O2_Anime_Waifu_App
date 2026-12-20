import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart' show kDebugMode, visibleForTesting;
import 'package:flutter/services.dart' show rootBundle;
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/core/app_config.dart';
import 'package:http/http.dart' as http;

import 'package:anime_waifu/services/ai/groq_chat_service.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';

/// Which email provider was used for a given send.
enum EmailProvider { gmail, resend, brevo }

/// Queued email awaiting (re)delivery — persisted so a killed process does
/// not lose unsent mail.
class _EmailOutboxItem {
  _EmailOutboxItem({
    required this.to,
    required this.subject,
    required this.body,
    required this.queuedAt,
  });

  final String to;
  final String subject;
  final String body;
  final DateTime queuedAt;

  Map<String, dynamic> toJson() => {
    'to': to,
    'subject': subject,
    'body': body,
    'queuedAt': queuedAt.toIso8601String(),
  };

  factory _EmailOutboxItem.fromJson(Map<String, dynamic> json) {
    return _EmailOutboxItem(
      to: json['to'] as String,
      subject: json['subject'] as String,
      body: json['body'] as String,
      queuedAt:
          DateTime.tryParse(json['queuedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class EmailSendResult {
  final bool success;
  final String message;
  final int? statusCode;
  final EmailProvider? provider;

  const EmailSendResult({
    required this.success,
    required this.message,
    this.statusCode,
    this.provider,
  });

  @override
  String toString() =>
      'EmailSendResult(provider=$provider, success=$success, message=$message, statusCode=$statusCode)';
}

class EmailDeliveryStats {
  final int attempts;
  final int sent;
  final int failed;
  final int queued;
  final DateTime? lastSuccessAt;
  final String lastError;

  const EmailDeliveryStats({
    this.attempts = 0,
    this.sent = 0,
    this.failed = 0,
    this.queued = 0,
    this.lastSuccessAt,
    this.lastError = '',
  });

  double get successRate => attempts == 0 ? 0 : sent / attempts;

  EmailDeliveryStats copyWith({
    int? attempts,
    int? sent,
    int? failed,
    int? queued,
    DateTime? lastSuccessAt,
    String? lastError,
  }) => EmailDeliveryStats(
    attempts: attempts ?? this.attempts,
    sent: sent ?? this.sent,
    failed: failed ?? this.failed,
    queued: queued ?? this.queued,
    lastSuccessAt: lastSuccessAt ?? this.lastSuccessAt,
    lastError: lastError ?? this.lastError,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'attempts': attempts,
    'sent': sent,
    'failed': failed,
    'queued': queued,
    'lastSuccessAt': lastSuccessAt?.toIso8601String(),
    'lastError': lastError,
  };

  factory EmailDeliveryStats.fromJson(Map<String, dynamic> json) =>
      EmailDeliveryStats(
        attempts: (json['attempts'] as num?)?.toInt() ?? 0,
        sent: (json['sent'] as num?)?.toInt() ?? 0,
        failed: (json['failed'] as num?)?.toInt() ?? 0,
        queued: (json['queued'] as num?)?.toInt() ?? 0,
        lastSuccessAt: DateTime.tryParse(
          json['lastSuccessAt'] as String? ?? '',
        ),
        lastError: json['lastError'] as String? ?? '',
      );
}

class EmailDeliveryRecord {
  final String from;
  final String to;
  final String subject;
  final String message;
  final bool success;
  final bool queued;
  final DateTime at;
  final EmailProvider? provider;

  const EmailDeliveryRecord({
    required this.from,
    required this.to,
    required this.subject,
    required this.message,
    required this.success,
    required this.queued,
    required this.at,
    this.provider,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
    'from': from,
    'to': to,
    'subject': subject,
    'message': message,
    'success': success,
    'queued': queued,
    'at': at.toIso8601String(),
    'provider': provider?.name,
  };

  factory EmailDeliveryRecord.fromJson(Map<String, dynamic> json) {
    final providerName = json['provider'] as String?;
    final provider = switch (providerName) {
      'gmail' => EmailProvider.gmail,
      'resend' => EmailProvider.resend,
      'brevo' => EmailProvider.brevo,
      _ => null,
    };
    return EmailDeliveryRecord(
      from: json['from'] as String? ?? '',
      to: json['to'] as String? ?? '',
      subject: json['subject'] as String? ?? '',
      message: json['message'] as String? ?? '',
      success: json['success'] == true,
      queued: json['queued'] == true,
      at: DateTime.tryParse(json['at'] as String? ?? '') ?? DateTime(2000),
      provider: provider,
    );
  }
}

/// Email service: Gmail SMTP first, then Resend, then Brevo.
///
/// Both providers are plain HTTPS APIs — only an API key is needed, no
/// IP whitelist (works from any/mobile IP). Configure via [configure]
/// overrides (for Dev Config UI) or runtime/build configuration. The From
/// display name and template follow the active companion profile
/// (see [_senderName] / [templatesForProfile]). A verified sending
/// domain (SPF/DKIM DNS) is still required by both providers.
class EmailService {
  EmailService._({http.Client? client})
    : _client = client ?? CertificatePinningClient();
  static final EmailService instance = EmailService._();

  @visibleForTesting
  factory EmailService.withClient(http.Client client) =>
      EmailService._(client: client);

  final http.Client _client;

  DateTime? _lastMailSentAt;
  static const Duration _rateLimitCooldown = Duration(seconds: 30);
  static const Duration _requestTimeout = Duration(seconds: 20);
  static const String _outboxKey = 'email_outbox_queue_v1';

  // ── Override fields ──────────────────────────────────────────────────────
  String _brevoApiKeyOverride = '';
  String _resendApiKeyOverride = '';
  String _gmailUserOverride = '';
  String _gmailAppPasswordOverride = '';
  String _senderEmailOverride = '';
  String _senderNameOverride = '';

  static const String _statsKey = 'email_delivery_stats_v1';
  static const String _historyKey = 'email_delivery_history_v1';
  EmailDeliveryStats? _statsCache;
  List<EmailDeliveryRecord>? _historyCache;

  EmailDeliveryStats get stats {
    final cached = _statsCache;
    if (cached != null) return cached;
    try {
      final raw = PrefsCache.instance.getString(_statsKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          return _statsCache = EmailDeliveryStats.fromJson(decoded);
        }
      }
    } catch (e) {
      AppLogger.warn('Email', 'Could not read delivery stats: $e');
    }
    return _statsCache = const EmailDeliveryStats();
  }

  void _saveStats(EmailDeliveryStats stats) {
    _statsCache = stats;
    try {
      PrefsCache.instance.setString(_statsKey, jsonEncode(stats.toJson()));
    } catch (e) {
      AppLogger.warn('Email', 'Could not save delivery stats: $e');
    }
  }

  List<EmailDeliveryRecord> get recentDeliveries {
    final cached = _historyCache;
    if (cached != null) return cached;
    try {
      final raw = PrefsCache.instance.getString(_historyKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          return _historyCache = decoded
              .whereType<Map<String, dynamic>>()
              .map(EmailDeliveryRecord.fromJson)
              .toList();
        }
      }
    } catch (e) {
      AppLogger.warn('Email', 'Could not read delivery history: $e');
    }
    return _historyCache = <EmailDeliveryRecord>[];
  }

  void _recordDelivery({
    required String to,
    required String subject,
    required String message,
    required bool success,
    required bool queued,
    EmailProvider? provider,
  }) {
    final items = <EmailDeliveryRecord>[
      EmailDeliveryRecord(
        from: configuredSenderEmail,
        to: to,
        subject: subject,
        message: message,
        success: success,
        queued: queued,
        at: DateTime.now(),
        provider: provider,
      ),
      ...recentDeliveries,
    ];
    if (items.length > 50) items.removeRange(50, items.length);
    _historyCache = items;
    try {
      PrefsCache.instance.setString(
        _historyKey,
        jsonEncode(items.map((item) => item.toJson()).toList()),
      );
    } catch (e) {
      AppLogger.warn('Email', 'Could not save delivery history: $e');
    }
  }

  // ── Getters (override → dotenv fallback) ────────────────────────────────
  String get _brevoApiKey {
    if (_brevoApiKeyOverride.trim().isNotEmpty)
      return _brevoApiKeyOverride.trim();
    return AppConfig().brevoApiKey;
  }

  String get _resendApiKey {
    if (_resendApiKeyOverride.trim().isNotEmpty)
      return _resendApiKeyOverride.trim();
    return AppConfig().resendApiKey;
  }

  String get _gmailUser {
    if (_gmailUserOverride.trim().isNotEmpty) return _gmailUserOverride.trim();
    return AppConfig().gmailSmtpUser;
  }

  String get _gmailAppPassword {
    if (_gmailAppPasswordOverride.trim().isNotEmpty)
      return _gmailAppPasswordOverride.trim();
    return AppConfig().gmailSmtpAppPassword;
  }

  String get _senderEmail {
    if (_senderEmailOverride.trim().isNotEmpty)
      return _senderEmailOverride.trim();
    return AppConfig().senderEmail;
  }

  // Mail goes out AS the active companion: Zero Two profile → from
  // "Zero Two", Rem → "Rem", Celty → "Celty Sturluson", Mikasa → "Mikasa
  // Ackerman". Only an explicit configure() override (Dev Config) wins;
  // there is deliberately no static SENDER_NAME define fallback, which
  // would freeze every profile to one name.
  String get _senderName {
    if (_senderNameOverride.isNotEmpty) return _senderNameOverride;
    return WaifuProfiles.current.name;
  }

  /// Effective From display name (see [_senderName]).
  String get configuredSenderName => _senderName;

  // ── Configured checks ───────────────────────────────────────────────────
  bool get isBrevoConfigured =>
      _brevoApiKey.isNotEmpty && _brevoApiKey.startsWith('xkeysib-');

  bool get isResendConfigured =>
      _resendApiKey.isNotEmpty && _resendApiKey.startsWith('re_');

  bool get isGmailConfigured =>
      _gmailUser.contains('@') && _gmailAppPassword.isNotEmpty;

  bool get isAnyProviderConfigured =>
      isGmailConfigured || isResendConfigured || isBrevoConfigured;

  /// Human-readable provider status for the Dev Config UI.
  String get providerStatus {
    final parts = <String>[
      'Gmail SMTP: ${isGmailConfigured ? "✅ Ready" : "❌ Not configured"}',
      'Resend: ${isResendConfigured ? "✅ Ready" : "❌ Not configured"}',
      'Brevo: ${isBrevoConfigured ? "✅ Ready" : "❌ Not configured"}',
      'Sender: ${configuredSenderEmail.isNotEmpty ? configuredSenderEmail : "⚠️ Not set"}',
    ];
    return parts.join('\n');
  }

  // ── Public API ──────────────────────────────────────────────────────────
  void configure({
    String? brevoApiKeyOverride,
    String? resendApiKeyOverride,
    String? gmailUserOverride,
    String? gmailAppPasswordOverride,
    String? senderEmailOverride,
    String? senderNameOverride,
  }) {
    if (brevoApiKeyOverride != null) _brevoApiKeyOverride = brevoApiKeyOverride;
    if (resendApiKeyOverride != null)
      _resendApiKeyOverride = resendApiKeyOverride;
    if (gmailUserOverride != null) _gmailUserOverride = gmailUserOverride;
    if (gmailAppPasswordOverride != null)
      _gmailAppPasswordOverride = gmailAppPasswordOverride;
    if (senderEmailOverride != null) _senderEmailOverride = senderEmailOverride;
    if (senderNameOverride != null) _senderNameOverride = senderNameOverride;
  }

  void resetOverrides() {
    _brevoApiKeyOverride = '';
    _resendApiKeyOverride = '';
    _gmailUserOverride = '';
    _gmailAppPasswordOverride = '';
    _senderEmailOverride = '';
    _senderNameOverride = '';
  }

  /// Send an email via Resend (preferred) with Brevo fallback.
  Future<EmailSendResult> sendMail({
    required String to,
    required String subject,
    required String body,
    bool skipRateLimit = false,
  }) async {
    // ── Rate limit ────────────────────────────────────────────────────────
    if (!skipRateLimit) {
      final now = DateTime.now();
      final lastSent = _lastMailSentAt;
      if (lastSent != null && now.difference(lastSent) < _rateLimitCooldown) {
        final remaining = _rateLimitCooldown - now.difference(lastSent);
        return EmailSendResult(
          success: false,
          message:
              '⏳ Please wait ${remaining.inSeconds}s before sending another email.',
        );
      }
    }

    // ── Input validation ──────────────────────────────────────────────────
    final normalizedTo = to.trim();
    if (normalizedTo.isEmpty) {
      return const EmailSendResult(
        success: false,
        message: '❌ Missing destination email address.',
      );
    }
    if (!_isValidEmail(normalizedTo)) {
      return EmailSendResult(
        success: false,
        message: '❌ Invalid email format: $normalizedTo',
      );
    }
    if (subject.trim().isEmpty || body.trim().isEmpty) {
      return const EmailSendResult(
        success: false,
        message: '❌ Email subject and body cannot be empty.',
      );
    }

    final htmlContent = await _loadTemplate(body);
    final before = stats;

    // ── Send via Gmail SMTP, then Resend, then Brevo ─────────────────────
    if (isAnyProviderConfigured) {
      final result = await _sendViaProviders(
        to: normalizedTo,
        subject: subject,
        html: htmlContent,
      );
      if (result.success) {
        _lastMailSentAt = DateTime.now();
        _saveStats(
          before.copyWith(
            attempts: before.attempts + 1,
            sent: before.sent + 1,
            lastSuccessAt: DateTime.now(),
            lastError: '',
          ),
        );
        _recordDelivery(
          to: normalizedTo,
          subject: subject,
          message: result.message,
          success: true,
          queued: false,
          provider: result.provider,
        );
        // New send succeeded — silently flush any queued mail first.
        unawaited(flushOutbox());
        return result;
      }
      // Network / timeout failures are queued for silent retry later.
      if (_isNetworkFailure(result)) {
        _enqueueOutbox(
          _EmailOutboxItem(
            to: normalizedTo,
            subject: subject,
            body: body,
            queuedAt: DateTime.now(),
          ),
        );
        _saveStats(
          before.copyWith(
            attempts: before.attempts + 1,
            queued: _loadOutbox().length,
            lastError: result.message,
          ),
        );
        _recordDelivery(
          to: normalizedTo,
          subject: subject,
          message: result.message,
          success: false,
          queued: true,
          provider: result.provider,
        );
        return EmailSendResult(
          success: false,
          message:
              '📥 No connection — email queued and will retry automatically.',
          provider: result.provider,
        );
      }
      _saveStats(
        before.copyWith(
          attempts: before.attempts + 1,
          failed: before.failed + 1,
          lastError: result.message,
        ),
      );
      _recordDelivery(
        to: normalizedTo,
        subject: subject,
        message: result.message,
        success: false,
        queued: false,
        provider: result.provider,
      );
      return result;
    }

    // ── No provider configured — queue so it can be sent once configured.
    _enqueueOutbox(
      _EmailOutboxItem(
        to: normalizedTo,
        subject: subject,
        body: body,
        queuedAt: DateTime.now(),
      ),
    );
    _saveStats(
      before.copyWith(
        attempts: before.attempts + 1,
        queued: _loadOutbox().length,
        lastError: 'No email provider configured',
      ),
    );
    _recordDelivery(
      to: normalizedTo,
      subject: subject,
      message: 'No email provider configured',
      success: false,
      queued: true,
    );
    return const EmailSendResult(
      success: false,
      message:
          '📥 No email provider configured — email queued. '
          'Add GMAIL_SMTP_USER + GMAIL_SMTP_APP_PASSWORD, '
          'RESEND_API_KEY, or BREVO_API_KEY.',
    );
  }

  static bool _isNetworkFailure(EmailSendResult result) =>
      result.statusCode == null ||
      result.message.toLowerCase().contains('timed out') ||
      result.message.toLowerCase().contains('network');

  /// Try Gmail SMTP first, then Resend, then Brevo. Returns the first
  /// success, otherwise the last failure (callers decide queue-vs-report).
  Future<EmailSendResult> _sendViaProviders({
    required String to,
    required String subject,
    required String html,
  }) async {
    EmailSendResult? lastFailure;
    final prepared = await _prepareInlineImage(html);
    if (isGmailConfigured) {
      final gmailResult = await _sendViaGmail(
        to: to,
        subject: subject,
        html: prepared.html,
        imageBytes: prepared.imageBytes,
        imageFilename: prepared.imageFilename,
      );
      if (gmailResult.success) return gmailResult;
      lastFailure = gmailResult;
      if (kDebugMode) {
        AppLogger.warn(
          'Email',
          'Gmail SMTP failed (${gmailResult.message}) — trying Resend fallback',
        );
      }
    }
    if (isResendConfigured) {
      final resendResult = await _sendViaResend(
        to: to,
        subject: subject,
        html: prepared.html,
        attachments: prepared.attachments,
      );
      if (resendResult.success) return resendResult;
      lastFailure = resendResult;
      if (kDebugMode) {
        AppLogger.warn(
          'Email',
          'Resend failed (${resendResult.message}) — trying Brevo fallback',
        );
      }
    }
    if (isBrevoConfigured) {
      final brevoResult = await _sendViaBrevo(
        to: to,
        subject: subject,
        html: html,
      );
      if (brevoResult.success) return brevoResult;
      lastFailure = brevoResult;
    }
    // Unreachable when called under isAnyProviderConfigured, but keeps the
    // signature total for flushOutbox races (config cleared mid-flight).
    return lastFailure ??
        const EmailSendResult(
          success: false,
          message: '❌ No email provider configured.',
        );
  }

  /// The configured sender address (override → `SENDER_EMAIL` define),
  /// or empty when unset. Never hardcoded.
  String get configuredSenderEmail =>
      _gmailUser.isNotEmpty ? _gmailUser : _senderEmail;

  /// Convenience: send a test mail to [recipient], defaulting to the
  /// configured sender ([configuredSenderEmail]). When no sender is
  /// configured, [sendMail] validation rejects the empty destination.
  Future<EmailSendResult> sendTestMail({String? recipient}) async {
    final body = await _aiTestMailBody();
    return sendMail(
      to: recipient ?? configuredSenderEmail,
      subject: '💌 ${WaifuProfiles.current.name} — Email Test ✨',
      body: body,
      skipRateLimit: true,
    );
  }

  /// Generates a short, friendly test-email body via the default AI
  /// (Groq-first) chat service. Falls back to a static line when the AI
  /// call fails or returns nothing.
  Future<String> _aiTestMailBody() async {
    try {
      final resp = await GroqChatService.instance.postChatCompletion({
        'messages': [
          {
            'role': 'system',
            'content':
                'You write short friendly test email bodies for an app companion. '
                'Keep it to one or two sentences, do not claim the email was '
                'received, and do not invent details.',
          },
          {
            'role': 'user',
            'content':
                'Write a short friendly follow-up message for an email test '
                'sent by the app assistant.',
          },
        ],
        'temperature': 0.7,
        'max_completion_tokens': 120,
      });
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final choices = data['choices'] as List?;
        if (choices != null && choices.isNotEmpty) {
          final msg = (choices[0] as Map)['message'] as Map?;
          final content = msg?['content']?.toString().trim();
          if (content != null && content.isNotEmpty) {
            return content;
          }
        }
      }
    } catch (_) {
      // fall through to the static fallback
    }
    return 'Heya Darling 💘 This is a test email. '
        'If you received this, the email system is working perfectly!';
  }

  // ── Outbox queue (AF1) ──────────────────────────────────────────────────

  List<_EmailOutboxItem> _loadOutbox() {
    try {
      final raw = PrefsCache.instance.getString(_outboxKey);
      if (raw == null || raw.isEmpty) return <_EmailOutboxItem>[];
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => _EmailOutboxItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      AppLogger.warn('Email', 'Failed to read outbox queue: $e');
      return <_EmailOutboxItem>[];
    }
  }

  Future<void> _saveOutbox(List<_EmailOutboxItem> items) async {
    try {
      await PrefsCache.instance.setString(
        _outboxKey,
        jsonEncode(items.map((e) => e.toJson()).toList()),
      );
    } catch (e) {
      AppLogger.warn('Email', 'Failed to persist outbox queue: $e');
    }
  }

  void _enqueueOutbox(_EmailOutboxItem item) {
    final items = _loadOutbox();
    items.add(item);
    // Cap the queue so a permanently-offline device does not grow it forever.
    if (items.length > 50) {
      items.removeRange(0, items.length - 50);
    }
    _saveOutbox(items);
  }

  /// Number of emails currently waiting in the local outbox.
  int get pendingOutboxCount => _loadOutbox().length;

  /// Best-effort resend of every queued email, most-recent-first. Silently
  /// keeps any that still fail; a successfully sent mail is removed from the
  /// queue.
  Future<int> flushOutbox() async {
    final items = _loadOutbox();
    if (items.isEmpty || !isAnyProviderConfigured) return items.length;
    final remaining = <_EmailOutboxItem>[];
    var sent = 0;
    for (final item in items) {
      final htmlContent = await _loadTemplate(item.body);
      final result = await _sendViaProviders(
        to: item.to,
        subject: item.subject,
        html: htmlContent,
      );
      if (result.success) {
        sent++;
      } else {
        remaining.add(item);
      }
    }
    await _saveOutbox(remaining);
    if (kDebugMode && sent > 0) {
      AppLogger.info(
        'Email',
        'Outbox flushed: $sent sent, ${remaining.length} pending',
      );
    }
    return remaining.length;
  }

  // ── Inline (CID) template image ─────────────────────────────────────────
  // Templates reference a photo by external i.ibb.co URL. Gmail blocks
  // external images by default for new/unknown senders ("Display images"
  // prompt), so for Resend we swap the URL for a CID reference and attach
  // the ACTIVE companion's existing avatar (assets/img/<profile>/avatar.webp,
  // reused directly — no duplicate copies bundled just for email) inline —
  // clients then render it directly, and the photo changes with the
  // selected profile instead of one reused image for all modes. Brevo keeps the external URL (its
  // API has no CID attachment support) and degrades gracefully if the
  // asset is absent.
  static const String _templateImageUrl =
      'https://i.ibb.co/5xnnZ59t/6226495638011489047-121.jpg';
  static const String _templateImageCid = 'waifuimg';

  // Reused directly from the already-bundled profile avatars — creating
  // per-profile copies under assets/template/ would just duplicate bytes
  // in the APK for the same pictures.
  static const _imageAssetByProfile = <String, String>{
    'zero_two': 'assets/img/zero_two/avatar.webp',
    'rem': 'assets/img/rem/avatar.webp',
    'celty': 'assets/img/celty/avatar.webp',
    'mikasa': 'assets/img/mikasa/avatar.webp',
  };

  /// Bundled email photo for a companion id (legacy names normalize via
  /// [WaifuProfiles.normalize]; unknown ids fall back to Zero Two's photo).
  static String imageAssetForProfile(String? profileId) =>
      _imageAssetByProfile[WaifuProfiles.normalize(profileId)] ??
      _imageAssetByProfile['zero_two']!;

  Future<
    ({
      String html,
      List<Map<String, String>>? attachments,
      List<int>? imageBytes,
      String? imageFilename,
    })
  >
  _prepareInlineImage(String html) async {
    if (!html.contains(_templateImageUrl)) {
      return (
        html: html,
        attachments: null,
        imageBytes: null,
        imageFilename: null,
      );
    }
    try {
      final profileId = WaifuProfiles.normalize(WaifuProfiles.currentId());
      final asset = imageAssetForProfile(profileId);
      final bytes = await rootBundle.load(asset);
      final imageBytes = bytes.buffer.asUint8List(
        bytes.offsetInBytes,
        bytes.lengthInBytes,
      );
      final filename = 'img_$profileId.webp';
      return (
        html: html.replaceAll(_templateImageUrl, 'cid:$_templateImageCid'),
        attachments: [
          {
            'filename': filename,
            'content': base64Encode(imageBytes),
            'content_id': _templateImageCid,
          },
        ],
        imageBytes: imageBytes,
        imageFilename: filename,
      );
    } catch (e) {
      if (kDebugMode) {
        AppLogger.warn(
          'Email',
          'Inline image asset load failed, keeping external URL: $e',
        );
      }
      return (
        html: html,
        attachments: null,
        imageBytes: null,
        imageFilename: null,
      );
    }
  }

  // ── Gmail SMTP provider ─────────────────────────────────────────────────
  Future<EmailSendResult> _sendViaGmail({
    required String to,
    required String subject,
    required String html,
    List<int>? imageBytes,
    String? imageFilename,
  }) async {
    final user = _gmailUser.trim();
    final password = _gmailAppPassword.replaceAll(RegExp(r'\s+'), '');
    if (!user.contains('@') || password.isEmpty) {
      return const EmailSendResult(
        success: false,
        message:
            '❌ Gmail SMTP not configured. Set GMAIL_SMTP_USER and '
            'GMAIL_SMTP_APP_PASSWORD.',
        provider: EmailProvider.gmail,
      );
    }

    final message = Message()
      ..from = Address(user, _senderName)
      ..recipients.add(to)
      ..subject = subject
      ..html = html;

    if (imageBytes != null && imageBytes.isNotEmpty) {
      message.attachments.add(
        StreamAttachment(
          Stream<List<int>>.value(imageBytes),
          'image/webp',
          fileName: imageFilename ?? 'image.webp',
        )
          ..cid = _templateImageCid
          ..location = Location.inline,
      );
    }

    final server = SmtpServer(
      'smtp.gmail.com',
      port: 465,
      ssl: true,
      username: user,
      password: password,
      allowInsecure: false,
    );

    try {
      await send(message, server);
      if (kDebugMode) AppLogger.info('Email', '✅ Gmail SMTP: mail sent to $to');
      return const EmailSendResult(
        success: true,
        message: '✅ Email sent via Gmail SMTP.',
        provider: EmailProvider.gmail,
      );
    } on MailerException catch (e) {
      return EmailSendResult(
        success: false,
        message: '❌ Gmail SMTP failed: ${e.message}',
        provider: EmailProvider.gmail,
      );
    } catch (e) {
      return EmailSendResult(
        success: false,
        message: '❌ Gmail SMTP error: $e',
        provider: EmailProvider.gmail,
      );
    }
  }

  // ── Resend provider ─────────────────────────────────────────────────────
  Future<EmailSendResult> _sendViaResend({
    required String to,
    required String subject,
    required String html,
    List<Map<String, String>>? attachments,
  }) async {
    final apiKey = _resendApiKey;
    final senderEmail = _senderEmail;

    if (senderEmail.isEmpty) {
      return const EmailSendResult(
        success: false,
        message:
            '❌ SENDER_EMAIL not configured. Set it in local config or Dev Config.',
        provider: EmailProvider.resend,
      );
    }

    try {
      http.Response? _res;
      for (int attempt = 1; attempt <= 3; attempt++) {
        try {
          _res = await _client
              .post(
                Uri.parse('https://api.resend.com/emails'),
                headers: {
                  'Authorization': 'Bearer $apiKey',
                  'Content-Type': 'application/json; charset=utf-8',
                  'Accept': 'application/json',
                },
                body: jsonEncode({
                  'from': '$_senderName <$senderEmail>',
                  'to': [to],
                  'subject': subject,
                  'html': html,
                  if (attachments != null && attachments.isNotEmpty)
                    'attachments': attachments,
                }),
              )
              .timeout(_requestTimeout);
          break;
        } on TimeoutException {
          if (attempt == 3) rethrow;
          await Future.delayed(Duration(seconds: 1 << (attempt - 1)));
        } on SocketException {
          if (attempt == 3) rethrow;
          await Future.delayed(Duration(seconds: 1 << (attempt - 1)));
        }
      }
      final res = _res;
      if (res == null) {
        return const EmailSendResult(
          success: false,
          message: '❌ No response received from Resend.',
          provider: EmailProvider.resend,
        );
      }

      // Resend answers 200 with {"id": "..."} on success.
      if (res.statusCode == 200 || res.statusCode == 201) {
        if (kDebugMode) AppLogger.info('Email', '✅ Resend: mail sent to $to');
        return EmailSendResult(
          success: true,
          message: '✅ Email sent via Resend.',
          statusCode: res.statusCode,
          provider: EmailProvider.resend,
        );
      }

      String errMsg = 'HTTP ${res.statusCode}';
      try {
        final errBody = jsonDecode(res.body) as Map<String, dynamic>;
        errMsg =
            (errBody['message'] ??
                    (errBody['error'] as Map?)?['message'] ??
                    errMsg)
                .toString();
      } catch (e) {
        if (kDebugMode)
          AppLogger.warn('Email', 'Failed to parse Resend error body');
      }

      if (res.statusCode == 401 || res.statusCode == 403) {
        return EmailSendResult(
          success: false,
          message: '❌ Resend auth failed: $errMsg\nCheck your RESEND_API_KEY.',
          statusCode: res.statusCode,
          provider: EmailProvider.resend,
        );
      }
      if (res.statusCode == 429) {
        return const EmailSendResult(
          success: false,
          message: '⚠️ Resend rate limit exceeded.',
          statusCode: 429,
          provider: EmailProvider.resend,
        );
      }
      if (res.statusCode == 400 || res.statusCode == 422) {
        return EmailSendResult(
          success: false,
          message: '❌ Resend bad request: $errMsg',
          statusCode: res.statusCode,
          provider: EmailProvider.resend,
        );
      }

      return EmailSendResult(
        success: false,
        message: '❌ Resend error: $errMsg',
        statusCode: res.statusCode,
        provider: EmailProvider.resend,
      );
    } on TimeoutException {
      return const EmailSendResult(
        success: false,
        message: '❌ Resend request timed out.',
        provider: EmailProvider.resend,
      );
    } catch (e) {
      if (kDebugMode) AppLogger.error('Email', 'Resend exception', e);
      return EmailSendResult(
        success: false,
        message: '❌ Resend error: $e',
        provider: EmailProvider.resend,
      );
    }
  }

  // ── Brevo provider ──────────────────────────────────────────────────────
  Future<EmailSendResult> _sendViaBrevo({
    required String to,
    required String subject,
    required String html,
  }) async {
    final apiKey = _brevoApiKey;
    final senderEmail = _senderEmail;

    if (senderEmail.isEmpty) {
      return const EmailSendResult(
        success: false,
        message: '❌ SENDER_EMAIL not configured. Add it to .env or Dev Config.',
        provider: EmailProvider.brevo,
      );
    }

    try {
      http.Response? _res;
      for (int attempt = 1; attempt <= 3; attempt++) {
        try {
          _res = await _client
              .post(
                Uri.parse('https://api.brevo.com/v3/smtp/email'),
                headers: {
                  'api-key': apiKey,
                  'Content-Type': 'application/json; charset=utf-8',
                  'Accept': 'application/json',
                },
                body: jsonEncode({
                  'sender': {'name': _senderName, 'email': senderEmail},
                  'to': [
                    {'email': to},
                  ],
                  'subject': subject,
                  'htmlContent': html,
                }),
              )
              .timeout(_requestTimeout);
          break;
        } on TimeoutException {
          if (attempt == 3) rethrow;
          await Future.delayed(Duration(seconds: 1 << (attempt - 1)));
        } on SocketException {
          if (attempt == 3) rethrow;
          await Future.delayed(Duration(seconds: 1 << (attempt - 1)));
        }
      }
      final res = _res;
      if (res == null) {
        return const EmailSendResult(
          success: false,
          message: '❌ No response received from Brevo.',
          provider: EmailProvider.brevo,
        );
      }

      if (res.statusCode == 201) {
        if (kDebugMode) AppLogger.info('Email', '✅ Brevo: mail sent to $to');
        return const EmailSendResult(
          success: true,
          message: '✅ Email sent via Brevo.',
          statusCode: 201,
          provider: EmailProvider.brevo,
        );
      }

      String errMsg = 'HTTP ${res.statusCode}';
      try {
        final errBody = jsonDecode(res.body) as Map<String, dynamic>;
        errMsg = errBody['message'] ?? errMsg;
      } catch (e) {
        if (kDebugMode)
          AppLogger.warn('Email', 'Failed to parse Brevo error body');
      }

      if (res.statusCode == 401) {
        return EmailSendResult(
          success: false,
          message: '❌ Brevo auth failed: $errMsg\nCheck your BREVO_API_KEY.',
          statusCode: 401,
          provider: EmailProvider.brevo,
        );
      }
      if (res.statusCode == 429) {
        return const EmailSendResult(
          success: false,
          message: '⚠️ Brevo rate limit exceeded.',
          statusCode: 429,
          provider: EmailProvider.brevo,
        );
      }
      if (res.statusCode == 400) {
        return EmailSendResult(
          success: false,
          message: '❌ Brevo bad request: $errMsg',
          statusCode: 400,
          provider: EmailProvider.brevo,
        );
      }

      return EmailSendResult(
        success: false,
        message: '❌ Brevo error: $errMsg',
        statusCode: res.statusCode,
        provider: EmailProvider.brevo,
      );
    } on TimeoutException {
      return const EmailSendResult(
        success: false,
        message: '❌ Brevo request timed out.',
        provider: EmailProvider.brevo,
      );
    } catch (e) {
      if (kDebugMode) AppLogger.error('Email', 'Brevo exception', e);
      return EmailSendResult(
        success: false,
        message: '❌ Brevo error: $e',
        provider: EmailProvider.brevo,
      );
    }
  }

  // ── Template loader ─────────────────────────────────────────────────────
  /// All bundled email templates.
  static const _templateFiles = [
    'assets/template/email1.html',
    'assets/template/email2.html',
    'assets/template/email3.html',
    'assets/template/email4.html',
    'assets/template/email5.html',
    'assets/template/email6.html',
  ];

  /// Templates per companion, matched to each profile's accent/vibe:
  /// pink-red (Zero Two), elegant serif (Rem), cyber neon (Celty),
  /// bold military (Mikasa). Mail is sent in the ACTIVE companion's
  /// templates only — never another profile's.
  static const _templatesByProfile = <String, List<String>>{
    'zero_two': ['assets/template/email1.html', 'assets/template/email3.html'],
    'rem': ['assets/template/email5.html', 'assets/template/email2.html'],
    'celty': ['assets/template/email6.html'],
    'mikasa': ['assets/template/email4.html'],
  };

  /// Template pool for a companion id (legacy names normalize via
  /// [WaifuProfiles.normalize]; unknown ids fall back to Zero Two's pool).
  static List<String> templatesForProfile(String? profileId) =>
      _templatesByProfile[WaifuProfiles.normalize(profileId)] ?? _templateFiles;

  static final _random = Random();

  Future<String> _loadTemplate(String body) async {
    try {
      // Persona mode: pick randomly within the ACTIVE companion's pool.
      final pool = templatesForProfile(WaifuProfiles.currentId());
      final templatePath = pool[_random.nextInt(pool.length)];
      if (kDebugMode) AppLogger.info('Email', 'Using template: $templatePath');
      final htmlTemplate = await rootBundle.loadString(templatePath);
      return htmlTemplate
          .replaceAll('{{body}}', body)
          .replaceAll('{{year}}', DateTime.now().year.toString());
    } catch (e) {
      if (kDebugMode)
        AppLogger.warn('Email', 'Template not found, using plain HTML: $e');
      final safeBody = body
          .replaceAll('&', '&amp;')
          .replaceAll('<', '&lt;')
          .replaceAll('>', '&gt;')
          .replaceAll('"', '&quot;');
      return '<html><body><p>$safeBody</p></body></html>';
    }
  }

  // ── Validation ──────────────────────────────────────────────────────────
  static final _emailRegex = RegExp(r'^[\w+\-.]+@([\w\-]+\.)+[\w\-]{2,4}$');
  bool _isValidEmail(String email) => _emailRegex.hasMatch(email);
}
