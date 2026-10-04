import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:anime_waifu/services/email/email_service.dart';

/// ─── Mock HTTP Client ───────────────────────────────────────────────────────
///
/// Intercepts requests to Brevo endpoint and returns configurable
/// responses. Allows testing the full send flow without network calls.
class _MockHttpClient extends http.BaseClient {
  final Map<String, http.Response Function(http.Request)> _handlers = {};
  final List<http.Request> capturedRequests = [];

  void mockBrevo(int statusCode, {String? body}) {
    _handlers['api.brevo.com'] = (req) {
      capturedRequests.add(req);
      return http.Response(
        body ?? jsonEncode({'messageId': 'test-msg-id'}),
        statusCode,
        headers: {'content-type': 'application/json'},
      );
    };
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final url = request.url.toString();
    for (final entry in _handlers.entries) {
      if (url.contains(entry.key)) {
        final req = request as http.Request;
        final response = entry.value(req);
        return http.StreamedResponse(
          Stream.value(utf8.encode(response.body)),
          response.statusCode,
          headers: response.headers,
        );
      }
    }
    // Unmatched request → 404
    capturedRequests.add(request as http.Request);
    return http.StreamedResponse(
      Stream.value(utf8.encode('{"message":"Not found"}')),
      404,
      headers: {'content-type': 'application/json'},
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // Initialize dotenv with no real keys to prevent NotInitializedError
    dotenv.loadFromString(envString: '# test env');
  });

  late _MockHttpClient mockClient;
  late EmailService service;

  setUp(() {
    mockClient = _MockHttpClient();
    service = EmailService.withClient(mockClient);
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // 1. INPUT VALIDATION (no HTTP needed)
  // ═══════════════════════════════════════════════════════════════════════════

  group('Input Validation', () {
    test('rejects empty recipient email', () async {
      final result = await service.sendMail(
        to: '',
        subject: 'Test',
        body: 'Hello',
        skipRateLimit: true,
      );

      expect(result.success, false);
      expect(result.message, contains('Missing destination'));
    });

    test('rejects invalid email format', () async {
      final result = await service.sendMail(
        to: 'not-an-email',
        subject: 'Test',
        body: 'Hello',
        skipRateLimit: true,
      );

      expect(result.success, false);
      expect(result.message, contains('Invalid email format'));
    });

    test('rejects empty subject', () async {
      final result = await service.sendMail(
        to: 'test@example.com',
        subject: '',
        body: 'Hello',
        skipRateLimit: true,
      );

      expect(result.success, false);
      expect(result.message, contains('cannot be empty'));
    });

    test('rejects empty body', () async {
      final result = await service.sendMail(
        to: 'test@example.com',
        subject: 'Test',
        body: '',
        skipRateLimit: true,
      );

      expect(result.success, false);
      expect(result.message, contains('cannot be empty'));
    });

    test('validates email format correctly', () async {
      final validEmails = [
        'test@example.com',
        'user.name@domain.co.uk',
        'user+tag@example.org',
        'user123@test-domain.com',
      ];

      for (final email in validEmails) {
        final result = await service.sendMail(
          to: email,
          subject: 'Test',
          body: 'Hello',
          skipRateLimit: true,
        );
        // Will fail due to no provider, but should pass validation
        expect(result.message, isNot(contains('Invalid email format')));
      }
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // 2. CONFIGURATION CHECKS
  // ═══════════════════════════════════════════════════════════════════════════

  group('Configuration', () {
    test('isBrevoConfigured returns false when key is empty', () {
      service.configure(brevoApiKeyOverride: '');
      expect(service.isBrevoConfigured, false);
    });

    test('isBrevoConfigured returns true for valid xkeysib- key', () {
      service.configure(brevoApiKeyOverride: 'xkeysib-abc123def456');
      expect(service.isBrevoConfigured, true);
    });

    test('isBrevoConfigured returns false for invalid prefix', () {
      service.configure(brevoApiKeyOverride: 'invalid_key_123');
      expect(service.isBrevoConfigured, false);
    });

    test('isBrevoConfigured trims whitespace', () {
      service.configure(brevoApiKeyOverride: '  xkeysib-abc123  ');
      expect(service.isBrevoConfigured, true);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // 3. BREVIO PROVIDER TESTS
  // ═══════════════════════════════════════════════════════════════════════════

  group('Brevo Provider', () {
    setUp(() {
      service.configure(
        brevoApiKeyOverride: 'xkeysib-test-valid-key',
        senderEmailOverride: 'test@example.com',
      );
    });

    test('successful send returns success', () async {
      mockClient.mockBrevo(201);
      final result = await service.sendMail(
        to: 'recipient@example.com',
        subject: 'Test Subject',
        body: 'Test Body',
        skipRateLimit: true,
      );

      expect(result.success, true);
      expect(result.provider, EmailProvider.brevo);
      expect(result.statusCode, 201);
      expect(result.message, contains('sent via Brevo'));
    });

    test('401 error returns auth failure message', () async {
      mockClient.mockBrevo(401,
          body: jsonEncode({'message': 'Invalid API key'}));
      final result = await service.sendMail(
        to: 'recipient@example.com',
        subject: 'Test Subject',
        body: 'Test Body',
        skipRateLimit: true,
      );

      expect(result.success, false);
      expect(result.statusCode, 401);
      expect(result.message, contains('auth failed'));
      expect(result.message, contains('BREVO_API_KEY'));
    });

    test('429 error returns rate limit message', () async {
      mockClient.mockBrevo(429);
      final result = await service.sendMail(
        to: 'recipient@example.com',
        subject: 'Test Subject',
        body: 'Test Body',
        skipRateLimit: true,
      );

      expect(result.success, false);
      expect(result.statusCode, 429);
      expect(result.message, contains('rate limit'));
    });

    test('400 error returns bad request message', () async {
      mockClient.mockBrevo(400, body: jsonEncode({'message': 'Bad request'}));
      final result = await service.sendMail(
        to: 'recipient@example.com',
        subject: 'Test Subject',
        body: 'Test Body',
        skipRateLimit: true,
      );

      expect(result.success, false);
      expect(result.statusCode, 400);
      expect(result.message, contains('bad request'));
    });

    test('500 error returns generic error', () async {
      mockClient.mockBrevo(500);
      final result = await service.sendMail(
        to: 'recipient@example.com',
        subject: 'Test Subject',
        body: 'Test Body',
        skipRateLimit: true,
      );

      expect(result.success, false);
      expect(result.statusCode, 500);
    });

    test('sends correct JSON payload', () async {
      mockClient.mockBrevo(201);
      await service.sendMail(
        to: 'test@example.com',
        subject: 'Hello World',
        body: '<p>Test content</p>',
        skipRateLimit: true,
      );

      expect(mockClient.capturedRequests, isNotEmpty);
      final req = mockClient.capturedRequests.first;
      final body = jsonDecode(req.body) as Map<String, dynamic>;

      expect(body['to'], isA<List<dynamic>>());
      expect(body['to'][0]['email'], 'test@example.com');
      expect(body['subject'], 'Hello World');
      expect(body['htmlContent'],
          contains('Test content')); // wrapped in HTML template
      expect(body['sender']['email'], 'test@example.com');
      expect(body['sender']['name'], 'Zero Two');
    });

    test('uses sender name from override', () async {
      service.configure(
        brevoApiKeyOverride: 'xkeysib-test-key',
        senderNameOverride: 'Custom Sender',
      );
      mockClient.mockBrevo(201);

      await service.sendMail(
        to: 'test@example.com',
        subject: 'Test',
        body: 'Body',
        skipRateLimit: true,
      );

      final req = mockClient.capturedRequests.first;
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      expect(body['sender']['name'], 'Custom Sender');
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // 4. NO PROVIDER CONFIGURED
  // ═══════════════════════════════════════════════════════════════════════════

  group('No Provider', () {
    test('returns no provider message when Brevo not configured', () async {
      service.configure(brevoApiKeyOverride: '');
      final result = await service.sendMail(
        to: 'test@example.com',
        subject: 'Test',
        body: 'Body',
        skipRateLimit: true,
      );

      expect(result.success, false);
      expect(result.message, contains('No email provider configured'));
      expect(result.message, contains('BREVO_API_KEY'));
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // 5. RATE LIMITING
  // ═══════════════════════════════════════════════════════════════════════════

  group('Rate Limiting', () {
    setUp(() {
      service.configure(
        brevoApiKeyOverride: 'xkeysib-test-key',
        senderEmailOverride: 'test@example.com',
      );
      mockClient.mockBrevo(201);
    });

    test('allows send without rate limit', () async {
      final result = await service.sendMail(
        to: 'test@example.com',
        subject: 'Test',
        body: 'Body',
        skipRateLimit: true,
      );

      expect(result.success, true);
    });

    test('blocks rapid sends', () async {
      // First send
      await service.sendMail(
        to: 'test@example.com',
        subject: 'Test 1',
        body: 'Body 1',
        skipRateLimit: true,
      );

      // Second send should be rate limited
      final result = await service.sendMail(
        to: 'test@example.com',
        subject: 'Test 2',
        body: 'Body 2',
        skipRateLimit: false,
      );

      expect(result.success, false);
      expect(result.message, contains('wait'));
      expect(result.message, contains('Please wait'));
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // 6. TEST EMAIL FUNCTIONALITY
  // ═══════════════════════════════════════════════════════════════════════════

  group('Test Email', () {
    setUp(() {
      service.configure(
        brevoApiKeyOverride: 'xkeysib-test-key',
        senderEmailOverride: 'test@example.com',
      );
      mockClient.mockBrevo(201);
    });

    test('sendTestMail uses default recipient', () async {
      final result = await service.sendTestMail();

      expect(result.success, true);
      expect(result.provider, EmailProvider.brevo);
    });

    test('sendTestMail uses custom recipient', () async {
      await service.sendTestMail(recipient: 'custom@example.com');

      final req = mockClient.capturedRequests.last;
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      expect(body['to'][0]['email'], 'custom@example.com');
    });

    test('sendTestMail uses correct subject and body', () async {
      await service.sendTestMail();

      final req = mockClient.capturedRequests.last;
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      expect(body['subject'], contains('Test'));
      expect(body['htmlContent'], contains('test email'));
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // 7. PROVIDER STATUS
  // ═══════════════════════════════════════════════════════════════════════════

  group('Provider Status', () {
    test('shows correct status for Brevo configured', () {
      service.configure(brevoApiKeyOverride: 'xkeysib-test-key');
      final status = service.providerStatus;

      expect(status, contains('Brevo:'));
      expect(status, contains('Ready'));
    });

    test('shows not configured when key is empty', () {
      service.configure(brevoApiKeyOverride: '');
      final status = service.providerStatus;

      expect(status, contains('Brevo:'));
      expect(status, contains('Not configured'));
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // 8. RESET OVERRIDES
  // ═══════════════════════════════════════════════════════════════════════════

  group('Reset Overrides', () {
    test('clears all overrides', () async {
      service.configure(
        brevoApiKeyOverride: 'xkeysib-test-key',
        senderEmailOverride: 'test@example.com',
        senderNameOverride: 'Test Name',
      );

      service.resetOverrides();

      expect(service.isBrevoConfigured, false);
      expect(service.providerStatus, isNot(contains('Ready')));
    });
  });
}
