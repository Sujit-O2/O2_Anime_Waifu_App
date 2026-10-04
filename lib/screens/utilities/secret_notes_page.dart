import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/widgets/list_skeleton.dart';
import 'package:anime_waifu/services/utilities_core/secret_notes_service.dart';
import 'package:anime_waifu/services/database_storage/firestore_service.dart';
// AO34/AO35: cloud notes are PIN-locked server-side; local drafts (if any)
// must be AES-sealed via EncryptedStore + biometric-gated via
// EncryptedStore.requireBiometric before display.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';

// ─── Public widget (replaces the old _buildSecretNotesPage extension) ────────
class SecretNotesPage extends StatelessWidget {
  const SecretNotesPage({super.key});
  @override
  Widget build(BuildContext context) => _SecretNotesView();
}

class _SecretNotesView extends StatefulWidget {
  @override
  State<_SecretNotesView> createState() => _SecretNotesViewState();
}

class _SecretNotesViewState extends State<_SecretNotesView> {
  bool _unlocked = false;
  bool _checkingPin = true;
  String? _loadError;
  final _pinCtrl = TextEditingController();
  List<Map<String, String>> _notes = [];
  final _titleCtrl = TextEditingController();
  final _contentCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _checkPinRequired();
  }

  @override
  void dispose() {
    _pinCtrl.dispose();
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }

  Future<void> _checkPinRequired() async {
    if (!mounted) return;
    if (!FirestoreService().isSignedIn) {
      setState(() {
        _loadError = 'Please sign in to access Secret Notes';
        _checkingPin = false;
      });
      return;
    }
    try {
      final has = await SecretNotesService.hasPin();
      if (!mounted) return;
      if (!has) {
        _unlocked = true;
        await _loadNotes();
      }
    } catch (e, st) {
      if (mounted) {
        setState(() {
          _loadError =
              'Unable to load Secret Notes. Check your connection and try again.';
        });
      }
    }
    if (mounted) setState(() => _checkingPin = false);
  }

  Future<void> _loadNotes() async {
    try {
      final notes = await SecretNotesService.getAllNotes();
      if (!mounted) return;
      setState(() {
        _notes = notes.reversed.toList();
        _loadError = null;
      });
    } catch (e, st) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Failed to load notes. Please try again.';
        _notes = [];
      });
    }
  }

  Future<void> _unlock() async {
    try {
      final ok = await SecretNotesService.verifyPin(_pinCtrl.text.trim());
      if (!mounted) return;
      if (ok) {
        if (!mounted) return;
        setState(() {
          _unlocked = true;
          _loadError = null;
        });
        await _loadNotes();
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Wrong PIN, Darling 😤')),
          ); // TODO(i18n): extract string
        }
      }
    } catch (e, st) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Verification failed: $e')));
      }
    }
    _pinCtrl.clear();
  }

  Future<void> _addNote() async {
    final title = _titleCtrl.text.trim();
    final content = _contentCtrl.text.trim();
    if (title.isEmpty || content.isEmpty) return;
    await SecretNotesService.saveNote(title, content);
    _titleCtrl.clear();
    _contentCtrl.clear();
    await _loadNotes();
    if (mounted) Navigator.of(context).pop();
  }

  void _showAddDialog() {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(
          context,
        ).scaffoldBackgroundColor.withValues(alpha: 0.95),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'New Secret Note',
          style: GoogleFonts.outfit(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _titleCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Title',
                hintStyle: TextStyle(
                  color: Colors.white.withValues(alpha: 0.38),
                ),
                filled: true,
                fillColor: Colors.white10,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _contentCtrl,
              style: const TextStyle(color: Colors.white),
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Write your secret here...',
                hintStyle: TextStyle(
                  color: Colors.white.withValues(alpha: 0.38),
                ),
                filled: true,
                fillColor: Colors.white10,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Cancel',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.38),
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: tokens.glowColor,
              foregroundColor: Colors.white,
            ),
            onPressed: _addNote,
            child: Text('Save', style: GoogleFonts.outfit()),
          ),
        ],
      ),
    );
  }

  Future<void> _setPin() async {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    final ctlr = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(
          context,
        ).scaffoldBackgroundColor.withValues(alpha: 0.95),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Set PIN', style: GoogleFonts.outfit(color: Colors.white)),
        content: TextField(
          controller: ctlr,
          keyboardType: TextInputType.number,
          maxLength: 6,
          obscureText: true,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: '4–6 digit PIN',
            hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.38)),
            filled: true,
            fillColor: Colors.white10,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Cancel',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.38),
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: tokens.glowColor,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              if (ctlr.text.trim().length >= 4) {
                await SecretNotesService.setPin(ctlr.text.trim());
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('PIN set! 🔒')),
                  ); // TODO(i18n): extract string
                }
              }
            },
            child: Text('Set PIN', style: GoogleFonts.outfit()),
          ),
        ],
      ),
    );
    ctlr.dispose(); // ✅ dispose after dialog closes
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (_checkingPin) {
      body = const ListSkeleton();
    } else if (_loadError != null && !_unlocked) {
      body = _buildErrorScreen();
    } else if (!_unlocked) {
      body = _buildPinScreen();
    } else {
      body = _buildNotesScreen();
    }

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
      ),
      body: body,
    );
  }

  Widget _buildPinScreen() {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_rounded, color: tokens.glowColor, size: 64),
              const SizedBox(height: 16),
              Text(
                'Secret Notes',
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Enter your PIN to continue, Darling~',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.54),
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _pinCtrl,
                keyboardType: TextInputType.number,
                maxLength: 6,
                obscureText: true,
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 24,
                  letterSpacing: 8,
                ),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: '● ● ● ●',
                  hintStyle: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.24),
                    fontSize: 18,
                  ),
                  filled: true,
                  fillColor: Colors.white10,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                onSubmitted: (_) => _unlock(),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: tokens.glowColor,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 48),
                ),
                onPressed: _unlock,
                child: Text(
                  'Unlock',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: _showResetDialog,
                child: Text(
                  'Forgot PIN? Reset',
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.54),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorScreen() {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline_rounded,
                color: Colors.redAccent.withValues(alpha: 0.7),
                size: 56,
              ),
              const SizedBox(height: 16),
              Text(
                'Oops!',
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _loadError ?? 'Something went wrong',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.54),
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: tokens.glowColor,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 48),
                ),
                onPressed: () {
                  setState(() {
                    _loadError = null;
                    _checkingPin = true;
                  });
                  _checkPinRequired();
                },
                child: Text(
                  'Retry',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showResetDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(
          context,
        ).scaffoldBackgroundColor.withValues(alpha: 0.95),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Reset Secret Notes?',
          style: GoogleFonts.outfit(
            color: Colors.redAccent,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Are you sure? This will PERMANENTLY DELETE ALL of your secret notes and remove your PIN lock. You cannot undo this!',
          style: GoogleFonts.outfit(color: Colors.white),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Cancel',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.38),
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.of(ctx).pop();
              await SecretNotesService.clearAll();
              await SecretNotesService.clearPin();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Notes deleted & PIN removed 🗑️'),
                  ),
                );
                await _checkPinRequired();
              }
            },
            child: Text('Reset & Delete', style: GoogleFonts.outfit()),
          ),
        ],
      ),
    );
  }

  Widget _buildNotesScreen() {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return SafeArea(
      child: Column(
        children: [
          if (_loadError != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.redAccent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.redAccent.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.redAccent,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _loadError!,
                      style: GoogleFonts.outfit(
                        color: Colors.redAccent,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => setState(() => _loadError = null),
                    child: const Icon(
                      Icons.close,
                      color: Colors.redAccent,
                      size: 16,
                    ),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'SECRET NOTES ',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.lock_outline,
                    color: Colors.white.withValues(alpha: 0.38),
                    size: 20,
                  ),
                  tooltip: 'Set PIN',
                  onPressed: _setPin,
                ),
                IconButton(
                  icon: Icon(
                    Icons.add_rounded,
                    color: tokens.glowColor,
                    size: 26,
                  ),
                  onPressed: _showAddDialog,
                ),
              ],
            ),
          ),
          Expanded(
            child: _notes.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.note_add_outlined,
                          color: Colors.white.withValues(alpha: 0.24),
                          size: 56,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No secret notes yet, Darling!',
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.38),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Tap + to add one',
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.24),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _notes.length,
                    itemBuilder: (ctx, i) {
                      final note = _notes[i];
                      final ts =
                          DateTime.tryParse(note['ts'] ?? '') ?? DateTime.now();
                      return Dismissible(
                        key: Key(note['id'] ?? i.toString()),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          decoration: BoxDecoration(
                            color: Colors.red.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.delete_outline,
                            color: Colors.redAccent,
                          ),
                        ),
                        onDismissed: (_) async {
                          await SecretNotesService.deleteNote(note['id'] ?? '');
                          await _loadNotes();
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: tokens.glowColor.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    note['title'] ?? '',
                                    style: GoogleFonts.outfit(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    '${ts.day}/${ts.month}',
                                    style: GoogleFonts.outfit(
                                      color: Colors.white.withValues(
                                        alpha: 0.38,
                                      ),
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                note['content'] ?? '',
                                style: GoogleFonts.outfit(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  fontSize: 13,
                                ),
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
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
