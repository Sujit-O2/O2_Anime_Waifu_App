import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class HashGenerator extends StatefulWidget {
  const HashGenerator({super.key});

  @override
  State<HashGenerator> createState() => _HashGeneratorState();
}

class _HashGeneratorState extends State<HashGenerator> {
  final _controller = TextEditingController();
  String _md5Hash = '';
  String _sha1Hash = '';
  String _sha256Hash = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _generate() {
    final text = _controller.text;
    if (text.isEmpty) {
      setState(() {
        _md5Hash = '';
        _sha1Hash = '';
        _sha256Hash = '';
      });
      return;
    }

    final bytes = utf8.encode(text);
    setState(() {
      _md5Hash = md5.convert(bytes).toString();
      _sha1Hash = sha1.convert(bytes).toString();
      _sha256Hash = sha256.convert(bytes).toString();
    });
  }

  void _copyHash(String hash) {
    Clipboard.setData(ClipboardData(text: hash));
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
                Icon(Icons.fingerprint_rounded,
                  color: Colors.white.withValues(alpha: 0.3), size: 16),
                const SizedBox(width: 8),
                Text(
                  'HASH GENERATOR',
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
              onChanged: (_) => _generate(),
              style: GoogleFonts.outfit(fontSize: 13, color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Enter text to hash...',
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
            if (_md5Hash.isNotEmpty) ...[
              const SizedBox(height: 14),
              _HashRow(label: 'MD5', hash: _md5Hash, color: const Color(0xFFFF9800),
                onTap: () => _copyHash(_md5Hash)),
              const SizedBox(height: 8),
              _HashRow(label: 'SHA-1', hash: _sha1Hash, color: const Color(0xFF00D1FF),
                onTap: () => _copyHash(_sha1Hash)),
              const SizedBox(height: 8),
              _HashRow(label: 'SHA-256', hash: _sha256Hash, color: const Color(0xFF4CAF50),
                onTap: () => _copyHash(_sha256Hash)),
            ],
          ],
        ),
      ),
    );
  }
}

class _HashRow extends StatelessWidget {
  final String label;
  final String hash;
  final Color color;
  final VoidCallback onTap;

  const _HashRow({
    required this.label,
    required this.hash,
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
            Expanded(
              child: Text(
                hash,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.firaCode(
                  fontSize: 10, color: Colors.white.withValues(alpha: 0.6)),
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
