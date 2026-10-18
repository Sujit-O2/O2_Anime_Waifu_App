import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class SmartInvoicePage extends StatefulWidget {
  const SmartInvoicePage({super.key});
  @override
  State<SmartInvoicePage> createState() => _SmartInvoicePageState();
}

class _SmartInvoicePageState extends State<SmartInvoicePage> {
  final _clientCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final List<Map<String, dynamic>> _items = [];
  final String _currency = '\$';
  int _taxPercent = 0;

  double get _subtotal =>
      _items.fold(0, (sum, i) => sum + (i['amount'] as double));
  double get _tax => _subtotal * _taxPercent / 100;
  double get _total => _subtotal + _tax;

  @override
  void dispose() {
    _clientCtrl.dispose();
    _descCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  void _addItem() {
    if (_descCtrl.text.trim().isEmpty || _amountCtrl.text.trim().isEmpty)
      return;
    HapticGate.run(HapticFeedback.mediumImpact);
    setState(() {
      _items.add({
        'desc': _descCtrl.text.trim(),
        'amount': double.tryParse(_amountCtrl.text.trim()) ?? 0,
      });
    });
    _descCtrl.clear();
    _amountCtrl.clear();
  }

  void _removeItem(int idx) {
    setState(() => _items.removeAt(idx));
  }

  void _copyInvoice() {
    final buffer = StringBuffer();
    buffer.writeln('═══════════════════════════');
    buffer.writeln('          INVOICE');
    buffer.writeln('═══════════════════════════');
    buffer.writeln('');
    buffer.writeln(
      'Client: ${_clientCtrl.text.isEmpty ? 'N/A' : _clientCtrl.text}',
    );
    buffer.writeln(
      'Date: ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}',
    );
    buffer.writeln('');
    buffer.writeln('───────────────────────────');
    for (final item in _items) {
      buffer.writeln(
        '${item['desc']}    $_currency${item['amount'].toStringAsFixed(2)}',
      );
    }
    buffer.writeln('───────────────────────────');
    buffer.writeln('Subtotal:  $_currency${_subtotal.toStringAsFixed(2)}');
    buffer.writeln('Tax ($_taxPercent%): $_currency${_tax.toStringAsFixed(2)}');
    buffer.writeln('═══════════════════════════');
    buffer.writeln('TOTAL:     $_currency${_total.toStringAsFixed(2)}');
    buffer.writeln('═══════════════════════════');

    Clipboard.setData(ClipboardData(text: buffer.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          /* TODO(i18n) */ 'Invoice copied!',
          style: GoogleFonts.outfit(),
        ),
        backgroundColor: const Color(0xFF4CAF50),
      ),
    );
  }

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
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildClientField(tokens),
                      const SizedBox(height: 12),
                      _buildItemInput(tokens, theme),
                      const SizedBox(height: 12),
                      _buildItemsList(tokens, theme),
                      const SizedBox(height: 12),
                      _buildTaxRow(tokens, theme),
                      const SizedBox(height: 12),
                      _buildSummary(tokens, theme),
                      const SizedBox(height: 16),
                      PremiumButton(
                        text: 'Copy Invoice',
                        icon: Icons.copy,
                        onPressed: _copyInvoice,
                        width: double.infinity,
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
            /* TODO(i18n) */ 'Smart Invoice',
            style: GoogleFonts.outfit(
              color: tokens.onSurface,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClientField(AppDesignTokens tokens) {
    return GlassCard(
      padding: const EdgeInsets.all(4),
      child: TextField(
        controller: _clientCtrl,
        style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 14),
        decoration: InputDecoration(
          hintText: 'Client name...',
          hintStyle: GoogleFonts.outfit(color: tokens.textMuted),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),
        ),
      ),
    );
  }

  Widget _buildItemInput(AppDesignTokens tokens, ThemeData theme) {
    return GlassCard(
      padding: const EdgeInsets.all(8),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: TextField(
              controller: _descCtrl,
              style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Description',
                hintStyle: GoogleFonts.outfit(color: tokens.textMuted),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: TextField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 14),
              decoration: InputDecoration(
                hintText: '$_currency amount',
                hintStyle: GoogleFonts.outfit(color: tokens.textMuted),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              ),
            ),
          ),
          GestureDetector(
            onTap: _addItem,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.colorScheme.primary.withValues(alpha: 0.2),
              ),
              child: Icon(
                Icons.add,
                color: theme.colorScheme.primary,
                size: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemsList(AppDesignTokens tokens, ThemeData theme) {
    if (_items.isEmpty) return const SizedBox.shrink();
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: _items.asMap().entries.map((entry) {
          final i = entry.key;
          final item = entry.value;
          return TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 300),
            builder: (_, opacity, child) =>
                Opacity(opacity: opacity, child: child),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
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
                    child: Text(
                      item['desc'],
                      style: GoogleFonts.outfit(
                        color: tokens.onSurface,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Text(
                    /* TODO(i18n) */ '$_currency${(item['amount'] as double).toStringAsFixed(2)}',
                    style: GoogleFonts.outfit(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  IconButton(
                    onPressed: () => _removeItem(i),
                    icon: Icon(Icons.close, color: tokens.textMuted, size: 16),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTaxRow(AppDesignTokens tokens, ThemeData theme) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            /* TODO(i18n) */ 'Tax Rate',
            style: GoogleFonts.outfit(color: tokens.textSoft, fontSize: 14),
          ),
          Row(
            children: [
              IconButton(
                onPressed: () => setState(
                  () => _taxPercent = (_taxPercent - 1).clamp(0, 50),
                ),
                icon: Icon(Icons.remove, color: tokens.textMuted, size: 18),
              ),
              Container(
                width: 48,
                alignment: Alignment.center,
                child: Text(
                  /* TODO(i18n) */ '$_taxPercent%',
                  style: GoogleFonts.outfit(
                    color: tokens.onSurface,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => setState(
                  () => _taxPercent = (_taxPercent + 1).clamp(0, 50),
                ),
                icon: Icon(Icons.add, color: tokens.textMuted, size: 18),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummary(AppDesignTokens tokens, ThemeData theme) {
    return GlassCard(
      glow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _summaryRow(
            'Subtotal',
            '$_currency${_subtotal.toStringAsFixed(2)}',
            tokens,
          ),
          Divider(color: tokens.outline),
          _summaryRow(
            'Tax ($_taxPercent%)',
            '$_currency${_tax.toStringAsFixed(2)}',
            tokens,
          ),
          Divider(color: tokens.outline),
          _summaryRow(
            'Total',
            '$_currency${_total.toStringAsFixed(2)}',
            tokens,
            isTotal: true,
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(
    String label,
    String value,
    AppDesignTokens tokens, {
    bool isTotal = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.outfit(
              color: isTotal ? tokens.onSurface : tokens.textSoft,
              fontSize: isTotal ? 18 : 14,
              fontWeight: isTotal ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
          Text(
            value,
            style: GoogleFonts.outfit(
              color: isTotal ? const Color(0xFFFFEB3B) : tokens.onSurface,
              fontSize: isTotal ? 18 : 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
