import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart' show kDebugMode, visibleForTesting;
import 'package:flutter/services.dart' show rootBundle;
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Which email provider was used for a given send.
enum EmailProvider { brevo }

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

  // ── Override fields ──────────────────────────────────────────────────────
  String _brevoApiKeyOverride = '';
  String _senderEmailOverride = '';
  String _senderNameOverride = '';

  // ── Getters (override → dotenv fallback) ────────────────────────────────
  String get _brevoApiKey {
    if (_brevoApiKeyOverride.trim().isNotEmpty)
      return _brevoApiKeyOverride.trim();
    return dotenv.env['BREVO_API_KEY'] ?? '';
  }

  String get _senderEmail {
    if (_senderEmailOverride.trim().isNotEmpty)
      return _senderEmailOverride.trim();
    return dotenv.env['SENDER_EMAIL'] ?? '';
  }

  String get _senderName {
    if (_senderNameOverride.isNotEmpty) return _senderNameOverride;
    return dotenv.env['SENDER_NAME'] ?? WaifuProfiles.current.name;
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
      if (_lastMailSentAt != null &&
          now.difference(_lastMailSentAt!) < _rateLimitCooldown) {
        final remaining = _rateLimitCooldown - now.difference(_lastMailSentAt!);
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
      }
      return brevoResult;
    }

    // ── No provider available ─────────────────────────────────────────────
    return const EmailSendResult(
      success: false,
      message: '❌ No email provider configured.\n'
          'Add BREVO_API_KEY to your .env file or Dev Config.',
    );
  }

  /// Convenience: send a test mail to the configured sender (or default).
  Future<EmailSendResult> sendTestMail({String? recipient}) async {
    return sendMail(
      to: recipient ?? 'sujitswain077@gmail.com',
      subject: '💌 ${WaifuProfiles.current.name} — Email Test ✨',
      body: 'Heya ${WaifuProfiles.currentPetName} 💘 This is a test email. '
          'If you received this, the email system is working perfectly!',
      skipRateLimit: true,
    );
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
      final res = await _client
          .post(
            Uri.parse('https://api.brevo.com/v3/smtp/email'),
            headers: {
              'api-key': apiKey,
              'Content-Type': 'application/json; charset=utf-8',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'sender': {
                'name': _senderName,
                'email': senderEmail,
              },
              'to': [
                {'email': to},
              ],
              'subject': subject,
              'htmlContent': html,
            }),
          )
          .timeout(_requestTimeout);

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
      } catch (_) {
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
