import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class WordOfDay extends StatefulWidget {
  const WordOfDay({super.key});

  @override
  State<WordOfDay> createState() => _WordOfDayState();
}

class _WordOfDayState extends State<WordOfDay> {
  String _word = '';
  String _definition = '';
  String _example = '';
  String _partOfSpeech = '';
  bool _expanded = false;

  static const _words = [
    _WordEntry(
      word: 'Ephemeral',
      partOfSpeech: 'adjective',
      definition: 'Lasting for a very short time.',
      example: 'The ephemeral beauty of cherry blossoms makes them more precious.',
    ),
    _WordEntry(
      word: 'Sonder',
      partOfSpeech: 'noun',
      definition: 'The realization that each passerby has a life as vivid and complex as your own.',
      example: 'Walking through the crowd, she felt a deep sense of sonder.',
    ),
    _WordEntry(
      word: 'Elixir',
      partOfSpeech: 'noun',
      definition: 'A magical or medicinal potion; something with transformative properties.',
      example: 'Coffee is the morning elixir that brings programmers to life.',
    ),
    _WordEntry(
      word: 'Resonate',
      partOfSpeech: 'verb',
      definition: 'To evoke a strong feeling of connection or recognition.',
      example: 'The code resonated with the team — it was exactly what they needed.',
    ),
    _WordEntry(
      word: 'Luminous',
      partOfSpeech: 'adjective',
      definition: 'Full of or shedding light; bright or shining.',
      example: 'The luminous display made the UI feel alive.',
    ),
    _WordEntry(
      word: 'Cipher',
      partOfSpeech: 'noun',
      definition: 'A secret method of writing; a person of no importance.',
      example: 'The encrypted message used a Caesar cipher.',
    ),
    _WordEntry(
      word: 'Prism',
      partOfSpeech: 'noun',
      definition: 'A transparent object that disperses light into a spectrum.',
      example: 'Like a prism through white light, a good design reveals hidden colors.',
    ),
    _WordEntry(
      word: 'Zenith',
      partOfSpeech: 'noun',
      definition: 'The highest point reached by a celestial body; the peak.',
      example: 'The startup reached its zenith with the Series B funding.',
    ),
    _WordEntry(
      word: 'Ethereal',
      partOfSpeech: 'adjective',
      definition: 'Extremely delicate or light; heavenly.',
      example: 'The ethereal glow of the UI gave it a dream-like quality.',
    ),
    _WordEntry(
      word: 'Cascade',
      partOfSpeech: 'noun',
      definition: 'A succession of stages or processes; a waterfall.',
      example: 'A cascade of errors broke the entire pipeline.',
    ),
    _WordEntry(
      word: 'Paradigm',
      partOfSpeech: 'noun',
      definition: 'A typical example or pattern; a model of something.',
      example: 'The new framework established a paradigm shift in mobile development.',
    ),
    _WordEntry(
      word: 'Nexus',
      partOfSpeech: 'noun',
      definition: 'A connection or series of connections linking two or more things.',
      example: 'The phone becomes the nexus between your digital and physical life.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pickWord();
  }

  void _pickWord() {
    final dayOfYear = DateTime.now().difference(DateTime(DateTime.now().year)).inDays;
    final entry = _words[dayOfYear % _words.length];
    _word = entry.word;
    _definition = entry.definition;
    _example = entry.example;
    _partOfSpeech = entry.partOfSpeech;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          setState(() => _expanded = !_expanded);
        },
        onLongPress: () {
          HapticFeedback.mediumImpact();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$_word copied!',
                style: GoogleFonts.outfit(fontSize: 12)),
              backgroundColor: const Color(0xFF1A0033),
              duration: const Duration(seconds: 1),
            ),
          );
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFFAA00FF).withValues(alpha: 0.06),
                const Color(0xFF00D1FF).withValues(alpha: 0.03),
              ],
            ),
            border: Border.all(
              color: const Color(0xFFAA00FF).withValues(alpha: 0.12),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.auto_stories_rounded,
                    color: const Color(0xFFAA00FF).withValues(alpha: 0.5),
                    size: 14,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'WORD OF THE DAY',
                    style: GoogleFonts.outfit(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFFAA00FF).withValues(alpha: 0.5),
                      letterSpacing: 1.5,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: Colors.white.withValues(alpha: 0.3),
                    size: 18,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _word,
                    style: GoogleFonts.outfit(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        color: const Color(0xFFAA00FF).withValues(alpha: 0.15),
                      ),
                      child: Text(
                        _partOfSpeech,
                        style: GoogleFonts.outfit(
                          fontSize: 10,
                          color: const Color(0xFFAA00FF),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _definition,
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: 0.65),
                  height: 1.5,
                ),
              ),
              if (_expanded) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: Colors.white.withValues(alpha: 0.04),
                  ),
                  child: Text(
                    '"$_example"',
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: Colors.white.withValues(alpha: 0.4),
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _WordEntry {
  final String word;
  final String partOfSpeech;
  final String definition;
  final String example;

  const _WordEntry({
    required this.word,
    required this.partOfSpeech,
    required this.definition,
    required this.example,
  });
}
