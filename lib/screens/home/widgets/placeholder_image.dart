import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class PlaceholderImageGenerator extends StatefulWidget {
  const PlaceholderImageGenerator({super.key});

  @override
  State<PlaceholderImageGenerator> createState() =>
      _PlaceholderImageGeneratorState();
}

class _PlaceholderImageGeneratorState extends State<PlaceholderImageGenerator> {
  int _width = 400;
  int _height = 300;
  Color _bgColor = const Color(0xFF333333);
  Color _textColor = const Color(0xFF999999);
  String _text = '';

  static const _presetColors = [
    Color(0xFF333333),
    Color(0xFF667788),
    Color(0xFF994455),
    Color(0xFF445566),
    Color(0xFF556677),
    Color(0xFF778899),
  ];

  @override
  Widget build(BuildContext context) {
    final displayText = _text.isEmpty ? '${_width}x$_height' : _text;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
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
                  Icons.image_rounded,
                  color: Colors.white.withValues(alpha: 0.3),
                  size: 14,
                ),
                const SizedBox(width: 6),
                Text(
                  'PLACEHOLDER IMAGE',
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.3),
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Preview
            Container(
              width: double.infinity,
              height: 100,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: _bgColor,
              ),
              child: Center(
                child: Text(
                  displayText,
                  style: GoogleFonts.outfit(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: _textColor,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Size controls
            Row(
              children: [
                Expanded(
                  child: _SizeInput(
                    label: 'W',
                    value: _width,
                    onChanged: (v) => setState(() => _width = v),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.close_rounded,
                  color: Colors.white.withValues(alpha: 0.3), size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: _SizeInput(
                    label: 'H',
                    value: _height,
                    onChanged: (v) => setState(() => _height = v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Color presets
            Row(
              children: _presetColors.map((c) {
                final isSelected = _bgColor == c;
                return GestureDetector(
                  onTap: () => setState(() {
                    _bgColor = c;
                    _textColor = c == const Color(0xFF333333)
                        ? const Color(0xFF999999)
                        : Colors.white;
                  }),
                  child: Container(
                    width: 32,
                    height: 32,
                    margin: const EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: c,
                      border: isSelected
                          ? Border.all(color: Colors.white, width: 2)
                          : null,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            // Custom text
            TextField(
              onChanged: (v) => setState(() => _text = v),
              style: GoogleFonts.outfit(fontSize: 12, color: Colors.white70),
              decoration: InputDecoration(
                hintText: 'Custom text (optional)',
                hintStyle: GoogleFonts.outfit(
                  fontSize: 12, color: Colors.white24),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.04),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 10),
              ),
            ),
            const SizedBox(height: 12),
            // URL preview
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: Colors.white.withValues(alpha: 0.04),
              ),
              child: SelectableText(
                'https://placehold.co/$_widthx$_height/${_bgColor.value.toRadixString(16).substring(2)}/${_textColor.value.toRadixString(16).substring(2)}?text=$displayText',
                style: GoogleFonts.outfit(
                  fontSize: 10,
                  color: const Color(0xFF00D1FF).withValues(alpha: 0.7),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SizeInput extends StatelessWidget {
  final String label;
  final int value;
  final Function(int) onChanged;

  const _SizeInput({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 12,
            color: Colors.white.withValues(alpha: 0.4),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            keyboardType: TextInputType.number,
            controller: TextEditingController(text: value.toString()),
            onChanged: (v) {
              final n = int.tryParse(v);
              if (n != null && n > 0) onChanged(n);
            },
            style: GoogleFonts.orbitron(
              fontSize: 14,
              color: Colors.white,
            ),
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.04),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10, vertical: 8),
            ),
          ),
        ),
      ],
    );
  }
}
