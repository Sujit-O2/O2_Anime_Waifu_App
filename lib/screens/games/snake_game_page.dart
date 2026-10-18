import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/games_gamification/game_sounds_service.dart';
import 'package:anime_waifu/services/games_gamification/game_progress_db.dart';
import 'package:anime_waifu/screens/games/game_common.dart';

class SnakeGamePage extends StatefulWidget {
  const SnakeGamePage({super.key});
  @override
  State<SnakeGamePage> createState() => _SnakeGameState();
}

class _SnakeGameState extends State<SnakeGamePage> {
  static const int cols = 20, rows = 30;
  List<Point<int>> _snake = [];
  Point<int> _food = const Point(10, 15);
  Point<int> _dir = const Point(1, 0);
  Point<int>? _pendingDir;
  Timer? _timer;
  int _score = 0;
  int _lives = 3;
  int _level = 1;
  int _bestScore = 0;
  bool _running = false, _dead = false;
  bool _bgMusicEnabled = true;
  final Random _rng = Random();
  late final String _bgAsset;

  int get _tickMs => max(80, 160 - _level * 8);

  @override
  void initState() {
    super.initState();
    _bgAsset = randomO2GameBackground();
    _loadDB();
    _resetSnake();
    _initSound();
  }

  Future<void> _initSound() async {
    await GameSoundsService.instance.initialize();
    if (mounted) {
      await GameSoundsService.instance.playBackgroundMusic(
        'sounds/game_arcade_bgm.ogg',
      );
    }
  }

  Future<void> _loadDB() async {
    final rec = await GameProgressDB.instance.load('snake');
    if (!mounted) return;
    setState(() {
      _level = (rec['level'] as int?) ?? 1;
      _bestScore = (rec['bestScore'] as int?) ?? 0;
    });
  }

  void _resetSnake() {
    _snake = [const Point(10, 10), const Point(9, 10), const Point(8, 10)];
    _dir = const Point(1, 0);
    _pendingDir = null;
    _dead = false;
    _running = false;
    _placeFood();
  }

  void _newGame() {
    _score = 0;
    _lives = 3;
    _level = 1;
    _resetSnake();
  }

  void _startGame() {
    setState(() => _running = true);
    _timer?.cancel();
    _timer = Timer.periodic(Duration(milliseconds: _tickMs), (_) => _tick());
  }

  void _tick() {
    if (!mounted) return;
    if (_pendingDir != null) {
      _dir = _pendingDir!;
      _pendingDir = null;
    }
    if (_snake.isEmpty) return;
    final head = Point(_snake.first.x + _dir.x, _snake.first.y + _dir.y);
    if (head.x < 0 ||
        head.x >= cols ||
        head.y < 0 ||
        head.y >= rows ||
        _snake.any((s) => s == head)) {
      _timer?.cancel();
      _lives--;
      if (_lives <= 0) {
        _saveDB();
        setState(() {
          _dead = true;
          _running = false;
        });
      } else {
        setState(() {
          _dead = false;
          _running = false;
        });
      }
      return;
    }
    setState(() {
      _snake.insert(0, head);
      if (head == _food) {
        _score++;
        _level = max(1, _score ~/ 5 + 1);
        _placeFood();
        _timer?.cancel();
        _timer = Timer.periodic(
          Duration(milliseconds: _tickMs),
          (_) => _tick(),
        );
      } else {
        _snake.removeLast();
      }
    });
  }

  Future<void> _saveDB() async {
    if (_score > _bestScore) _bestScore = _score;
    await GameProgressDB.instance.save(
      'snake',
      level: _level,
      bestScore: _bestScore,
    );
  }

  void _placeFood() {
    Point<int> p;
    do {
      p = Point(_rng.nextInt(cols), _rng.nextInt(rows));
    } while (_snake.any((s) => s == p));
    _food = p;
  }

  void _turn(Point<int> newDir) {
    if (newDir.x != -_dir.x || newDir.y != -_dir.y) _pendingDir = newDir;
  }

  @override
  void dispose() {
    _timer?.cancel();
    GameSoundsService.instance.stopBackgroundMusic();
    super.dispose();
  }

  Widget _livesRow() => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (int i = 0; i < 3; i++)
        Text(i < _lives ? '❤️' : '🖤', style: const TextStyle(fontSize: 18)),
      const SizedBox(width: 12),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.greenAccent.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          'LVL $_level',
          style: GoogleFonts.outfit(
            color: Colors.greenAccent,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ) /* TODO(i18n) */,
        ),
      ),
      const SizedBox(width: 8),
      Text(
        '🏆 $_bestScore',
        style: GoogleFonts.outfit(
          color: Colors.amberAccent,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ) /* TODO(i18n) */,
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: TweenAnimationBuilder<int>(
          tween: IntTween(begin: 0, end: _score),
          duration: const Duration(milliseconds: 300),
          builder: (_, v, _) => Text(
            'Snake — $v pts',
            style: GoogleFonts.outfit(
              color: Colors.greenAccent,
              fontWeight: FontWeight.w800,
            ) /* TODO(i18n) */,
          ),
        ),
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.music_note_rounded,
              color: Colors.greenAccent,
            ),
            onPressed: () {
              if (_bgMusicEnabled)
                GameSoundsService.instance.pauseBackgroundMusic();
              else
                GameSoundsService.instance.resumeBackgroundMusic();
              setState(() => _bgMusicEnabled = !_bgMusicEnabled);
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          GameBackdrop(
            asset: _bgAsset,
            glowColor: Colors.greenAccent,
            surfaceTint: const Color(0xFF060D12),
          ),
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: _livesRow(),
              ),
              Expanded(
                child: GestureDetector(
                  onHorizontalDragUpdate: (d) => _turn(
                    d.delta.dx > 0 ? const Point(1, 0) : const Point(-1, 0),
                  ),
                  onVerticalDragUpdate: (d) => _turn(
                    d.delta.dy > 0 ? const Point(0, 1) : const Point(0, -1),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: LayoutBuilder(
                        builder: (_, constraints) {
                          return SizedBox(
                            width: constraints.maxWidth,
                            height: constraints.maxHeight,
                            child: CustomPaint(
                              size: Size(
                                constraints.maxWidth,
                                constraints.maxHeight,
                              ),
                              painter: _SnakePainter(_snake, _food, cols, rows),
                              child: (_dead || !_running)
                                  ? Center(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (_dead)
                                            Text(
                                              _lives <= 0
                                                  ? 'Game Over!'
                                                  : 'Ouch! $_lives lives left',
                                              style: GoogleFonts.outfit(
                                                color: Colors.redAccent,
                                                fontSize: 28,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                          const SizedBox(height: 16),
                                          ElevatedButton(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  Colors.greenAccent,
                                              foregroundColor: Colors.black,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 36,
                                                    vertical: 14,
                                                  ),
                                            ),
                                            onPressed: () {
                                              if (_lives <= 0) {
                                                setState(() => _newGame());
                                              } else {
                                                setState(() => _resetSnake());
                                              }
                                              _startGame();
                                            },
                                            child: Text(
                                              _lives <= 0
                                                  ? 'New Game'
                                                  : (_dead
                                                        ? 'Try Again'
                                                        : 'Start'),
                                              style: GoogleFonts.outfit(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 16,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  : const SizedBox.expand(),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: Column(
                  children: [
                    _dpadBtn(
                      Icons.keyboard_arrow_up_rounded,
                      const Point(0, -1),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _dpadBtn(
                          Icons.keyboard_arrow_left_rounded,
                          const Point(-1, 0),
                        ),
                        const SizedBox(width: 56),
                        _dpadBtn(
                          Icons.keyboard_arrow_right_rounded,
                          const Point(1, 0),
                        ),
                      ],
                    ),
                    _dpadBtn(
                      Icons.keyboard_arrow_down_rounded,
                      const Point(0, 1),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dpadBtn(IconData icon, Point<int> dir) {
    return IconButton(
      icon: Icon(icon, color: Colors.greenAccent, size: 40),
      onPressed: () {
        if (!_running && !_dead) _startGame();
        _turn(dir);
      },
    );
  }
}

class _SnakePainter extends CustomPainter {
  final List<Point<int>> snake;
  final Point<int> food;
  final int cols, rows;
  _SnakePainter(this.snake, this.food, this.cols, this.rows);

  @override
  void paint(Canvas canvas, Size size) {
    final cw = size.width / cols, ch = size.height / rows;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = const Color(0xFF0D1F1A),
    );
    canvas.drawCircle(
      Offset((food.x + 0.5) * cw, (food.y + 0.5) * ch),
      min(cw, ch) * 0.42,
      Paint()..color = Colors.redAccent,
    );
    for (int i = 0; i < snake.length; i++) {
      final s = snake[i];
      final t = 1 - (i / snake.length * 0.6);
      final p = Paint()
        ..color =
            Color.lerp(
              Colors.greenAccent,
              Colors.green[900] ?? Colors.green,
              1 - t,
            ) ??
            Colors.greenAccent;
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(s.x * cw + 1, s.y * ch + 1, cw - 2, ch - 2),
        Radius.circular(min(cw, ch) * 0.3),
      );
      canvas.drawRRect(r, p);
    }
  }

  @override
  bool shouldRepaint(_SnakePainter old) => true;
}
