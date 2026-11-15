import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:isolate';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class ExpenseSplitPage extends StatefulWidget {
  const ExpenseSplitPage({super.key});
  @override
  State<ExpenseSplitPage> createState() => _ExpenseSplitPageState();
}

class _ExpenseSplitPageState extends State<ExpenseSplitPage> {
  final _descCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _peopleCtrl = TextEditingController(text: '2');
  List<Map<String, dynamic>> _expenses = [];

  @override
  void initState() {
    super.initState();
    _loadExpenses();
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    _amountCtrl.dispose();
    _peopleCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadExpenses() async {
    final prefs = PrefsCache.instance;
    final raw = prefs.getString('split_expenses') ?? '[]';
    try {
      _expenses = await Isolate.run(() {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          return decoded
              .whereType<Map<dynamic, dynamic>>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
        return <Map<String, dynamic>>[];
      });
    } catch (e, st) {
      AppLogger.error('ExpenseSplitPage._loadExpenses', '', e, st);
    }
    if (mounted) setState(() {});
  }

  Future<void> _saveExpenses() async {
    final prefs = PrefsCache.instance;
    await prefs.setString('split_expenses', jsonEncode(_expenses));
  }

  void _addExpense() {
    if (_descCtrl.text.trim().isEmpty || _amountCtrl.text.trim().isEmpty)
      return;
    HapticGate.run(HapticFeedback.mediumImpact);
    final amount = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    final people = int.tryParse(_peopleCtrl.text.trim()) ?? 2;
    setState(() {
      _expenses.insert(0, {
        'desc': _descCtrl.text.trim(),
        'amount': amount,
        'people': people,
        'perPerson': (amount / people).toStringAsFixed(2),
        'time': DateTime.now().millisecondsSinceEpoch,
      });
    });
    _descCtrl.clear();
    _amountCtrl.clear();
    _saveExpenses();
  }

  void _removeExpense(int idx) {
    setState(() => _expenses.removeAt(idx));
    _saveExpenses();
  }

  double get _total =>
      _expenses.fold(0, (sum, e) => sum + (e['amount'] as double));
  int get _maxPeople => _expenses.isEmpty
      ? 0
      : _expenses
            .map((e) => e['people'] as int)
            .reduce((a, b) => a > b ? a : b);

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final theme = Theme.of(context);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [tokens.panelMuted, tokens.panel, tokens.panelMuted],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildHeader(tokens, theme),
              _buildSummary(tokens, theme),
              _buildInput(tokens, theme),
              Expanded(child: _buildExpenseList(tokens, theme)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(AppDesignTokens tokens, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(
              Icons.arrow_back_ios_new,
              color: tokens.onSurface,
              size: 20,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: theme.colorScheme.primary.withValues(alpha: 0.12),
            ),
            child: Icon(
              Icons.receipt_long,
              color: theme.colorScheme.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            /* TODO(i18n) */ 'Expense Split',
            style: GoogleFonts.outfit(
              color: tokens.onSurface,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: tokens.panelElevated,
            ),
            child: Text(
              /* TODO(i18n) */ '${_expenses.length} items',
              style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary(AppDesignTokens tokens, ThemeData theme) {
    return GlassCard(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      glow: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                /* TODO(i18n) */ '\$${_total.toStringAsFixed(2)}',
                style: GoogleFonts.outfit(
                  color: theme.colorScheme.primary,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                /* TODO(i18n) */ 'Total',
                style: GoogleFonts.outfit(
                  color: tokens.textMuted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
          Container(width: 1, height: 40, color: tokens.outline),
          Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                /* TODO(i18n) */ '$_maxPeople',
                style: GoogleFonts.outfit(
                  color: const Color(0xFF4CAF50),
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                /* TODO(i18n) */ 'People',
                style: GoogleFonts.outfit(
                  color: tokens.textMuted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
          Container(width: 1, height: 40, color: tokens.outline),
          Column(
            children: [
              Text(
                _expenses.isNotEmpty
                    ? '\$${(double.tryParse(_expenses.first['perPerson']) ?? 0).toStringAsFixed(2)}'
                    : '\$0',
                style: GoogleFonts.outfit(
                  color: const Color(0xFFFFEB3B),
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                /* TODO(i18n) */ 'Last Split',
                style: GoogleFonts.outfit(
                  color: tokens.textMuted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInput(AppDesignTokens tokens, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(flex: 3, child: _field('Description', _descCtrl, tokens)),
          const SizedBox(width: 8),
          Expanded(flex: 2, child: _field('Amount', _amountCtrl, tokens)),
          const SizedBox(width: 8),
          Expanded(flex: 1, child: _field('#', _peopleCtrl, tokens)),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _addExpense,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    theme.colorScheme.primary,
                    theme.colorScheme.primary.withValues(alpha: 0.8),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.primary.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(Icons.add, color: Colors.white, size: 22),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(
    String hint,
    TextEditingController ctrl,
    AppDesignTokens tokens,
  ) {
    return TextField(
      controller: ctrl,
      keyboardType: hint == 'Amount' || hint == '#'
          ? TextInputType.number
          : TextInputType.text,
      style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 13),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 12),
        border: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        filled: true,
        fillColor: tokens.panelElevated,
      ),
    );
  }

  Widget _buildExpenseList(AppDesignTokens tokens, ThemeData theme) {
    if (_expenses.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tokens.panelElevated,
              ),
              child: Icon(
                Icons.receipt_long,
                size: 32,
                color: tokens.textMuted,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              /* TODO(i18n) */ 'No expenses yet',
              style: GoogleFonts.outfit(color: tokens.textMuted),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _expenses.length,
      // AQ69: rows are flat, uniformly sized and contain no animation, so the
      // per-child repaint boundaries are pure overhead. The shorter cache
      // extent also trims the off-screen build window.
      addRepaintBoundaries: false,
      addAutomaticKeepAlives: false,
      cacheExtent: 320,
      itemBuilder: (_, i) {
        final e = _expenses[i];
        return Dismissible(
          key: Key('${e['time']}'),
          onDismissed: (_) => _removeExpense(i),
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: tokens.glowColor.withValues(alpha: 0.2),
            ),
            child: Icon(Icons.delete, color: tokens.glowColor),
          ),
          child: GlassCard(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 28,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    color: theme.colorScheme.primary.withValues(alpha: 0.5),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        e['desc'] ?? '',
                        style: GoogleFonts.outfit(
                          color: tokens.onSurface,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        /* TODO(i18n) */ '${e['people']} people',
                        style: GoogleFonts.outfit(
                          color: tokens.textMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      /* TODO(i18n) */ '\$${(e['amount'] as double).toStringAsFixed(2)}',
                      style: GoogleFonts.outfit(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      /* TODO(i18n) */ '\$${e['perPerson']}/ea',
                      style: GoogleFonts.outfit(
                        color: const Color(0xFF4CAF50),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
