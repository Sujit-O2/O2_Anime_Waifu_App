import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';

import 'package:anime_waifu/models/waifu_profile.dart';

class ChatCardsPage extends StatefulWidget {
  const ChatCardsPage({super.key});
  @override
  State<ChatCardsPage> createState() => _ChatCardsPageState();
}

class _ChatCardsPageState extends State<ChatCardsPage>
    with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> _cards = [];
  late AnimationController _staggerCtrl;

  static const _cardTemplates = [
    {
      'title': 'Love Note',
      'icon': '💌',
      'gradient': [0xFFFF0057, 0xFFFF6090],
    },
    {
      'title': 'Friendship',
      'icon': '🤝',
      'gradient': [0xFF2196F3, 0xFF64B5F6],
    },
    {
      'title': 'Celebration',
      'icon': '🎉',
      'gradient': [0xFFFFD700, 0xFFFFA000],
    },
    {
      'title': 'Motivation',
      'icon': '💪',
      'gradient': [0xFF4CAF50, 0xFF81C784],
    },
    {
      'title': 'Sweet Memory',
      'icon': '💜',
      'gradient': [0xFFAA00FF, 0xFFCE93D8],
    },
    {
      'title': 'Thank You',
      'icon': '🙏',
      'gradient': [0xFFFF6D00, 0xFFFFAB91],
    },
  ];

  @override
  void initState() {
    super.initState();
    _staggerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _loadCards();
    _staggerCtrl.forward();
  }

  @override
  void dispose() {
    _staggerCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCards() async {
    final prefs = PrefsCache.instance;
    final raw = prefs.getString('chat_cards') ?? '[]';
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        _cards = decoded
            .whereType<Map<dynamic, dynamic>>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (e, st) {
      AppLogger.error(
        'Error in lib/screens/social/chat_cards_page.dart',
        '',
        e,
        st,
      );
      AppLogger.debug('Auto', '[ChatCards] _loadCards decode failed: $e');
    }
    if (mounted) setState(() {});
  }

  Future<void> _saveCards() async {
    final prefs = PrefsCache.instance;
    await prefs.setString('chat_cards', jsonEncode(_cards));
  }

  void _createCard(Map<String, dynamic> template) {
    final textCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text(
          '${template['icon']} ${template['title']}',
          style: GoogleFonts.outfit(color: Colors.white),
        ),
        content: TextField(
          controller: textCtrl,
          maxLines: 3,
          style: GoogleFonts.outfit(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Write your message...',
            hintStyle: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.38),
            ),
            border: OutlineInputBorder(
              borderSide: BorderSide(
                color: Colors.white.withValues(alpha: 0.24),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child:Text(
                  'Cancel',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.54)),
                ),
          ),
          TextButton(
            onPressed: () {
              if (textCtrl.text.trim().isNotEmpty) {
                setState(() {
                  _cards.insert(0, {
                    'title': template['title'],
                    'icon': template['icon'],
                    'message': textCtrl.text.trim(),
                    'gradient': template['gradient'],
                    'time': DateTime.now().millisecondsSinceEpoch,
                    'from': WaifuProfiles.current.name,
                  });
                });
                _saveCards();
              }
              Navigator.pop(context);
            },
            child: Text(
              'Create',
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _shareCard(Map<String, dynamic> card) {
    final text =
        '${card['icon']} ${card['title']}\n\n${card['message']}\n\n— ${card['from']}';
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Card copied to clipboard', style: GoogleFonts.outfit()),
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
              _buildTemplateGrid(tokens, theme),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child:Text(
                        'Your Cards',
                        style: GoogleFonts.outfit(
                          color: tokens.textMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(child: _buildCardsList(tokens)),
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
          Icon(Icons.style, color: theme.colorScheme.primary, size: 24),
          const SizedBox(width: 8),          Text(
            'Shareable Chat Cards',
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

  Widget _buildTemplateGrid(AppDesignTokens tokens, ThemeData theme) {
    return SizedBox(
      height: 80,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: _cardTemplates.length,
        itemBuilder: (_, i) {
          final t = _cardTemplates[i];
          final colors = (t['gradient'] as List)
              .map((c) => Color(c as int))
              .toList();
          final staggerDelay = (i / _cardTemplates.length).clamp(0.0, 1.0);
          final itemProgress = (_staggerCtrl.value - staggerDelay * 0.5).clamp(
            0.0,
            1.0,
          );
          final slideOffset =
              (1 - Curves.easeOutBack.transform(itemProgress)) * 40;

          return AnimatedBuilder(
            animation: _staggerCtrl,
            builder: (_, _) {
              return Transform.translate(
                offset: Offset(slideOffset, 0),
                child: Opacity(
                  opacity: itemProgress,
                  child: GestureDetector(
                    onTap: () => _createCard(t),
                    child: Container(
                      width: 80,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: colors,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: colors[0].withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                          BoxShadow(
                            color: colors[0].withValues(alpha: 0.15),
                            blurRadius: 20,
                            offset: const Offset(0, 2),
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            t['icon'] as String,
                            style: const TextStyle(fontSize: 24),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            t['title'] as String,
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildCardsList(AppDesignTokens tokens) {
    if (_cards.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.style, size: 48, color: tokens.textMuted),
            const SizedBox(height: 8),Text(
              'No cards yet',
              style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 14),
            ),Text(
              'Tap a template above to create one!',
              style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 12),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _cards.length,
      itemBuilder: (_, i) {
        final card = _cards[i];
        final rawColors = card['gradient'];
        final colors = rawColors is List
            ? rawColors
                .map((c) => Color((c as num?)?.toInt() ?? 0xFF000000))
                .toList()
            : [const Color(0xFFE91E63), const Color(0xFF9C27B0)];
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: Duration(milliseconds: 400 + i * 100),
          curve: Curves.easeOutCubic,
          builder: (_, value, child) {
            return Transform.translate(
              offset: Offset(0, 20 * (1 - value)),
              child: Opacity(opacity: value, child: child),
            );
          },
          child: GlassCard(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      card['icon'] ?? '',
                      style: const TextStyle(fontSize: 28),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            card['title'] ?? '',
                            style: GoogleFonts.outfit(
                              color: tokens.onSurface,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),Text(
                            'From: ${card['from']}',
                            style: GoogleFonts.outfit(
                              color: tokens.textMuted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: LinearGradient(
                      colors: colors
                          .map((c) => c.withValues(alpha: 0.15))
                          .toList(),
                    ),
                  ),
                  child: Text(
                    card['message'] ?? '',
                    style: GoogleFonts.outfit(
                      color: tokens.onSurface,
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    IconButton(
                      onPressed: () => _shareCard(card),
                      icon: Icon(
                        Icons.share,
                        color: tokens.textMuted,
                        size: 18,
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        setState(() => _cards.removeAt(i));
                        _saveCards();
                      },
                      icon: Icon(
                        Icons.delete_outline,
                        color: tokens.textMuted,
                        size: 18,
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
