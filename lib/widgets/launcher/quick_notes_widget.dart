import 'package:flutter/material.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/launcher_memory_service.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/widgets/launcher/launcher_widget_spacing.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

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
      final note = await LauncherMemoryService.instance.getPreference(
        'launcher_quick_note',
      );
      if (note != null && mounted) {
        setState(() {
          _savedNote = note;
          _hasNote = true;
        });
      }
    } catch (e, st) {
      AppLogger.warn('QuickNotesWidget', 'Caught: $e', e, st);
    }
  }

  Future<void> _saveNote() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      await LauncherMemoryService.instance.removePreference(
        'launcher_quick_note',
      );
      if (!mounted) return;
      setState(() {
        _savedNote = '';
        _hasNote = false;
        _isEditing = false;
      });
      return;
    }
    await LauncherMemoryService.instance.setPreference(
      'launcher_quick_note',
      text,
    );
    if (!mounted) return;
    setState(() {
      _savedNote = text;
      _hasNote = true;
      _isEditing = false;
    });
    HapticGate.run(HapticFeedback.lightImpact);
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
      child: PremiumGlassCard(
        accentColor: GlassAccents.amber,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ─────────────────────────────────────────────────────
            Row(
              children: [
                const GlassCardHeader(
                  title: 'Quick Note',
                  icon: Icons.sticky_note_2_rounded,
                  accentColor: LauncherColors.gold,
                ),
                const Spacer(),
                if (_isEditing || _hasNote)
                  GestureDetector(
                    onTap: () {
                      HapticGate.run(HapticFeedback.lightImpact);
                      if (_isEditing) {
                        _saveNote();
                      } else {
                        setState(() => _isEditing = true);
                        _controller.text = _savedNote;
                      }
                    },
                    child: Container(
                      width: LauncherWidgetSpacing.iconContainerSmall,
                      height: LauncherWidgetSpacing.iconContainerSmall,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(
                          LauncherWidgetSpacing.radiusTiny,
                        ),
                      ),
                      child: Icon(
                        _isEditing ? Icons.check_rounded : Icons.edit_rounded,
                        color: LauncherColors.gold.withValues(alpha: 0.7),
                        size: LauncherWidgetSpacing.iconSmall,
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: LauncherWidgetSpacing.headerSpacing),

            // ── Content area ────────────────────────────────────────────────
            if (_isEditing)
              TextField(
                controller: _controller,
                autofocus: true,
                minLines: 3,
                maxLines: 4,
                maxLength: 500,
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: LauncherWidgetSpacing.fontSubtitle,
                  height: 1.45,
                ),
                decoration: InputDecoration(
                  hintText: 'Write a thought, reminder, or idea…',
                  hintStyle: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.3),
                    fontSize: LauncherWidgetSpacing.fontSubtitle,
                  ),
                  filled: true,
                  fillColor: LauncherColors.gold.withValues(alpha: 0.07),
                  counterStyle: GoogleFonts.outfit(
                    color: Colors.white38,
                    fontSize: LauncherWidgetSpacing.fontTiny,
                  ),
                  contentPadding: const EdgeInsets.all(12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: LauncherColors.gold.withValues(alpha: 0.16),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: LauncherColors.gold.withValues(alpha: 0.16),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: LauncherColors.gold.withValues(alpha: 0.5),
                    ),
                  ),
                ),
                onSubmitted: (_) => _saveNote(),
              )
            else if (_hasNote)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: LauncherColors.gold.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: LauncherColors.gold.withValues(alpha: 0.13),
                  ),
                ),
                child: Text(
                  _savedNote,
                  maxLines: 5,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: LauncherWidgetSpacing.fontSubtitle,
                    height: 1.45,
                  ),
                ),
              )
            else
              Text(
                'Tap to add a note...',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.25),
                  fontSize: LauncherWidgetSpacing.fontSubtitle,
                  fontStyle: FontStyle.italic,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
