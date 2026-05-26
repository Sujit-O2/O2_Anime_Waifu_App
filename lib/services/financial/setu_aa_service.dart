import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'budget_coach_service.dart';

/// 🏛️ Setu Account Aggregator Service (Sandbox)
/// 
/// Official "Read Access" via AA Framework.
class SetuAAService {
  SetuAAService._();
  static final SetuAAService instance = SetuAAService._();

  // Sandbox credentials (In production, these come from your backend)
  final String _clientId = 'YOUR_SETU_CLIENT_ID';
  final String _clientSecret = 'YOUR_SETU_CLIENT_SECRET';
  final String _baseUrl = 'https://fiu-sandbox.setu.co';

  /// 1. Create a Consent Request
  /// This is the first step to "Link" a bank.
  Future<String?> createConsentRequest() async {
    try {
      // Note: In a real app, you should NEVER put secrets in the frontend.
      // This logic should be on your Spring Boot backend.
      // For this demo, we are simulating the flow.
      
      final response = await http.post(
        Uri.parse('$_baseUrl/consents'),
        headers: {
          'Content-Type': 'application/json',
          'x-client-id': _clientId,
          'x-client-secret': _clientSecret,
        },
        body: jsonEncode({
          'Detail': {
            'consentStart': DateTime.now().toIso8601String(),
            'consentExpiry': DateTime.now().add(const Duration(days: 180)).toIso8601String(),
            'consentMode': 'STORE',
            'fetchInterval': {'unit': 'MONTH', 'value': 1},
            'consentTypes': ['TRANSACTIONS', 'PROFILE', 'SUMMARY'],
            'fiTypes': ['DEPOSIT']
          },
          'redirectUrl': 'animewaifu://aa-callback'
        }),
      );

      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final consentId = data['id'];
        final url = data['url']; // This is the URL where user picks their bank
        
        // Open the Setu Consent UI
        if (await canLaunchUrl(Uri.parse(url))) {
          await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
          return consentId;
        }
      }
      return null;
    } catch (e) {
      print('Setu AA Error: $e');
      return null;
    }
  }

  /// 2. Fetch Data after Consent is approved
  Future<List<Transaction>> fetchBankData(String consentId) async {
    try {
      // In sandbox, we use the consentId to fetch mock data
      final response = await http.get(
        Uri.parse('$_baseUrl/consents/$consentId/data'),
        headers: {
          'x-client-id': _clientId,
          'x-client-secret': _clientSecret,
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return _parseSetuData(data);
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  List<Transaction> _parseSetuData(dynamic data) {
    // Logic to convert Setu's standard AA JSON to our app's Transaction model
    final List<Transaction> txns = [];
    // ... Parsing logic for FI Data ...
    return txns;
  }
}
