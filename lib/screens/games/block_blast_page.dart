import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/games_gamification/game_sounds_service.dart';
import 'package:anime_waifu/services/games_gamification/game_progress_db.dart';
import 'package:anime_waifu/screens/games/game_common.dart';

class BlockBlastPage extends StatefulWidget {
  const BlockBlastPage({super.key});
  @override
  State<BlockBlastPage> createState() => _BlockBlastState();
}

class _BlockBlastState extends State<BlockBlastPage> {
  static const int _cols = 8, _rows = 8;
  static const double _cellSize = 38.0;

  static const _shapes = [
    [
      [0, 0],
      [0, 1],
      [0, 2],
    ],
    [
      [0, 0],
      [1, 0],
      [2, 0],
    ],
    [
      [0, 0],
      [0, 1],
      [1, 0],
      [1, 1],
    ],
    [
      [0, 0],
      [0, 1],
      [0, 2],
      [1, 0],
    ],
    [
      [0, 0],
      [0, 1],
      [0, 2],
      [1, 2],
    ],
    [
      [0, 0],
      [1, 0],
      [1, 1],
      [2, 1],
    ],
    [
      [0, 1],
      [1, 0],
      [1, 1],
      [2, 0],
    ],
    [
      [0, 0],
      [0, 1],
    ],
    [
      [0, 0],
      [1, 0],
    ],
    [
      [0, 0],
    ],
  ];

  static const _pieceColors = [
    Color(0xFFFF6F00),
    Color(0xFF00B0FF),
    Color(0xFFAB47BC),
    Color(0xFF26C6DA),
    Color(0xFFEC407A),
    Color(0xFF66BB6A),
    Color(0xFFFFCA28),
    Color(0xFFEF5350),
  ];

  int _level = 1, _lives = 3, _score = 0, _bestScore = 0, _totalPlayed = 0;
  bool _gameOver = false;
  late final String _bgAsset;
  late List<List<int>> _grid;
  late List<List<List<int>>> _pieces;
  late List<Color> _pieceColorList;

  int? _hoverPiece;
  int _ghostRow = 0, _ghostCol = 0;
  bool _ghostValid = false;

  final _boardKey = GlobalKey();

  final Random _rng = Random();

  @override
  void initState() {
    super.initState();
    _bgAsset = randomO2GameBackground();
    _loadDB();
    GameSoundsService.instance.playBackgroundMusic(
      'sounds/game_puzzle_bgm.ogg',
    );
  }

  @override
  void dispose() {
    GameSoundsService.instance.stopBackgroundMusic();
    super.dispose();
  }

  Future<void> _loadDB() async {
    final rec = await GameProgressDB.instance.load('block_blast');
    if (!mounted) return;
    setState(() {
      _level = (rec['level'] as int?) ?? 1;
      _bestScore = (rec['bestScore'] as int?) ?? 0;
      _totalPlayed = (rec['totalPlayed'] as int?) ?? 0;
    });
    _newGame();
  }

  Future<void> _saveDB() async {
    _totalPlayed++;
    if (_score > _bestScore) _bestScore = _score;
    await GameProgressDB.instance.save(
      'block_blast',
      level: _level,
      bestScore: _bestScore,
      totalPlayed: _totalPlayed,
    );
  }

  void _newGame() {
    _grid = List.generate(_rows, (_) => List.filled(_cols, -1));
    final prefill = min((_level - 1) * 3, 20);
    for (int i = 0; i < prefill; i++) {
      _grid[_rng.nextInt(_rows)][_rng.nextInt(_cols)] = _rng.nextInt(
        _pieceColors.length,
      );
    }
    _spawnPieces();
    _gameOver = false;
  }

  void _spawnPieces({int depth = 0}) {
    _pieces = List.generate(
      3,
      (_) => _shapes[_rng.nextInt(_shapes.length)]
          .map((r) => List<int>.from(r))
          .toList(),
    );
    _pieceColorList = List.generate(
      3,
      (_) => _pieceColors[_rng.nextInt(_pieceColors.length)],
    );
    _hoverPiece = null;
    if (!_canPlaceAny()) {
      if (depth == 0) _lives--;
      if (_lives <= 0 || depth > 5) {
        _saveDB();
        if (mounted) setState(() => _gameOver = true);
        return;
      }
      if (mounted) _spawnPieces(depth: depth + 1);
    }
  }

  bool _canPlaceAny() {
    for (int p = 0; p < _pieces.length; p++) {
      if (_pieces[p].isEmpty) continue;
      for (int r = 0; r < _rows; r++) {
        for (int c = 0; c < _cols; c++) {
          if (_fits(_pieces[p], r, c)) return true;
        }
      }
    }
    return false;
  }

  bool _fits(List<List<int>> shape, int row, int col) {
    for (final cell in shape) {
      final r = row + cell[0], c = col + cell[1];
      if (r < 0 || r >= _rows || c < 0 || c >= _cols || _grid[r][c] != -1)
        return false;
    }
    return true;
  }

  void _place(int pieceIdx, int row, int col) {
    if (!_fits(_pieces[pieceIdx], row, col)) return;
    final colorIdx = _pieceColors.indexOf(_pieceColorList[pieceIdx]);
    for (final cell in _pieces[pieceIdx]) {
      _grid[row + cell[0]][col + cell[1]] = colorIdx;
    }
    _pieces[pieceIdx] = [];
    _clearLines();
    _score += 10 + _level * 2;
    if (_pieces.every((p) => p.isEmpty)) {
      _level++;
      _saveDB();
      _spawnPieces();
    }
    if (mounted) setState(() {});
  }

  void _clearLines() {
    int cleared = 0;
    for (int r = 0; r < _rows; r++) {
      if (_grid[r].every((c) => c != -1)) {
        _grid[r] = List.filled(_cols, -1);
        cleared++;
      }
    }
    for (int c = 0; c < _cols; c++) {
      if (List.generate(_rows, (r) => _grid[r][c]).every((v) => v != -1)) {
        for (int r = 0; r < _rows; r++) {
          _grid[r][c] = -1;
        }
        cleared++;
      }
    }
    if (cleared > 0) _score += cleared * 50 + cleared * cleared * 10;
  }

  (int, int) _globalToGrid(Offset global) {
    final box = _boardKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return (0, 0);
    final local = box.globalToLocal(global);
    final col = ((local.dx - _cellSize / 2) / _cellSize).round().clamp(
      0,
      _cols - 1,
    );
    final row = ((local.dy - _cellSize / 2) / _cellSize).round().clamp(
      0,
      _rows - 1,
    );
    return (row, col);
  }

  void _onDragUpdate(int pieceIdx, Offset global) {
    final (row, col) = _globalToGrid(global);
    final valid = _fits(_pieces[pieceIdx], row, col);
    setState(() {
      _hoverPiece = pieceIdx;
      _ghostRow = row;
      _ghostCol = col;
      _ghostValid = valid;
    });
  }

  void _onDragEnd(int pieceIdx, Offset global) {
    final (row, col) = _globalToGrid(global);
    if (_fits(_pieces[pieceIdx], row, col)) {
      _place(pieceIdx, row, col);
    }
    setState(() {
      _hoverPiece = null;
    });
  }

  Widget _buildPieceWidget(int pi, {double cellSize = 28.0}) {
    if (_pieces[pi].isEmpty) return const SizedBox(width: 80, height: 80);
    final shape = _pieces[pi];
    final maxR = shape.map((c) => c[0]).reduce(max) + 1;
    final maxC = shape.map((c) => c[1]).reduce(max) + 1;
    return SizedBox(
      width: maxC * cellSize,
      height: maxR * cellSize,
      child: Stack(
        children: shape
            .map(
              (cell) => Positioned(
                left: cell[1] * cellSize,
                top: cell[0] * cellSize,
                child: Container(
                  width: cellSize - 2,
                  height: cellSize - 2,
                  decoration: BoxDecoration(
                    color: _pieceColorList[pi],
                    borderRadius: BorderRadius.circular(4),
                    boxShadow: [
                      BoxShadow(
                        color: _pieceColorList[pi].withValues(alpha: 0.5),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const boardSize = _cellSize * _cols;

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
          /* TODO(i18n) */ 'Block Blast — $_score pts',
          style: GoogleFonts.outfit(
            color: Colors.orangeAccent,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: Stack(
        children: [
          GameBackdrop(
            asset: _bgAsset,
            glowColor: Colors.orangeAccent,
            surfaceTint: const Color(0xFF120800),
          ),
          _gameOver
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        /* TODO(i18n) */ 'Game Over!',
                        style: GoogleFonts.outfit(
                          color: Colors.redAccent,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        /* TODO(i18n) */ 'Score: $_score',
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orangeAccent,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 36,
                            vertical: 14,
                          ),
                        ),
                        onPressed: () => setState(() {
                          _lives = 3;
                          _score = 0;
                          _level = 1;
                          _newGame();
                        }),
                        child: Text(
                          /* TODO(i18n) */ 'Play Again',
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : Column(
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
                              color: Colors.orangeAccent.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              /* TODO(i18n) */ 'LVL $_level',
                              style: GoogleFonts.outfit(
                                color: Colors.orangeAccent,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            /* TODO(i18n) */ '🏆 $_bestScore',
                            style: GoogleFonts.outfit(
                              color: Colors.amberAccent,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Center(
                      child: Container(
                        key: _boardKey,
                        width: boardSize,
                        height: boardSize,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.24),
                          ),
                        ),
                        child: Stack(
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: List.generate(
                                _rows,
                                (r) => Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: List.generate(_cols, (c) {
                                    final colorIdx = _grid[r][c];
                                    bool isGhost = false;
                                    bool ghostOk = false;
                                    if (_hoverPiece != null) {
                                      for (final cell
                                          in _pieces[_hoverPiece!]) {
                                        if (_ghostRow + cell[0] == r &&
                                            _ghostCol + cell[1] == c) {
                                          isGhost = true;
                                          ghostOk = _ghostValid;
                                          break;
                                        }
                                      }
                                    }
                                    return Container(
                                      width: _cellSize,
                                      height: _cellSize,
                                      margin: const EdgeInsets.all(1),
                                      decoration: BoxDecoration(
                                        color: isGhost
                                            ? (ghostOk
                                                  ? _pieceColorList[_hoverPiece!]
                                                        .withValues(alpha: 0.55)
                                                  : Colors.redAccent.withValues(
                                                      alpha: 0.35,
                                                    ))
                                            : colorIdx >= 0
                                            ? _pieceColors[colorIdx]
                                            : Colors.white.withValues(
                                                alpha: 0.04,
                                              ),
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(
                                          color: isGhost
                                              ? (ghostOk
                                                    ? _pieceColorList[_hoverPiece!]
                                                    : Colors.redAccent)
                                              : Colors.white.withValues(
                                                  alpha: 0.08,
                                                ),
                                          width: isGhost ? 1.5 : 0.5,
                                        ),
                                      ),
                                    );
                                  }),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: List.generate(3, (pi) {
                        if (_pieces[pi].isEmpty)
                          return const SizedBox(width: 80, height: 80);
                        return Draggable<int>(
                          data: pi,
                          onDragUpdate: (d) =>
                              _onDragUpdate(pi, d.globalPosition),
                          onDragEnd: (d) => _onDragEnd(pi, d.offset),
                          onDraggableCanceled: (_, _) =>
                              setState(() => _hoverPiece = null),
                          feedback: Opacity(
                            opacity: 0.85,
                            child: _buildPieceWidget(pi, cellSize: _cellSize),
                          ),
                          childWhenDragging: Opacity(
                            opacity: 0.25,
                            child: _buildPieceWidget(pi),
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: _pieceColorList[pi].withValues(
                                  alpha: 0.4,
                                ),
                                width: 1.5,
                              ),
                            ),
                            child: _buildPieceWidget(pi),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      /* TODO(i18n) */ 'Drag pieces onto the board',
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.38),
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
        ],
      ),
    );
  }
}
