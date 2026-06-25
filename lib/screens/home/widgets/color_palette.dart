import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class ColorPaletteGenerator extends StatefulWidget {
  const ColorPaletteGenerator({super.key});

  @override
  State<ColorPaletteGenerator> createState() => _ColorPaletteGeneratorState();
}

class _ColorPaletteGeneratorState extends State<ColorPaletteGenerator> {
  List<Color> _palette = [];
  String _mode = 'random'; // random, analogous, complementary, triadic

  @override
  void initState() {
    super.initState();
    _generate();
  }

  void _generate() {
    final r = Random();
    final baseHue = r.nextDouble() * 360;

    setState(() {
      switch (_mode) {
        case 'analogous':
          _palette = [
            HSLColor.fromAHSL(1, baseHue, 0.7, 0.5).toColor(),
            HSLColor.fromAHSL(1, (baseHue + 30) % 360, 0.7, 0.5).toColor(),
            HSLColor.fromAHSL(1, (baseHue + 60) % 360, 0.7, 0.5).toColor(),
            HSLColor.fromAHSL(1, (baseHue + 90) % 360, 0.7, 0.5).toColor(),
            HSLColor.fromAHSL(1, (baseHue + 120) % 360, 0.7, 0.5).toColor(),
          ];
          break;
        case 'complementary':
          _palette = [
            HSLColor.fromAHSL(1, baseHue, 0.7, 0.5).toColor(),
            HSLColor.fromAHSL(1, baseHue, 0.5, 0.7).toColor(),
            HSLColor.fromAHSL(1, (baseHue + 180) % 360, 0.7, 0.5).toColor(),
            HSLColor.fromAHSL(1, (baseHue + 180) % 360, 0.5, 0.7).toColor(),
            HSLColor.fromAHSL(1, baseHue, 0.3, 0.9).toColor(),
          ];
          break;
        case 'triadic':
          _palette = [
            HSLColor.fromAHSL(1, baseHue, 0.7, 0.5).toColor(),
            HSLColor.fromAHSL(1, (baseHue + 120) % 360, 0.7, 0.5).toColor(),
            HSLColor.fromAHSL(1, (baseHue + 240) % 360, 0.7, 0.5).toColor(),
            HSLColor.fromAHSL(1, baseHue, 0.4, 0.8).toColor(),
            HSLColor.fromAHSL(1, baseHue, 0.3, 0.2).toColor(),
          ];
          break;
        default: // random
          _palette = List.generate(5, (_) =>
            Color.fromARGB(255, r.nextInt(256), r.nextInt(256), r.nextInt(256)));
      }
    });
  }

  String _colorToHex(Color c) =>
      '#${c.value.toRadixString(16).substring(2).toUpperCase()}';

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
                Icon(Icons.palette_rounded,
                  color: Colors.white.withValues(alpha: 0.3), size: 16),
                const SizedBox(width: 8),
                Text(
                  'COLOR PALETTE',
                  style: GoogleFonts.outfit(
                    fontSize: 11, fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.3), letterSpacing: 1.5,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: _generate,
                  child: Icon(Icons.refresh_rounded,
                    color: Colors.white.withValues(alpha: 0.3), size: 18),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Mode selector
            Row(
              children: ['random', 'analogous', 'complementary', 'triadic'].map((m) {
                final isSelected = _mode == m;
                return GestureDetector(
                  onTap: () {
                    setState(() => _mode = m);
                    _generate();
                  },
                  child: Container(
                    margin: const EdgeInsets.only(right: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: isSelected
                          ? const Color(0xFFAA00FF).withValues(alpha: 0.15)
                          : Colors.transparent,
                    ),
                    child: Text(
                      m[0].toUpperCase() + m.substring(1),
                      style: GoogleFonts.outfit(
                        fontSize: 10,
                        color: isSelected
                            ? const Color(0xFFAA00FF)
                            : Colors.white.withValues(alpha: 0.4),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            // Color swatches
            Row(
              children: _palette.map((c) => Expanded(
                child: GestureDetector(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: _colorToHex(c)));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('${_colorToHex(c)} copied!',
                          style: GoogleFonts.outfit(fontSize: 12)),
                        backgroundColor: const Color(0xFF1A0033),
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  },
                  child: Column(
                    children: [
                      Container(
                        height: 50,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: c,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _colorToHex(c),
                        style: GoogleFonts.firaCode(
                          fontSize: 8, color: Colors.white54,
                        ),
                      ),
                    ],
                  ),
                ),
              )).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
