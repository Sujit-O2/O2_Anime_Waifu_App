import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:convert';
import 'package:anime_waifu/services/financial/upi_payment_service.dart';
import 'package:anime_waifu/services/financial/budget_coach_service.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:glassmorphism/glassmorphism.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:intl/intl.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class QuickPayPage extends StatefulWidget {
  const QuickPayPage({super.key});

  @override
  State<QuickPayPage> createState() => _QuickPayPageState();
}

class _QuickPayPageState extends State<QuickPayPage>
    with SingleTickerProviderStateMixin {
  final UpiPaymentService _upiService = UpiPaymentService.instance;
  final List<SavedPayee> _payees = [];
  final List<ReceivedPayment> _receivedPayments = [];
  bool _loading = true;
  late TabController _tabs;

  // My UPI ID
  String _myUpiId = '';
  String _myName = '';

  // Controllers
  final _nameCtrl = TextEditingController();
  final _upiIdCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _payAmountCtrl = TextEditingController();
  final _payNoteCtrl = TextEditingController();

  // Receive controllers
  final _recvAmountCtrl = TextEditingController();
  final _recvFromCtrl = TextEditingController();
  final _recvNoteCtrl = TextEditingController();

  // Scanner
  MobileScannerController? _camCtrl;
  bool _scannerActive = false;

  // Design tokens
  static const _bg = Color(0xFF07080F);
  static const _green = Color(0xFF00FF9D);
  static const _red = Color(0xFFFF4B4B);
  static const _accent = Color(0xFFB388FF);

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _camCtrl?.dispose();
    _nameCtrl.dispose();
    _upiIdCtrl.dispose();
    _phoneCtrl.dispose();
    _payAmountCtrl.dispose();
    _payNoteCtrl.dispose();
    _recvAmountCtrl.dispose();
    _recvFromCtrl.dispose();
    _recvNoteCtrl.dispose();
    super.dispose();
  }

  // ── Data Persistence ──────────────────────────────────────────────────────
  static const _payeesKey = 'saved_payees_v1';
  static const _receivedKey = 'received_payments_v1';
  static const _myUpiKey = 'my_upi_id';
  static const _myNameKey = 'my_upi_name';

  Future<void> _loadData() async {
    await _upiService.initialize();
    await BudgetCoachService.instance.initialize();
    try {
      final prefs = PrefsCache.instance;
      _myUpiId = prefs.getString(_myUpiKey) ?? '';
      _myName = prefs.getString(_myNameKey) ?? '';

      final payeesRaw = prefs.getString(_payeesKey);
      if (payeesRaw != null && payeesRaw.isNotEmpty) {
        final decoded = jsonDecode(payeesRaw);
        if (decoded is List) {
          _payees.clear();
          for (final e in decoded) {
            if (e is Map) {
              try {
                _payees.add(SavedPayee.fromJson(Map<String, dynamic>.from(e)));
              } catch (_) { /* skip corrupt stored entry; keep defaults */ }
            }
          }
        }
      }

      final recvRaw = prefs.getString(_receivedKey);
      if (recvRaw != null && recvRaw.isNotEmpty) {
        final decoded = jsonDecode(recvRaw);
        if (decoded is List) {
          _receivedPayments.clear();
          for (final e in decoded) {
            if (e is Map) {
              try {
                _receivedPayments.add(
                  ReceivedPayment.fromJson(Map<String, dynamic>.from(e)),
                );
              } catch (_) { /* skip corrupt stored entry; keep defaults */ }
            }
          }
        }
      }
    } catch (e, st) {
      AppLogger.error('QuickPayPage', '', e, st);
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _savePayees() async {
    try {
      final prefs = PrefsCache.instance;
      final data = _payees.map((p) => p.toJson()).toList();
      await prefs.setString(_payeesKey, jsonEncode(data));
    } catch (e, st) {
      AppLogger.error('QuickPayPage', '', e, st);
    }
  }

  Future<void> _saveReceived() async {
    try {
      final prefs = PrefsCache.instance;
      final data = _receivedPayments.map((r) => r.toJson()).toList();
      await prefs.setString(_receivedKey, jsonEncode(data));
    } catch (e, st) {
      AppLogger.error('QuickPayPage', '', e, st);
    }
  }

  Future<void> _saveMyUpiId(String upiId, String name) async {
    final prefs = PrefsCache.instance;
    await prefs.setString(_myUpiKey, upiId);
    await prefs.setString(_myNameKey, name);
    if (!mounted) return;
    setState(() {
      _myUpiId = upiId;
      _myName = name;
    });
  }

  // ── Add Payee ─────────────────────────────────────────────────────────────
  void _showAddPayeeSheet() {
    HapticGate.run(HapticFeedback.lightImpact);
    _nameCtrl.clear();
    _upiIdCtrl.clear();
    _phoneCtrl.clear();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) =>
            _buildAddPayeeSheet(ctx, setSheetState),
      ),
    );
  }

  Future<void> _saveNewPayee(BuildContext sheetContext) async {
    final name = _nameCtrl.text.trim();
    final upiId = _upiIdCtrl.text.trim();
    if (name.isEmpty) {
      _showSnackBar('Enter a name.');
      return;
    }
    if (upiId.isEmpty || !upiId.contains('@')) {
      _showSnackBar('Enter a valid UPI ID (e.g. name@upi).');
      return;
    }

    _payees.insert(
      0,
      SavedPayee(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        upiId: upiId,
        phone: _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
        createdAt: DateTime.now(),
      ),
    );
    await _savePayees();
    if (!mounted) return;
    Navigator.pop(context);
    setState(() {});
    _showSnackBar('$name added to payees.');
  }

  Future<void> _deletePayee(SavedPayee payee) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: _red.withValues(alpha: 0.3)),
        ),
        title: Text(
          /* TODO(i18n) */ 'Delete Payee',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          /* TODO(i18n) */ 'Remove ${payee.name} from your payees?',
          style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.7)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              /* TODO(i18n) */ 'Cancel',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.54),
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              /* TODO(i18n) */ 'Delete',
              style: GoogleFonts.outfit(
                color: _red,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirm == true) {
      _payees.removeWhere((p) => p.id == payee.id);
      await _savePayees();
      if (!mounted) return;
      setState(() {});
      _showSnackBar('${payee.name} removed.');
    }
  }

  // ── QR Scanner ────────────────────────────────────────────────────────────
  void _startScanner() {
    _camCtrl = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
    );
    setState(() => _scannerActive = true);
  }

  void _stopScanner() {
    _camCtrl?.dispose();
    _camCtrl = null;
    setState(() => _scannerActive = false);
  }

  void _onDetect(BarcodeCapture capture) {
    final barcode = capture.barcodes.firstOrNull;
    if (barcode == null || barcode.rawValue == null) return;

    final data = barcode.rawValue!;
    HapticGate.run(HapticFeedback.heavyImpact);
    _stopScanner();

    if (data.startsWith('upi://') || data.toLowerCase().contains('upi')) {
      _parseUpiQr(data);
    } else if (data.contains('@')) {
      _showPayWithUpiId(data, '', null);
    } else {
      _showSnackBar('Not a valid UPI QR code.');
    }
  }

  void _parseUpiQr(String qrData) {
    try {
      final uri = Uri.parse(qrData);
      final upiId = uri.queryParameters['pa'] ?? '';
      final name = uri.queryParameters['pn'] ?? '';
      final amountStr = uri.queryParameters['am'];
      final note = uri.queryParameters['tn'];

      if (upiId.isEmpty) {
        _showSnackBar('Could not extract UPI ID from QR.');
        return;
      }

      final amount = amountStr != null ? double.tryParse(amountStr) : null;
      _showPayWithUpiId(upiId, name, amount, note: note);
    } catch (_) {
      _showSnackBar('Invalid QR code format.');
    }
  }

  void _showPayWithUpiId(
    String upiId,
    String name,
    double? amount, {
    String? note,
  }) {
    _payAmountCtrl.clear();
    _payNoteCtrl.clear();
    if (amount != null) _payAmountCtrl.text = amount.toStringAsFixed(0);
    if (note != null) _payNoteCtrl.text = note;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) =>
            _buildPaySheet(ctx, setSheetState, upiId, name),
      ),
    );
  }

  // ── Pay ───────────────────────────────────────────────────────────────────
  void _showPayForPayee(SavedPayee payee) {
    _payAmountCtrl.clear();
    _payNoteCtrl.clear();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) =>
            _buildPaySheet(ctx, setSheetState, payee.upiId, payee.name),
      ),
    );
  }

  Future<void> _processPayment(
    BuildContext sheetContext,
    String upiId,
    String name,
  ) async {
    final amount = double.tryParse(_payAmountCtrl.text.trim());
    if (amount == null || amount <= 0) {
      _showSnackBar('Enter a valid amount.');
      return;
    }

    final note = _payNoteCtrl.text.trim();

    await _upiService.recordPayment(
      recipientUpiId: upiId,
      recipientName: name,
      amount: amount,
      note: note.isNotEmpty ? note : null,
    );

    final launched = await _upiService.launchUpiPayment(
      upiId: upiId,
      name: name,
      amount: amount,
      note: note.isNotEmpty ? note : 'Payment via O2 App',
    );

    if (!mounted) return;
    Navigator.pop(context);

    if (launched) {
      _showPaymentConfirmDialog(amount, name, upiId);
    } else {
      _showSnackBar('No UPI app found. Install Google Pay, PhonePe, or Paytm.');
    }
  }

  void _showPaymentConfirmDialog(double amount, String name, String upiId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: _accent.withValues(alpha: 0.3)),
        ),
        title: Text(
          /* TODO(i18n) */ 'Payment Sent?',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
        content: Text(
          /* TODO(i18n) */ 'Did you complete ₹${amount.toStringAsFixed(2)} to $name?',
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 14,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _updateLastPayment(UpiPaymentStatus.failed);
            },
            child: Text(
              /* TODO(i18n) */ 'Failed',
              style: GoogleFonts.outfit(
                color: _red,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _updateLastPayment(UpiPaymentStatus.cancelled);
            },
            child: Text(
              /* TODO(i18n) */ 'Cancelled',
              style: GoogleFonts.outfit(
                color: Colors.amberAccent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _updateLastPayment(UpiPaymentStatus.completed);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _green,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              /* TODO(i18n) */ 'Yes, Paid!',
              style: GoogleFonts.outfit(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _updateLastPayment(UpiPaymentStatus status) async {
    final recent = _upiService.getRecentPayments(limit: 1);
    if (recent.isNotEmpty) {
      await _upiService.updatePaymentStatus(recent.first.id, status);

      // Auto-sync completed payment to Budget Coach
      if (status == UpiPaymentStatus.completed) {
        final payment = recent.first;
        await BudgetCoachService.instance.addTransaction(
          description: 'UPI to ${payment.recipientName}',
          amount: payment.amount,
          category: 'Other',
          date: DateTime.now(),
          type: TransactionType.expense,
          notes: 'Paid via UPI (${payment.recipientUpiId})',
        );
      }
    }
    if (!mounted) return;
    setState(() {});
    _showSnackBar(
      status == UpiPaymentStatus.completed
          ? 'Payment completed & synced to budget!'
          : 'Payment marked as ${status.name}.',
    );
  }

  // ── Receive ───────────────────────────────────────────────────────────────
  void _showSetupMyUpiSheet() {
    _upiIdCtrl.text = _myUpiId;
    _nameCtrl.text = _myName;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) =>
            _buildSetupMyUpiSheet(ctx, setSheetState),
      ),
    );
  }

  void _showLogReceivedSheet() {
    _recvAmountCtrl.clear();
    _recvFromCtrl.clear();
    _recvNoteCtrl.clear();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) =>
            _buildLogReceivedSheet(ctx, setSheetState),
      ),
    );
  }

  Future<void> _saveReceivedPayment(BuildContext sheetContext) async {
    final amount = double.tryParse(_recvAmountCtrl.text.trim());
    final from = _recvFromCtrl.text.trim();

    if (amount == null || amount <= 0) {
      _showSnackBar('Enter a valid amount.');
      return;
    }
    if (from.isEmpty) {
      _showSnackBar('Enter who sent the money.');
      return;
    }

    final note = _recvNoteCtrl.text.trim();

    _receivedPayments.insert(
      0,
      ReceivedPayment(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        fromName: from,
        amount: amount,
        note: note.isNotEmpty ? note : null,
        receivedAt: DateTime.now(),
      ),
    );
    await _saveReceived();

    // Auto-sync to Budget Coach as income
    await BudgetCoachService.instance.addTransaction(
      description: 'Received from $from',
      amount: amount,
      category: 'Other',
      date: DateTime.now(),
      type: TransactionType.income,
      notes: note.isNotEmpty ? note : 'Received via UPI',
    );

    if (!mounted) return;
    Navigator.pop(context);
    setState(() {});
    _showSnackBar(
      '₹${amount.toStringAsFixed(0)} from $from recorded & synced!',
    );
  }

  Future<void> _deleteReceivedPayment(ReceivedPayment payment) async {
    _receivedPayments.removeWhere((r) => r.id == payment.id);
    await _saveReceived();
    if (!mounted) return;
    setState(() {});
  }

  double get _totalReceived =>
      _receivedPayments.fold<double>(0, (sum, r) => sum + r.amount);

  // ── Helpers ───────────────────────────────────────────────────────────────
  void _showSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.outfit()),
        backgroundColor: _accent.withValues(alpha: 0.8),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Color _avatarColor(String name, AppDesignTokens tokens) {
    final colors = [
      tokens.glowColor,
      Colors.cyanAccent,
      Colors.amberAccent,
      Colors.greenAccent,
      Colors.purpleAccent,
      Colors.lightBlueAccent,
      Colors.orangeAccent,
    ];
    return colors[name.hashCode.abs() % colors.length];
  }

  String _money(num amount) => NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  ).format(amount);

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new,
            color: Colors.white.withValues(alpha: 0.7),
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          /* TODO(i18n) */ 'Quick Pay',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 22,
          ),
        ),
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: Colors.greenAccent,
          indicatorSize: TabBarIndicatorSize.label,
          labelColor: Colors.greenAccent,
          unselectedLabelColor: Colors.white.withValues(alpha: 0.38),
          labelStyle: GoogleFonts.outfit(
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
          tabs: const [
            Tab(text: 'Send'),
            Tab(text: 'Receive'),
            Tab(text: 'History'),
          ],
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0.7, -0.6),
            radius: 1.2,
            colors: [
              Colors.greenAccent.withValues(alpha: 0.1),
              Colors.transparent,
            ],
          ),
        ),
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: Colors.greenAccent),
              )
            : _scannerActive
            ? _buildScannerView()
            : TabBarView(
                controller: _tabs,
                children: [
                  _buildSendTab(),
                  _buildReceiveTab(),
                  _buildHistoryTab(),
                ],
              ),
      ),
      floatingActionButton: _tabs.index == 0
          ? FloatingActionButton.extended(
              onPressed: _showAddPayeeSheet,
              backgroundColor: Colors.greenAccent,
              foregroundColor: Colors.black,
              icon: const Icon(Icons.person_add_rounded, size: 22),
              label: Text(
                /* TODO(i18n) */ 'Add Payee',
                style: GoogleFonts.outfit(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            )
          : _tabs.index == 1
          ? FloatingActionButton.extended(
              onPressed: _showLogReceivedSheet,
              backgroundColor: _accent,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded, size: 22),
              label: Text(
                /* TODO(i18n) */ 'Log Received',
                style: GoogleFonts.outfit(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            )
          : null,
    );
  }

  // ── Scanner View ──────────────────────────────────────────────────────────
  Widget _buildScannerView() {
    return Stack(
      children: [
        MobileScanner(controller: _camCtrl!, onDetect: _onDetect),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          bottom: 0,
          child: Column(
            children: [
              const SizedBox(height: 100),
              Text(
                /* TODO(i18n) */ 'Scan UPI QR Code',
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                /* TODO(i18n) */ 'Point camera at any UPI QR code',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 14,
                ),
              ),
              const Spacer(),
              Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.greenAccent, width: 3),
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.all(32),
                child: GestureDetector(
                  onTap: _stopScanner,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Text(
                      /* TODO(i18n) */ 'Cancel',
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ],
    );
  }

  // ── Tab 1: Send ───────────────────────────────────────────────────────────
  Widget _buildSendTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
      children: [
        _buildScanButton(),
        const SizedBox(height: 28),
        Row(
          children: [
            Text(
              /* TODO(i18n) */ 'Saved Payees',
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Spacer(),
            Text(
              /* TODO(i18n) */ '${_payees.length}',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.38),
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (_payees.isEmpty)
          _buildEmptyPayees()
        else
          ..._payees.map((p) => _buildPayeeCard(p)),
      ],
    );
  }

  Widget _buildScanButton() {
    return GestureDetector(
      onTap: _startScanner,
      child: GlassmorphicContainer(
        width: double.infinity,
        height: 100,
        borderRadius: 24,
        blur: 20,
        alignment: Alignment.center,
        border: 2,
        linearGradient: LinearGradient(
          colors: [
            Colors.greenAccent.withValues(alpha: 0.15),
            Colors.greenAccent.withValues(alpha: 0.05),
          ],
        ),
        borderGradient: LinearGradient(
          colors: [
            Colors.greenAccent.withValues(alpha: 0.4),
            Colors.transparent,
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.greenAccent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.qr_code_scanner_rounded,
                color: Colors.greenAccent,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  /* TODO(i18n) */ 'Scan & Pay',
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  /* TODO(i18n) */ 'Scan any UPI QR code to pay instantly',
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.38),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Icon(
              Icons.chevron_right_rounded,
              color: Colors.greenAccent.withValues(alpha: 0.6),
              size: 28,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyPayees() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          children: [
            const Icon(Icons.contacts_rounded, color: Colors.white10, size: 70),
            const SizedBox(height: 20),
            Text(
              /* TODO(i18n) */ 'No Payees Yet',
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              /* TODO(i18n) */ 'Add people you pay frequently for one-tap payments.',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.38),
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPayeeCard(SavedPayee payee) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    final color = _avatarColor(payee.name, tokens);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Material(
          color: Colors.transparent,
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            leading: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  payee.name[0].toUpperCase(),
                  style: GoogleFonts.outfit(
                    color: color,
                    fontWeight: FontWeight.w900,
                    fontSize: 22,
                  ),
                ),
              ),
            ),
            title: Text(
              payee.name,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
            subtitle: Text(
              payee.upiId,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.38),
                fontSize: 12,
              ),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () => _showPayForPayee(payee),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.greenAccent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.greenAccent.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Text(
                      /* TODO(i18n) */ 'Pay',
                      style: GoogleFonts.outfit(
                        color: Colors.greenAccent,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: () => _deletePayee(payee),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _red.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.delete_outline_rounded,
                      color: _red.withValues(alpha: 0.6),
                      size: 18,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Tab 2: Receive ────────────────────────────────────────────────────────
  Widget _buildReceiveTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
      children: [
        // My UPI ID / QR section
        _buildMyQrSection(),
        const SizedBox(height: 28),

        // Total received
        _buildTotalReceivedCard(),
        const SizedBox(height: 28),

        // Recent received
        Row(
          children: [
            Text(
              /* TODO(i18n) */ 'Money Received',
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Spacer(),
            Text(
              /* TODO(i18n) */ '${_receivedPayments.length}',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.38),
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_receivedPayments.isEmpty)
          _buildEmptyReceived()
        else
          ..._receivedPayments.take(10).map((r) => _buildReceivedCard(r)),
      ],
    );
  }

  Widget _buildMyQrSection() {
    return GlassmorphicContainer(
      width: double.infinity,
      height: _myUpiId.isEmpty ? 140 : 260,
      borderRadius: 24,
      blur: 20,
      alignment: Alignment.center,
      border: 2,
      linearGradient: LinearGradient(
        colors: [
          _accent.withValues(alpha: 0.12),
          _accent.withValues(alpha: 0.04),
        ],
      ),
      borderGradient: LinearGradient(
        colors: [_accent.withValues(alpha: 0.35), Colors.transparent],
      ),
      child: _myUpiId.isEmpty ? _buildSetupUpiPrompt() : _buildQrCodeDisplay(),
    );
  }

  Widget _buildSetupUpiPrompt() {
    return GestureDetector(
      onTap: _showSetupMyUpiSheet,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.qr_code_2_rounded,
              color: _accent,
              size: 32,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            /* TODO(i18n) */ 'Set Up Your UPI ID',
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            /* TODO(i18n) */ 'Add your UPI ID to generate a QR code',
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.38),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQrCodeDisplay() {
    final upiUri =
        'upi://pay?pa=$_myUpiId&pn=${Uri.encodeComponent(_myName)}&cu=INR';
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // QR Code
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: QrImageView(
              data: upiUri,
              size: 150,
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _myName,
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            _myUpiId,
            style: GoogleFonts.outfit(
              color: _accent,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          // Edit / Share buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: _showSetupMyUpiSheet,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    /* TODO(i18n) */ 'Edit',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.54),
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTotalReceivedCard() {
    return GlassmorphicContainer(
      width: double.infinity,
      height: 80,
      borderRadius: 20,
      blur: 15,
      alignment: Alignment.center,
      border: 1,
      linearGradient: LinearGradient(
        colors: [
          Colors.greenAccent.withValues(alpha: 0.08),
          Colors.transparent,
        ],
      ),
      borderGradient: LinearGradient(
        colors: [Colors.greenAccent.withValues(alpha: 0.2), Colors.transparent],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.greenAccent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.account_balance_wallet_rounded,
                color: Colors.greenAccent,
                size: 22,
              ),
            ),
            const SizedBox(width: 16),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  /* TODO(i18n) */ 'TOTAL RECEIVED',
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.38),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
                Text(
                  _money(_totalReceived),
                  style: GoogleFonts.outfit(
                    color: Colors.greenAccent,
                    fontWeight: FontWeight.w900,
                    fontSize: 24,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              /* TODO(i18n) */ '${_receivedPayments.length} payments',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.38),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyReceived() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          children: [
            const Icon(
              Icons.south_west_rounded,
              color: Colors.white10,
              size: 60,
            ),
            const SizedBox(height: 16),
            Text(
              /* TODO(i18n) */ 'No Payments Received Yet',
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              /* TODO(i18n) */ 'Share your QR code or log money you receive.',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.38),
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReceivedCard(ReceivedPayment payment) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.greenAccent.withValues(alpha: 0.08)),
      ),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.greenAccent.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              payment.fromName[0].toUpperCase(),
              style: GoogleFonts.outfit(
                color: Colors.greenAccent,
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
          ),
        ),
        title: Text(
          payment.fromName,
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
        subtitle: Text(
          DateFormat('MMM dd, yyyy • HH:mm').format(payment.receivedAt),
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.38),
            fontSize: 11,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              /* TODO(i18n) */ '+${_money(payment.amount)}',
              style: GoogleFonts.outfit(
                color: Colors.greenAccent,
                fontWeight: FontWeight.w900,
                fontSize: 17,
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => _deleteReceivedPayment(payment),
              child: Icon(
                Icons.close_rounded,
                color: Colors.white.withValues(alpha: 0.24),
                size: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Tab 3: History ────────────────────────────────────────────────────────
  Widget _buildHistoryTab() {
    final sent = _upiService.getRecentPayments(limit: 30);
    if (sent.isEmpty && _receivedPayments.isEmpty) {
      return _buildEmptyState(
        Icons.receipt_long_rounded,
        'No Transaction History',
        'Your sent and received payments will appear here.',
      );
    }

    // Merge and sort by date
    final allItems = <_HistoryItem>[];
    for (final p in sent) {
      allItems.add(
        _HistoryItem(
          title: 'Sent to ${p.recipientName}',
          subtitle: p.recipientUpiId,
          amount: -p.amount,
          date: p.timestamp,
          isSent: true,
          status: p.status.name,
        ),
      );
    }
    for (final r in _receivedPayments) {
      allItems.add(
        _HistoryItem(
          title: 'Received from ${r.fromName}',
          subtitle: r.note ?? '',
          amount: r.amount,
          date: r.receivedAt,
          isSent: false,
          status: 'completed',
        ),
      );
    }
    allItems.sort((a, b) => b.date.compareTo(a.date));

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
      itemCount: allItems.length,
      itemBuilder: (ctx, i) {
        final item = allItems[i];
        final isInc = item.amount > 0;
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.04)),
          ),
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: (isInc ? Colors.greenAccent : _red).withValues(
                  alpha: 0.1,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isInc ? Icons.south_west_rounded : Icons.north_east_rounded,
                color: isInc ? Colors.greenAccent : _red,
                size: 20,
              ),
            ),
            title: Text(
              item.title,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            subtitle: Text(
              DateFormat('MMM dd, yyyy').format(item.date),
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.38),
                fontSize: 11,
              ),
            ),
            trailing: Text(
              /* TODO(i18n) */ '${isInc ? '+' : ''}${_money(item.amount)}',
              style: GoogleFonts.outfit(
                color: isInc ? Colors.greenAccent : _red,
                fontWeight: FontWeight.w900,
                fontSize: 16,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(IconData icon, String title, String sub) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white10, size: 70),
            const SizedBox(height: 20),
            Text(
              title,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 17,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              sub,
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.38),
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Sheets ────────────────────────────────────────────────────────────────
  Widget _buildAddPayeeSheet(
    BuildContext sheetContext,
    void Function(void Function()) setSheetState,
  ) {
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
      ),
      child: GlassmorphicContainer(
        width: double.infinity,
        height: MediaQuery.of(sheetContext).size.height * 0.55,
        borderRadius: 32,
        blur: 30,
        alignment: Alignment.center,
        border: 2,
        linearGradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_bg.withValues(alpha: 0.96), _bg.withValues(alpha: 0.88)],
        ),
        borderGradient: LinearGradient(
          colors: [
            Colors.greenAccent.withValues(alpha: 0.45),
            Colors.transparent,
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 45,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.white12,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  const Icon(
                    Icons.person_add_rounded,
                    color: Colors.greenAccent,
                    size: 26,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    /* TODO(i18n) */ 'Add Payee',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    icon: Icon(
                      Icons.close_rounded,
                      color: Colors.white.withValues(alpha: 0.54),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _field(_nameCtrl, 'Name', Icons.person_rounded),
              const SizedBox(height: 14),
              _field(
                _upiIdCtrl,
                'UPI ID (e.g. name@okaxis)',
                Icons.alternate_email_rounded,
              ),
              const SizedBox(height: 14),
              _field(
                _phoneCtrl,
                'Phone (optional)',
                Icons.phone_rounded,
                type: TextInputType.phone,
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => _saveNewPayee(sheetContext),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.greenAccent,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    /* TODO(i18n) */ 'Save Payee',
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSetupMyUpiSheet(
    BuildContext sheetContext,
    void Function(void Function()) setSheetState,
  ) {
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
      ),
      child: GlassmorphicContainer(
        width: double.infinity,
        height: MediaQuery.of(sheetContext).size.height * 0.48,
        borderRadius: 32,
        blur: 30,
        alignment: Alignment.center,
        border: 2,
        linearGradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_bg.withValues(alpha: 0.96), _bg.withValues(alpha: 0.88)],
        ),
        borderGradient: LinearGradient(
          colors: [_accent.withValues(alpha: 0.45), Colors.transparent],
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 45,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.white12,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  const Icon(Icons.qr_code_2_rounded, color: _accent, size: 26),
                  const SizedBox(width: 12),
                  Text(
                    /* TODO(i18n) */ 'My UPI ID',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    icon: Icon(
                      Icons.close_rounded,
                      color: Colors.white.withValues(alpha: 0.54),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                /* TODO(i18n) */ 'Others can scan your QR to pay you.',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.38),
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 20),
              _field(
                _upiIdCtrl,
                'Your UPI ID (e.g. name@okaxis)',
                Icons.alternate_email_rounded,
              ),
              const SizedBox(height: 14),
              _field(_nameCtrl, 'Your Name', Icons.person_rounded),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    final upi = _upiIdCtrl.text.trim();
                    final name = _nameCtrl.text.trim();
                    if (upi.isEmpty || !upi.contains('@')) {
                      _showSnackBar('Enter a valid UPI ID.');
                      return;
                    }
                    if (name.isEmpty) {
                      _showSnackBar('Enter your name.');
                      return;
                    }
                    _saveMyUpiId(upi, name);
                    Navigator.pop(sheetContext);
                    setState(() {});
                    _showSnackBar('UPI ID saved!');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    /* TODO(i18n) */ 'Save & Generate QR',
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLogReceivedSheet(
    BuildContext sheetContext,
    void Function(void Function()) setSheetState,
  ) {
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
      ),
      child: GlassmorphicContainer(
        width: double.infinity,
        height: MediaQuery.of(sheetContext).size.height * 0.55,
        borderRadius: 32,
        blur: 30,
        alignment: Alignment.center,
        border: 2,
        linearGradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_bg.withValues(alpha: 0.96), _bg.withValues(alpha: 0.88)],
        ),
        borderGradient: LinearGradient(
          colors: [
            Colors.greenAccent.withValues(alpha: 0.45),
            Colors.transparent,
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 45,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.white12,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  const Icon(
                    Icons.south_west_rounded,
                    color: Colors.greenAccent,
                    size: 26,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    /* TODO(i18n) */ 'Log Received',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    icon: Icon(
                      Icons.close_rounded,
                      color: Colors.white.withValues(alpha: 0.54),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                /* TODO(i18n) */ 'Record money someone sent you.',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.38),
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 20),
              _field(
                _recvAmountCtrl,
                'Amount (₹)',
                Icons.payments_rounded,
                type: TextInputType.number,
              ),
              const SizedBox(height: 14),
              _field(
                _recvFromCtrl,
                'From (person / name)',
                Icons.person_rounded,
              ),
              const SizedBox(height: 14),
              _field(_recvNoteCtrl, 'Note (optional)', Icons.notes_rounded),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => _saveReceivedPayment(sheetContext),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.greenAccent,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    /* TODO(i18n) */ 'Save Received Payment',
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaySheet(
    BuildContext sheetContext,
    void Function(void Function()) setSheetState,
    String upiId,
    String name,
  ) {
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
      ),
      child: GlassmorphicContainer(
        width: double.infinity,
        height: MediaQuery.of(sheetContext).size.height * 0.5,
        borderRadius: 32,
        blur: 30,
        alignment: Alignment.center,
        border: 2,
        linearGradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_bg.withValues(alpha: 0.96), _bg.withValues(alpha: 0.88)],
        ),
        borderGradient: LinearGradient(
          colors: [
            Colors.greenAccent.withValues(alpha: 0.45),
            Colors.transparent,
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 45,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.white12,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.greenAccent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(
                      child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : '?',
                        style: GoogleFonts.outfit(
                          color: Colors.greenAccent,
                          fontWeight: FontWeight.w900,
                          fontSize: 20,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name.isNotEmpty ? name : 'Unknown',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          upiId,
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.38),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _field(
                _payAmountCtrl,
                'Amount (₹)',
                Icons.payments_rounded,
                type: TextInputType.number,
              ),
              const SizedBox(height: 14),
              _field(_payNoteCtrl, 'Note (optional)', Icons.notes_rounded),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => _processPayment(sheetContext, upiId, name),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.greenAccent,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    elevation: 0,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.send_rounded, size: 20),
                      const SizedBox(width: 10),
                      Text(
                        /* TODO(i18n) */ 'Pay ₹${_payAmountCtrl.text.isEmpty ? '0' : _payAmountCtrl.text}',
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController ctrl,
    String hint,
    IconData icon, {
    TextInputType type = TextInputType.text,
  }) {
    return TextField(
      controller: ctrl,
      keyboardType: type,
      onChanged: (_) => setState(() {}),
      style: GoogleFonts.outfit(
        color: Colors.white,
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.outfit(
          color: Colors.white.withValues(alpha: 0.24),
          fontWeight: FontWeight.w400,
        ),
        prefixIcon: Icon(
          icon,
          color: Colors.greenAccent.withValues(alpha: 0.5),
          size: 20,
        ),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.05),
        contentPadding: const EdgeInsets.symmetric(
          vertical: 18,
          horizontal: 20,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(
            color: Colors.greenAccent.withValues(alpha: 0.3),
          ),
        ),
      ),
    );
  }
}

// ── Models ──────────────────────────────────────────────────────────────────
class SavedPayee {
  final String id;
  final String name;
  final String upiId;
  final String? phone;
  final DateTime createdAt;

  SavedPayee({
    required this.id,
    required this.name,
    required this.upiId,
    this.phone,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'upiId': upiId,
    'phone': phone,
    'createdAt': createdAt.toIso8601String(),
  };

  factory SavedPayee.fromJson(Map<String, dynamic> json) => SavedPayee(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    upiId: json['upiId']?.toString() ?? '',
    phone: json['phone']?.toString(),
    createdAt: json['createdAt'] != null
        ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
        : DateTime.now(),
  );
}

class ReceivedPayment {
  final String id;
  final String fromName;
  final double amount;
  final String? note;
  final DateTime receivedAt;

  ReceivedPayment({
    required this.id,
    required this.fromName,
    required this.amount,
    this.note,
    required this.receivedAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'fromName': fromName,
    'amount': amount,
    'note': note,
    'receivedAt': receivedAt.toIso8601String(),
  };

  factory ReceivedPayment.fromJson(Map<String, dynamic> json) =>
      ReceivedPayment(
        id: json['id']?.toString() ?? '',
        fromName: json['fromName']?.toString() ?? '',
        amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
        note: json['note']?.toString(),
        receivedAt: json['receivedAt'] != null
            ? DateTime.tryParse(json['receivedAt'].toString()) ?? DateTime.now()
            : DateTime.now(),
      );
}

class _HistoryItem {
  final String title;
  final String subtitle;
  final double amount;
  final DateTime date;
  final bool isSent;
  final String status;

  _HistoryItem({
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.date,
    required this.isSent,
    required this.status,
  });
}
