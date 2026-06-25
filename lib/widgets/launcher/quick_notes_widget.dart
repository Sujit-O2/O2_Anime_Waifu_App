import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/launcher_memory_service.dart';

/// QuickNotesWidget — Sticky-note style widget for the launcher home.
///
/// Tap to add/edit a quick note that persists to SQLite.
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
      final note = await LauncherMemoryService.instance.getPreference('launcher_quick_note');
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
          color: const Color(0xFFF59E0B).withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.sticky_note_2_rounded,
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.7),
                  size: 16,
                ),
                const SizedBox(width: 8),
                Text(
                  'QUICK NOTE',
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.35),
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
                    child: Icon(
                      _isEditing ? Icons.check_rounded : Icons.edit_rounded,
                      color: Colors.white.withValues(alpha: 0.4),
                      size: 14,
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
                  color: Colors.white.withValues(alpha: 0.3),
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
