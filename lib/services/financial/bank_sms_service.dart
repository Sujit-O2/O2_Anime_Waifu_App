import 'package:flutter/services.dart';
import 'package:anime_waifu/core/security/permission_request_queue.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:permission_handler/permission_handler.dart';
import 'budget_coach_service.dart';

/// 🏦 Bank SMS Service
///
/// Fetches and parses SMS messages to identify financial transactions.
class BankSmsService {
  BankSmsService._();
  static final BankSmsService instance = BankSmsService._();

  static const MethodChannel _channel = MethodChannel(
    'anime_waifu/assistant_mode',
  );

  /// Common patterns for Indian Bank SMS
  /// Example: "Your A/c XXXXX1234 is debited for Rs. 500.00 on 2026-05-24 by UPI/Amazon"
  final List<RegExp> _debitPatterns = [
    RegExp(
      r'(?:Rs\.?|INR)\s*([\d,]+\.?\d*)\s*(?:debited|spent|paid)',
      caseSensitive: false,
    ),
    RegExp(
      r'(?:debited|spent|paid)\s*(?:for|of)?\s*(?:Rs\.?|INR)\s*([\d,]+\.?\d*)',
      caseSensitive: false,
    ),
    RegExp(r'Txn\s*of\s*(?:Rs\.?|INR)\s*([\d,]+\.?\d*)', caseSensitive: false),
  ];

  final List<RegExp> _creditPatterns = [
    RegExp(
      r'(?:Rs\.?|INR)\s*([\d,]+\.?\d*)\s*(?:credited|received|deposited)',
      caseSensitive: false,
    ),
    RegExp(
      r'(?:credited|received|deposited)\s*(?:with|of)?\s*(?:Rs\.?|INR)\s*([\d,]+\.?\d*)',
      caseSensitive: false,
    ),
  ];

  final List<RegExp> _balancePatterns = [
    RegExp(
      r'(?:bal|balance|avl bal|available balance)\s*(?:is|:)?\s*(?:Rs\.?|INR)\s*([\d,]+\.?\d*)',
      caseSensitive: false,
    ),
    RegExp(
      r'(?:Rs\.?|INR)\s*([\d,]+\.?\d*)\s*(?:is\s+your\s+)?(?:bal|balance)',
      caseSensitive: false,
    ),
  ];

  /// Fetch and parse recent SMS messages
  Future<List<Transaction>> syncTransactions({int limit = 50}) async {
    try {
      // Check and request permission first
      if (!await Permission.sms.isGranted) {
        final status = await PermissionRequestQueue.run(
          () => Permission.sms.request(),
        );
        if (!status.isGranted) return [];
      }

      final List<Transaction> detectedTransactions = [];

      // 1. Sync from SMS
      final List<dynamic>? rawSms = await _channel.invokeMethod(
        'getRecentSms',
        {'limit': limit},
      );
      if (rawSms != null) {
        double? latestBalance;
        for (final sms in rawSms) {
          final map = Map<String, dynamic>.from(sms);
          final body = map['body'] as String? ?? '';
          final from = map['from'] as String? ?? 'Unknown';
          final dateStr = map['date'] as String? ?? '0';
          final date = DateTime.fromMillisecondsSinceEpoch(
            int.tryParse(dateStr) ?? 0,
          );

          final transaction = _parseSms(body, from, date);
          if (transaction != null) {
            detectedTransactions.add(transaction);
          }

          latestBalance ??= _detectBalance(body);
        }
      }

      // 2. Sync from Notifications (for UPI apps etc.)
      final List<dynamic>? rawNotifs = await _channel.invokeMethod(
        'getPendingTransactions',
      );
      if (rawNotifs != null) {
        for (final notif in rawNotifs) {
          final map = Map<String, dynamic>.from(notif);
          final text = map['text'] as String? ?? '';
          final pkg = map['pkg'] as String? ?? '';
          final timeStr = map['time'] as String? ?? '0';
          final date = DateTime.fromMillisecondsSinceEpoch(
            int.tryParse(timeStr) ?? 0,
          );

          final transaction = _parseSms(text, pkg, date);
          if (transaction != null) {
            detectedTransactions.add(transaction);
          }
        }
        // Clear pending once fetched
        await _channel.invokeMethod('clearPendingTransactions');
      }

      return detectedTransactions;
    } catch (e) {
      AppLogger.debug('Auto', 'Error syncing transactions: $e');
      return [];
    }
  }

  double? _detectBalance(String body) {
    for (final pattern in _balancePatterns) {
      final match = pattern.firstMatch(body);
      if (match != null) {
        return double.tryParse(match.group(1)?.replaceAll(',', '') ?? '');
      }
    }
    return null;
  }

  Transaction? _parseSms(String body, String from, DateTime date) {
    // Basic filter: only look at messages from potential bank senders (usually 6-character codes)
    // Indian bank SMS often come from AX-HDFCBK, VM-ICICIB, etc.
    if (from.length < 3) return null;

    double? amount;
    TransactionType type = TransactionType.expense;

    // Check for debits (expenses)
    for (final pattern in _debitPatterns) {
      final match = pattern.firstMatch(body);
      if (match != null) {
        amount = double.tryParse(match.group(1)?.replaceAll(',', '') ?? '');
        type = TransactionType.expense;
        break;
      }
    }

    // Check for credits (income) if no debit found
    if (amount == null) {
      for (final pattern in _creditPatterns) {
        final match = pattern.firstMatch(body);
        if (match != null) {
          amount = double.tryParse(match.group(1)?.replaceAll(',', '') ?? '');
          type = TransactionType.income;
          break;
        }
      }
    }

    if (amount == null || amount <= 0) return null;

    // Try to extract merchant/description
    String description = _extractDescription(body, from);

    return Transaction(
      id: 'sms_${date.millisecondsSinceEpoch}_${amount.toInt()}',
      description: description,
      amount: amount,
      category: _guessCategory(description, body),
      date: date,
      type: type,
      notes: 'Imported from SMS: "$body"',
      createdAt: DateTime.now(),
    );
  }

  String _extractDescription(String body, String from) {
    // Try to find "at [Merchant]" or "to [Merchant]" or "UPI/[Merchant]"
    final merchantMatch = RegExp(
      r'(?:at|to|info|by)\s+([A-Za-z0-9\s*]+?)(?:\s+on|\s+Ref|\.|\s+Rs|$)',
      caseSensitive: false,
    ).firstMatch(body);
    if (merchantMatch != null) {
      return merchantMatch.group(1)?.trim() ?? from;
    }

    // Check for UPI
    if (body.contains('UPI/')) {
      final upiMatch = RegExp(
        r'UPI/([A-Za-z0-9\s*]+?)/',
        caseSensitive: false,
      ).firstMatch(body);
      if (upiMatch != null) return upiMatch.group(1)?.trim() ?? from;
    }

    return from;
  }

  String _guessCategory(String description, String body) {
    final desc = description.toLowerCase();
    final fullBody = body.toLowerCase();

    if (desc.contains('amazon') ||
        desc.contains('flipkart') ||
        desc.contains('myntra'))
      return 'Shopping';
    if (desc.contains('zomato') ||
        desc.contains('swiggy') ||
        desc.contains('restau') ||
        desc.contains('food'))
      return 'Food & Dining';
    if (desc.contains('uber') ||
        desc.contains('ola') ||
        desc.contains('metro') ||
        desc.contains('fuel') ||
        desc.contains('petrol'))
      return 'Transportation';
    if (desc.contains('netflix') ||
        desc.contains('prime') ||
        desc.contains('hotstar') ||
        desc.contains('cinema'))
      return 'Entertainment';
    if (fullBody.contains('bill') ||
        fullBody.contains('recharge') ||
        fullBody.contains('electricity'))
      return 'Utilities';

    return 'Other';
  }
}
