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
        final decoded = jsonDecode(response.body);
        if (decoded is Map && decoded['data'] is Map) {
          return decoded['data']['id']?.toString();
        }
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
        final decoded = jsonDecode(response.body);
        if (decoded is Map && decoded['data'] is Map) {
          final url = decoded['data']['connect_url']?.toString();
          if (url != null && await canLaunchUrl(Uri.parse(url))) {
            await launchUrl(
              Uri.parse(url),
              mode: LaunchMode.externalApplication,
            );
            return url;
          }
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

      final decodedConn = jsonDecode(connectionsResponse.body);
      final connections = decodedConn is Map && decodedConn['data'] is List
          ? (decodedConn['data'] as List)
          : const [];
      final List<Transaction> allTxns = [];

      for (var conn in connections) {
        if (conn is! Map) continue;
        final connectionId = conn['id'];

        // Then get accounts for this connection
        final accountsResponse = await secureHttpClient
            .get(
              Uri.parse('$_baseUrl/accounts?connection_id=$connectionId'),
              headers: _headers,
            )
            .timeout(const Duration(seconds: 15));

        if (accountsResponse.statusCode != 200) continue;
        final decodedAcc = jsonDecode(accountsResponse.body);
        final accounts = decodedAcc is Map && decodedAcc['data'] is List
            ? (decodedAcc['data'] as List)
            : const [];

        for (var account in accounts) {
          if (account is! Map) continue;
          final accountId = account['id'];

          // Finally get transactions
          final txnsResponse = await secureHttpClient
              .get(
                Uri.parse('$_baseUrl/transactions?account_id=$accountId'),
                headers: _headers,
              )
              .timeout(const Duration(seconds: 15));

          if (txnsResponse.statusCode == 200) {
            final decodedTxns = jsonDecode(txnsResponse.body);
            if (decodedTxns is Map && decodedTxns['data'] is List) {
              allTxns.addAll(
                _parseSaltEdgeTransactions(decodedTxns['data'] as List),
              );
            }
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
    final list = <Transaction>[];
    for (final item in data) {
      if (item is! Map) continue;
      final rawAmount = (item['amount'] as num?)?.toDouble() ?? 0.0;
      final amount = rawAmount.abs();
      final date = DateTime.tryParse(item['made_on']?.toString() ?? '') ??
          DateTime.now();
      final description = item['description']?.toString() ?? 'Transaction';
      final isExpense = rawAmount < 0;

      list.add(
        Transaction(
          id: 'se_${item['id'] ?? DateTime.now().millisecondsSinceEpoch}',
          description: description,
          amount: amount,
          category: _guessCategory(description),
          date: date,
          type: isExpense ? TransactionType.expense : TransactionType.income,
          notes:
              'Imported via Salt Edge: ${item['extra'] is Map ? item['extra']['comment'] : ""}',
          createdAt: DateTime.now(),
        ),
      );
    }
    return list;
  }

  String _guessCategory(String description) {
    final desc = description.toLowerCase();
    if (desc.contains('amazon') || desc.contains('flipkart')) return 'Shopping';
    if (desc.contains('zomato') || desc.contains('swiggy')) return 'Food';
    return 'General';
  }
}
