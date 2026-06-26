import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/launcher_memory_service.dart';

/// QuickNotesWidget — Sticky-note style widget with premium glass UI.
class QuickNotesWidget extends StatefulWidget {
  const QuickNotesWidget({super.key});

  @override
  State<QuickNotesWidget> createState() => _QuickNotesWidgetState();
}

class _QuickNotesWidgetState extends State<QuickNotesWidget> {
  final TextEditingController _controller = TextEditingController();
  bool _isEditing = false;
  String _savedNote = '';
  bool _hasNote = false;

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
    try {
      final note =
          await LauncherMemoryService.instance.getPreference('launcher_quick_note');
      if (note != null && mounted) {
        setState(() {
          _savedNote = note;
          _hasNote = true;
        });
      }
    } catch (_) {}
  }

  Future<void> _saveNote() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      await LauncherMemoryService.instance.removePreference('launcher_quick_note');
      setState(() {
        _savedNote = '';
        _hasNote = false;
        _isEditing = false;
      });
      return;
    }
    await LauncherMemoryService.instance.setPreference('launcher_quick_note', text);
    setState(() {
      _savedNote = text;
      _hasNote = true;
      _isEditing = false;
    });
    HapticFeedback.lightImpact();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        if (!_isEditing) {
          setState(() {
            _isEditing = true;
            _controller.text = _savedNote;
          });
        }
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFFF59E0B).withValues(alpha: 0.06),
              const Color(0xFFF59E0B).withValues(alpha: 0.02),
            ],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
            width: 0.8,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFF59E0B).withValues(alpha: 0.04),
              blurRadius: 12,
              spreadRadius: -4,
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 10,
              spreadRadius: -4,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(
                    Icons.sticky_note_2_rounded,
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.8),
                    size: 13,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'QUICK NOTE',
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.4),
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2,
                  ),
                ),
                const Spacer(),
                if (_isEditing || _hasNote)
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      if (_isEditing) {
                        _saveNote();
                      } else {
                        setState(() => _isEditing = true);
                        _controller.text = _savedNote;
                      }
                    },
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Icon(
                        _isEditing ? Icons.check_rounded : Icons.edit_rounded,
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.7),
                        size: 13,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (_isEditing)
              TextField(
                controller: _controller,
                autofocus: true,
                maxLines: null,
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 13,
                ),
                decoration: InputDecoration(
                  hintText: 'Type a quick note...',
                  hintStyle: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.3),
                    fontSize: 13,
                  ),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  isDense: true,
                ),
                onSubmitted: (_) => _saveNote(),
              )
            else if (_hasNote)
              Text(
                _savedNote,
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 13,
                  height: 1.4,
                ),
              )
            else
              Text(
                'Tap to add a note...',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.25),
                  fontSize: 13,
                  fontStyle: FontStyle.italic,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
