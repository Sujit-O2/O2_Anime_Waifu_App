import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';

/// DailyQuoteWidget — Shows a random inspirational quote with premium glass UI.
class DailyQuoteWidget extends StatefulWidget {
  const DailyQuoteWidget({super.key});

  @override
  State<DailyQuoteWidget> createState() => _DailyQuoteWidgetState();
}

class _DailyQuoteWidgetState extends State<DailyQuoteWidget> {
  late _Quote _currentQuote;
  final _random = Random();

  static const _quotes = [
    _Quote('The only way to do great work is to love what you do.', 'Steve Jobs'),
    _Quote('In the middle of difficulty lies opportunity.', 'Albert Einstein'),
    _Quote('Life is what happens when you\'re busy making other plans.', 'John Lennon'),
    _Quote('The future belongs to those who believe in the beauty of their dreams.', 'Eleanor Roosevelt'),
    _Quote('It does not matter how slowly you go as long as you do not stop.', 'Confucius'),
    _Quote('Believe you can and you\'re halfway there.', 'Theodore Roosevelt'),
    _Quote('Success is not final, failure is not fatal: it is the courage to continue that counts.', 'Winston Churchill'),
    _Quote('The best time to plant a tree was 20 years ago. The second best time is now.', 'Chinese Proverb'),
    _Quote('Your time is limited, don\'t waste it living someone else\'s life.', 'Steve Jobs'),
    _Quote('Dream big, start small, act now.', 'Robin Sharma'),
    _Quote('The only impossible journey is the one you never begin.', 'Tony Robbins'),
    _Quote('What we think, we become.', 'Buddha'),
    _Quote('Stay hungry, stay foolish.', 'Steve Jobs'),
    _Quote('Be the change you wish to see in the world.', 'Mahatma Gandhi'),
    _Quote('Happiness is not something ready made. It comes from your own actions.', 'Dalai Lama'),
  ];

  @override
  void initState() {
    super.initState();
    _currentQuote = _quotes[_random.nextInt(_quotes.length)];
  }

  void _nextQuote() {
    HapticFeedback.lightImpact();
    setState(() {
      _currentQuote = _quotes[_random.nextInt(_quotes.length)];
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _nextQuote,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF8B5CF6).withValues(alpha: 0.06),
              const Color(0xFF8B5CF6).withValues(alpha: 0.02),
            ],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: const Color(0xFF8B5CF6).withValues(alpha: 0.1),
            width: 0.8,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF8B5CF6).withValues(alpha: 0.04),
              blurRadius: 12,
              spreadRadius: -4,
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 10,
              spreadRadius: -4,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: const Color(0xFF8B5CF6).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(
                    Icons.format_quote_rounded,
                    color: const Color(0xFF8B5CF6).withValues(alpha: 0.8),
                    size: 13,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'QUOTE',
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.4),
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    Share.share(
                      '"${_currentQuote.text}" — ${_currentQuote.author}',
                    );
                  },
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(
                      Icons.share_rounded,
                      color: Colors.white.withValues(alpha: 0.4),
                      size: 13,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 400),
              child: Text(
                _currentQuote.text,
                key: ValueKey(_currentQuote.text),
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  height: 1.5,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '— ${_currentQuote.author}',
              style: GoogleFonts.outfit(
                color: const Color(0xFF8B5CF6).withValues(alpha: 0.6),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Quote {
  final String text;
  final String author;
  const _Quote(this.text, this.author);
}
