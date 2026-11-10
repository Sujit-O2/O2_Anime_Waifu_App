import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async' show unawaited;
import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';

import 'package:anime_waifu/config/app_themes.dart';

class NotesPadPage extends StatefulWidget {
  const NotesPadPage({super.key});
  @override
  State<NotesPadPage> createState() => _NotesPadPageState();
}

class _Note {
  String id, title, body, color;
  DateTime date;
  _Note({
    required this.id,
    required this.title,
    required this.body,
    required this.color,
    required this.date,
  });
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'color': color,
    'date': date.toIso8601String(),
  };
  factory _Note.fromJson(Map<String, dynamic> j) => _Note(
    id: j['id']?.toString() ?? '',
    title: j['title']?.toString() ?? '',
    body: j['body']?.toString() ?? '',
    color: j['color']?.toString() ?? '',
    date: DateTime.tryParse(j['date']?.toString() ?? '') ?? DateTime.now(),
  );
}

class _NotesPadPageState extends State<NotesPadPage> {
  List<_Note> _notes = [];
  String _search = '';
  static const _noteColors = [
    '#1A1A2E',
    '#2D0B3E',
    '#0A1A2E',
    '#1A2E0A',
    '#2E1A0A',
    '#2E0A1A',
  ];

  @override
  void initState() {
    super.initState();
    unawaited(AppDB.instance.recordUsage('notes_pad'));
    _load();
  }

  Future<void> _load() async {
    final p = PrefsCache.instance;
    final raw = p.getString('notespad');
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          if (!mounted) return;
          setState(
            () => _notes = decoded
                .whereType<Map<dynamic, dynamic>>()
                .map((e) => _Note.fromJson(Map<String, dynamic>.from(e)))
                .toList(),
          );
        }
      } catch (e) {
        if (kDebugMode) AppLogger.debug('Auto', '[NotesPad] _load failed: $e');
      }
    }
  }

  Future<void> _save() async {
    final p = PrefsCache.instance;
    await p.setString(
      'notespad',
      jsonEncode(_notes.map((n) => n.toJson()).toList()),
    );
  }

  Color _parseColor(String hex) =>
      Color(int.parse(hex.replaceFirst('#', '0xFF')));

  void _openNote(_Note? note) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    final titleCtrl = TextEditingController(text: note?.title ?? '');
    final bodyCtrl = TextEditingController(text: note?.body ?? '');
    String color = note?.color ?? _noteColors[0];
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setBS) => Container(
          height: MediaQuery.of(ctx).size.height * 0.85,
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          decoration: BoxDecoration(
            color: _parseColor(color),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.close,
                      color: Colors.white.withValues(alpha: 0.38),
                    ),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                  Expanded(
                    child: Text(
                      note == null ? 'New Note' : 'Edit Note',
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.54),
                        fontSize: 13,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.check_rounded, color: tokens.glowColor),
                    onPressed: () {
                      if (titleCtrl.text.trim().isEmpty &&
                          bodyCtrl.text.trim().isEmpty) {
                        return;
                      }

                      if (note != null) {
                        note.title = titleCtrl.text.trim();
                        note.body = bodyCtrl.text.trim();
                        note.color = color;
                        note.date = DateTime.now();
                      } else {
                        _notes.insert(
                          0,
                          _Note(
                            id: 'n_${DateTime.now().millisecondsSinceEpoch}',
                            title: titleCtrl.text.trim(),
                            body: bodyCtrl.text.trim(),
                            color: color,
                            date: DateTime.now(),
                          ),
                        );
                      }
                      _save();
                      setState(() {});
                      Navigator.pop(ctx);
                    },
                  ),
                ],
              ),
              // Color picker
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: _noteColors
                      .map(
                        (c) => GestureDetector(
                          onTap: () => setBS(() => color = c),
                          child: Container(
                            width: 28,
                            height: 28,
                            margin: const EdgeInsets.only(right: 6),
                            decoration: BoxDecoration(
                              color: _parseColor(c),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: c == color
                                    ? Colors.white
                                    : Colors.white12,
                                width: c == color ? 2.5 : 1,
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              Divider(color: Colors.white.withValues(alpha: 0.07), height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  controller: titleCtrl,
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  cursorColor: tokens.glowColor,
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: 'Title…',
                    hintStyle: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.24),
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: TextField(
                    controller: bodyCtrl,
                    maxLines: null,
                    expands: true,
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 14,
                      height: 1.6,
                    ),
                    cursorColor: tokens.glowColor,
                    keyboardType: TextInputType.multiline,
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: 'Write your note here…',
                      hintStyle: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.24),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final filtered = _notes
        .where(
          (n) =>
              n.title.toLowerCase().contains(_search.toLowerCase()) ||
              n.body.toLowerCase().contains(_search.toLowerCase()),
        )
        .toList();
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new,
            color: Colors.white.withValues(alpha: 0.7),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'NOTES' /* TODO(i18n): extract string */,
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            letterSpacing: 2,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.add_circle_outline, color: tokens.glowColor),
            onPressed: () => _openNote(null),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openNote(null),
        backgroundColor: tokens.glowColor,
        icon: const Icon(Icons.edit_outlined, color: Colors.white),
        label: Text(
          'Note' /* TODO(i18n): extract string */,
          style: GoogleFonts.outfit(color: Colors.white),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Colors.white.withValues(alpha: 0.05),
                border: Border.all(color: Colors.white12),
              ),
              child: TextField(
                onChanged: (v) => setState(() => _search = v),
                style: GoogleFonts.outfit(color: Colors.white, fontSize: 13),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: Colors.white.withValues(alpha: 0.38),
                    size: 20,
                  ),
                  hintText: 'Search notes…',
                  hintStyle: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.24),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          '📝' /* TODO(i18n): extract string */,
                          style: TextStyle(fontSize: 48),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _notes.isEmpty
                              ? 'No notes yet, Darling~'
                              : 'No notes match your search',
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.38),
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 0.85,
                        ),
                    itemCount: filtered.length,
                    itemBuilder: (ctx, i) {
                      final n = filtered[i];
                      return GestureDetector(
                        onTap: () {
                          _openNote(n);
                        },
                        onLongPress: () {
                          Clipboard.setData(
                            ClipboardData(text: '${n.title}\n${n.body}'),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Copied!' /* TODO(i18n): extract string */,
                                style: GoogleFonts.outfit(),
                              ),
                              backgroundColor: tokens.glowColor,
                              behavior: SnackBarBehavior.floating,
                              duration: const Duration(seconds: 1),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: _parseColor(n.color),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.07),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (n.title.isNotEmpty)
                                Text(
                                  n.title,
                                  style: GoogleFonts.outfit(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              if (n.title.isNotEmpty && n.body.isNotEmpty)
                                const SizedBox(height: 6),
                              Expanded(
                                child: Text(
                                  n.body,
                                  style: GoogleFonts.outfit(
                                    color: Colors.white.withValues(alpha: 0.54),
                                    fontSize: 12,
                                    height: 1.5,
                                  ),
                                  overflow: TextOverflow.fade,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${months[n.date.month - 1]} ${n.date.day}' /* TODO(i18n): extract string */,
                                style: GoogleFonts.outfit(
                                  color: Colors.white.withValues(alpha: 0.24),
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
