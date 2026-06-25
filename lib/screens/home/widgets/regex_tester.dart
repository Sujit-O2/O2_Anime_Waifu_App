import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class RegexTester extends StatefulWidget {
  const RegexTester({super.key});

  @override
  State<RegexTester> createState() => _RegexTesterState();
}

class _RegexTesterState extends State<RegexTester> {
  final _patternController = TextEditingController();
  final _testController = TextEditingController();
  String _result = '';
  bool _isValid = true;
  int _matchCount = 0;

  @override
  void dispose() {
    _patternController.dispose();
    _testController.dispose();
    super.dispose();
  }

  void _test() {
    final pattern = _patternController.text;
    final test = _testController.text;

    if (pattern.isEmpty || test.isEmpty) {
      setState(() {
        _result = '';
        _isValid = true;
        _matchCount = 0;
      });
      return;
    }

    try {
      final regex = RegExp(pattern);
      final matches = regex.allMatches(test);
      setState(() {
        _isValid = true;
        _matchCount = matches.length;
        _result = matches.isEmpty ? 'No matches' : '${matches.length} match(es) found';
      });
    } catch (e) {
      setState(() {
        _isValid = false;
        _result = e.toString().split('\n').first;
        _matchCount = 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: _isValid
              ? Colors.white.withValues(alpha: 0.04)
              : const Color(0xFFFF0057).withValues(alpha: 0.04),
          border: Border.all(
            color: _isValid
                ? Colors.white.withValues(alpha: 0.06)
                : const Color(0xFFFF0057).withValues(alpha: 0.15),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.code_rounded,
                  color: Colors.white.withValues(alpha: 0.3), size: 16),
                const SizedBox(width: 8),
                Text(
                  'REGEX TESTER',
                  style: GoogleFonts.outfit(
                    fontSize: 11, fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.3), letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _patternController,
              onChanged: (_) => _test(),
              style: GoogleFonts.firaCode(fontSize: 13, color: const Color(0xFF4CAF50)),
              decoration: InputDecoration(
                hintText: 'Pattern: ^\\d{3}-\\d{4}$',
                hintStyle: GoogleFonts.firaCode(fontSize: 12, color: Colors.white24),
                prefixText: '/ ',
                prefixStyle: GoogleFonts.firaCode(fontSize: 13, color: Colors.white38),
                suffixText: ' /',
                suffixStyle: GoogleFonts.firaCode(fontSize: 13, color: Colors.white38),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.04),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 12),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _testController,
              onChanged: (_) => _test(),
              maxLines: 3,
              style: GoogleFonts.outfit(fontSize: 13, color: Colors.white70),
              decoration: InputDecoration(
                hintText: 'Test string...',
                hintStyle: GoogleFonts.outfit(fontSize: 12, color: Colors.white24),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.04),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 12),
              ),
            ),
            if (_result.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _isValid
                          ? (_matchCount > 0
                              ? const Color(0xFF4CAF50)
                              : const Color(0xFFFF9800))
                          : const Color(0xFFFF0057),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _result,
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: _isValid ? Colors.white54 : const Color(0xFFFF0057),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            // Quick patterns
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _QuickPattern(
                  label: 'Email',
                  pattern: r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                  onTap: (p) {
                    _patternController.text = p;
                    _test();
                  },
                ),
                _QuickPattern(
                  label: 'Phone',
                  pattern: r'^\d{10}$',
                  onTap: (p) {
                    _patternController.text = p;
                    _test();
                  },
                ),
                _QuickPattern(
                  label: 'URL',
                  pattern: r'^https?:\/\/.+$',
                  onTap: (p) {
                    _patternController.text = p;
                    _test();
                  },
                ),
                _QuickPattern(
                  label: 'IPv4',
                  pattern: r'^\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}$',
                  onTap: (p) {
                    _patternController.text = p;
                    _test();
                  },
                ),
                _QuickPattern(
                  label: 'Hex Color',
                  pattern: r'^#?([0-9A-Fa-f]{6}|[0-9A-Fa-f]{3})$',
                  onTap: (p) {
                    _patternController.text = p;
                    _test();
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickPattern extends StatelessWidget {
  final String label;
  final String pattern;
  final Function(String) onTap;

  const _QuickPattern({
    required this.label,
    required this.pattern,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onTap(pattern),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: const Color(0xFF00D1FF).withValues(alpha: 0.08),
          border: Border.all(
            color: const Color(0xFF00D1FF).withValues(alpha: 0.15),
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 10,
            color: const Color(0xFF00D1FF).withValues(alpha: 0.7),
          ),
        ),
      ),
    );
  }
}
