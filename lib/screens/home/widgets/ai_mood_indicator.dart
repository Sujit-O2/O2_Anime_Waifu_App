import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AiMoodIndicator extends StatefulWidget {
  const AiMoodIndicator({super.key});

  @override
  State<AiMoodIndicator> createState() => _AiMoodIndicatorState();
}

class _AiMoodIndicatorState extends State<AiMoodIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _glowAnimation;
  String _mood = '';
  String _emoji = '';
  Color _moodColor = const Color(0xFF00D1FF);

  static const _moods = [
    _MoodState('Focused', '🎯', Color(0xFF00D1FF)),
    _MoodState('Creative', '🎨', Color(0xFFAA00FF)),
    _MoodState('Playful', '⚡', Color(0xFFFF0057)),
    _MoodState('Chill', '🌊', Color(0xFF4CAF50)),
    _MoodState('Hype', '🔥', Color(0xFFFF9800)),
    _MoodState('Zen', '🧘', Color(0xFF00D1FF)),
    _MoodState('Sassy', '💅', Color(0xFFE91E63)),
    _MoodState('Curious', '🔍', Color(0xFF2196F3)),
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
    _glowAnimation = Tween<double>(begin: 0.3, end: 0.8).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    _pickMood();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _pickMood() {
    final hour = DateTime.now().hour;
    _MoodState state;
    if (hour >= 6 && hour < 12) {
      state = _moods[0]; // Focused in morning
    } else if (hour >= 12 && hour < 17) {
      state = _moods[1]; // Creative afternoon
    } else if (hour >= 17 && hour < 21) {
      state = _moods[2]; // Playful evening
    } else {
      state = _moods[3]; // Chill night
    }
    _mood = state.mood;
    _emoji = state.emoji;
    _moodColor = state.color;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: AnimatedBuilder(
        animation: _glowAnimation,
        builder: (context, child) {
          return GestureDetector(
            onTap: () {
              setState(() {
                final r = Random();
                final state = _moods[r.nextInt(_moods.length)];
                _mood = state.mood;
                _emoji = state.emoji;
                _moodColor = state.color;
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: _moodColor.withValues(alpha: 0.08),
                border: Border.all(
                  color: _moodColor.withValues(
                    alpha: 0.15 + (_glowAnimation.value * 0.15),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Text(
                    _emoji,
                    style: const TextStyle(fontSize: 20),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AI MOOD',
                        style: GoogleFonts.outfit(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.3),
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _mood,
                        style: GoogleFonts.outfit(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _moodColor,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _moodColor,
                      boxShadow: [
                        BoxShadow(
                          color: _moodColor.withValues(
                            alpha: _glowAnimation.value,
                          ),
                          blurRadius: 8,
                          spreadRadius: 2,
                        ),
                      ],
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
}

class _MoodState {
  final String mood;
  final String emoji;
  final Color color;
  const _MoodState(this.mood, this.emoji, this.color);
}
