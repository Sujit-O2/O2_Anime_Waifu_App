import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class AsciiArtWidget extends StatefulWidget {
  const AsciiArtWidget({super.key});

  @override
  State<AsciiArtWidget> createState() => _AsciiArtWidgetState();
}

class _AsciiArtWidgetState extends State<AsciiArtWidget> {
  String _currentArt = '';
  int _currentIndex = 0;

  static const _arts = [
    _AsciiEntry(
      name: 'Cat',
      art: '''
  /\\_/\\
 ( o.o )
  > ^ <
 /|   |\\
(_|   |_)''',
    ),
    _AsciiEntry(
      name: 'Robot',
      art: '''
   [=====]
  /|     |\\
 / |     | \\
|  |     |  |
 \\  \\___/  /
  \\_______/
   ||   ||
   ||   ||
  _||   ||_''',
    ),
    _AsciiEntry(
      name: 'Flower',
      art: '''
    \\
     \\
      @---@
     ( o o )
      \\   /
       | |
       |-|
      /   \\
     /     \\
    |       |''',
    ),
    _AsciiEntry(
      name: 'Skull',
      art: '''
     _____
    /     \\
   | () () |
   |   ^   |
   |  \\_/  |
    \\_____/
     || ||
     || ||''',
    ),
    _AsciiEntry(
      name: 'Heart',
      art: '''
   \\       /
    \\     /
     \\   /
      \\ /
       V
      / \\
     /   \\
    /     \\
   /       \\''',
    ),
    _AsciiEntry(
      name: 'Star',
      art: '''
       *
      / \\
     /   \\
    /     \\
   *-------*
    \\     /
     \\   /
      \\ /
       *''',
    ),
    _AsciiEntry(
      name: 'Ghost',
      art: '''
     .-.
    (o o)
    | O |
    |   |
    |   |
    '---' ''',
    ),
    _AsciiEntry(
      name: 'Coffee',
      art: '''
       ( (
        ) )
      ........
      |      |]
      \\      /
       `----' ''',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _currentArt = _arts[0].art;
  }

  void _nextArt() {
    HapticFeedback.lightImpact();
    setState(() {
      _currentIndex = (_currentIndex + 1) % _arts.length;
      _currentArt = _arts[_currentIndex].art;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: GestureDetector(
        onTap: _nextArtArt,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: Colors.white.withValues(alpha: 0.04),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.06),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.terminal_rounded,
                    color: Colors.white.withValues(alpha: 0.3),
                    size: 14,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'ASCII ART',
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.3),
                      letterSpacing: 1.5,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      color: const Color(0xFFAA00FF).withValues(alpha: 0.15),
                    ),
                    child: Text(
                      _arts[_currentIndex].name,
                      style: GoogleFonts.outfit(
                        fontSize: 10,
                        color: const Color(0xFFAA00FF),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.refresh_rounded,
                    color: Colors.white.withValues(alpha: 0.2),
                    size: 14,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SelectableText(
                _currentArt,
                style: GoogleFonts.firaCode(
                  fontSize: 11,
                  color: const Color(0xFF4CAF50).withValues(alpha: 0.8),
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _nextArtArt() {
    _nextArt();
  }
}

class _AsciiEntry {
  final String name;
  final String art;
  const _AsciiEntry({required this.name, required this.art});
}
