import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/smart_features/expense_analyzer_service.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'launcher_widget_spacing.dart';

class ExpenseTrackerWidget extends StatefulWidget {
  const ExpenseTrackerWidget({super.key});

  @override
  State<ExpenseTrackerWidget> createState() => _ExpenseTrackerWidgetState();
}

class _ExpenseTrackerWidgetState extends State<ExpenseTrackerWidget> {
  final ExpenseAnalyzerService _service = ExpenseAnalyzerService.instance;
  ExpenseSummary? _summary;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final summary = await _service.getSummary();
      if (mounted) {
        setState(() {
          _summary = summary;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      accentColor: GlassAccents.amber,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const _ExpenseTrackerFullPage()),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: LauncherWidgetSpacing.cardPaddingHorizontal,
          vertical: LauncherWidgetSpacing.cardPaddingVertical,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              children: [
                const GlassCardHeader(
                  title: 'EXPENSES',
                  icon: Icons.account_balance_wallet_rounded,
                  accentColor: Colors.amber,
                ),
                const Spacer(),
                if (!_loading)
                  GestureDetector(
                    onTap: _showQuickAdd,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: LauncherWidgetSpacing.small,
                        vertical: LauncherWidgetSpacing.tiny - 1,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(
                            LauncherWidgetSpacing.radiusXLarge),
                      ),
                      child: Text(
                        '+ Add',
                        style: GoogleFonts.outfit(
                          color: Colors.amber,
                          fontSize: LauncherWidgetSpacing.fontSmall,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: LauncherWidgetSpacing.headerSpacing),

            if (_loading)
              const SizedBox(
                height: 40,
                child: Center(
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white38),
                  ),
                ),
              )
            else ...[
              // Total + period
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '\$${_summary?.total.toStringAsFixed(0) ?? '0'}',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: LauncherWidgetSpacing.fontLarge + 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: LauncherWidgetSpacing.small - 2),
                  Padding(
                    padding: const EdgeInsets.only(
                        bottom: LauncherWidgetSpacing.tiny),
                    child: Text(
                      _summary?.period ?? '',
                      style: GoogleFonts.outfit(
                        color: Colors.white38,
                        fontSize: LauncherWidgetSpacing.fontMedium,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (_summary != null &&
                      _summary!.byCategory.isNotEmpty)
                    ..._summary!.byCategory.entries.take(3).map(
                          (e) => Padding(
                            padding: const EdgeInsets.only(
                                left: LauncherWidgetSpacing.tiny),
                            child: Tooltip(
                              message:
                                  '${e.key}: \$${e.value.toStringAsFixed(0)}',
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal:
                                      LauncherWidgetSpacing.small - 2,
                                  vertical: LauncherWidgetSpacing.tiny / 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.06),
                                  borderRadius: BorderRadius.circular(
                                      LauncherWidgetSpacing.radiusSmall),
                                ),
                                child: Text(
                                  '${_service.getCategoryIcon(e.key)} \$${e.value.toStringAsFixed(0)}',
                                  style: GoogleFonts.outfit(
                                    color: Colors.white54,
                                    fontSize:
                                        LauncherWidgetSpacing.fontTiny,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                ],
              ),

              // Recent expense rows
              if (_summary != null && _summary!.recent.isNotEmpty) ...[
                const SizedBox(height: LauncherWidgetSpacing.small),
                ..._summary!.recent.take(3).map(
                      (e) => Padding(
                        padding: const EdgeInsets.only(
                            bottom: LauncherWidgetSpacing.tiny),
                        child: Row(
                          children: [
                            Text(
                              _service.getCategoryIcon(e.category),
                              style: const TextStyle(
                                  fontSize: LauncherWidgetSpacing.fontBody),
                            ),
                            const SizedBox(
                                width: LauncherWidgetSpacing.small - 2),
                            Expanded(
                              child: Text(
                                e.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.outfit(
                                  color: Colors.white70,
                                  fontSize: LauncherWidgetSpacing.fontMedium,
                                ),
                              ),
                            ),
                            Text(
                              '\$${e.amount.toStringAsFixed(0)}',
                              style: GoogleFonts.outfit(
                                color: Colors.white,
                                fontSize: LauncherWidgetSpacing.fontBody,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  void _showQuickAdd() {
    final nameCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    String selectedCategory = 'Other';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Color(0xFF0A0B14),
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Quick Add Expense',
                  style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: _inputDec('Name', 'e.g. Lunch'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  style: const TextStyle(color: Colors.white),
                  keyboardType: TextInputType.number,
                  decoration: _inputDec('Amount', '0.00'),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: ExpenseAnalyzerService.categories.map((cat) {
                    final sel = cat == selectedCategory;
                    return GestureDetector(
                      onTap: () =>
                          setSheetState(() => selectedCategory = cat),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: sel
                              ? Colors.amber.withValues(alpha: 0.25)
                              : Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(12),
                          border: sel
                              ? Border.all(color: Colors.amber, width: 1)
                              : null,
                        ),
                        child: Text(
                          '${_service.getCategoryIcon(cat)} $cat',
                          style: GoogleFonts.outfit(
                            color: sel ? Colors.amber : Colors.white54,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      final name = nameCtrl.text.trim();
                      final amount =
                          double.tryParse(amountCtrl.text.trim());
                      if (name.isEmpty || amount == null || amount <= 0) {
                        return;
                      }
                      await _service.addExpense(ExpenseItem(
                        id: DateTime.now()
                            .millisecondsSinceEpoch
                            .toString(),
                        title: name,
                        amount: amount,
                        category: selectedCategory,
                        date: DateTime.now(),
                      ));
                      if (ctx.mounted) Navigator.of(ctx).pop();
                      if (mounted) _load();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amber,
                      foregroundColor: Colors.black,
                      padding:
                          const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(
                      'Save Expense',
                      style: GoogleFonts.outfit(
                          fontWeight: FontWeight.w600, fontSize: 15),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDec(String label, String hint) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white38),
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white24),
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.05),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.amber, width: 1),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Full-page expense tracker (unchanged from original, same functionality)
// ─────────────────────────────────────────────────────────────────────────────

class _ExpenseTrackerFullPage extends StatefulWidget {
  const _ExpenseTrackerFullPage();

  @override
  State<_ExpenseTrackerFullPage> createState() =>
      _ExpenseTrackerFullPageState();
}

class _ExpenseTrackerFullPageState extends State<_ExpenseTrackerFullPage> {
  final ExpenseAnalyzerService _service = ExpenseAnalyzerService.instance;
  List<ExpenseItem> _expenses = [];
  ExpenseSummary? _summary;
  bool _loading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final expenses = await _service.getExpenses();
      final summary = await _service.getSummary();
      if (mounted) {
        setState(() {
          _expenses = expenses;
          _summary = summary;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0B14),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0B14),
        title: Text('Expense Tracker',
            style: GoogleFonts.outfit(
                color: Colors.white, fontWeight: FontWeight.w600)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.amber))
          : Column(
              children: [
                if (_summary != null) _buildSummaryCard(),
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8),
                  child: TextField(
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Search expenses...',
                      hintStyle: const TextStyle(color: Colors.white24),
                      prefixIcon: const Icon(Icons.search,
                          color: Colors.white38),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.05),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onChanged: (v) =>
                        setState(() => _searchQuery = v.toLowerCase()),
                  ),
                ),
                Expanded(child: _buildList()),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.amber,
        foregroundColor: Colors.black,
        onPressed: () => _showAddExpense(context),
        icon: const Icon(Icons.add),
        label: Text('Add Expense',
            style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
      ),
    );
  }

  Widget _buildSummaryCard() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A1B2E), Color(0xFF2D1B2E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Total Spent',
                  style: GoogleFonts.outfit(
                      color: Colors.white54, fontSize: 13)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _summary!.period,
                  style: GoogleFonts.outfit(
                      color: Colors.amber,
                      fontSize: 11,
                      fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '\$${_summary!.total.toStringAsFixed(0)}',
            style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 36,
                fontWeight: FontWeight.w700),
          ),
          if (_summary!.byCategory.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Divider(color: Colors.white12),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _summary!.byCategory.entries.map((e) {
                final pct = _summary!.total > 0
                    ? (e.value / _summary!.total * 100).toStringAsFixed(0)
                    : '0';
                return Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${_service.getCategoryIcon(e.key)} ${e.key} \$${e.value.toStringAsFixed(0)} ($pct%)',
                    style: GoogleFonts.outfit(
                        color: Colors.white70, fontSize: 10),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildList() {
    final list = _searchQuery.isEmpty
        ? _expenses
        : _expenses
            .where((e) =>
                e.title.toLowerCase().contains(_searchQuery) ||
                e.category.toLowerCase().contains(_searchQuery))
            .toList();
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.account_balance_wallet_rounded,
                size: 48, color: Colors.white24),
            const SizedBox(height: 12),
            Text('No expenses yet',
                style: GoogleFonts.outfit(
                    color: Colors.white38, fontSize: 16)),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: list.length,
      itemBuilder: (_, i) {
        final e = list[i];
        return Dismissible(
          key: Key(e.id),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.delete_outline, color: Colors.red),
          ),
          onDismissed: (_) async {
            await _service.deleteExpense(e.id);
            _load();
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Text(
                      _service.getCategoryIcon(e.category),
                      style: const TextStyle(fontSize: 18),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w500)),
                      const SizedBox(height: 2),
                      Text(
                        '${e.merchant ?? e.category} · ${_formatDate(e.date)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                            color: Colors.white38, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                Text(
                  '\$${e.amount.toStringAsFixed(0)}',
                  style: GoogleFonts.outfit(
                      color: Colors.amber,
                      fontSize: 16,
                      fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatDate(DateTime d) => '${d.month}/${d.day}';

  void _showAddExpense(BuildContext context) {
    final nameCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    String selectedCategory = 'Other';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Color(0xFF0A0B14),
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Add Expense',
                  style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: _inputDec2('Name', 'e.g. Lunch'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  style: const TextStyle(color: Colors.white),
                  keyboardType: TextInputType.number,
                  decoration: _inputDec2('Amount', '0.00'),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: ExpenseAnalyzerService.categories.map((cat) {
                    final sel = cat == selectedCategory;
                    return GestureDetector(
                      onTap: () =>
                          setSheetState(() => selectedCategory = cat),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: sel
                              ? Colors.amber.withValues(alpha: 0.25)
                              : Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(12),
                          border: sel
                              ? Border.all(color: Colors.amber, width: 1)
                              : null,
                        ),
                        child: Text(
                          '${_service.getCategoryIcon(cat)} $cat',
                          style: GoogleFonts.outfit(
                            color: sel ? Colors.amber : Colors.white54,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      final name = nameCtrl.text.trim();
                      final amount =
                          double.tryParse(amountCtrl.text.trim());
                      if (name.isEmpty || amount == null || amount <= 0) {
                        return;
                      }
                      await _service.addExpense(ExpenseItem(
                        id: DateTime.now()
                            .millisecondsSinceEpoch
                            .toString(),
                        title: name,
                        amount: amount,
                        category: selectedCategory,
                        date: DateTime.now(),
                      ));
                      if (ctx.mounted) Navigator.of(ctx).pop();
                      if (mounted) _load();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amber,
                      foregroundColor: Colors.black,
                      padding:
                          const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(
                      'Save Expense',
                      style: GoogleFonts.outfit(
                          fontWeight: FontWeight.w600, fontSize: 15),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDec2(String label, String hint) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white38),
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white24),
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.05),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.amber, width: 1),
      ),
    );
  }
}
