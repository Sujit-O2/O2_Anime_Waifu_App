import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:url_launcher/url_launcher.dart';
import 'budget_coach_service.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';

/// 🏦 Salt Edge Service
///
/// Official "Read Access" to global bank accounts via Salt Edge.
class SaltEdgeService {
  SaltEdgeService._();
  static final SaltEdgeService instance = SaltEdgeService._();

  final String _baseUrl = 'https://www.saltedge.com/api/v5';

  Map<String, String> get _headers => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    'App-id': (const bool.hasEnvironment('SALTEDGE_APP_ID') ? const String.fromEnvironment('SALTEDGE_APP_ID') : null) ?? '',
    'Secret': (const bool.hasEnvironment('SALTEDGE_SECRET') ? const String.fromEnvironment('SALTEDGE_SECRET') : null) ?? '',
  };

  /// 1. Create a Customer (required for linking)
  Future<String?> createCustomer(String email) async {
    try {
      final response = await secureHttpClient
          .post(
            Uri.parse('$_baseUrl/customers'),
            headers: _headers,
            body: jsonEncode({
              'data': {'identifier': email},
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return jsonDecode(response.body)['data']['id'];
      }
      return null;
    } catch (e) {
      AppLogger.debug('Auto', 'SaltEdge Error (Customer): $e');
      return null;
    }
  }

  /// 2. Create a Connect Session to Link a Bank
  Future<String?> createConnectSession(String customerId) async {
    try {
      final response = await secureHttpClient
          .post(
            Uri.parse('$_baseUrl/connect_sessions/create'),
            headers: _headers,
            body: jsonEncode({
              'data': {
                'customer_id': customerId,
                'consent': {
                  'scopes': ['account_details', 'transactions_details'],
                },
                'attempt': {'return_to': 'animewaifu://saltedge-callback'},
              },
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final url = jsonDecode(response.body)['data']['connect_url'];
        if (await canLaunchUrl(Uri.parse(url))) {
          await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
          return url;
        }
      }
      return null;
    } catch (e) {
      AppLogger.debug('Auto', 'SaltEdge Error (Session): $e');
      return null;
    }
  }

  /// 3. Fetch Transactions for all linked accounts
  Future<List<Transaction>> fetchTransactions(String customerId) async {
    try {
      // First get connections
      final connectionsResponse = await secureHttpClient
          .get(
            Uri.parse('$_baseUrl/connections?customer_id=$customerId'),
            headers: _headers,
          )
          .timeout(const Duration(seconds: 15));

      if (connectionsResponse.statusCode != 200) return [];

      final connections = jsonDecode(connectionsResponse.body)['data'] as List;
      final List<Transaction> allTxns = [];

      for (var conn in connections) {
        final connectionId = conn['id'];

        // Then get accounts for this connection
        final accountsResponse = await secureHttpClient
            .get(
              Uri.parse('$_baseUrl/accounts?connection_id=$connectionId'),
              headers: _headers,
            )
            .timeout(const Duration(seconds: 15));

        if (accountsResponse.statusCode != 200) continue;
        final accounts = jsonDecode(accountsResponse.body)['data'] as List;

        for (var account in accounts) {
          final accountId = account['id'];

          // Finally get transactions
          final txnsResponse = await secureHttpClient
              .get(
                Uri.parse('$_baseUrl/transactions?account_id=$accountId'),
                headers: _headers,
              )
              .timeout(const Duration(seconds: 15));

          if (txnsResponse.statusCode == 200) {
            final txnsData = jsonDecode(txnsResponse.body)['data'] as List;
            allTxns.addAll(_parseSaltEdgeTransactions(txnsData));
          }
        }
      }
      return allTxns;
    } catch (e) {
      AppLogger.debug('Auto', 'SaltEdge Error (Transactions): $e');
      return [];
    }
  }

  List<Transaction> _parseSaltEdgeTransactions(List<dynamic> data) {
    return data.map((item) {
      final amount = (item['amount'] as num).toDouble().abs();
      final date = DateTime.parse(item['made_on']);
      final description = item['description'] ?? 'Transaction';
      final isExpense = (item['amount'] as num) < 0;

      return Transaction(
        id: 'se_${item['id']}',
        description: description,
        amount: amount,
        category: _guessCategory(description),
        date: date,
        type: isExpense ? TransactionType.expense : TransactionType.income,
        notes: 'Imported via Salt Edge: ${item['extra']?['comment'] ?? ""}',
        createdAt: DateTime.now(),
      );
    }).toList();
  }

  String _guessCategory(String description) {
    final desc = description.toLowerCase();
    if (desc.contains('amazon') || desc.contains('flipkart')) return 'Shopping';
    if (desc.contains('zomato') || desc.contains('swiggy')) return 'Food';
    return 'General';
  }
}
