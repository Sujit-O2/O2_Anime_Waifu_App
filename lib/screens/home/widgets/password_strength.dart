import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class PasswordStrengthChecker extends StatefulWidget {
  const PasswordStrengthChecker({super.key});

  @override
  State<PasswordStrengthChecker> createState() => _PasswordStrengthCheckerState();
}

class _PasswordStrengthCheckerState extends State<PasswordStrengthChecker> {
  final _controller = TextEditingController();
  String _strength = '';
  double _score = 0;
  Color _color = Colors.white;
  bool _obscured = true;
  final List<String> _tips = [];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _analyze(String password) {
    _tips.clear();
    int score = 0;

    if (password.isEmpty) {
      setState(() {
        _strength = '';
        _score = 0;
        _color = Colors.white;
      });
      return;
    }

    // Length
    if (password.length >= 8) score += 2;
    if (password.length >= 12) score += 1;
    if (password.length >= 16) score += 1;
    if (password.length < 8) _tips.add('Use at least 8 characters');

    // Character types
    if (RegExp(r'[a-z]').hasMatch(password)) score += 1;
    else _tips.add('Add lowercase letters');

    if (RegExp(r'[A-Z]').hasMatch(password)) score += 1;
    else _tips.add('Add uppercase letters');

    if (RegExp(r'[0-9]').hasMatch(password)) score += 1;
    else _tips.add('Add numbers');

    if (RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(password)) score += 2;
    else _tips.add('Add special characters');

    // Patterns (negative)
    if (RegExp(r'(.)\1{2,}').hasMatch(password)) {
      score -= 1;
      _tips.add('Avoid repeated characters');
    }
    if (RegExp(r'(012|123|234|345|456|567|678|789|890)').hasMatch(password)) {
      score -= 1;
      _tips.add('Avoid sequential numbers');
    }
    if (RegExp(r'(abc|bcd|cde|def|efg|fgh|ghi|hij|ijk|jkl|klm|lmn|mno|nop|opq|pqr|qrs|rst|stu|tuv|uvw|vwx|wxy|xyz)',
        caseSensitive: false).hasMatch(password)) {
      score -= 1;
      _tips.add('Avoid sequential letters');
    }

    // Common passwords
    final common = ['password', '123456', 'qwerty', 'admin', 'letmein', 'welcome'];
    if (common.contains(password.toLowerCase())) {
      score = 0;
      _tips.clear();
      _tips.add('This is a commonly used password');
    }

    score = score.clamp(0, 10);

    setState(() {
      _score = score / 10;
      if (score <= 2) {
        _strength = 'Very Weak';
        _color = const Color(0xFFFF0057);
      } else if (score <= 4) {
        _strength = 'Weak';
        _color = const Color(0xFFFF9800);
      } else if (score <= 6) {
        _strength = 'Fair';
        _color = const Color(0xFFFFC107);
      } else if (score <= 8) {
        _strength = 'Strong';
        _color = const Color(0xFF00D1FF);
      } else {
        _strength = 'Very Strong';
        _color = const Color(0xFF4CAF50);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: _color.withValues(alpha: 0.04),
          border: Border.all(color: _color.withValues(alpha: 0.12)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.lock_rounded, color: _color.withValues(alpha: 0.6), size: 16),
                const SizedBox(width: 8),
                Text(
                  'PASSWORD STRENGTH',
                  style: GoogleFonts.outfit(
                    fontSize: 11, fontWeight: FontWeight.w600,
                    color: _color.withValues(alpha: 0.7), letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _controller,
              obscureText: _obscured,
              onChanged: _analyze,
              style: GoogleFonts.outfit(fontSize: 14, color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Enter password...',
                hintStyle: GoogleFonts.outfit(fontSize: 14, color: Colors.white24),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(
                        _obscured ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                        color: Colors.white38, size: 20,
                      ),
                      onPressed: () => setState(() => _obscured = !_obscured),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy_rounded, color: Colors.white38, size: 20),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: _controller.text));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Copied!', style: GoogleFonts.outfit(fontSize: 12)),
                            backgroundColor: const Color(0xFF1A0033),
                            duration: const Duration(seconds: 1),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.04),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              ),
            ),
            if (_controller.text.isNotEmpty) ...[
              const SizedBox(height: 14),
              // Strength bar
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: _score,
                  minHeight: 6,
                  backgroundColor: Colors.white.withValues(alpha: 0.06),
                  valueColor: AlwaysStoppedAnimation(_color),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    _strength,
                    style: GoogleFonts.outfit(
                      fontSize: 14, fontWeight: FontWeight.w600, color: _color,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${(_score * 100).toInt()}%',
                    style: GoogleFonts.orbitron(
                      fontSize: 12, color: _color.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
              if (_tips.isNotEmpty) ...[
                const SizedBox(height: 12),
                ..._tips.take(3).map((tip) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      Icon(Icons.lightbulb_rounded,
                        size: 12, color: _color.withValues(alpha: 0.5)),
                      const SizedBox(width: 6),
                      Text(
                        tip,
                        style: GoogleFonts.outfit(
                          fontSize: 11, color: Colors.white.withValues(alpha: 0.5),
                        ),
                      ),
                    ],
                  ),
                )),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
