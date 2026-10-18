import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';

class DrawingDuelPage extends StatefulWidget {
  const DrawingDuelPage({super.key});
  @override
  State<DrawingDuelPage> createState() => _DrawingDuelPageState();
}

class _DrawingDuelPageState extends State<DrawingDuelPage>
    with TickerProviderStateMixin {
  final List<Offset?> _points = [];
  int _playerScore = 0;
  int _aiScore = 0;
  int _round = 1;
  int _timeLeft = 30;
  Timer? _timer;
  String _currentPrompt = '';
  Color _currentColor = Colors.white;
  double _brushSize = 4;
  late AnimationController _timerPulseCtrl;
  late Animation<double> _timerPulse;
  late AnimationController _canvasGlowCtrl;
  late Animation<double> _canvasGlow;

  static const _prompts = [
    'Cat',
    'House',
    'Tree',
    'Sun',
    'Car',
    'Fish',
    'Star',
    'Heart',
    'Flower',
    'Bird',
    'Moon',
    'Cloud',
    'Rocket',
    'Alien',
    'Robot',
    'Diamond',
    'Crown',
    'Skull',
    'Rainbow',
    'Castle',
  ];

  static List<Color> _drawColors(AppDesignTokens tokens) => [
    Colors.white,
    Colors.red,
    Colors.blue,
    Colors.green,
    Colors.yellow,
    Colors.orange,
    Colors.purple,
    tokens.glowColor,
  ];

  @override
  void initState() {
    super.initState();
    _timerPulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat(reverse: true);
    _timerPulse = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _timerPulseCtrl, curve: Curves.easeInOut),
    );
    _canvasGlowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _canvasGlow = Tween<double>(begin: 0.2, end: 0.5).animate(
      CurvedAnimation(parent: _canvasGlowCtrl, curve: Curves.easeInOut),
    );
    _startRound();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timerPulseCtrl.dispose();
    _canvasGlowCtrl.dispose();
    super.dispose();
  }

  void _startRound() {
    final rng = Random();
    _currentPrompt = _prompts[rng.nextInt(_prompts.length)];
    _timeLeft = 30;
    _points.clear();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_timeLeft > 0) {
        setState(() => _timeLeft--);
      } else {
        _endRound();
      }
    });
    setState(() {});
  }

  void _endRound() {
    _timer?.cancel();
    // AI "scores" based on complexity
    final aiComplexity = Random().nextInt(40) + 30;
    final playerComplexity = _points.length;
    setState(() {
      _playerScore += playerComplexity > 20
          ? 10
          : playerComplexity > 10
          ? 5
          : 2;
      _aiScore += aiComplexity > 50
          ? 10
          : aiComplexity > 30
          ? 5
          : 2;
    });
    if (_round < 5) {
      _showRoundResult();
    } else {
      _showFinalResult();
    }
  }

  void _showRoundResult() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text(
          'Round $_round Complete!',
          style: GoogleFonts.outfit(color: Colors.white),
        ),
        content: Text(
          'You: $_playerScore | ${WaifuProfiles.current.name}: $_aiScore',
          style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.7)),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() => _round++);
              _startRound();
            },
            child: Text(
              'Next Round',
              style: TextStyle(color: context.appTokens.glowColor),
            ),
          ),
        ],
      ),
    );
  }

  void _showFinalResult() {
    String result;
    if (_playerScore > _aiScore) {
      result = 'You Win! 🎉';
    } else if (_aiScore > _playerScore) {
      result = '${WaifuProfiles.current.name} Wins! 💜';
    } else {
      result = 'Draw! 🤝';
    }
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text(
          result,
          style: GoogleFonts.outfit(color: Colors.white, fontSize: 22),
        ),
        content: Text(
          'Final Score\nYou: $_playerScore\n${WaifuProfiles.current.name}: $_aiScore',
          style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.7)),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _round = 1;
                _playerScore = 0;
                _aiScore = 0;
              });
              _startRound();
            },
            child: Text(
              'Play Again',
              style: TextStyle(color: context.appTokens.glowColor),
            ),
          ),
        ],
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
            colors: [tokens.panelMuted, tokens.panel],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildHeader(tokens, theme),
              _buildPrompt(tokens, theme),
              Expanded(child: _buildCanvas(tokens, theme)),
              _buildToolbar(tokens, theme),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(AppDesignTokens tokens, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _scoreChip('You', _playerScore, theme.colorScheme.primary, tokens),
          AnimatedBuilder(
            animation: _timerPulse,
            builder: (_, child) {
              final isLow = _timeLeft <= 10;
              return Transform.scale(
                scale: isLow ? _timerPulse.value : 1.0,
                child: GlassCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Text(
                    '⏱ $_timeLeft',
                    style: GoogleFonts.outfit(
                      color: isLow ? tokens.glowColor : tokens.onSurface,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
              );
            },
          ),
          _scoreChip(
            WaifuProfiles.current.name,
            _aiScore,
            tokens.glowColor,
            tokens,
          ),
        ],
      ),
    );
  }

  Widget _scoreChip(
    String label,
    int score,
    Color color,
    AppDesignTokens tokens,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          label,
          style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 10),
        ),
        Text(
          '$score',
          style: GoogleFonts.outfit(
            color: color,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _buildPrompt(AppDesignTokens tokens, ThemeData theme) {
    return GlassCard(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.brush, color: theme.colorScheme.primary, size: 18),
          const SizedBox(width: 8),
          Text(
            'Draw: $_currentPrompt',
            style: GoogleFonts.outfit(
              color: tokens.onSurface,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'Round $_round/5',
            style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildCanvas(AppDesignTokens tokens, ThemeData theme) {
    return AnimatedBuilder(
      animation: _canvasGlow,
      builder: (_, child) => GestureDetector(
        onPanStart: (d) {
          setState(() {
            _points.add(d.localPosition);
          });
        },
        onPanUpdate: (d) {
          setState(() => _points.add(d.localPosition));
        },
        onPanEnd: (_) => setState(() => _points.add(null)),
        child: Container(
          margin: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: tokens.panelMuted,
            border: Border.all(
              color: theme.colorScheme.primary.withValues(
                alpha: _canvasGlow.value,
              ),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: tokens.shadowColor,
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: theme.colorScheme.primary.withValues(
                  alpha: _canvasGlow.value * 0.3,
                ),
                blurRadius: 24,
                spreadRadius: 4,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: CustomPaint(
              painter: _DrawPainter(
                points: _points,
                color: _currentColor,
                brushSize: _brushSize,
              ),
              size: Size.infinite,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildToolbar(AppDesignTokens tokens, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          // Color picker
          SizedBox(
            height: 36,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _drawColors(tokens).length,
              itemBuilder: (_, i) {
                final c = _drawColors(tokens)[i];
                return GestureDetector(
                  onTap: () => setState(() => _currentColor = c),
                  child: Container(
                    width: 36,
                    height: 36,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: c,
                      border: Border.all(
                        color: _currentColor == c
                            ? Colors.white
                            : Colors.transparent,
                        width: 3,
                      ),
                      boxShadow: _currentColor == c
                          ? [
                              BoxShadow(
                                color: c.withValues(alpha: 0.5),
                                blurRadius: 8,
                              ),
                            ]
                          : null,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              // Brush size
              Expanded(
                child: Slider(
                  value: _brushSize,
                  min: 1,
                  max: 20,
                  onChanged: (v) => setState(() => _brushSize = v),
                  activeColor: theme.colorScheme.primary,
                ),
              ),
              // Clear
              IconButton(
                onPressed: () => setState(() => _points.clear()),
                icon: Icon(Icons.delete_outline, color: tokens.glowColor),
              ),
              // Undo
              IconButton(
                onPressed: () {
                  if (_points.isNotEmpty) {
                    setState(() {
                      while (_points.isNotEmpty && _points.last != null) {
                        _points.removeLast();
                      }
                      if (_points.isNotEmpty) _points.removeLast();
                    });
                  }
                },
                icon: Icon(Icons.undo, color: tokens.textSoft),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DrawPainter extends CustomPainter {
  final List<Offset?> points;
  final Color color;
  final double brushSize;
  _DrawPainter({
    required this.points,
    required this.color,
    required this.brushSize,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeWidth = brushSize
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < points.length - 1; i++) {
      if (points[i] != null && points[i + 1] != null) {
        canvas.drawLine(points[i]!, points[i + 1]!, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DrawPainter old) => true;
}
