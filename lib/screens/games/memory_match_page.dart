import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';

class MemoryMatchPage extends StatefulWidget {
  const MemoryMatchPage({super.key});
  @override
  State<MemoryMatchPage> createState() => _MemoryMatchPageState();
}

class _MemoryMatchPageState extends State<MemoryMatchPage>
    with TickerProviderStateMixin {
  int _score = 0;
  int _moves = 0;
  int _matches = 0;
  int _level = 1;
  bool _waiting = false;
  int? _firstIndex;
  List<_CardTile> _cards = [];
  late AnimationController _confettiCtrl;
  late AnimationController _levelGlowCtrl;
  late Animation<double> _levelGlow;
  late AnimationController _matchBounceCtrl;
  late Animation<double> _matchBounce;

  static const _emojis = [
    '🌸',
    '⭐',
    '🌙',
    '🔥',
    '💎',
    '🎵',
    '🎮',
    '🌸',
    '💜',
    '🎯',
    '🌊',
    '🦋',
  ];

  @override
  void initState() {
    super.initState();
    _confettiCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _levelGlowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _levelGlow = Tween<double>(
      begin: 0.3,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _levelGlowCtrl, curve: Curves.easeInOut));
    _matchBounceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _matchBounce = Tween<double>(begin: 1.0, end: 1.3).animate(
      CurvedAnimation(parent: _matchBounceCtrl, curve: Curves.elasticOut),
    );
    _initBoard();
  }

  @override
  void dispose() {
    _confettiCtrl.dispose();
    _levelGlowCtrl.dispose();
    _matchBounceCtrl.dispose();
    super.dispose();
  }

  void _initBoard() {
    final pairs = _level + 3;
    final emojiSubset = _emojis.take(pairs).toList();
    final tiles = [
      ...emojiSubset,
      ...emojiSubset,
    ].map((e) => _CardTile(emoji: e)).toList();
    tiles.shuffle(Random());
    setState(() {
      _cards = tiles;
      _firstIndex = null;
      _waiting = false;
      _moves = 0;
      _matches = 0;
    });
  }

  void _tapCard(int index) {
    if (_waiting || _cards[index].revealed || _cards[index].matched) return;
    HapticFeedback.lightImpact();

    setState(() {
      _cards[index].revealed = true;

      if (_firstIndex == null) {
        _firstIndex = index;
      } else {
        _moves++;
        final first = _cards[_firstIndex!];
        if (first.emoji == _cards[index].emoji) {
          first.matched = true;
          _cards[index].matched = true;
          _matches++;
          _score += 50;
          _firstIndex = null;
          _matchBounceCtrl.forward(from: 0);

          if (_matches == _cards.length ~/ 2) {
            _confettiCtrl.forward();
            Future.delayed(const Duration(milliseconds: 700), () {
              if (mounted) _showLevelComplete();
            });
          }
        } else {
          _waiting = true;
          Future.delayed(const Duration(milliseconds: 800), () {
            if (mounted) {
              setState(() {
                _cards[_firstIndex!].revealed = false;
                _cards[index].revealed = false;
                _firstIndex = null;
                _waiting = false;
              });
            }
          });
          _firstIndex = null;
        }
      }
    });
  }

  void _showLevelComplete() {
    final bonus = _cards.length * 10 - _moves * 5;
    setState(() => _score += bonus > 0 ? bonus : 0);
    _levelGlowCtrl.forward(from: 0);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text(
          '🎉 Level $_level Complete!',
          style: GoogleFonts.outfit(
            color: const Color(0xFFFFD700) /* TODO(i18n) */,
            fontSize: 22,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _statRow('Moves', '$_moves', const Color(0xFF2196F3)),
            _statRow('Score', '$_score', const Color(0xFF4CAF50)),
            _statRow(
              'Bonus',
              '+${bonus > 0 ? bonus : 0}',
              const Color(0xFFFFEB3B),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() => _level++);
              _initBoard();
            },
            child: Text(
              'Level ${_level + 1}',
              style: const TextStyle(color: Color(0xFFFFD700) /* TODO(i18n) */),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statRow(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
          Text(
            value,
            style: GoogleFonts.outfit(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppDesignTokens tokens = context.appTokens;
    final ThemeData theme = Theme.of(context);
    final cols = _cards.length <= 8
        ? 4
        : _cards.length <= 12
        ? 4
        : 4;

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
              Padding(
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
                    Icon(
                      Icons.grid_view,
                      color: theme.colorScheme.primary,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Memory Match',
                      style: GoogleFonts.outfit(
                        color: tokens.onSurface,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ) /* TODO(i18n) */,
                    ),
                    const Spacer(),
                    _stat('🏆', '$_score', tokens),
                    _stat('🔄', '$_moves', tokens),
                    _stat('✅', '$_matches', tokens),
                  ],
                ),
              ),
              // Level indicator
              AnimatedBuilder(
                animation: _levelGlow,
                builder: (_, child) => Container(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(
                          0xFFFFD700,
                        ).withValues(alpha: _levelGlow.value * 0.3),
                        blurRadius: 16,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: GlassCard(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.star,
                          color: Color(0xFFFFD700),
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Level $_level • ${_cards.length ~/ 2} Pairs',
                          style: GoogleFonts.outfit(
                            color: tokens.onSurface,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ) /* TODO(i18n) */,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Grid
              Expanded(
                child: AnimatedBuilder(
                  animation: _confettiCtrl,
                  builder: (_, _) => GridView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cols,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                    ),
                    itemCount: _cards.length,
                    itemBuilder: (_, i) => _buildCard(i, tokens, theme),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stat(String emoji, String value, AppDesignTokens tokens) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Text(
        '$emoji $value',
        style: GoogleFonts.outfit(
          color: tokens.onSurface,
          fontWeight: FontWeight.w700,
          fontSize: 14,
        ) /* TODO(i18n) */,
      ),
    );
  }

  Widget _buildCard(int index, AppDesignTokens tokens, ThemeData theme) {
    final card = _cards[index];
    final revealed = card.revealed || card.matched;

    return GestureDetector(
      onTap: () => _tapCard(index),
      child: AnimatedBuilder(
        animation: _matchBounce,
        builder: (_, child) {
          final isMatched = card.matched;
          final bounce = isMatched ? _matchBounce.value : 1.0;
          return Transform.scale(scale: bounce, child: child);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutBack,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: revealed
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: card.matched
                        ? [
                            const Color(0xFF4CAF50).withValues(alpha: 0.3),
                            const Color(0xFF4CAF50).withValues(alpha: 0.1),
                          ]
                        : [
                            theme.colorScheme.primary.withValues(alpha: 0.3),
                            theme.colorScheme.primary.withValues(alpha: 0.1),
                          ],
                  )
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [tokens.panelElevated, tokens.panelMuted],
                  ),
            border: Border.all(
              color: revealed
                  ? card.matched
                        ? const Color(0xFF4CAF50)
                        : theme.colorScheme.primary
                  : tokens.outline,
              width: revealed ? 2 : 1,
            ),
            boxShadow: revealed
                ? [
                    BoxShadow(
                      color:
                          (card.matched
                                  ? const Color(0xFF4CAF50)
                                  : theme.colorScheme.primary)
                              .withValues(alpha: 0.2),
                      blurRadius: 12,
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, animation) {
                final isNew = child.key == const ValueKey('emoji');
                if (isNew) {
                  return AnimatedBuilder(
                    animation: animation,
                    builder: (_, _) => Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.001)
                        ..rotateY(animation.value * pi),
                      child: animation.value < 0.5
                          ? Icon(
                              Icons.question_mark,
                              color: tokens.textMuted,
                              size: 24,
                            )
                          : Text(
                              card.emoji,
                              style: TextStyle(
                                fontSize: card.matched ? 28 : 32,
                              ),
                            ),
                    ),
                  );
                }
                return child;
              },
              child: revealed
                  ? Text(
                      card.emoji,
                      key: const ValueKey('emoji'),
                      style: TextStyle(fontSize: card.matched ? 28 : 32),
                    )
                  : Icon(
                      Icons.question_mark,
                      key: const ValueKey('hidden'),
                      color: tokens.textMuted,
                      size: 24,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CardTile {
  final String emoji;
  bool revealed;
  bool matched;
  _CardTile({required this.emoji}) : revealed = false, matched = false;
}
