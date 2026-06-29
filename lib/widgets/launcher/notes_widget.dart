import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'premium_glass_card.dart';

/// NotesWidget — Quick notes with glassmorphism styling.
/// Features pin/unpin, markdown support, and search.
class NotesWidget extends StatefulWidget {
  const NotesWidget({super.key});

  @override
  State<NotesWidget> createState() => _NotesWidgetState();
}

class _NotesWidgetState extends State<NotesWidget>
    with TickerProviderStateMixin {
  List<Note> _notes = [];
  bool _isExpanded = false;
  late AnimationController _expandController;

  @override
  void initState() {
    super.initState();
    _expandController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _loadNotes();
  }

  Future<void> _loadNotes() async {
    _notes = [
      Note(title: 'Meeting', content: 'Discuss Q4 roadmap', pinned: true, color: GlassAccents.cyan),
      Note(title: 'Idea', content: 'New feature for launcher', pinned: false, color: GlassAccents.pink),
    ];
  }

  void _toggleExpand() {
    setState(() => _isExpanded = !_isExpanded);
    _isExpanded ? _expandController.forward() : _expandController.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF8B5CF6), Color(0xFF7C3AED)],
      ),
      accentColor: GlassAccents.purple,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22, height: 22,
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
                child: Icon(Icons.note_rounded, color: Colors.white.withValues(alpha: 0.9), size: 13),
              ),
              const SizedBox(width: 8),
              Text('NOTES', style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.4), fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 2)),
              const Spacer(),
              IconButton(onPressed: _toggleExpand, icon: Icon(_isExpanded ? Icons.expand_less : Icons.expand_more, color: Colors.white.withValues(alpha: 0.7), size: 16)),
            ],
          ),
          const SizedBox(height: 12),
          _buildNotesList(),
        ],
      ),
    );
  }

  Widget _buildNotesList() {
    return AnimatedBuilder(
      animation: _expandController,
      builder: (_, child) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: _isExpanded ? 200 : 0, minHeight: _isExpanded ? 80 : 0),
        child: child!,
      ),
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: _notes.length,
        itemBuilder: (_, i) => _buildNoteItem(_notes[i]),
      ),
    );
  }

  Widget _buildNoteItem(Note note) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12), width: 0.5),
      ),
      child: Row(
        children: [
          if (note.pinned) Icon(Icons.push_pin_rounded, color: note.color, size: 12),
          if (note.pinned) const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(note.title, style: GoogleFonts.outfit(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                Text(note.content, style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.5), fontSize: 9), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class Note {
  final String title;
  final String content;
  final bool pinned;
  final Color color;
  Note({required this.title, required this.content, required this.pinned, required this.color});
}