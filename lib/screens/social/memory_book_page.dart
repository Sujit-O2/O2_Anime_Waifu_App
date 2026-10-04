import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async' show unawaited;
import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:io';

import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/widgets/waifu_background.dart';
import 'package:flutter/foundation.dart' show compute, kDebugMode;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:anime_waifu/core/widgets/optimized_image.dart';

// AA8: Top-level encoder for compute() — avoids jank on lists >50.
String _encodeMemoriesJson(Object? jsonList) => jsonEncode(jsonList);

class MemoryBookPage extends StatefulWidget {
  const MemoryBookPage({super.key});
  @override
  State<MemoryBookPage> createState() => _MemoryBookPageState();
}

class _Memory {
  String id, title, note;
  DateTime date;
  String? imagePath;

  /// AA6: Cached result of File(imagePath).existsSync() — set during _load()
  /// to avoid blocking I/O on every build frame.
  bool imageExists;

  _Memory({
    required this.id,
    required this.title,
    required this.note,
    required this.date,
    this.imagePath,
    this.imageExists = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'note': note,
    'date': date.toIso8601String(),
    'imagePath': imagePath,
  };

  factory _Memory.fromJson(Map<String, dynamic> j) {
    final path = j['imagePath'] as String?;
    return _Memory(
      id: j['id']?.toString() ?? '',
      title: j['title']?.toString() ?? '',
      note: j['note']?.toString() ?? '',
      date: DateTime.parse(j['date']?.toString() ?? ''),
      imagePath: path,
      // AA6: Cache existsSync during load instead of per-frame.
      imageExists: path != null && File(path).existsSync(),
    );
  }
}

class _MemoryBookPageState extends State<MemoryBookPage> {
  List<_Memory> _memories = [];
  final _titleCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  String? _tempImagePath;
  final _picker = ImagePicker();
  // AA10: Gate for PopScope — set true only after save/confirm to allow pop.
  bool _allowSheetPop = false;

  @override
  void initState() {
    super.initState();
    unawaited(AppDB.instance.recordUsage('memory_book'));
    _load();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _noteCtrl.dispose();
    // AA9: Drop pending temp image ref on dispose.
    _tempImagePath = null;
    super.dispose();
  }

  Future<void> _load() async {
    final prefs = PrefsCache.instance;
    final raw = prefs.getString('memory_book');
    if (raw != null) {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        if (!mounted) return;
        setState(
          () => _memories = list
              .map((e) => _Memory.fromJson(e as Map<String, dynamic>))
              .toList(),
        );
      } catch (e, st) {
        if (kDebugMode)
          AppLogger.debug('Auto', '[MemoryBook] _load decode failed: $e');
      }
    }
  }

  Future<void> _save() async {
    final prefs = PrefsCache.instance;
    // AA8: Offload jsonEncode to background isolate for large lists.
    final mapped = _memories.map((m) => m.toJson()).toList();
    final encoded = _memories.length > 50
        ? await compute(_encodeMemoriesJson, mapped)
        : jsonEncode(mapped);
    await prefs.setString('memory_book', encoded);
  }

  void _showAddDialog() {
    _titleCtrl.clear();
    _noteCtrl.clear();
    _tempImagePath = null;
    _allowSheetPop = false;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(
        context,
      ).scaffoldBackgroundColor.withValues(alpha: 0.95),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setBS) {
          // AA10: Intercept swipe-down when there is unsaved text.
          Future<void> requestSheetClose() async {
            final hasUnsaved =
                _titleCtrl.text.trim().isNotEmpty ||
                _noteCtrl.text.trim().isNotEmpty;
            if (!hasUnsaved) {
              setBS(() => _allowSheetPop = true);
              await Future.microtask(() {});
              if (ctx.mounted) Navigator.pop(ctx);
              return;
            }
            final discard = await showDialog<bool>(
              context: ctx,
              builder: (_) => AlertDialog(
                title: Text(
                  'Discard unsaved memory?',
                  style: GoogleFonts.outfit(color: Colors.white),
                ),
                content: Text(
                  'You have unsaved text. Discard it?',
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.54),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: Text(
                      'Keep editing',
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(
                      'Discard',
                      style: GoogleFonts.outfit(color: Colors.redAccent),
                    ),
                  ),
                ],
              ),
            );
            if (discard == true) {
              setBS(() => _allowSheetPop = true);
              await Future.microtask(() {});
              if (ctx.mounted) Navigator.pop(ctx);
            }
          }

          return PopScope(
            canPop: _allowSheetPop,
            onPopInvokedWithResult: (didPop, _) {
              if (didPop) return;
              requestSheetClose();
            },
            child: Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Add Memory',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _inputField(_titleCtrl, 'Title (e.g. "First 100 XP day!")'),
                  const SizedBox(height: 8),
                  _inputField(_noteCtrl, 'Write a note…', lines: 3),
                  const SizedBox(height: 10),
                  // Photo
                  GestureDetector(
                    onTap: () async {
                      final p = await _picker.pickImage(
                        source: ImageSource.gallery,
                        imageQuality: 70,
                      );
                      if (p != null) setBS(() => _tempImagePath = p.path);
                    },
                    child: Container(
                      width: double.infinity,
                      height: 80,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: Colors.white.withValues(alpha: 0.04),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: _tempImagePath != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.file(
                                File(_tempImagePath!),
                                fit: BoxFit.cover,
                                // Camera capture is 12MP+; the preview is small.
                                cacheWidth: ImageDecodeBudget.tile(
                                  150,
                                  MediaQuery.devicePixelRatioOf(context),
                                ),
                                cacheHeight: ImageDecodeBudget.tile(
                                  150,
                                  MediaQuery.devicePixelRatioOf(context),
                                ),
                              ),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_photo_alternate_outlined,
                                  color: Colors.white.withValues(alpha: 0.38),
                                  size: 28,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Add photo',
                                  style: GoogleFonts.outfit(
                                    color: Colors.white.withValues(alpha: 0.38),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_titleCtrl.text.trim().isEmpty) return;
                        _memories.insert(
                          0,
                          _Memory(
                            id: 'mem_${DateTime.now().millisecondsSinceEpoch}',
                            title: _titleCtrl.text.trim(),
                            note: _noteCtrl.text.trim(),
                            date: DateTime.now(),
                            imagePath: _tempImagePath,
                            imageExists: _tempImagePath != null,
                          ),
                        );
                        _save();
                        if (!mounted) return;
                        setState(() {});
                        AffectionService.instance.addPoints(3);
                        // AA10: Bypass unsaved guard on explicit save.
                        setBS(() => _allowSheetPop = true);
                        Future.microtask(() {
                          if (ctx.mounted) Navigator.pop(ctx);
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text(
                        'Save Memory',
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ).whenComplete(() {
      if (mounted) {
        setState(() {
          _tempImagePath = null;
        });
      }
    });
  }

  Widget _inputField(
    TextEditingController ctrl,
    String hint, {
    int lines = 1,
  }) => Builder(
    builder: (context) => Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: Colors.white.withValues(alpha: 0.05),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: TextField(
        controller: ctrl,
        maxLines: lines,
        style: GoogleFonts.outfit(color: Colors.white, fontSize: 13),
        cursorColor: Theme.of(context).colorScheme.primary,
        decoration: InputDecoration(
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(12),
          hintText: hint,
          hintStyle: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.24),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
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
          'MEMORY BOOK',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(
              Icons.add_photo_alternate_outlined,
              color: Theme.of(context).colorScheme.primary,
            ),
            onPressed: _showAddDialog,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddDialog,
        backgroundColor: Theme.of(context).colorScheme.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text('Memory', style: GoogleFonts.outfit(color: Colors.white)),
      ),
      body: WaifuBackground(
        opacity: 0.09,
        tint: const Color(0xFF0A0814),
        child: _memories.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('📷', style: TextStyle(fontSize: 48)),
                    const SizedBox(height: 12),
                    Text(
                      'No memories yet, Darling~',
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.38),
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: _showAddDialog,
                      child: Text(
                        'Add first memory →',
                        style: GoogleFonts.outfit(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            : GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.8,
                ),
                itemCount: _memories.length,
                itemBuilder: (ctx, i) {
                  final m = _memories[i];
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
                  final date =
                      '${months[m.date.month - 1]} ${m.date.day}, ${m.date.year}';
                  return GestureDetector(
                    onLongPress: () {
                      showDialog(
                        context: context,
                        builder: (_) => AlertDialog(
                          backgroundColor: Theme.of(
                            context,
                          ).scaffoldBackgroundColor.withValues(alpha: 0.95),
                          title: Text(
                            'Delete?',
                            style: GoogleFonts.outfit(color: Colors.white),
                          ),
                          content: Text(
                            'Remove "${m.title}"?',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.54),
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: Text(
                                'Cancel',
                                style: GoogleFonts.outfit(
                                  color: Colors.white.withValues(alpha: 0.38),
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                _memories.removeAt(i);
                                _save();
                                setState(() {});
                                Navigator.pop(context);
                              },
                              child: Text(
                                'Delete',
                                style: GoogleFonts.outfit(
                                  color: Colors.redAccent,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                    child: Semantics(
                      label:
                          'Memory: ${m.title}, Date: $date${m.note.isNotEmpty ? ", Note: ${m.note}" : ""}',
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: Colors.white.withValues(alpha: 0.04),
                          border: Border.all(
                            color: Theme.of(
                              ctx,
                            ).colorScheme.primary.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Image or placeholder
                            Expanded(
                              child:
                                  m
                                      .imageExists // AA6: Use cached bool
                                  ? ClipRRect(
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(16),
                                      ),
                                      child: Image.file(
                                        File(m.imagePath!),
                                        cacheWidth: 300, // AA7: Prevent OOM
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                      ),
                                    )
                                  : Container(
                                      decoration: const BoxDecoration(
                                        borderRadius: BorderRadius.vertical(
                                          top: Radius.circular(16),
                                        ),
                                        gradient: LinearGradient(
                                          colors: [
                                            Color(0xFF2D0B3E),
                                            Color(0xFF0A1A2E),
                                          ],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        ),
                                      ),
                                      child: const Center(
                                        child: Text(
                                          '📷',
                                          style: TextStyle(fontSize: 32),
                                        ),
                                      ),
                                    ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    m.title,
                                    style: GoogleFonts.outfit(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (m.note.isNotEmpty)
                                    Text(
                                      m.note,
                                      style: GoogleFonts.outfit(
                                        color: Colors.white.withValues(
                                          alpha: 0.38,
                                        ),
                                        fontSize: 10,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  const SizedBox(height: 2),
                                  Text(
                                    date,
                                    style: GoogleFonts.outfit(
                                      color: Colors.white.withValues(
                                        alpha: 0.24,
                                      ),
                                      fontSize: 9,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
