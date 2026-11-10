import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:convert';

import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/services/ai_personalization/assistant_mode_service.dart';
import 'package:url_launcher/url_launcher.dart';

/// UPI Payment Service
///
/// Launches Google Pay / any UPI app via deep link intent.
/// Tracks payment history locally.
class UpiPaymentService {
  UpiPaymentService._();
  static final UpiPaymentService instance = UpiPaymentService._();

  static const String _storageKey = 'upi_payment_history_v1';
  static const String _upiIdKey = 'upi_id';
  static const String _userNameKey = 'upi_user_name';

  final List<UpiPaymentRecord> _paymentHistory = [];

  List<UpiPaymentRecord> get paymentHistory =>
      List.unmodifiable(_paymentHistory);

  Future<void> initialize() async {
    await _loadData();
    AppLogger.debug(
      'UpiPayment',
      'Initialized with ${_paymentHistory.length} payment records',
    );
  }

  Future<void> _loadData() async {
    try {
      final prefs = PrefsCache.instance;
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          _paymentHistory.clear();
          _paymentHistory.addAll(
            decoded
                .whereType<Map<dynamic, dynamic>>()
                .map(
                  (e) => UpiPaymentRecord.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                ),
          );
        }
      }
    } catch (e) {
      AppLogger.debug('UpiPayment', 'Load error: $e');
    }
  }

  Future<void> _saveData() async {
    try {
      final prefs = PrefsCache.instance;
      final data = _paymentHistory.map((r) => r.toJson()).toList();
      await prefs.setString(_storageKey, jsonEncode(data));
    } catch (e) {
      AppLogger.debug('UpiPayment', 'Save error: $e');
    }
  }

  String? getSavedUpiId() {
    return PrefsCache.instance.getString(_upiIdKey);
  }

  String? getSavedUserName() {
    return PrefsCache.instance.getString(_userNameKey);
  }

  Future<void> saveUpiId(String upiId) async {
    await PrefsCache.instance.setString(_upiIdKey, upiId);
  }

  Future<void> saveUserName(String name) async {
    await PrefsCache.instance.setString(_userNameKey, name);
  }

  /// Launch UPI payment via any UPI app (Google Pay, PhonePe, Paytm, etc.)
  ///
  /// [upiId]   - Recipient UPI ID (e.g. name@okaxis)
  /// [name]    - Recipient display name
  /// [amount]  - Payment amount in INR
  /// [note]    - Optional transaction note
  /// [appPackage] - Optional specific app package (null = let user choose)
  Future<bool> launchUpiPayment({
    required String upiId,
    required String name,
    required double amount,
    String? note,
    String? appPackage,
  }) async {
    final uri = Uri(
      scheme: 'upi',
      host: 'pay',
      queryParameters: {
        'pa': upiId,
        'pn': name,
        'am': amount.toStringAsFixed(2),
        'cu': 'INR',
        if (note != null && note.isNotEmpty) 'tn': note,
      },
    );

    AppLogger.debug('UpiPayment', 'Launching UPI: $uri');

    final assistantMode = AssistantModeService();
    await assistantMode.beginPaymentHandoff();
    var launched = false;
    try {
      if (appPackage != null) {
        // Launch specific app
        launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        // Let user choose UPI app
        launched = await launchUrl(
          uri,
          mode: LaunchMode.externalNonBrowserApplication,
        );
      }
      return launched;
    } catch (e) {
      AppLogger.debug('UpiPayment', 'Launch error: $e');
      return false;
    } finally {
      if (!launched) await assistantMode.endPaymentHandoff();
    }
  }

  /// Record a payment in history
  Future<void> recordPayment({
    required String recipientUpiId,
    required String recipientName,
    required double amount,
    String? note,
  }) async {
    final record = UpiPaymentRecord(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      recipientUpiId: recipientUpiId,
      recipientName: recipientName,
      amount: amount,
      note: note,
      timestamp: DateTime.now(),
      status: UpiPaymentStatus.pending,
    );

    _paymentHistory.insert(0, record);
    await _saveData();
    AppLogger.debug(
      'UpiPayment',
      'Recorded payment to $recipientName: ₹${amount.toStringAsFixed(2)}',
    );
  }

  /// Update payment status after user confirmation
  Future<void> updatePaymentStatus(
    String paymentId,
    UpiPaymentStatus status,
  ) async {
    final index = _paymentHistory.indexWhere((r) => r.id == paymentId);
    if (index == -1) return;

    _paymentHistory[index] = UpiPaymentRecord(
      id: _paymentHistory[index].id,
      recipientUpiId: _paymentHistory[index].recipientUpiId,
      recipientName: _paymentHistory[index].recipientName,
      amount: _paymentHistory[index].amount,
      note: _paymentHistory[index].note,
      timestamp: _paymentHistory[index].timestamp,
      status: status,
    );

    await _saveData();
  }

  /// Get recent payments
  List<UpiPaymentRecord> getRecentPayments({int limit = 20}) {
    return _paymentHistory.take(limit).toList();
  }

  /// Get total sent via UPI
  double getTotalSent() {
    return _paymentHistory
        .where((r) => r.status == UpiPaymentStatus.completed)
        .fold<double>(0, (sum, r) => sum + r.amount);
  }
}

enum UpiPaymentStatus { pending, completed, failed, cancelled }

class UpiPaymentRecord {
  final String id;
  final String recipientUpiId;
  final String recipientName;
  final double amount;
  final String? note;
  final DateTime timestamp;
  final UpiPaymentStatus status;

  UpiPaymentRecord({
    required this.id,
    required this.recipientUpiId,
    required this.recipientName,
    required this.amount,
    this.note,
    required this.timestamp,
    required this.status,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'recipientUpiId': recipientUpiId,
    'recipientName': recipientName,
    'amount': amount,
    'note': note,
    'timestamp': timestamp.toIso8601String(),
    'status': status.name,
  };

  factory UpiPaymentRecord.fromJson(Map<String, dynamic> json) =>
      UpiPaymentRecord(
        id: json['id']?.toString() ?? '',
        recipientUpiId: json['recipientUpiId']?.toString() ?? '',
        recipientName: json['recipientName']?.toString() ?? '',
        amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
        note: json['note']?.toString(),
        timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? '') ??
            DateTime.now(),
        status: UpiPaymentStatus.values.firstWhere(
          (e) => e.name == json['status'],
          orElse: () => UpiPaymentStatus.pending,
        ),
      );
}
