import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ClipboardManager extends StatefulWidget {
  const ClipboardManager({super.key});

  @override
  State<ClipboardManager> createState() => _ClipboardManagerState();
}

class _ClipboardManagerState extends State<ClipboardManager> {
  List<String> _history = [];
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final history = prefs.getStringList('clipboard_history') ?? [];
    if (mounted) setState(() => _history = history);
  }

  Future<void> _saveHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('clipboard_history', _history);
  }

  Future<void> _copyFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null && data!.text!.isNotEmpty) {
      final text = data.text!;
      setState(() {
        _history.removeWhere((e) => e == text);
        _history.insert(0, text);
        if (_history.length > 20) _history = _history.sublist(0, 20);
      });
      _saveHistory();
    }
  }

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied!', style: GoogleFonts.outfit(fontSize: 12)),
        backgroundColor: const Color(0xFF1A0033),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _removeItem(int index) {
    setState(() => _history.removeAt(index));
    _saveHistory();
  }

  @override
  Widget build(BuildContext context) {
    final displayItems = _expanded ? _history : _history.take(3).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.content_paste_rounded,
                color: Colors.white.withValues(alpha: 0.3),
                size: 14,
              ),
              const SizedBox(width: 6),
              Text(
                'CLIPBOARD',
                style: GoogleFonts.outfit(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: 0.3),
                  letterSpacing: 1.5,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: _copyFromClipboard,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: const Color(0xFF00D1FF).withValues(alpha: 0.1),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add_rounded,
                        color: const Color(0xFF00D1FF).withValues(alpha: 0.7),
                        size: 14),
                      const SizedBox(width: 4),
                      Text(
                        'Paste',
                        style: GoogleFonts.outfit(
                          fontSize: 10,
                          color: const Color(0xFF00D1FF).withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_history.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Colors.white.withValues(alpha: 0.03),
              ),
              child: Center(
                child: Text(
                  'No clipboard items yet',
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.3),
                  ),
                ),
              ),
            )
          else ...[
            ...displayItems.asMap().entries.map((entry) {
              final i = entry.key;
              final item = entry.value;
              return GestureDetector(
                onTap: () => _copyToClipboard(item),
                onLongPress: () => _removeItem(i),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: Colors.white.withValues(alpha: 0.04),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          item,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            color: Colors.white.withValues(alpha: 0.6),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.copy_rounded,
                        size: 14,
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                    ],
                  ),
                ),
              );
            }),
            if (_history.length > 3)
              GestureDetector(
                onTap: () => setState(() => _expanded = !_expanded),
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    _expanded ? 'Show less' : 'Show all (${_history.length})',
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      color: const Color(0xFF00D1FF).withValues(alpha: 0.5),
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
