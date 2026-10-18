import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/games_gamification/game_sounds_service.dart';
import 'package:anime_waifu/services/games_gamification/game_progress_db.dart';
import 'package:anime_waifu/screens/games/game_common.dart';

class BlockBreakerPage extends StatefulWidget {
  const BlockBreakerPage({super.key});
  @override
  State<BlockBreakerPage> createState() => _BlockBreakerState();
}

class _BlockBreakerState extends State<BlockBreakerPage>
    with SingleTickerProviderStateMixin {
  static const int _brickCols = 7;
  static const double _paddleW = 80, _paddleH = 12, _ballR = 8;

  int _level = 1;
  int _lives = 3;
  int _score = 0;
  int _bestScore = 0;
  int _totalPlayed = 0;
  bool _running = false;
  bool _gameOver = false;
  bool _won = false;
  late final String _bgAsset;

  double _pw = 300, _ph = 500;
  double _paddleX = 110;
  double _ballX = 150, _ballY = 400;
  double _vx = 3, _vy = -4;
  late List<List<bool>> _bricks;
  late List<List<Color>> _brickColors;
  int _brickRows = 3;

  late AnimationController _ac;

  static const _rowColors = [
    Color(0xFFEF5350),
    Color(0xFFFF9800),
    Color(0xFFFFEB3B),
    Color(0xFF66BB6A),
    Color(0xFF42A5F5),
    Color(0xFFAB47BC),
  ];

  double get _ballSpeed => 3.5 + _level * 0.4;

  @override
  void initState() {
    super.initState();
    _bgAsset = randomO2GameBackground();
    _ac =
        AnimationController(
            vsync: this,
            duration: const Duration(milliseconds: 16),
          )
          ..addListener(_tick)
          ..repeat();
    _loadDB();
    GameSoundsService.instance.playBackgroundMusic(
      'sounds/game_arcade_bgm.ogg',
    );
  }

  Future<void> _loadDB() async {
    final rec = await GameProgressDB.instance.load('block_breaker');
    if (!mounted) return;
    setState(() {
      _level = (rec['level'] as int?) ?? 1;
      _bestScore = (rec['bestScore'] as int?) ?? 0;
      _totalPlayed = (rec['totalPlayed'] as int?) ?? 0;
    });
    _buildLevel();
  }

  Future<void> _saveDB() async {
    _totalPlayed++;
    if (_score > _bestScore) _bestScore = _score;
    await GameProgressDB.instance.save(
      'block_breaker',
      level: _level,
      bestScore: _bestScore,
      totalPlayed: _totalPlayed,
    );
  }

  void _buildLevel() {
    _brickRows = min(2 + _level, 6);
    _bricks = List.generate(_brickRows, (_) => List.filled(_brickCols, true));
    _brickColors = List.generate(
      _brickRows,
      (r) => List.filled(_brickCols, _rowColors[r % _rowColors.length]),
    );
    _resetBall();
    _won = false;
    _running = false;
  }

  void _resetBall() {
    _ballX = _pw / 2;
    _ballY = _ph * 0.75;
    _paddleX = _pw / 2 - _paddleW / 2;
    final angle = (Random().nextDouble() * 60 - 30) * (pi / 180);
    _vx = _ballSpeed * sin(angle);
    _vy = -_ballSpeed * cos(angle).abs();
  }

  void _tick() {
    if (!_running || _gameOver || _won) return;
    setState(() {
      _ballX += _vx;
      _ballY += _vy;

      if (_ballX - _ballR <= 0) {
        _ballX = _ballR;
        _vx = _vx.abs();
      }
      if (_ballX + _ballR >= _pw) {
        _ballX = _pw - _ballR;
        _vx = -_vx.abs();
      }
      if (_ballY - _ballR <= 0) {
        _ballY = _ballR;
        _vy = _vy.abs();
      }

      if (_ballY + _ballR >= _ph - _paddleH - 10 &&
          _ballX >= _paddleX &&
          _ballX <= _paddleX + _paddleW &&
          _vy > 0) {
        final rel = (_ballX - (_paddleX + _paddleW / 2)) / (_paddleW / 2);
        _vx = rel * _ballSpeed * 1.2;
        _vy = -_ballSpeed;
        _ballY = _ph - _paddleH - 10 - _ballR;
      }

      if (_ballY - _ballR > _ph) {
        _lives--;
        if (_lives <= 0) {
          _saveDB();
          _gameOver = true;
          _running = false;
          return;
        }
        _resetBall();
        _running = false;
      }

      final brickW = _pw / _brickCols;
      const brickH = 22.0, brickTop = 60.0;
      for (int r = 0; r < _brickRows; r++) {
        for (int c = 0; c < _brickCols; c++) {
          if (!_bricks[r][c]) continue;
          final bx = c * brickW, by = brickTop + r * (brickH + 4);
          if (_ballX + _ballR > bx &&
              _ballX - _ballR < bx + brickW &&
              _ballY + _ballR > by &&
              _ballY - _ballR < by + brickH) {
            _bricks[r][c] = false;
            _score += 10 + _level * 3;
            final overlapLeft = (_ballX + _ballR) - bx;
            final overlapRight = (bx + brickW) - (_ballX - _ballR);
            final overlapTop = (_ballY + _ballR) - by;
            final overlapBottom = (by + brickH) - (_ballY - _ballR);
            final minH = min(overlapLeft, overlapRight);
            final minV = min(overlapTop, overlapBottom);
            if (minH < minV)
              _vx = -_vx;
            else
              _vy = -_vy;
          }
        }
      }

      if (_bricks.every((row) => row.every((b) => !b))) {
        _level++;
        _won = true;
        _running = false;
        _saveDB();
      }
    });
  }

  void _movePaddle(double dx) {
    setState(() {
      _paddleX = (_paddleX + dx).clamp(0, _pw - _paddleW);
    });
  }

  @override
  void dispose() {
    _ac.dispose();
    GameSoundsService.instance.stopBackgroundMusic();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Block Breaker — $_score pts',
          style: GoogleFonts.outfit(
            color: Colors.cyanAccent,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: Stack(
        children: [
          GameBackdrop(
            asset: _bgAsset,
            glowColor: Colors.cyanAccent,
            surfaceTint: const Color(0xFF001420),
          ),
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (int i = 0; i < 3; i++)
                      Text(
                        i < _lives ? '❤️' : '🖤',
                        style: const TextStyle(fontSize: 18),
                      ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.cyanAccent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'LVL $_level',
                        style: GoogleFonts.outfit(
                          color: Colors.cyanAccent,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '🏆 $_bestScore',
                      style: GoogleFonts.outfit(
                        color: Colors.amberAccent,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (_, constraints) {
                    _pw = constraints.maxWidth;
                    _ph = constraints.maxHeight;
                    return GestureDetector(
                      onHorizontalDragUpdate: (d) {
                        _movePaddle(d.delta.dx);
                        if (!_running && !_gameOver && !_won) {
                          _running = true;
                        }
                      },
                      onTapDown: (_) {
                        if (!_running && !_gameOver && !_won)
                          setState(() => _running = true);
                      },
                      child: CustomPaint(
                        size: Size(_pw, _ph),
                        painter: _BreakerPainter(
                          pw: _pw,
                          ph: _ph,
                          paddleX: _paddleX,
                          paddleW: _paddleW,
                          paddleH: _paddleH,
                          ballX: _ballX,
                          ballY: _ballY,
                          ballR: _ballR,
                          bricks: _bricks,
                          brickColors: _brickColors,
                          brickCols: _brickCols,
                          brickRows: _brickRows,
                        ),
                        child: (_gameOver || _won || !_running)
                            ? Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (_gameOver)
                                      Text(
                                        'Game Over!',
                                        style: GoogleFonts.outfit(
                                          color: Colors.redAccent,
                                          fontSize: 28,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    if (_won)
                                      Text(
                                        'Level Clear! 🎉',
                                        style: GoogleFonts.outfit(
                                          color: Colors.greenAccent,
                                          fontSize: 28,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    if (!_running && !_gameOver && !_won)
                                      Text(
                                        'Tap to Start',
                                        style: GoogleFonts.outfit(
                                          color: Colors.white.withValues(
                                            alpha: 0.7,
                                          ),
                                          fontSize: 22,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    if (_gameOver || _won) ...[
                                      const SizedBox(height: 8),
                                      Text(
                                        'Score: $_score',
                                        style: GoogleFonts.outfit(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 20),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.cyanAccent,
                                          foregroundColor: Colors.black,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 36,
                                            vertical: 14,
                                          ),
                                        ),
                                        onPressed: () {
                                          if (_gameOver)
                                            setState(() {
                                              _lives = 3;
                                              _score = 0;
                                              _level = 1;
                                              _buildLevel();
                                            });
                                          else
                                            setState(() => _buildLevel());
                                        },
                                        child: Text(
                                          _gameOver ? 'New Game' : 'Next Level',
                                          style: GoogleFonts.outfit(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 16,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              )
                            : const SizedBox.expand(),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BreakerPainter extends CustomPainter {
  final double pw, ph, paddleX, paddleW, paddleH, ballX, ballY, ballR;
  final List<List<bool>> bricks;
  final List<List<Color>> brickColors;
  final int brickCols, brickRows;

  const _BreakerPainter({
    required this.pw,
    required this.ph,
    required this.paddleX,
    required this.paddleW,
    required this.paddleH,
    required this.ballX,
    required this.ballY,
    required this.ballR,
    required this.bricks,
    required this.brickColors,
    required this.brickCols,
    required this.brickRows,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final brickW = pw / brickCols;
    const brickH = 22.0, brickTop = 60.0;

    for (int r = 0; r < brickRows; r++) {
      for (int c = 0; c < brickCols; c++) {
        if (!bricks[r][c]) continue;
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            c * brickW + 2,
            brickTop + r * (brickH + 4),
            brickW - 4,
            brickH,
          ),
          const Radius.circular(6),
        );
        canvas.drawRRect(rect, Paint()..color = brickColors[r][c]);
        canvas.drawRRect(
          rect,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.15)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1,
        );
      }
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(paddleX, ph - paddleH - 10, paddleW, paddleH),
        const Radius.circular(8),
      ),
      Paint()
        ..shader =
            const LinearGradient(
              colors: [Colors.cyanAccent, Colors.blueAccent],
            ).createShader(
              Rect.fromLTWH(paddleX, ph - paddleH - 10, paddleW, paddleH),
            ),
    );

    canvas.drawCircle(
      Offset(ballX, ballY),
      ballR,
      Paint()
        ..color = Colors.white
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawCircle(
      Offset(ballX, ballY),
      ballR,
      Paint()..color = Colors.cyanAccent,
    );
  }

  @override
  bool shouldRepaint(_BreakerPainter old) => true;
}
