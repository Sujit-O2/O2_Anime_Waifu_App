import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class QuickNotes extends StatefulWidget {
  const QuickNotes({super.key});

  @override
  State<QuickNotes> createState() => _QuickNotesState();
}

class _QuickNotesState extends State<QuickNotes> {
  final _controller = TextEditingController();
  bool _isEditing = false;
  String _savedNote = '';

  @override
  void initState() {
    super.initState();
    _loadNote();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadNote() async {
    final prefs = await SharedPreferences.getInstance();
    final note = prefs.getString('launcher_quick_note') ?? '';
    if (mounted) {
      setState(() {
        _savedNote = note;
        _controller.text = note;
      });
    }
  }

  Future<void> _saveNote() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('launcher_quick_note', _controller.text);
    if (mounted) {
      setState(() {
        _savedNote = _controller.text;
        _isEditing = false;
      });
    }
  }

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
                Icons.note_alt_rounded,
                color: Colors.white.withValues(alpha: 0.3),
                size: 14,
              ),
              const SizedBox(width: 6),
              Text(
                'QUICK NOTE',
                style: GoogleFonts.outfit(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: 0.3),
                  letterSpacing: 1.5,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  if (_isEditing) {
                    _saveNote();
                  } else {
                    setState(() => _isEditing = true);
                  }
                },
                child: Icon(
                  _isEditing ? Icons.check_rounded : Icons.edit_rounded,
                  color: _isEditing
                      ? const Color(0xFF4CAF50)
                      : Colors.white.withValues(alpha: 0.3),
                  size: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: Colors.white.withValues(alpha: 0.04),
              border: Border.all(
                color: _isEditing
                    ? const Color(0xFFFF0057).withValues(alpha: 0.2)
                    : Colors.white.withValues(alpha: 0.06),
              ),
            ),
            child: _isEditing
                ? TextField(
                    controller: _controller,
                    autofocus: true,
                    maxLines: 3,
                    minLines: 2,
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                    decoration: InputDecoration(
                      hintText: 'Jot something down...',
                      hintStyle: GoogleFonts.outfit(
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.25),
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  )
                : Text(
                    _savedNote.isEmpty ? 'Tap to add a note...' : _savedNote,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      color: _savedNote.isEmpty
                          ? Colors.white.withValues(alpha: 0.25)
                          : Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
