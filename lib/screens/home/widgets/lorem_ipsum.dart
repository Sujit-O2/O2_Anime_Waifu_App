import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class LoremIpsumGenerator extends StatefulWidget {
  const LoremIpsumGenerator({super.key});

  @override
  State<LoremIpsumGenerator> createState() => _LoremIpsumGeneratorState();
}

class _LoremIpsumGeneratorState extends State<LoremIpsumGenerator> {
  int _paragraphs = 3;
  String _output = '';

  static const _words = [
    'lorem', 'ipsum', 'dolor', 'sit', 'amet', 'consectetur', 'adipiscing', 'elit',
    'sed', 'do', 'eiusmod', 'tempor', 'incididunt', 'ut', 'labore', 'et', 'dolore',
    'magna', 'aliqua', 'enim', 'ad', 'minim', 'veniam', 'quis', 'nostrud',
    'exercitation', 'ullamco', 'laboris', 'nisi', 'aliquip', 'ex', 'ea', 'commodo',
    'consequat', 'duis', 'aute', 'irure', 'in', 'reprehenderit', 'voluptate',
    'velit', 'esse', 'cillum', 'fugiat', 'nulla', 'pariatur', 'excepteur', 'sint',
    'occaecat', 'cupidatat', 'non', 'proident', 'sunt', 'culpa', 'qui', 'officia',
    'deserunt', 'mollit', 'anim', 'id', 'est', 'laborum', 'perspiciatis', 'unde',
    'omnis', 'iste', 'natus', 'error', 'voluptatem', 'accusantium', 'doloremque',
    'laudantium', 'totam', 'rem', 'aperiam', 'eaque', 'ipsa', 'quae', 'ab', 'illo',
    'inventore', 'veritatis', 'quasi', 'architecto', 'beatae', 'vitae', 'dicta',
  ];

  @override
  void initState() {
    super.initState();
    _generate();
  }

  void _generate() {
    final r = Random();
    final sb = StringBuffer();

    for (int p = 0; p < _paragraphs; p++) {
      final sentences = 4 + r.nextInt(4);
      for (int s = 0; s < sentences; s++) {
        final wordsInSentence = 8 + r.nextInt(12);
        for (int w = 0; w < wordsInSentence; w++) {
          if (w > 0) sb.write(' ');
          sb.write(_words[r.nextInt(_words.length)]);
        }
        sb.write('. ');
      }
      if (p < _paragraphs - 1) sb.write('\n\n');
    }

    setState(() => _output = sb.toString());
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Colors.white.withValues(alpha: 0.04),
          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.article_rounded,
                  color: Colors.white.withValues(alpha: 0.3), size: 16),
                const SizedBox(width: 8),
                Text(
                  'LOREM IPSUM',
                  style: GoogleFonts.outfit(
                    fontSize: 11, fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.3), letterSpacing: 1.5,
                  ),
                ),
                const Spacer(),
                // Paragraph selector
                GestureDetector(
                  onTap: () {
                    setState(() => _paragraphs = _paragraphs > 1 ? _paragraphs - 1 : 1);
                    _generate();
                  },
                  child: Container(
                    width: 28, height: 28,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                    child: Icon(Icons.remove_rounded,
                      size: 16, color: Colors.white.withValues(alpha: 0.4)),
                  ),
                ),
                const SizedBox(width: 8),
                Text('$_paragraphs', style: GoogleFonts.outfit(
                  fontSize: 14, color: Colors.white.withValues(alpha: 0.6))),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () {
                    setState(() => _paragraphs++);
                    _generate();
                  },
                  child: Container(
                    width: 28, height: 28,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                    child: Icon(Icons.add_rounded,
                      size: 16, color: Colors.white.withValues(alpha: 0.4)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxHeight: 200),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Colors.white.withValues(alpha: 0.03),
              ),
              child: SingleChildScrollView(
                child: SelectableText(
                  _output,
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.6),
                    height: 1.6,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () {
                Clipboard.setData(ClipboardData(text: _output));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Copied!', style: GoogleFonts.outfit(fontSize: 12)),
                    backgroundColor: const Color(0xFF1A0033),
                    duration: const Duration(seconds: 1),
                  ),
                );
              },
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: const Color(0xFFAA00FF).withValues(alpha: 0.15),
                  ),
                  child: Text('Copy All', style: GoogleFonts.outfit(
                    fontSize: 12, color: const Color(0xFFAA00FF))),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
