import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anime_waifu/core/launcher_colors.dart';
import 'premium_glass_card.dart';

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
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _expandController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _loadNotes();
  }

  @override
  void dispose() {
    _expandController.dispose();
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _loadNotes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('launcher_notes') ?? '[]';
      final list = (jsonDecode(raw) as List).map((e) => Note.fromMap(e as Map<String, dynamic>)).toList();
      if (mounted) setState(() => _notes = list);
    } catch (_) {
      if (mounted) setState(() => _notes = []);
    }
  }

  Future<void> _saveNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(_notes.map((n) => n.toMap()).toList());
    await prefs.setString('launcher_notes', raw);
  }

  void _addNote(String title, String content) {
    if (title.trim().isEmpty) return;
    setState(() {
      _notes.insert(0, Note(id: DateTime.now().millisecondsSinceEpoch.toString(), title: title.trim(), content: content.trim(), pinned: false, color: GlassAccents.pink));
    });
    _saveNotes();
  }

  void _togglePin(int index) {
    setState(() => _notes[index].pinned = !_notes[index].pinned);
    _saveNotes();
  }

  void _deleteNote(int index) {
    setState(() => _notes.removeAt(index));
    _saveNotes();
  }

  void _showAddDialog() {
    _titleController.clear();
    _contentController.clear();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: LauncherColors.surface,
        title: const Text('New Note', style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _titleController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: 'Title', labelStyle: TextStyle(color: Colors.white54)),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _contentController,
              style: const TextStyle(color: Colors.white),
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Content', labelStyle: TextStyle(color: Colors.white54)),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.white54))),
          TextButton(onPressed: () { _addNote(_titleController.text, _contentController.text); Navigator.pop(ctx); }, child: const Text('Add', style: TextStyle(color: LauncherColors.accent))),
        ],
      ),
    );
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
        colors: [LauncherColors.secondary, Color(0xFF7C3AED)],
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
              GestureDetector(
                onTap: _showAddDialog,
                child: Container(
                  width: 22, height: 22,
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
                  child: Icon(Icons.add_rounded, color: Colors.white.withValues(alpha: 0.7), size: 14),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(onPressed: _toggleExpand, icon: Icon(_isExpanded ? Icons.expand_less : Icons.expand_more, color: Colors.white.withValues(alpha: 0.7), size: 16)),
            ],
          ),
          const SizedBox(height: 12),
          if (_notes.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text('Tap + to add a note', style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.35), fontSize: 11)),
              ),
            )
          else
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
        itemBuilder: (_, i) => _buildNoteItem(_notes[i], i),
      ),
    );
  }

  Widget _buildNoteItem(Note note, int index) {
    return GestureDetector(
      onLongPress: () => _deleteNote(index),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12), width: 0.5),
        ),
        child: Row(
          children: [
            GestureDetector(
              onTap: () => _togglePin(index),
              child: Icon(note.pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined, color: note.pinned ? note.color : Colors.white.withValues(alpha: 0.3), size: 12),
            ),
            const SizedBox(width: 6),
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
      ),
    );
  }
}

class Note {
  String id;
  String title;
  String content;
  bool pinned;
  Color color;
  Note({required this.id, required this.title, required this.content, required this.pinned, required this.color});

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'content': content,
    'pinned': pinned,
    'colorValue': color.value,
  };

  factory Note.fromMap(Map<String, dynamic> m) => Note(
    id: m['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
    title: m['title'] ?? '',
    content: m['content'] ?? '',
    pinned: m['pinned'] ?? false,
    color: Color(m['colorValue'] as int? ?? GlassAccents.pink.value),
  );
}
