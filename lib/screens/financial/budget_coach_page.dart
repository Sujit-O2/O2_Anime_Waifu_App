import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/widgets/ai_disclaimer_banner.dart';
import 'package:anime_waifu/services/financial/budget_coach_service.dart';
import 'package:anime_waifu/services/financial/bank_sms_service.dart';
import 'package:anime_waifu/services/financial/statement_import_service.dart';
import 'package:anime_waifu/services/financial/salt_edge_service.dart';
import 'package:anime_waifu/core/router/app_router.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:glassmorphism/glassmorphism.dart';
import 'package:intl/intl.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class BudgetCoachPage extends StatefulWidget {
  const BudgetCoachPage({super.key});

  @override
  State<BudgetCoachPage> createState() => _BudgetCoachPageState();
}

class _BudgetCoachPageState extends State<BudgetCoachPage>
    with SingleTickerProviderStateMixin {
  final BudgetCoachService _service = BudgetCoachService.instance;
  late TabController _tabs;
  bool _loading = true;

  // Controllers for Goals Tab
  final _goalNameCtrl = TextEditingController();
  final _goalAmountCtrl = TextEditingController();

  // Controllers for manual transaction entry
  final _manualDescCtrl = TextEditingController();
  final _manualAmountCtrl = TextEditingController();
  final _manualMethodCtrl = TextEditingController();
  final _manualNotesCtrl = TextEditingController();
  TransactionType _manualType = TransactionType.expense;
  String? _manualCategory;

  // Controllers for UPI payment

  // Design Tokens
  static const _bg = Color(0xFF07080F);
  static const _green = Color(0xFF00FF9D);
  static const _red = Color(0xFFFF4B4B);
  static const _accent = Color(0xFFB388FF);

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _goalNameCtrl.dispose();
    _goalAmountCtrl.dispose();
    _manualDescCtrl.dispose();
    _manualAmountCtrl.dispose();
    _manualMethodCtrl.dispose();
    _manualNotesCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await _service.initialize();
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _syncSms({bool isFullScan = false}) async {
    HapticGate.run(HapticFeedback.mediumImpact);
    setState(() => _loading = true);
    List<Transaction> detected;
    try {
      detected = await BankSmsService.instance.syncTransactions(
        limit: isFullScan ? 2000 : 100,
      );
    } catch (e, st) {
      if (mounted) setState(() => _loading = false);
      AppLogger.error('BudgetCoachPage._syncSms', '', e, st);
      _showSnackBar('Failed to sync SMS.');
      return;
    }
    if (!mounted) return;
    setState(() => _loading = false);
    if (detected.isEmpty) {
      _showSnackBar('No bank transactions found in SMS.');
      return;
    }
    _showSyncSheet(detected, isFullScan);
  }

  Future<void> _importStatement() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    setState(() => _loading = true);
    List<Transaction> detected;
    try {
      detected = await StatementImportService.instance.importStatement();
    } catch (e, st) {
      if (mounted) setState(() => _loading = false);
      AppLogger.error('BudgetCoachPage._importStatement', '', e, st);
      _showSnackBar('Failed to import statement.');
      return;
    }
    if (!mounted) return;
    setState(() => _loading = false);
    if (detected.isEmpty) {
      _showSnackBar('No transactions found in file.');
      return;
    }
    _showSyncSheet(detected, true);
  }

  Future<void> _showManualTransactionSheet() async {
    HapticGate.run(HapticFeedback.lightImpact);
    _manualType = TransactionType.expense;
    _manualCategory = _categoryNames.first;
    _manualDescCtrl.clear();
    _manualAmountCtrl.clear();
    _manualMethodCtrl.clear();
    _manualNotesCtrl.clear();

    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, sheetSetState) =>
            _buildManualTransactionSheet(ctx, sheetSetState),
      ),
    );
  }

  Future<void> _createManualTransaction(BuildContext sheetContext) async {
    final amount = double.tryParse(_manualAmountCtrl.text.trim());
    final category = _manualCategory ?? _categoryNames.first;
    if (amount == null || amount <= 0) {
      _showSnackBar('Enter a valid amount.');
      return;
    }

    final where = _manualDescCtrl.text.trim();
    final method = _manualMethodCtrl.text.trim();
    final reason = _manualNotesCtrl.text.trim();
    final description = where.isEmpty ? category : where;
    final notes = [
      if (method.isNotEmpty) 'How: $method',
      if (reason.isNotEmpty) 'Reason: $reason',
    ].join(' • ');

    await _service.addTransaction(
      description: description,
      amount: amount,
      category: category,
      date: DateTime.now(),
      type: _manualType,
      notes: notes.isEmpty ? null : notes,
    );

    if (!context.mounted) return;
    Navigator.pop(sheetContext);
    setState(() {});
    _showSnackBar(
      _manualType == TransactionType.income
          ? 'Credit added to budget.'
          : 'Debit added to budget.',
    );
  }

  Future<void> _importDetectedTransaction(Transaction tx) async {
    final imported = await _service.importTransactions([tx]);
    if (!mounted) return;
    setState(() {});
    HapticGate.run(HapticFeedback.lightImpact);
    _showSnackBar(
      imported == 0
          ? 'Already imported ${tx.description}'
          : 'Imported ${tx.description}',
    );
  }

  Future<void> _importAllDetectedTransactions(
    BuildContext sheetContext,
    List<Transaction> transactions,
  ) async {
    final imported = await _service.importTransactions(transactions);
    if (!context.mounted) return;
    Navigator.pop(sheetContext);
    setState(() {});
    _showSnackBar(
      imported == 0
          ? 'No new transactions to import.'
          : 'Imported $imported transactions.',
    );
  }

  List<String> get _categoryNames {
    final names = _service.getCategories().map((c) => c.name).toList();
    return names.isEmpty ? ['Other'] : names;
  }

  String _money(num amount) => NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  ).format(amount);

  Future<void> _linkBankAccount() async {
    HapticGate.run(HapticFeedback.heavyImpact);
    final customerId = await SaltEdgeService.instance.createCustomer(
      'user@animewaifu.app',
    );

    if (customerId != null) {
      final connectUrl = await SaltEdgeService.instance.createConnectSession(
        customerId,
      );
      if (connectUrl != null) {
        _showSnackBar('Opening secure bank portal...');
      } else {
        _showSnackBar('Failed to start bank linking session.');
      }
    } else {
      _showSnackBar('Salt Edge API keys are missing or invalid.');
    }
  }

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

  void _showSyncSheet(List<Transaction> transactions, bool isFullScan) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _buildSmsSyncSheet(ctx, transactions, isFullScan),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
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
          /* TODO(i18n) */ 'Budget Coach',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 22,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.favorite_rounded, color: _red),
            onPressed: () => _showSnackBar('Saved to Favorites!'),
          ),
          const SizedBox(width: 8),
        ],
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: _accent,
          indicatorSize: TabBarIndicatorSize.label,
          labelColor: _accent,
          unselectedLabelColor: Colors.white.withValues(alpha: 0.38),
          labelStyle: GoogleFonts.outfit(
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
          tabs: const [
            Tab(text: 'Analysis'),
            Tab(text: 'Activity'),
            Tab(text: 'Goals'),
          ],
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0.7, -0.6),
            radius: 1.2,
            colors: [_accent.withValues(alpha: 0.15), Colors.transparent],
          ),
        ),
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: _accent))
            : TabBarView(
                controller: _tabs,
                children: [
                  _buildAnalysisTab(),
                  _buildActivityTab(),
                  _buildGoalsTab(),
                ],
              ),
      ),
    );
  }

  // ── Tab 1: Analysis ────────────────────────────────────────────────────────
  Widget _buildAnalysisTab() {
    final income = _service.getTotalIncome();
    final expenses = _service.getTotalExpenses();
    final savings = income - expenses;
    final spending = _service.getSpendingByCategory();
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 140, 20, 40),
      children: [
        const AiDisclaimerBanner(
          kind: AiDisclaimerKind.financial,
          margin: EdgeInsets.only(bottom: 16),
        ),
        _buildMainCard(income, expenses, savings),
        const SizedBox(height: 32),
        _buildQuickActions(),
        const SizedBox(height: 32),
        _buildChartSection(spending, expenses, tokens),
        const SizedBox(height: 32),
        _buildRecommendations(),
      ],
    );
  }

  Widget _buildMainCard(double inc, double exp, double sav) {
    return GlassmorphicContainer(
      width: double.infinity,
      height: 200,
      borderRadius: 24,
      blur: 20,
      alignment: Alignment.center,
      border: 1.5,
      linearGradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: 0.1),
          Colors.white.withValues(alpha: 0.05),
        ],
      ),
      borderGradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          _accent.withValues(alpha: 0.5),
          _accent.withValues(alpha: 0.1),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      /* TODO(i18n) */ 'TOTAL SAVINGS',
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.54),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _money(sav),
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 36,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: _green.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _green.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.auto_graph_rounded,
                        color: _green,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        /* TODO(i18n) */ 'HEALTHY',
                        style: GoogleFonts.outfit(
                          color: _green,
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Spacer(),
            Row(
              children: [
                _miniStat(
                  'Monthly Income',
                  inc,
                  _green,
                  Icons.arrow_upward_rounded,
                ),
                const Spacer(),
                Container(width: 1, height: 35, color: Colors.white10),
                const Spacer(),
                _miniStat(
                  'Monthly Spending',
                  exp,
                  _red,
                  Icons.arrow_downward_rounded,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniStat(String label, double val, Color color, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 14),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.38),
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              _money(val),
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildChartSection(
    Map<String, double> spending,
    double totalExp,
    AppDesignTokens tokens,
  ) {
    if (spending.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          /* TODO(i18n) */ 'Spending Breakdown',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 20),
        GlassmorphicContainer(
          width: double.infinity,
          height: 260,
          borderRadius: 24,
          blur: 15,
          alignment: Alignment.center,
          border: 1,
          linearGradient: LinearGradient(
            colors: [
              Colors.white.withValues(alpha: 0.05),
              Colors.white.withValues(alpha: 0.02),
            ],
          ),
          borderGradient: LinearGradient(
            colors: [Colors.white.withValues(alpha: 0.24), Colors.transparent],
          ),
          child: Row(
            children: [
              Expanded(
                flex: 4,
                child: PieChart(
                  PieChartData(
                    sectionsSpace: 4,
                    centerSpaceRadius: 45,
                    sections: spending.entries.map((e) {
                      return PieChartSectionData(
                        color: _getCatColor(e.key, tokens),
                        value: e.value,
                        title: '',
                        radius: 50,
                      );
                    }).toList(),
                  ),
                ),
              ),
              Expanded(
                flex: 5,
                child: Padding(
                  padding: const EdgeInsets.only(right: 20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: spending.entries.take(4).map((e) {
                      final pct = totalExp > 0
                          ? (e.value / totalExp * 100).toInt()
                          : 0;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: _getCatColor(e.key, tokens),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                e.key,
                                style: GoogleFonts.outfit(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            Text(
                              /* TODO(i18n) */ '$pct%',
                              style: GoogleFonts.outfit(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          /* TODO(i18n) */ 'Quick Tools',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            _actionBtn(
              'Quick Pay',
              Icons.payment_rounded,
              Colors.greenAccent,
              () => Navigator.pushNamed(context, AppRouter.quickPay),
            ),
            const SizedBox(width: 12),
            _actionBtn(
              'Manual Add',
              Icons.playlist_add_rounded,
              _green,
              _showManualTransactionSheet,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _actionBtn(
              'Sync SMS',
              Icons.sync_rounded,
              _accent,
              () => _syncSms(),
            ),
            const SizedBox(width: 12),
            _actionBtn(
              'Full Scan',
              Icons.history_rounded,
              Colors.amberAccent,
              () => _syncSms(isFullScan: true),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _actionBtn(
              'Import File',
              Icons.file_present_rounded,
              _green,
              _importStatement,
            ),
            const SizedBox(width: 12),
            _actionBtn(
              'Link Bank',
              Icons.account_balance_rounded,
              Colors.white,
              _linkBankAccount,
            ),
          ],
        ),
      ],
    );
  }

  Widget _actionBtn(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.15)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 10),
              Text(
                label,
                style: GoogleFonts.outfit(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Tab 2: Activity ────────────────────────────────────────────────────────
  Widget _buildActivityTab() {
    final recent = _service.getRecentTransactions(limit: 50);
    if (recent.isEmpty) {
      return _buildEmptyState(
        Icons.receipt_long_rounded,
        'No Transactions Found',
        'Add a debit or credit, scan SMS, or import a statement file.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 140, 20, 40),
      itemCount: recent.length,
      itemBuilder: (ctx, i) {
        final tx = recent[i];
        final isInc = tx.type == TransactionType.income;
        final dateStr = DateFormat('MMM dd, yyyy').format(tx.date);

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Material(
              color: Colors.transparent,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                leading: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: (isInc ? _green : _red).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(
                    isInc
                        ? Icons.add_circle_outline_rounded
                        : Icons.remove_circle_outline_rounded,
                    color: isInc ? _green : _red,
                    size: 24,
                  ),
                ),
                title: Text(
                  tx.description,
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    /* TODO(i18n) */ '$dateStr • ${tx.category}',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.38),
                      fontSize: 12,
                    ),
                  ),
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      /* TODO(i18n) */ '${isInc ? "+" : "-"}${_money(tx.amount)}',
                      style: GoogleFonts.outfit(
                        color: isInc ? _green : _red,
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                      ),
                    ),
                    if (tx.notes?.isNotEmpty ?? false)
                      Icon(
                        Icons.notes_rounded,
                        color: Colors.white.withValues(alpha: 0.24),
                        size: 12,
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // ── Tab 3: Goals ──────────────────────────────────────────────────────────
  Widget _buildGoalsTab() {
    final goals = _service.getGoals();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 140, 20, 40),
      children: [
        Row(
          children: [
            Text(
              /* TODO(i18n) */ 'Savings Goals',
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _accent.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.auto_fix_high_rounded,
                color: _accent,
                size: 16,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        if (goals.isEmpty)
          _buildEmptyState(
            Icons.flag_rounded,
            'Reach New Heights',
            'Set a goal to start saving for your future dreams.',
          )
        else
          ...goals.map((g) => _buildGoalCard(g)),
        const SizedBox(height: 32),
        _buildAddGoalCard(),
      ],
    );
  }

  Widget _buildGoalCard(SavingsGoal g) {
    final pct = (g.currentAmount / g.targetAmount).clamp(0.0, 1.0);
    return GlassmorphicContainer(
      width: double.infinity,
      height: 140,
      borderRadius: 24,
      blur: 15,
      margin: const EdgeInsets.only(bottom: 20),
      alignment: Alignment.center,
      border: 1,
      linearGradient: LinearGradient(
        colors: [
          Colors.white.withValues(alpha: 0.08),
          Colors.white.withValues(alpha: 0.03),
        ],
      ),
      borderGradient: LinearGradient(
        colors: [Colors.cyanAccent.withValues(alpha: 0.3), Colors.transparent],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.cyanAccent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.rocket_launch_rounded,
                    color: Colors.cyanAccent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        g.name,
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        /* TODO(i18n) */ '${_money(g.currentAmount)} of ${_money(g.targetAmount)} saved',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.38),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  /* TODO(i18n) */ '${(pct * 100).toInt()}%',
                  style: GoogleFonts.outfit(
                    color: Colors.cyanAccent,
                    fontWeight: FontWeight.w900,
                    fontSize: 20,
                  ),
                ),
              ],
            ),
            const Spacer(),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: LinearProgressIndicator(
                value: pct,
                backgroundColor: Colors.white.withValues(alpha: 0.05),
                valueColor: const AlwaysStoppedAnimation(Colors.cyanAccent),
                minHeight: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddGoalCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _accent.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _accent.withValues(alpha: 0.2), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            /* TODO(i18n) */ 'New Mission',
            style: GoogleFonts.outfit(
              color: _accent,
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 20),
          _field(
            _goalNameCtrl,
            'Goal Name (e.g. New Gaming PC)',
            Icons.edit_rounded,
          ),
          const SizedBox(height: 14),
          _field(
            _goalAmountCtrl,
            'Target Amount (₹)',
            Icons.savings_rounded,
            type: TextInputType.number,
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _createGoal,
              style: ElevatedButton.styleFrom(
                backgroundColor: _accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                elevation: 0,
              ),
              child: Text(
                /* TODO(i18n) */ 'Initialize Goal',
                style: GoogleFonts.outfit(
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  letterSpacing: 1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  Widget _buildEmptyState(IconData icon, String title, String sub) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white10, size: 80),
            const SizedBox(height: 24),
            Text(
              title,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              sub,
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

  Widget _field(
    TextEditingController ctrl,
    String hint,
    IconData icon, {
    TextInputType type = TextInputType.text,
  }) {
    return TextField(
      controller: ctrl,
      keyboardType: type,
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
        prefixIcon: Icon(icon, color: _accent.withValues(alpha: 0.5), size: 20),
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
          borderSide: BorderSide(color: _accent.withValues(alpha: 0.3)),
        ),
      ),
    );
  }

  Widget _buildRecommendations() {
    return GlassmorphicContainer(
      width: double.infinity,
      height: 120,
      borderRadius: 24,
      blur: 10,
      alignment: Alignment.center,
      border: 1,
      linearGradient: LinearGradient(
        colors: [_accent.withValues(alpha: 0.1), Colors.transparent],
      ),
      borderGradient: LinearGradient(
        colors: [_accent.withValues(alpha: 0.3), Colors.transparent],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            const Icon(
              Icons.auto_awesome_rounded,
              color: Colors.amberAccent,
              size: 28,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    /* TODO(i18n) */ 'AI SMART INSIGHT',
                    style: GoogleFonts.outfit(
                      color: Colors.amberAccent,
                      fontWeight: FontWeight.w900,
                      fontSize: 11,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    /* TODO(i18n) */ 'You are saving more than 60% of users this week! Keep it up, Darling~ 💕',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getCatColor(String cat, AppDesignTokens tokens) {
    switch (cat.toLowerCase()) {
      case 'shopping':
        return tokens.glowColor;
      case 'food':
        return Colors.orangeAccent;
      case 'transport':
        return Colors.blueAccent;
      case 'bills':
        return Colors.purpleAccent;
      default:
        return _accent;
    }
  }

  Widget _buildManualTransactionSheet(
    BuildContext sheetContext,
    void Function(void Function()) sheetSetState,
  ) {
    final isIncome = _manualType == TransactionType.income;
    final color = isIncome ? _green : _red;
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
      ),
      child: GlassmorphicContainer(
        width: double.infinity,
        height: MediaQuery.of(sheetContext).size.height * 0.68,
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
          colors: [color.withValues(alpha: 0.45), Colors.transparent],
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
                  Icon(Icons.playlist_add_rounded, color: color, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      /* TODO(i18n) */ 'Manual Add',
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    icon: Icon(
                      Icons.close_rounded,
                      color: Colors.white.withValues(alpha: 0.54),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  _typeChip(
                    sheetSetState,
                    TransactionType.expense,
                    'Debit / Spent',
                    Icons.remove_circle_outline_rounded,
                  ),
                  const SizedBox(width: 10),
                  _typeChip(
                    sheetSetState,
                    TransactionType.income,
                    'Credit / Got',
                    Icons.add_circle_outline_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _field(
                _manualAmountCtrl,
                'Amount (₹)',
                Icons.payments_rounded,
                type: TextInputType.number,
              ),
              const SizedBox(height: 14),
              _field(
                _manualDescCtrl,
                isIncome ? 'From where / source' : 'Where spent / merchant',
                Icons.place_rounded,
              ),
              const SizedBox(height: 14),
              _field(
                _manualMethodCtrl,
                isIncome
                    ? 'How received (UPI, bank, cash)'
                    : 'How paid (UPI, card, cash)',
                Icons.account_balance_wallet_rounded,
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: _manualCategory,
                dropdownColor: _bg,
                iconEnabledColor: color,
                decoration: InputDecoration(
                  prefixIcon: Icon(
                    Icons.category_rounded,
                    color: color.withValues(alpha: 0.55),
                    size: 20,
                  ),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.05),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(color: color.withValues(alpha: 0.3)),
                  ),
                ),
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
                items: _categoryNames
                    .map(
                      (name) =>
                          DropdownMenuItem(value: name, child: Text(name)),
                    )
                    .toList(),
                onChanged: (value) =>
                    sheetSetState(() => _manualCategory = value),
              ),
              const SizedBox(height: 14),
              _field(_manualNotesCtrl, 'Reason / notes', Icons.notes_rounded),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => _createManualTransaction(sheetContext),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: color,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    isIncome ? 'Add Credit' : 'Add Debit',
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      letterSpacing: 1,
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

  Widget _typeChip(
    void Function(void Function()) sheetSetState,
    TransactionType type,
    String label,
    IconData icon,
  ) {
    final selected = _manualType == type;
    final color = type == TransactionType.income ? _green : _red;
    return Expanded(
      child: GestureDetector(
        onTap: () => sheetSetState(() => _manualType = type),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          decoration: BoxDecoration(
            color: selected
                ? color.withValues(alpha: 0.15)
                : Colors.white.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? color : Colors.white.withValues(alpha: 0.08),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: selected ? color : Colors.white.withValues(alpha: 0.38),
                size: 18,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    color: selected
                        ? color
                        : Colors.white.withValues(alpha: 0.38),
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSmsSyncSheet(
    BuildContext sheetContext,
    List<Transaction> transactions,
    bool isFullScan,
  ) {
    return GlassmorphicContainer(
      width: double.infinity,
      height: MediaQuery.of(sheetContext).size.height * 0.85,
      borderRadius: 32,
      blur: 30,
      alignment: Alignment.center,
      border: 2,
      linearGradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [_bg.withValues(alpha: 0.95), _bg.withValues(alpha: 0.85)],
      ),
      borderGradient: LinearGradient(
        colors: [_accent.withValues(alpha: 0.5), Colors.transparent],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Container(
              width: 45,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.white12,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isFullScan ? 'History Recovery' : 'New Transactions',
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      /* TODO(i18n) */ 'We found ${transactions.length} entries for you.',
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.38),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      color: Colors.white.withValues(alpha: 0.54),
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Expanded(
              child: ListView.builder(
                physics: const BouncingScrollPhysics(),
                itemCount: transactions.length,
                itemBuilder: (ctx, i) {
                  final tx = transactions[i];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.03),
                      ),
                    ),
                    child: ListTile(
                      dense: true,
                      title: Text(
                        tx.description,
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        /* TODO(i18n) */ '${DateFormat('MMM dd').format(tx.date)} • ${tx.category}',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.38),
                          fontSize: 11,
                        ),
                      ),
                      trailing: Text(
                        /* TODO(i18n) */ '${tx.type == TransactionType.income ? '+' : '-'}${_money(tx.amount)}',
                        style: GoogleFonts.outfit(
                          color: tx.type == TransactionType.income
                              ? _green
                              : _red,
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                        ),
                      ),
                      onTap: () => _importDetectedTransaction(tx),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () =>
                    _importAllDetectedTransactions(sheetContext, transactions),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _accent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                  elevation: 8,
                  shadowColor: _accent.withValues(alpha: 0.4),
                ),
                child: Text(
                  /* TODO(i18n) */ 'Import All',
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _createGoal() async {
    final amt = double.tryParse(_goalAmountCtrl.text.trim());
    if (amt == null || amt <= 0 || _goalNameCtrl.text.isEmpty) return;
    HapticGate.run(HapticFeedback.mediumImpact);

    try {
      await _service.addGoal(
        name: _goalNameCtrl.text.trim(),
        targetAmount: amt,
      );
    } catch (e) {
      _showSnackBar('Failed to create goal.');
      return;
    }

    _goalNameCtrl.clear();
    _goalAmountCtrl.clear();
    if (!mounted) return;
    setState(() {});
    _showSnackBar('New Mission Initialized! 🚀');
  }
}
