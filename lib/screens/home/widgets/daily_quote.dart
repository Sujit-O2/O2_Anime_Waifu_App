import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class DailyQuote extends StatefulWidget {
  const DailyQuote({super.key});

  @override
  State<DailyQuote> createState() => _DailyQuoteState();
}

class _DailyQuoteState extends State<DailyQuote> {
  String _quote = '';
  String _author = '';

  static final _quotes = [
    const _QuotePair('The only way to do great work is to love what you do.', 'Steve Jobs'),
    const _QuotePair('Innovation distinguishes between a leader and a follower.', 'Steve Jobs'),
    const _QuotePair('Stay hungry, stay foolish.', 'Stewart Brand'),
    const _QuotePair('Life is what happens when you are busy making other plans.', 'John Lennon'),
    const _QuotePair('The future belongs to those who believe in the beauty of their dreams.', 'Eleanor Roosevelt'),
    const _QuotePair('It is during our darkest moments that we must focus to see the light.', 'Aristotle'),
    const _QuotePair('The best time to plant a tree was 20 years ago. The second best time is now.', 'Chinese Proverb'),
    const _QuotePair('Your time is limited, do not waste it living someone else life.', 'Steve Jobs'),
    const _QuotePair('If life were predictable it would cease to be life, be without flavor.', 'Eleanor Roosevelt'),
    const _QuotePair('In the middle of difficulty lies opportunity.', 'Albert Einstein'),
    const _QuotePair('Code is like humor. When you have to explain it, it is bad.', 'Cory House'),
    const _QuotePair('First, solve the problem. Then, write the code.', 'John Johnson'),
    const _QuotePair('The best error message is the one that never shows up.', 'Thomas Fuchs'),
    const _QuotePair('Talk is cheap. Show me the code.', 'Linus Torvalds'),
    const _QuotePair('Any fool can write code that a computer can understand. Good programmers write code that humans can understand.', 'Martin Fowler'),
    const _QuotePair('Programs must be written for people to read, and only incidentally for machines to execute.', 'Harold Abelson'),
    const _QuotePair('Simplicity is the soul of efficiency.', 'Austin Freeman'),
    const _QuotePair('Make it work, make it right, make it fast.', 'Kent Beck'),
  ];

  @override
  void initState() {
    super.initState();
    _pickQuote();
  }

  void _pickQuote() {
    final dayOfYear = DateTime.now().difference(DateTime(DateTime.now().year)).inDays;
    final pair = _quotes[dayOfYear % _quotes.length];
    _quote = pair.quote;
    _author = pair.author;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          setState(() {
            final r = Random();
            final pair = _quotes[r.nextInt(_quotes.length)];
            _quote = pair.quote;
            _author = pair.author;
          });
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFFFF0057).withValues(alpha: 0.08),
                const Color(0xFFAA00FF).withValues(alpha: 0.04),
              ],
            ),
            border: Border.all(
              color: const Color(0xFFFF0057).withValues(alpha: 0.12),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.format_quote_rounded,
                    color: const Color(0xFFFF0057).withValues(alpha: 0.5),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'DAILY QUOTE',
                    style: GoogleFonts.outfit(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFFFF0057).withValues(alpha: 0.5),
                      letterSpacing: 1.5,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.refresh_rounded,
                    color: Colors.white.withValues(alpha: 0.2),
                    size: 14,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                _quote,
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: Colors.white.withValues(alpha: 0.75),
                  height: 1.5,
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '— $_author',
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: 0.4),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuotePair {
  final String quote;
  final String author;
  const _QuotePair(this.quote, this.author);
}
