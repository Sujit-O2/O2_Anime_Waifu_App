import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class NumberBaseConverter extends StatefulWidget {
  const NumberBaseConverter({super.key});

  @override
  State<NumberBaseConverter> createState() => _NumberBaseConverterState();
}

class _NumberBaseConverterState extends State<NumberBaseConverter> {
  final _controller = TextEditingController();
  String _binary = '';
  String _octal = '';
  String _decimal = '';
  String _hex = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _convert() {
    final input = _controller.text.trim();
    if (input.isEmpty) {
      setState(() {
        _binary = '';
        _octal = '';
        _decimal = '';
        _hex = '';
      });
      return;
    }

    // Try to parse as decimal first
    final value = int.tryParse(input);
    if (value != null && value >= 0) {
      setState(() {
        _binary = value.toRadixString(2);
        _octal = value.toRadixString(8);
        _decimal = value.toString();
        _hex = value.toRadixString(16).toUpperCase();
      });
    } else {
      setState(() {
        _binary = 'Invalid';
        _octal = '';
        _decimal = '';
        _hex = '';
      });
    }
  }

  void _copy(String value) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied!', style: GoogleFonts.outfit(fontSize: 12)),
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
                Icon(Icons.pin_rounded,
                  color: Colors.white.withValues(alpha: 0.3), size: 16),
                const SizedBox(width: 8),
                Text(
                  'BASE CONVERTER',
                  style: GoogleFonts.outfit(
                    fontSize: 11, fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.3), letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _controller,
              keyboardType: TextInputType.number,
              onChanged: (_) => _convert(),
              style: GoogleFonts.orbitron(fontSize: 16, color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Enter decimal number...',
                hintStyle: GoogleFonts.outfit(fontSize: 12, color: Colors.white24),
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
            if (_binary.isNotEmpty) ...[
              const SizedBox(height: 14),
              _BaseRow(
                label: 'BIN',
                prefix: '0b',
                value: _binary,
                color: const Color(0xFF00D1FF),
                onTap: () => _copy(_binary),
              ),
              const SizedBox(height: 8),
              _BaseRow(
                label: 'OCT',
                prefix: '0o',
                value: _octal,
                color: const Color(0xFFAA00FF),
                onTap: () => _copy(_octal),
              ),
              const SizedBox(height: 8),
              _BaseRow(
                label: 'DEC',
                prefix: '',
                value: _decimal,
                color: const Color(0xFF4CAF50),
                onTap: () => _copy(_decimal),
              ),
              const SizedBox(height: 8),
              _BaseRow(
                label: 'HEX',
                prefix: '0x',
                value: _hex,
                color: const Color(0xFFFF9800),
                onTap: () => _copy(_hex),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BaseRow extends StatelessWidget {
  final String label;
  final String prefix;
  final String value;
  final Color color;
  final VoidCallback onTap;

  const _BaseRow({
    required this.label,
    required this.prefix,
    required this.value,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: color.withValues(alpha: 0.06),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                color: color.withValues(alpha: 0.15),
              ),
              child: Text(label, style: GoogleFonts.outfit(
                fontSize: 10, fontWeight: FontWeight.w600, color: color)),
            ),
            const SizedBox(width: 10),
            if (prefix.isNotEmpty)
              Text(prefix, style: GoogleFonts.firaCode(
                fontSize: 11, color: color.withValues(alpha: 0.5))),
            const SizedBox(width: 4),
            Expanded(
              child: SelectableText(
                value,
                style: GoogleFonts.firaCode(
                  fontSize: 13, fontWeight: FontWeight.w600, color: color),
              ),
            ),
            Icon(Icons.copy_rounded,
              size: 14, color: Colors.white.withValues(alpha: 0.3)),
          ],
        ),
      ),
    );
  }
}
