import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class TimestampConverter extends StatefulWidget {
  const TimestampConverter({super.key});

  @override
  State<TimestampConverter> createState() => _TimestampConverterState();
}

class _TimestampConverterState extends State<TimestampConverter> {
  final _timestampController = TextEditingController();
  String _dateTime = '';
  String _relative = '';
  bool _isUnix = true;

  @override
  void initState() {
    super.initState();
    _timestampController.text = (DateTime.now().millisecondsSinceEpoch ~/ 1000).toString();
    _convert();
  }

  @override
  void dispose() {
    _timestampController.dispose();
    super.dispose();
  }

  void _convert() {
    final input = _timestampController.text.trim();
    if (input.isEmpty) {
      setState(() {
        _dateTime = '';
        _relative = '';
      });
      return;
    }

    DateTime? date;
    if (_isUnix) {
      final ts = int.tryParse(input);
      if (ts != null) {
        // If less than 10 digits, assume milliseconds
        if (ts < 10000000000) {
          date = DateTime.fromMillisecondsSinceEpoch(ts * 1000, isUtc: true);
        } else {
          date = DateTime.fromMillisecondsSinceEpoch(ts, isUtc: true);
        }
      }
    } else {
      date = DateTime.tryParse(input);
    }

    if (date != null) {
      final now = DateTime.now();
      final diff = now.difference(date);
      String relative;
      if (diff.isNegative) {
        final abs = diff.abs();
        if (abs.inDays > 365) relative = 'in ${(abs.inDays / 365).floor()} years';
        else if (abs.inDays > 30) relative = 'in ${(abs.inDays / 30).floor()} months';
        else if (abs.inDays > 0) relative = 'in ${abs.inDays} days';
        else if (abs.inHours > 0) relative = 'in ${abs.inHours} hours';
        else if (abs.inMinutes > 0) relative = 'in ${abs.inMinutes} minutes';
        else relative = 'in ${abs.inSeconds} seconds';
      } else {
        if (diff.inDays > 365) relative = '${(diff.inDays / 365).floor()} years ago';
        else if (diff.inDays > 30) relative = '${(diff.inDays / 30).floor()} months ago';
        else if (diff.inDays > 0) relative = '${diff.inDays} days ago';
        else if (diff.inHours > 0) relative = '${diff.inHours} hours ago';
        else if (diff.inMinutes > 0) relative = '${diff.inMinutes} minutes ago';
        else relative = '${diff.inSeconds} seconds ago';
      }

      setState(() {
        _dateTime = '${date!.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} '
            '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}:${date.second.toString().padLeft(2, '0')} UTC';
        _relative = relative;
      });
    } else {
      setState(() {
        _dateTime = 'Invalid input';
        _relative = '';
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
          color: Colors.white.withValues(alpha: 0.04),
          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.access_time_rounded,
                  color: Colors.white.withValues(alpha: 0.3), size: 16),
                const SizedBox(width: 8),
                Text(
                  'TIMESTAMP CONVERTER',
                  style: GoogleFonts.outfit(
                    fontSize: 11, fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.3), letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Mode toggle
            Row(
              children: [
                GestureDetector(
                  onTap: () {
                    setState(() => _isUnix = true);
                    _convert();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: _isUnix
                          ? const Color(0xFF00D1FF).withValues(alpha: 0.15)
                          : Colors.transparent,
                    ),
                    child: Text('Unix', style: GoogleFonts.outfit(
                      fontSize: 11,
                      color: _isUnix ? const Color(0xFF00D1FF) : Colors.white38,
                    )),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () {
                    setState(() => _isUnix = false);
                    _convert();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: !_isUnix
                          ? const Color(0xFFAA00FF).withValues(alpha: 0.15)
                          : Colors.transparent,
                    ),
                    child: Text('DateTime', style: GoogleFonts.outfit(
                      fontSize: 11,
                      color: !_isUnix ? const Color(0xFFAA00FF) : Colors.white38,
                    )),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _timestampController,
              onChanged: (_) => _convert(),
              style: GoogleFonts.orbitron(fontSize: 14, color: Colors.white),
              decoration: InputDecoration(
                hintText: _isUnix ? '1700000000' : '2024-01-01 12:00:00',
                hintStyle: GoogleFonts.outfit(fontSize: 12, color: Colors.white24),
                suffixIcon: IconButton(
                  icon: Icon(Icons.content_copy_rounded,
                    color: Colors.white.withValues(alpha: 0.3), size: 18),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: _timestampController.text));
                  },
                ),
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
            if (_dateTime.isNotEmpty) ...[
              const SizedBox(height: 12),
              _ResultRow(label: 'DateTime', value: _dateTime),
              if (_relative.isNotEmpty) ...[
                const SizedBox(height: 6),
                _ResultRow(label: 'Relative', value: _relative),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  final String label;
  final String value;
  const _ResultRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label: ', style: GoogleFonts.outfit(
          fontSize: 11, color: Colors.white.withValues(alpha: 0.4))),
        Expanded(
          child: SelectableText(value, style: GoogleFonts.outfit(
            fontSize: 12, color: const Color(0xFF00D1FF))),
        ),
      ],
    );
  }
}
