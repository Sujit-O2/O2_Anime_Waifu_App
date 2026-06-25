import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class UuidGenerator extends StatefulWidget {
  const UuidGenerator({super.key});

  @override
  State<UuidGenerator> createState() => _UuidGeneratorState();
}

class _UuidGeneratorState extends State<UuidGenerator> {
  String _uuid = '';
  int _version = 4;
  final List<String> _history = [];

  @override
  void initState() {
    super.initState();
    _generate();
  }

  String _generateUuid() {
    final r = Random();
    final bytes = List.generate(16, (_) => r.nextInt(256));

    // Set version (4) and variant (10xx)
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  void _generate() {
    final uuid = _generateUuid();
    setState(() {
      _uuid = uuid;
      _history.insert(0, uuid);
      if (_history.length > 10) _history.removeLast();
    });
  }

  void _copy() {
    Clipboard.setData(ClipboardData(text: _uuid));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('UUID copied!', style: GoogleFonts.outfit(fontSize: 12)),
        backgroundColor: const Color(0xFF1A0033),
        duration: const Duration(seconds: 1),
      ),
    );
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
                Icon(Icons.tag_rounded,
                  color: Colors.white.withValues(alpha: 0.3), size: 16),
                const SizedBox(width: 8),
                Text(
                  'UUID GENERATOR',
                  style: GoogleFonts.outfit(
                    fontSize: 11, fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.3), letterSpacing: 1.5,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: _generate,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: const Color(0xFF4CAF50).withValues(alpha: 0.15),
                    ),
                    child: Text('New', style: GoogleFonts.outfit(
                      fontSize: 11, color: const Color(0xFF4CAF50))),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // UUID display
            GestureDetector(
              onTap: _copy,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: const Color(0xFF4CAF50).withValues(alpha: 0.06),
                  border: Border.all(
                    color: const Color(0xFF4CAF50).withValues(alpha: 0.15),
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      _uuid,
                      style: GoogleFonts.firaCode(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF4CAF50),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Icon(Icons.copy_rounded,
                      size: 14,
                      color: const Color(0xFF4CAF50).withValues(alpha: 0.5)),
                  ],
                ),
              ),
            ),
            if (_history.length > 1) ...[
              const SizedBox(height: 12),
              Text(
                'Recent',
                style: GoogleFonts.outfit(
                  fontSize: 10,
                  color: Colors.white.withValues(alpha: 0.3),
                ),
              ),
              const SizedBox(height: 6),
              ...(_history.skip(1).take(5).map((h) => GestureDetector(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: h));
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: Colors.white.withValues(alpha: 0.03),
                  ),
                  child: Text(
                    h,
                    style: GoogleFonts.firaCode(
                      fontSize: 10,
                      color: Colors.white.withValues(alpha: 0.4),
                    ),
                  ),
                ),
              ))),
            ],
          ],
        ),
      ),
    );
  }
}
