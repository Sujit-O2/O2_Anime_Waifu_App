import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:anime_waifu/utils/api_call.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'dart:convert';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Realtime API test', () {
    setUpAll(() async {
      await dotenv.load(fileName: '.env');
    });

    test('CertificatePinningClient can reach api.groq.com chat', skip: 'Requires live API keys and network', () async {
      final client = CertificatePinningClient();
      final res = await client
          .post(
            Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
            headers: {
              'Authorization': 'Bearer ${dotenv.env['API_KEY']!.split(',').first.trim()}',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'model': 'llama-3.1-8b-instant',
              'messages': [
                {'role': 'user', 'content': 'Say hi in 2 words'}
              ],
              'temperature': 0.8,
              'max_completion_tokens': 50,
              'top_p': 1,
            }),
          )
          .timeout(const Duration(seconds: 20));
      // ignore: avoid_print
      print('PINNED CLIENT STATUS: ${res.statusCode}');
      expect(res.statusCode, 200);
      final body = jsonDecode(res.body);
      // ignore: avoid_print
      print('PINNED CLIENT BODY: ${body['choices']?[0]?['message']?['content']}');
    });

    test('ApiService.sendConversation works end-to-end', skip: 'Requires live API keys and network', () async {
      final svc = ApiService();
      final result = await svc.sendConversation([
        {'role': 'user', 'content': 'Say hi in 2 words'}
      ]);
      // ignore: avoid_print
      print('SENDCONV RESULT: $result');
      expect(result, isNotEmpty);
      expect(result.toLowerCase().contains('offline'), isFalse,
          reason: 'Should not return offline fallback response: $result');
    });
  });
}
