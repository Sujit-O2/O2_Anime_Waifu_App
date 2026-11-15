import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:convert';
import 'dart:isolate';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class SubscriptionTrackerPage extends StatefulWidget {
  const SubscriptionTrackerPage({super.key});
  @override
  State<SubscriptionTrackerPage> createState() =>
      _SubscriptionTrackerPageState();
}

class _SubscriptionTrackerPageState extends State<SubscriptionTrackerPage> {
  List<Map<String, dynamic>> _subscriptions = [];
  final _nameCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();

  int get _totalMonthly =>
      _subscriptions.fold(0, (sum, s) => sum + (s['price'] as int));
  int get _totalYearly => _totalMonthly * 12;

  static const _categories = [
    {'name': 'Streaming', 'icon': '📺', 'color': 0xFFFF0057},
    {'name': 'Music', 'icon': '🎵', 'color': 0xFF2196F3},
    {'name': 'Gaming', 'icon': '🎮', 'color': 0xFF4CAF50},
    {'name': 'Productivity', 'icon': '⚡', 'color': 0xFFFFEB3B},
    {'name': 'Education', 'icon': '📚', 'color': 0xFF9C27B0},
    {'name': 'Other', 'icon': '📦', 'color': 0xFF607D8B},
  ];
  int _selectedCat = 0;

  @override
  void initState() {
    super.initState();
    _loadSubs();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSubs() async {
    final prefs = PrefsCache.instance;
    final raw = prefs.getString('subscriptions') ?? '[]';
    try {
      _subscriptions = await Isolate.run(() {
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
      AppLogger.error('SubscriptionTrackerPage._loadSubs', '', e, st);
    }
    if (mounted) setState(() {});
  }

  Future<void> _saveSubs() async {
    final prefs = PrefsCache.instance;
    await prefs.setString('subscriptions', jsonEncode(_subscriptions));
  }

  void _addSub() {
    if (_nameCtrl.text.trim().isEmpty || _priceCtrl.text.trim().isEmpty) return;
    HapticGate.run(HapticFeedback.mediumImpact);
    final cat = _categories[_selectedCat];
    setState(() {
      _subscriptions.add({
        'name': _nameCtrl.text.trim(),
        'price': int.tryParse(_priceCtrl.text.trim()) ?? 0,
        'category': cat['name'],
        'icon': cat['icon'],
        'color': cat['color'],
        'active': true,
      });
    });
    _nameCtrl.clear();
    _priceCtrl.clear();
    _saveSubs();
  }

  void _toggleSub(int idx) {
    HapticGate.run(HapticFeedback.lightImpact);
    setState(
      () => _subscriptions[idx]['active'] =
          !(_subscriptions[idx]['active'] as bool),
    );
    _saveSubs();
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
              _buildSummary(tokens, theme),
              _buildCatSelector(tokens, theme),
              _buildAddSub(tokens, theme),
              Expanded(child: _buildSubList(tokens, theme)),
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
              Icons.subscriptions,
              color: theme.colorScheme.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            /* TODO(i18n) */ 'Subscriptions',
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
              TweenAnimationBuilder<int>(
                tween: Tween(begin: 0, end: _totalMonthly),
                duration: const Duration(milliseconds: 600),
                builder: (_, v, _) => Text(
                  /* TODO(i18n) */ '\$$v',
                  style: GoogleFonts.outfit(
                    color: theme.colorScheme.primary,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                /* TODO(i18n) */ 'Monthly',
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
              TweenAnimationBuilder<int>(
                tween: Tween(begin: 0, end: _totalYearly),
                duration: const Duration(milliseconds: 600),
                builder: (_, v, _) => Text(
                  /* TODO(i18n) */ '\$$v',
                  style: GoogleFonts.outfit(
                    color: tokens.glowColor,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                /* TODO(i18n) */ 'Yearly',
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
                /* TODO(i18n) */ '${_subscriptions.where((s) => s['active'] == true).length}',
                style: GoogleFonts.outfit(
                  color: const Color(0xFF4CAF50),
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                /* TODO(i18n) */ 'Active',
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

  Widget _buildCatSelector(AppDesignTokens tokens, ThemeData theme) {
    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: _categories.length,
        itemBuilder: (_, i) {
          final c = _categories[i];
          final selected = _selectedCat == i;
          return GestureDetector(
            onTap: () => setState(() => _selectedCat = i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: selected
                    ? Color(c['color'] as int).withValues(alpha: 0.2)
                    : null,
                border: Border.all(
                  color: selected ? Color(c['color'] as int) : tokens.outline,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    c['icon'] as String,
                    style: const TextStyle(fontSize: 14),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    c['name'] as String,
                    style: GoogleFonts.outfit(
                      color: selected
                          ? Color(c['color'] as int)
                          : tokens.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAddSub(AppDesignTokens tokens, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _nameCtrl,
              style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Service name',
                hintStyle: GoogleFonts.outfit(color: tokens.textMuted),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                filled: true,
                fillColor: tokens.panelElevated,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 80,
            child: TextField(
              controller: _priceCtrl,
              keyboardType: TextInputType.number,
              style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 14),
              decoration: InputDecoration(
                hintText: '\$/mo',
                hintStyle: GoogleFonts.outfit(color: tokens.textMuted),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                filled: true,
                fillColor: tokens.panelElevated,
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _addSub,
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

  Widget _buildSubList(AppDesignTokens tokens, ThemeData theme) {
    if (_subscriptions.isEmpty) {
      return Center(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tokens.panelElevated,
              ),
              child: Icon(
                Icons.subscriptions,
                size: 32,
                color: tokens.textMuted,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              /* TODO(i18n) */ 'No subscriptions tracked',
              style: GoogleFonts.outfit(color: tokens.textMuted),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _subscriptions.length,
      itemBuilder: (_, i) {
        final sub = _subscriptions[i];
        final active = sub['active'] as bool;
        return GlassCard(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Text(
                sub['icon'] ?? '',
                style: TextStyle(
                  fontSize: 24,
                  color: active ? null : Colors.white.withValues(alpha: 0.30),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sub['name'] ?? '',
                      style: GoogleFonts.outfit(
                        color: active ? tokens.onSurface : tokens.textMuted,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      sub['category'] ?? '',
                      style: GoogleFonts.outfit(
                        color: tokens.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                /* TODO(i18n) */ '\$${sub['price']}/mo',
                style: GoogleFonts.outfit(
                  color: active ? theme.colorScheme.primary : tokens.textMuted,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              Switch(
                value: active,
                onChanged: (_) => _toggleSub(i),
                activeColor: const Color(0xFF4CAF50),
              ),
            ],
          ),
        );
      },
    );
  }
}
