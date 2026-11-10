import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart' show kDebugMode, visibleForTesting;
import 'package:flutter/services.dart' show rootBundle;
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:http/http.dart' as http;

import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';

/// Which email provider was used for a given send.
enum EmailProvider { brevo }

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

/// Brevo-only email service.
///
/// Configure via [configure] overrides (for Dev Config UI) or via `.env` keys
/// (`BREVO_API_KEY`, `SENDER_EMAIL`, `SENDER_NAME`).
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
  String _senderEmailOverride = '';
  String _senderNameOverride = '';

  // ── Getters (override → dotenv fallback) ────────────────────────────────
  String get _brevoApiKey {
    if (_brevoApiKeyOverride.trim().isNotEmpty)
      return _brevoApiKeyOverride.trim();
    return (const bool.hasEnvironment('BREVO_API_KEY') ? const String.fromEnvironment('BREVO_API_KEY') : null) ?? '';
  }

  String get _senderEmail {
    if (_senderEmailOverride.trim().isNotEmpty)
      return _senderEmailOverride.trim();
    return (const bool.hasEnvironment('SENDER_EMAIL') ? const String.fromEnvironment('SENDER_EMAIL') : null) ?? '';
  }

  String get _senderName {
    if (_senderNameOverride.isNotEmpty) return _senderNameOverride;
    return (const bool.hasEnvironment('SENDER_NAME') ? const String.fromEnvironment('SENDER_NAME') : null) ?? WaifuProfiles.current.name;
  }

  // ── Configured checks ───────────────────────────────────────────────────
  bool get isBrevoConfigured =>
      _brevoApiKey.isNotEmpty && _brevoApiKey.startsWith('xkeysib-');

  /// Human-readable provider status for the Dev Config UI.
  String get providerStatus {
    final parts = <String>[
      'Brevo: ${isBrevoConfigured ? "✅ Ready" : "❌ Not configured"}',
      'Sender: ${_senderEmail.isNotEmpty ? _senderEmail : "⚠️ Not set"}',
    ];
    return parts.join('\n');
  }

  // ── Public API ──────────────────────────────────────────────────────────
  void configure({
    String? brevoApiKeyOverride,
    String? senderEmailOverride,
    String? senderNameOverride,
  }) {
    if (brevoApiKeyOverride != null) _brevoApiKeyOverride = brevoApiKeyOverride;
    if (senderEmailOverride != null) _senderEmailOverride = senderEmailOverride;
    if (senderNameOverride != null) _senderNameOverride = senderNameOverride;
  }

  void resetOverrides() {
    _brevoApiKeyOverride = '';
    _senderEmailOverride = '';
    _senderNameOverride = '';
  }

  /// Send an email using Brevo.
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
      if (lastSent != null &&
          now.difference(lastSent) < _rateLimitCooldown) {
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

    // ── Send via Brevo ──────────────────────────────────────────────────
    if (isBrevoConfigured) {
      final brevoResult = await _sendViaBrevo(
        to: normalizedTo,
        subject: subject,
        html: htmlContent,
      );
      if (brevoResult.success) {
        _lastMailSentAt = DateTime.now();
        // New send succeeded — silently flush any queued mail first.
        unawaited(flushOutbox());
        return brevoResult;
      }
      // Network / timeout failures are queued for silent retry later.
      if (brevoResult.statusCode == null ||
          brevoResult.message.contains('timed out') ||
          brevoResult.message.contains('network')) {
        _enqueueOutbox(
          _EmailOutboxItem(
            to: normalizedTo,
            subject: subject,
            body: body,
            queuedAt: DateTime.now(),
          ),
        );
        return const EmailSendResult(
          success: false,
          message:
              '📥 No connection — email queued and will retry automatically.',
          provider: EmailProvider.brevo,
        );
      }
      return brevoResult;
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
    return const EmailSendResult(
      success: false,
      message:
          '📥 No email provider configured — email queued. '
          'Add BREVO_API_KEY to your .env file or Dev Config.',
    );
  }

  /// Convenience: send a test mail to the configured sender (or default).
  Future<EmailSendResult> sendTestMail({String? recipient}) async {
    return sendMail(
      to: recipient ?? 'sujitswain077@gmail.com',
      subject: '💌 ${WaifuProfiles.current.name} — Email Test ✨',
      body:
          'Heya ${WaifuProfiles.currentPetName} 💘 This is a test email. '
          'If you received this, the email system is working perfectly!',
      skipRateLimit: true,
    );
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
    if (items.isEmpty || !isBrevoConfigured) return items.length;
    final remaining = <_EmailOutboxItem>[];
    var sent = 0;
    for (final item in items) {
      final htmlContent = await _loadTemplate(item.body);
      final result = await _sendViaBrevo(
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
  /// Available email templates — randomly picked on each send.
  static const _templateFiles = [
    'assets/template/email1.html',
    'assets/template/email2.html',
    'assets/template/email3.html',
    'assets/template/email4.html',
    'assets/template/email5.html',
    'assets/template/email6.html',
  ];

  static final _random = Random();

  Future<String> _loadTemplate(String body) async {
    try {
      final templatePath =
          _templateFiles[_random.nextInt(_templateFiles.length)];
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
