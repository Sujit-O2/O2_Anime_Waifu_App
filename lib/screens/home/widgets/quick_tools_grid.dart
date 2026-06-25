import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:math';

class QuickToolsGrid extends StatelessWidget {
  const QuickToolsGrid({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.grid_view_rounded,
                color: Colors.white.withValues(alpha: 0.3),
                size: 14,
              ),
              const SizedBox(width: 6),
              Text(
                'QUICK TOOLS',
                style: GoogleFonts.outfit(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: 0.3),
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 4,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 0.85,
            children: [
              _ToolTile(
                icon: Icons.qr_code_scanner_rounded,
                label: 'QR Scan',
                color: const Color(0xFF00D1FF),
                onTap: () => _openQrScanner(context),
              ),
              _ToolTile(
                icon: Icons.timer_rounded,
                label: 'Timer',
                color: const Color(0xFFFF9800),
                onTap: () => _openTimer(context),
              ),
              _ToolTile(
                icon: Icons.password_rounded,
                label: 'Password',
                color: const Color(0xFF4CAF50),
                onTap: () => _generatePassword(context),
              ),
              _ToolTile(
                icon: Icons.calculate_rounded,
                label: 'Calculator',
                color: const Color(0xFFAA00FF),
                onTap: () => _openCalculator(context),
              ),
              _ToolTile(
                icon: Icons.color_lens_rounded,
                label: 'Colors',
                color: const Color(0xFFE91E63),
                onTap: () => _openColorPicker(context),
              ),
              _ToolTile(
                icon: Icons.straighten_rounded,
                label: 'Converter',
                color: const Color(0xFF2196F3),
                onTap: () => _openConverter(context),
              ),
              _ToolTile(
                icon: Icons.code_rounded,
                label: 'JSON',
                color: const Color(0xFF00BCD4),
                onTap: () => _openJsonFormatter(context),
              ),
              _ToolTile(
                icon: Icons.lock_rounded,
                label: 'Encrypt',
                color: const Color(0xFFFF5722),
                onTap: () => _openEncryptor(context),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openQrScanner(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF120020),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  color: Colors.white.withValues(alpha: 0.2),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: 200, height: 200,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFF00D1FF).withValues(alpha: 0.3),
                  ),
                ),
                child: const Center(
                  child: Icon(Icons.qr_code_scanner_rounded,
                    size: 48, color: Color(0xFF00D1FF)),
                ),
              ),
              const SizedBox(height: 16),
              Text('Point camera at QR code',
                style: GoogleFonts.outfit(color: Colors.white54)),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  void _openTimer(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF120020),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _TimerSheet(),
    );
  }

  void _generatePassword(BuildContext context) {
    const chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!@#\$%^&*';
    final r = Random();
    final pw = List.generate(16, (_) => chars[r.nextInt(chars.length)]).join();
    Clipboard.setData(ClipboardData(text: pw));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Password copied: $pw',
          style: GoogleFonts.outfit(fontSize: 12)),
        backgroundColor: const Color(0xFF1A0033),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _openCalculator(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF120020),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _CalculatorSheet(),
    );
  }

  void _openColorPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF120020),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _ColorPickerSheet(),
    );
  }

  void _openConverter(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF120020),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _ConverterSheet(),
    );
  }

  void _openJsonFormatter(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF120020),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _JsonFormatterSheet(),
    );
  }

  void _openEncryptor(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF120020),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _EncryptorSheet(),
    );
  }
}

class _ToolTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ToolTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: color.withValues(alpha: 0.08),
          border: Border.all(color: color.withValues(alpha: 0.12)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color.withValues(alpha: 0.8), size: 22),
            const SizedBox(height: 6),
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 9,
                fontWeight: FontWeight.w500,
                color: Colors.white.withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Timer Sheet ───────────────────────────────────────────────
class _TimerSheet extends StatefulWidget {
  @override
  State<_TimerSheet> createState() => _TimerSheetState();
}

class _TimerSheetState extends State<_TimerSheet> {
  int _seconds = 0;
  bool _running = false;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${(_seconds ~/ 60).toString().padLeft(2, '0')}:${(_seconds % 60).toString().padLeft(2, '0')}',
              style: GoogleFonts.orbitron(
                fontSize: 48,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _TimerButton(
                  icon: _running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: _running ? const Color(0xFFFF9800) : const Color(0xFF4CAF50),
                  onTap: () {
                    setState(() => _running = !_running);
                    if (_running) _startTimer();
                  },
                ),
                const SizedBox(width: 16),
                _TimerButton(
                  icon: Icons.replay_rounded,
                  color: const Color(0xFFFF0057),
                  onTap: () => setState(() { _seconds = 0; _running = false; }),
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  void _startTimer() async {
    while (_running && _seconds < 5999) {
      await Future.delayed(const Duration(seconds: 1));
      if (_running && mounted) setState(() => _seconds++);
    }
  }
}

class _TimerButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _TimerButton({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 56, height: 56,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: 0.15),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Icon(icon, color: color, size: 28),
      ),
    );
  }
}

// ── Calculator Sheet ──────────────────────────────────────────
class _CalculatorSheet extends StatefulWidget {
  @override
  State<_CalculatorSheet> createState() => _CalculatorSheetState();
}

class _CalculatorSheetState extends State<_CalculatorSheet> {
  String _expression = '';
  String _result = '0';

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                _expression.isEmpty ? '0' : _expression,
                style: GoogleFonts.outfit(
                  fontSize: 20, color: Colors.white38),
              ),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                _result,
                style: GoogleFonts.orbitron(
                  fontSize: 36, fontWeight: FontWeight.w700,
                  color: Colors.white),
              ),
            ),
            const SizedBox(height: 16),
            _calcRow(['C', '(', ')', '÷']),
            _calcRow(['7', '8', '9', '×']),
            _calcRow(['4', '5', '6', '-']),
            _calcRow(['1', '2', '3', '+']),
            _calcRow(['0', '.', '⌫', '=']),
          ],
        ),
      ),
    );
  }

  Widget _calcRow(List<String> buttons) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: buttons.map((b) => Expanded(
          child: GestureDetector(
            onTap: () => _onCalcTap(b),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              height: 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: _isOperator(b)
                    ? const Color(0xFFFF0057).withValues(alpha: 0.15)
                    : Colors.white.withValues(alpha: 0.06),
              ),
              child: Center(
                child: Text(b, style: GoogleFonts.outfit(
                  fontSize: 18,
                  color: _isOperator(b)
                      ? const Color(0xFFFF0057)
                      : Colors.white70,
                )),
              ),
            ),
          ),
        )).toList(),
      ),
    );
  }

  bool _isOperator(String b) =>
      ['÷', '×', '-', '+', '='].contains(b);

  void _onCalcTap(String b) {
    setState(() {
      if (b == 'C') {
        _expression = '';
        _result = '0';
      } else if (b == '⌫') {
        if (_expression.isNotEmpty) {
          _expression = _expression.substring(0, _expression.length - 1);
        }
      } else if (b == '=') {
        try {
          final expr = _expression
              .replaceAll('×', '*')
              .replaceAll('÷', '/');
          // Simple eval for basic expressions
          final result = _simpleEval(expr);
          _result = result;
          _expression = '';
        } catch (_) {
          _result = 'Error';
        }
      } else {
        _expression += b;
      }
    });
  }

  String _simpleEval(String expr) {
    try {
      // Very basic: only handles a OP b pattern
      final ops = ['+', '-', '*', '/'];
      for (final op in ops) {
        final idx = expr.indexOf(op);
        if (idx > 0) {
          final a = double.parse(expr.substring(0, idx));
          final b = double.parse(expr.substring(idx + 1));
          double r;
          switch (op) {
            case '+': r = a + b; break;
            case '-': r = a - b; break;
            case '*': r = a * b; break;
            case '/': r = a / b; break;
            default: r = 0;
          }
          return r == r.toInt().toDouble()
              ? r.toInt().toString()
              : r.toStringAsFixed(4);
        }
      }
      return expr;
    } catch (_) {
      return 'Error';
    }
  }
}

// ── Color Picker Sheet ────────────────────────────────────────
class _ColorPickerSheet extends StatefulWidget {
  @override
  State<_ColorPickerSheet> createState() => _ColorPickerSheetState();
}

class _ColorPickerSheetState extends State<_ColorPickerSheet> {
  Color _selected = const Color(0xFFFF0057);

  final _presets = [
    const Color(0xFFFF0057),
    const Color(0xFF00D1FF),
    const Color(0xFFAA00FF),
    const Color(0xFF4CAF50),
    const Color(0xFFFF9800),
    const Color(0xFFE91E63),
    const Color(0xFF2196F3),
    const Color(0xFF00BCD4),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 120, height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _selected,
                boxShadow: [
                  BoxShadow(
                    color: _selected.withValues(alpha: 0.4),
                    blurRadius: 30, spreadRadius: 5),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              '#${_selected.value.toRadixString(16).substring(2).toUpperCase()}',
              style: GoogleFonts.orbitron(
                fontSize: 18, color: Colors.white),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12, runSpacing: 12,
              children: _presets.map((c) => GestureDetector(
                onTap: () => setState(() => _selected = c),
                child: Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: c,
                    border: _selected == c
                        ? Border.all(color: Colors.white, width: 3)
                        : null,
                  ),
                ),
              )).toList(),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

// ── Converter Sheet ───────────────────────────────────────────
class _ConverterSheet extends StatefulWidget {
  @override
  State<_ConverterSheet> createState() => _ConverterSheetState();
}

class _ConverterSheetState extends State<_ConverterSheet> {
  final _input = TextEditingController();
  String _from = 'km';
  String _to = 'mi';
  String _result = '';

  final _units = ['km', 'mi', 'm', 'ft', 'kg', 'lb', '°C', '°F'];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    keyboardType: TextInputType.number,
                    style: GoogleFonts.orbitron(
                      fontSize: 24, color: Colors.white),
                    decoration: InputDecoration(
                      hintText: '0',
                      hintStyle: GoogleFonts.orbitron(
                        fontSize: 24, color: Colors.white24),
                      border: InputBorder.none,
                    ),
                    onChanged: (_) => _convert(),
                  ),
                ),
                _unitDropdown(_from, (v) => setState(() { _from = v!; _convert(); })),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Icon(Icons.arrow_forward_rounded,
                    color: Colors.white38),
                ),
                _unitDropdown(_to, (v) => setState(() { _to = v!; _convert(); })),
              ],
            ),
            const SizedBox(height: 16),
            Text(_result, style: GoogleFonts.orbitron(
              fontSize: 32, fontWeight: FontWeight.w700,
              color: const Color(0xFF00D1FF))),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _unitDropdown(String value, ValueChanged<String?> onChanged) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: Colors.white.withValues(alpha: 0.06),
      ),
      child: DropdownButton<String>(
        value: value,
        dropdownColor: const Color(0xFF1A0033),
        underline: const SizedBox(),
        isDense: true,
        style: GoogleFonts.outfit(fontSize: 14, color: Colors.white),
        items: _units.map((u) =>
          DropdownMenuItem(value: u, child: Text(u))).toList(),
        onChanged: onChanged,
      ),
    );
  }

  void _convert() {
    final val = double.tryParse(_input.text);
    if (val == null) { setState(() => _result = ''); return; }
    double r;
    if (_from == _to) { r = val; }
    else if (_from == 'km' && _to == 'mi') r = val * 0.621371;
    else if (_from == 'mi' && _to == 'km') r = val * 1.60934;
    else if (_from == 'm' && _to == 'ft') r = val * 3.28084;
    else if (_from == 'ft' && _to == 'm') r = val * 0.3048;
    else if (_from == 'kg' && _to == 'lb') r = val * 2.20462;
    else if (_from == 'lb' && _to == 'kg') r = val * 0.453592;
    else if (_from == '°C' && _to == '°F') r = val * 9 / 5 + 32;
    else if (_from == '°F' && _to == '°C') r = (val - 32) * 5 / 9;
    else r = val;
    setState(() => _result = r == r.toInt().toDouble()
        ? r.toInt().toString()
        : r.toStringAsFixed(4));
  }
}

// ── JSON Formatter Sheet ──────────────────────────────────────
class _JsonFormatterSheet extends StatefulWidget {
  @override
  State<_JsonFormatterSheet> createState() => _JsonFormatterSheetState();
}

class _JsonFormatterSheetState extends State<_JsonFormatterSheet> {
  final _input = TextEditingController();
  String _output = '';
  String? _error;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('JSON Formatter',
              style: GoogleFonts.outfit(
                fontSize: 18, fontWeight: FontWeight.w600,
                color: Colors.white)),
            const SizedBox(height: 12),
            TextField(
              controller: _input,
              maxLines: 4,
              style: GoogleFonts.outfit(fontSize: 12, color: Colors.white70),
              decoration: InputDecoration(
                hintText: 'Paste JSON here...',
                hintStyle: GoogleFonts.outfit(
                  fontSize: 12, color: Colors.white24),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.04),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _formatJson,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00D1FF).withValues(alpha: 0.15),
                    ),
                    child: Text('Format', style: GoogleFonts.outfit(
                      color: const Color(0xFF00D1FF))),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _minifyJson,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFAA00FF).withValues(alpha: 0.15),
                    ),
                    child: Text('Minify', style: GoogleFonts.outfit(
                      color: const Color(0xFFAA00FF))),
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: GoogleFonts.outfit(
                fontSize: 12, color: const Color(0xFFFF0057))),
            ],
            if (_output.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                constraints: const BoxConstraints(maxHeight: 200),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.white.withValues(alpha: 0.04),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(_output,
                    style: GoogleFonts.outfit(
                      fontSize: 11, color: Colors.white70)),
                ),
              ),
            ],
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  void _formatJson() {
    try {
      final obj = _parseJson(_input.text);
      setState(() {
        _output = _prettyPrint(obj, 0);
        _error = null;
      });
    } catch (e) {
      setState(() { _error = e.toString(); _output = ''; });
    }
  }

  void _minifyJson() {
    try {
      final obj = _parseJson(_input.text);
      setState(() {
        _output = obj.toString();
        _error = null;
      });
    } catch (e) {
      setState(() { _error = e.toString(); _output = ''; });
    }
  }

  dynamic _parseJson(String text) {
    // Very basic JSON parser
    text = text.trim();
    if (text.startsWith('{')) return _parseMap(text);
    if (text.startsWith('[')) return _parseList(text);
    throw const FormatException('Invalid JSON');
  }

  Map<String, dynamic> _parseMap(String text) {
    final map = <String, dynamic>{};
    text = text.substring(1, text.length - 1).trim();
    if (text.isEmpty) return map;
    final pairs = _splitTopLevel(text, ',');
    for (final pair in pairs) {
      final colonIdx = pair.indexOf(':');
      if (colonIdx < 0) continue;
      final key = pair.substring(0, colonIdx).trim();
      final val = pair.substring(colonIdx + 1).trim();
      final cleanKey = key.replaceAll(RegExp(r'^"|"$'), '');
      map[cleanKey] = _parseValue(val);
    }
    return map;
  }

  List<dynamic> _parseList(String text) {
    text = text.substring(1, text.length - 1).trim();
    if (text.isEmpty) return [];
    return _splitTopLevel(text, ',').map(_parseValue).toList();
  }

  dynamic _parseValue(String val) {
    val = val.trim();
    if (val == 'null') return null;
    if (val == 'true') return true;
    if (val == 'false') return false;
    if (val.startsWith('"')) return val.substring(1, val.length - 1);
    if (val.startsWith('{')) return _parseMap(val);
    if (val.startsWith('[')) return _parseList(val);
    return num.tryParse(val) ?? val;
  }

  List<String> _splitTopLevel(String text, String sep) {
    final result = <String>[];
    int start = 0;
    bool inString = false;
    for (int i = 0; i < text.length; i++) {
      if (text[i] == '"') inString = !inString;
      if (!inString) {
        if (text[i] == sep[0] && (sep.length == 1 || i + 1 < text.length && text[i + 1] == sep[0])) {
          result.add(text.substring(start, i));
          start = i + sep.length;
          if (sep.length > 1) i++;
        }
      }
    }
    if (start < text.length) result.add(text.substring(start));
    return result;
  }

  String _prettyPrint(dynamic obj, int indent) {
    final pad = '  ' * indent;
    final innerPad = '  ' * (indent + 1);
    if (obj is Map) {
      if (obj.isEmpty) return '{}';
      final entries = obj.entries.map((e) =>
        '$innerPad"${e.key}": ${_prettyPrint(e.value, indent + 1)}');
      return '{\n${entries.join(',\n')}\n$pad}';
    }
    if (obj is List) {
      if (obj.isEmpty) return '[]';
      final items = obj.map((e) => '$innerPad${_prettyPrint(e, indent + 1)}');
      return '[\n${items.join(',\n')}\n$pad]';
    }
    if (obj is String) return '"$obj"';
    return obj.toString();
  }
}

// ── Encryptor Sheet ───────────────────────────────────────────
class _EncryptorSheet extends StatefulWidget {
  @override
  State<_EncryptorSheet> createState() => _EncryptorSheetState();
}

class _EncryptorSheetState extends State<_EncryptorSheet> {
  final _input = TextEditingController();
  final _key = TextEditingController();
  String _output = '';
  bool _encryptMode = true;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: () => setState(() => _encryptMode = true),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: _encryptMode
                          ? const Color(0xFF4CAF50).withValues(alpha: 0.15)
                          : Colors.transparent,
                    ),
                    child: Text('Encrypt',
                      style: GoogleFonts.outfit(
                        color: _encryptMode
                            ? const Color(0xFF4CAF50)
                            : Colors.white38)),
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: () => setState(() => _encryptMode = false),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: !_encryptMode
                          ? const Color(0xFFFF9800).withValues(alpha: 0.15)
                          : Colors.transparent,
                    ),
                    child: Text('Decrypt',
                      style: GoogleFonts.outfit(
                        color: !_encryptMode
                            ? const Color(0xFFFF9800)
                            : Colors.white38)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _input,
              maxLines: 3,
              style: GoogleFonts.outfit(fontSize: 12, color: Colors.white70),
              decoration: InputDecoration(
                hintText: _encryptMode ? 'Text to encrypt...' : 'Base64 to decode...',
                hintStyle: GoogleFonts.outfit(
                  fontSize: 12, color: Colors.white24),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.04),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _key,
              style: GoogleFonts.outfit(fontSize: 12, color: Colors.white70),
              decoration: InputDecoration(
                hintText: 'Key (optional)',
                hintStyle: GoogleFonts.outfit(
                  fontSize: 12, color: Colors.white24),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.04),
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _process,
              style: ElevatedButton.styleFrom(
                backgroundColor: (_encryptMode
                    ? const Color(0xFF4CAF50)
                    : const Color(0xFFFF9800)).withValues(alpha: 0.15),
              ),
              child: Text(_encryptMode ? 'Encrypt' : 'Decrypt',
                style: GoogleFonts.outfit(
                  color: _encryptMode
                      ? const Color(0xFF4CAF50)
                      : const Color(0xFFFF9800))),
            ),
            if (_output.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.white.withValues(alpha: 0.04),
                ),
                child: SelectableText(_output,
                  style: GoogleFonts.outfit(
                    fontSize: 11, color: Colors.white70)),
              ),
            ],
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  void _process() {
    final text = _input.text;
    if (text.isEmpty) return;
    setState(() {
      if (_encryptMode) {
        // Simple XOR + Base64-like encoding
        _output = _xorEncode(text, _key.text);
      } else {
        _output = _xorDecode(text, _key.text);
      }
    });
  }

  String _xorEncode(String text, String key) {
    if (key.isEmpty) return _simpleBase64Encode(text);
    final bytes = <int>[];
    for (int i = 0; i < text.length; i++) {
      bytes.add(text.codeUnitAt(i) ^ key.codeUnitAt(i % key.length));
    }
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  String _xorDecode(String hex, String key) {
    if (key.isEmpty) return _simpleBase64Decode(hex);
    final bytes = <int>[];
    for (int i = 0; i < hex.length; i += 2) {
      bytes.add(int.parse(hex.substring(i, i + 2), radix: 16));
    }
    final chars = <String>[];
    for (int i = 0; i < bytes.length; i++) {
      chars.add(String.fromCharCode(
        bytes[i] ^ key.codeUnitAt(i % key.length)));
    }
    return chars.join();
  }

  String _simpleBase64Encode(String text) {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
    final bytes = text.codeUnits;
    String result = '';
    for (int i = 0; i < bytes.length; i += 3) {
      final b1 = bytes[i];
      final b2 = i + 1 < bytes.length ? bytes[i + 1] : 0;
      final b3 = i + 2 < bytes.length ? bytes[i + 2] : 0;
      result += chars[(b1 >> 2) & 63];
      result += chars[((b1 & 3) << 4) | ((b2 >> 4) & 15)];
      if (i + 1 < bytes.length) result += chars[((b2 & 15) << 2) | ((b3 >> 6) & 3)];
      if (i + 2 < bytes.length) result += chars[b3 & 63];
    }
    while (result.length % 4 != 0) result += '=';
    return result;
  }

  String _simpleBase64Decode(String encoded) {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
    encoded = encoded.replaceAll('=', '');
    final bytes = <int>[];
    for (int i = 0; i < encoded.length; i += 4) {
      final c1 = chars.indexOf(encoded[i]);
      final c2 = i + 1 < encoded.length ? chars.indexOf(encoded[i + 1]) : 0;
      final c3 = i + 2 < encoded.length ? chars.indexOf(encoded[i + 2]) : 0;
      final c4 = i + 3 < encoded.length ? chars.indexOf(encoded[i + 3]) : 0;
      bytes.add((c1 << 2) | (c2 >> 4));
      if (i + 2 < encoded.length) bytes.add(((c2 & 15) << 4) | (c3 >> 2));
      if (i + 3 < encoded.length) bytes.add(((c3 & 3) << 6) | c4);
    }
    return String.fromCharCodes(bytes);
  }
}
