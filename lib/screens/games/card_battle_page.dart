import 'dart:math';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';

class CardBattlePage extends StatefulWidget {
  const CardBattlePage({super.key});
  @override
  State<CardBattlePage> createState() => _CardBattlePageState();
}

class _CardBattlePageState extends State<CardBattlePage>
    with TickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _glowAnim;
  late AnimationController _orbCtrl;
  late Animation<double> _orbScale;
  late Animation<double> _orbOpacity;
  late AnimationController _energyPulseCtrl;
  late Animation<double> _energyPulse;
  int _playerHP = 100;
  int _enemyHP = 100;
  int _playerEnergy = 3;
  int _turn = 0;
  bool _playerTurn = true;
  bool _gameOver = false;
  String _battleLog = 'Choose your card to attack!';
  List<_CardData> _playerHand = [];
  List<_CardData> _enemyHand = [];
  final _rng = Random();

  static const _allCards = [
    _CardData(
      'Slash',
      15,
      Icons.content_cut,
      AppPalette.cFFE53935,
      'Quick strike',
    ),
    _CardData(
      'Fireball',
      25,
      Icons.local_fire_department,
      AppPalette.cFFFF6D00,
      'Burns enemy',
    ),
    _CardData('Shield', 0, Icons.shield, AppPalette.cFF2196F3, '+20 HP restore'),
    _CardData('Lightning', 30, Icons.bolt, AppPalette.cFFFFEB3B, 'High damage'),
    _CardData('Heal', 0, Icons.favorite, AppPalette.cFF4CAF50, '+30 HP restore'),
    _CardData(
      'Poison',
      20,
      Icons.science,
      AppPalette.cFF9C27B0,
      'Poisons over time',
    ),
    _CardData('Ice', 18, Icons.ac_unit, AppPalette.cFF00BCD4, 'Freezes enemy'),
    _CardData(
      'Dark Void',
      35,
      Icons.dark_mode,
      AppPalette.cFF311B92,
      'Devastating hit',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    _glowAnim =
        Tween<double>(begin: 0.3, end: 1.0).animate(
          CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
        )..addStatusListener((s) {
          if (s == AnimationStatus.completed) _ctrl.reverse();
          if (s == AnimationStatus.dismissed) _ctrl.forward();
        });
    _ctrl.forward();

    _orbCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
    _orbScale = Tween<double>(
      begin: 0.8,
      end: 1.2,
    ).animate(CurvedAnimation(parent: _orbCtrl, curve: Curves.easeInOut));
    _orbOpacity = Tween<double>(
      begin: 0.15,
      end: 0.45,
    ).animate(CurvedAnimation(parent: _orbCtrl, curve: Curves.easeInOut));

    _energyPulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat(reverse: true);
    _energyPulse = Tween<double>(begin: 0.7, end: 1.0).animate(
      CurvedAnimation(parent: _energyPulseCtrl, curve: Curves.easeInOut),
    );

    _dealCards();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _orbCtrl.dispose();
    _energyPulseCtrl.dispose();
    super.dispose();
  }

  void _dealCards() {
    final shuffled = [..._allCards]..shuffle(_rng);
    _playerHand = shuffled.take(4).toList();
    _enemyHand = ([..._allCards]..shuffle(_rng)).take(4).toList();
  }

  void _playCard(int index) {
    if (!_playerTurn || _gameOver || _playerEnergy <= 0) return;
    HapticFeedback.mediumImpact();
    final card = _playerHand[index];

    setState(() {
      _playerEnergy--;
      if (card.damage > 0) {
        _enemyHP = (_enemyHP - card.damage).clamp(0, 100);
        _battleLog = '${card.name} dealt ${card.damage} damage!';
      } else {
        _playerHP = (_playerHP + 30).clamp(0, 100);
        _battleLog = '${card.name} restored 30 HP!';
      }
      _playerHand.removeAt(index);
      _playerTurn = false;
      if (_enemyHP <= 0) {
        _gameOver = true;
        _battleLog = 'Victory! You defeated ${WaifuProfiles.current.name}!';
        return;
      }
    });

    Future.delayed(const Duration(milliseconds: 800), _enemyAttack);
  }

  void _enemyAttack() {
    if (_enemyHand.isEmpty) {
      final shuffled = [..._allCards]..shuffle(_rng);
      _enemyHand = shuffled.take(4).toList();
    }
    final card = _enemyHand.removeAt(0);
    setState(() {
      if (card.damage > 0) {
        _playerHP = (_playerHP - card.damage).clamp(0, 100);
        _battleLog =
            '${WaifuProfiles.current.name} used ${card.name} for ${card.damage}!';
      } else {
        _enemyHP = (_enemyHP + 20).clamp(0, 100);
        _battleLog = '${WaifuProfiles.current.name} used ${card.name} to heal!';
      }
      _turn++;
      if (_playerHP <= 0) {
        _gameOver = true;
        _battleLog = 'Defeated! ${WaifuProfiles.current.name} wins this round.';
        return;
      }
      _playerEnergy = 3;
      _playerTurn = true;
      _dealCards();
    });
  }

  void _resetGame() {
    setState(() {
      _playerHP = 100;
      _enemyHP = 100;
      _playerEnergy = 3;
      _turn = 0;
      _playerTurn = true;
      _gameOver = false;
      _battleLog = 'Choose your card to attack!';
      _dealCards();
    });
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
              _buildBattleField(tokens, theme),
              _buildBattleLog(tokens, theme),
              const Spacer(),
              _buildPlayerHand(tokens, theme),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(AppDesignTokens tokens, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildHPBar('You', _playerHP, theme.colorScheme.primary, tokens),
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              'Turn ${_turn + 1}',
              style: GoogleFonts.outfit(
                color: tokens.onSurface,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ),
          _buildHPBar(
            WaifuProfiles.current.name,
            _enemyHP,
            tokens.glowColor,
            tokens,
          ),
        ],
      ),
    );
  }

  Widget _buildHPBar(
    String label,
    int hp,
    Color color,
    AppDesignTokens tokens,
  ) {
    final hpRatio = hp / 100;
    final gradientColors = hpRatio > 0.5
        ? [color, Color.lerp(color, AppPalette.cFF4CAF50, 0.4) ?? color]
        : hpRatio > 0.25
        ? [color, Color.lerp(color, AppPalette.cFFFFEB3B, 0.3) ?? color]
        : [color, AppPalette.cFFE53935];
    return Column(
      children: [
        Text(
          label,
          style: GoogleFonts.outfit(
            color: tokens.textSoft,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          width: 120,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: hpRatio,
              minHeight: 10,
              backgroundColor: tokens.panelElevated,
              valueColor: AlwaysStoppedAnimation(gradientColors.first),
            ),
          ),
        ),
        Text(
          '$hp HP',
          style: GoogleFonts.outfit(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildBattleField(AppDesignTokens tokens, ThemeData theme) {
    return Expanded(
      flex: 2,
      child: Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: _orbCtrl,
              builder: (_, _) => Transform.scale(
                scale: _orbScale.value,
                child: Container(
                  width: 160,
                  height: 160,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        theme.colorScheme.primary.withValues(
                          alpha: _orbOpacity.value,
                        ),
                        theme.colorScheme.primary.withValues(alpha: 0.02),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            AnimatedBuilder(
              animation: _glowAnim,
              builder: (_, _) => Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      theme.colorScheme.primary.withValues(
                        alpha: 0.3 * _glowAnim.value,
                      ),
                      theme.colorScheme.primary.withValues(alpha: 0.05),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: theme.colorScheme.primary.withValues(
                        alpha: 0.2 * _glowAnim.value,
                      ),
                      blurRadius: 40,
                      spreadRadius: 10,
                    ),
                  ],
                ),
                child: Icon(
                  _gameOver ? Icons.emoji_events : Icons.shield,
                  size: 60,
                  color: _gameOver
                      ? (_playerHP > 0
                            ? AppPalette.cFFFFD700
                            : theme.colorScheme.error)
                      : theme.colorScheme.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBattleLog(AppDesignTokens tokens, ThemeData theme) {
    return GlassCard(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 16, color: tokens.textMuted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _battleLog,
              style: GoogleFonts.outfit(color: tokens.textSoft, fontSize: 13),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (_playerTurn && !_gameOver)
            AnimatedBuilder(
              animation: _energyPulse,
              builder: (_, child) {
                final isLow = _playerEnergy <= 1;
                return Transform.scale(
                  scale: isLow ? _energyPulse.value : 1.0,
                  child: child,
                );
              },
              child: Text(
                '⚡ $_playerEnergy',
                style: GoogleFonts.outfit(
                  color: _playerEnergy <= 1
                      ? theme.colorScheme.error
                      : AppPalette.cFFFFEB3B,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPlayerHand(AppDesignTokens tokens, ThemeData theme) {
    if (_gameOver) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: PremiumButton(
          text: 'Play Again',
          icon: Icons.replay,
          onPressed: _resetGame,
          width: double.infinity,
        ),
      );
    }

    return SizedBox(
      height: 130,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: _playerHand.length,
        itemBuilder: (ctx, i) {
          final card = _playerHand[i];
          return GestureDetector(
            onTap: () => _playCard(i),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: 0),
              duration: const Duration(milliseconds: 200),
              builder: (_, tilt, child) => Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.001)
                  ..rotateX(tilt * 0.05)
                  ..rotateY(tilt * 0.03),
                child: child,
              ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 100,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      card.color.withValues(alpha: 0.3),
                      card.color.withValues(alpha: 0.1),
                    ],
                  ),
                  border: Border.all(
                    color: card.color.withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: card.color.withValues(alpha: 0.2),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(card.icon, color: card.color, size: 28),
                    const SizedBox(height: 6),
                    Text(
                      card.name,
                      style: GoogleFonts.outfit(
                        color: card.color,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      card.damage > 0 ? '${card.damage} DMG' : '+30 HP',
                      style: GoogleFonts.outfit(
                        color: tokens.textMuted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CardData {
  final String name;
  final int damage;
  final IconData icon;
  final Color color;
  final String desc;
  const _CardData(this.name, this.damage, this.icon, this.color, this.desc);
}
