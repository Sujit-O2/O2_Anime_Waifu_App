import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'package:anime_waifu/widgets/launcher/launcher_widget_spacing.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// CountdownWidget — counts down to a user-set event.
///
/// Tap to set/change the event name and date. Shows the number of days
/// remaining (or "Today!" / days since, for past dates). Persists locally.
class CountdownWidget extends StatefulWidget {
  const CountdownWidget({super.key});

  @override
  State<CountdownWidget> createState() => _CountdownWidgetState();
}

class _CountdownWidgetState extends State<CountdownWidget> {
  static const _kName = 'countdown_name';
  static const _kDate = 'countdown_date';
  static const _purple = LauncherColors.secondary;

  String _name = '';
  DateTime? _target;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    try {
      final p = PrefsCache.instance;
      _name = p.getString(_kName) ?? '';
      final ms = p.getInt(_kDate);
      if (ms != null) _target = DateTime.fromMillisecondsSinceEpoch(ms);
    } catch (_, st) {
      // Prefs unavailable — keep empty state, never throw.
    }
    if (mounted) setState(() {});
  }

  int get _daysLeft {
    if (_target == null) return 0;
    final now = DateTime.now();
    final t = _target!;
    final a = DateTime(now.year, now.month, now.day);
    final b = DateTime(t.year, t.month, t.day);
    return b.difference(a).inDays;
  }

  String get _bigLabel {
    final d = _daysLeft;
    if (d == 0) return 'Today';
    return d.abs().toString();
  }

  String get _subLabel {
    final d = _daysLeft;
    if (d == 0) return "it's happening! ♡";
    if (d > 0) return d == 1 ? 'day to go' : 'days to go';
    return d == -1 ? 'day ago' : 'days ago';
  }

  Future<void> _edit() async {
    HapticGate.run(HapticFeedback.lightImpact);
    final nameCtrl = TextEditingController(text: _name);
    final result = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        DateTime picked =
            _target ?? DateTime.now().add(const Duration(days: 7));
        return StatefulBuilder(
          builder: (ctx, setSheet) => Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: Container(
              margin: const EdgeInsets.all(LauncherWidgetSpacing.large),
              padding: const EdgeInsets.all(LauncherWidgetSpacing.xlarge),
              decoration: BoxDecoration(
                color: LauncherColors.darkSurface,
                borderRadius: BorderRadius.circular(
                  LauncherWidgetSpacing.radiusXLarge,
                ),
                border: Border.all(
                  color: _purple.withValues(alpha: 0.3),
                  width: 0.5,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Set countdown',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: LauncherWidgetSpacing.fontLarge,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: LauncherWidgetSpacing.large),
                  TextField(
                    controller: nameCtrl,
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: LauncherWidgetSpacing.fontTitle,
                    ),
                    cursorColor: _purple,
                    decoration: InputDecoration(
                      hintText: 'Event name (e.g. Birthday)',
                      hintStyle: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.05),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          LauncherWidgetSpacing.radiusLarge,
                        ),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: LauncherWidgetSpacing.medium),
                  GestureDetector(
                    onTap: () async {
                      final d = await showDatePicker(
                        context: ctx,
                        initialDate: picked,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (d != null) setSheet(() => picked = d);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(
                        LauncherWidgetSpacing.medium,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(
                          LauncherWidgetSpacing.radiusLarge,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.event_rounded,
                            color: _purple,
                            size: LauncherWidgetSpacing.iconLarge - 2,
                          ),
                          const SizedBox(
                            width: LauncherWidgetSpacing.itemSpacing,
                          ),
                          Text(
                            '${picked.day}/${picked.month}/${picked.year}',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: LauncherWidgetSpacing.fontTitle,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: LauncherWidgetSpacing.large),
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => Navigator.pop(ctx, false),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: LauncherWidgetSpacing.medium,
                            ),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(
                                LauncherWidgetSpacing.radiusLarge,
                              ),
                            ),
                            child: Text(
                              'Cancel',
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.6),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: LauncherWidgetSpacing.medium),
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            final p = PrefsCache.instance;
                            p.setString(_kName, nameCtrl.text.trim());
                            p.setInt(_kDate, picked.millisecondsSinceEpoch);
                            Navigator.pop(ctx, true);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: LauncherWidgetSpacing.medium,
                            ),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [LauncherColors.accent, _purple],
                              ),
                              borderRadius: BorderRadius.circular(
                                LauncherWidgetSpacing.radiusLarge,
                              ),
                            ),
                            child: Text(
                              'Save',
                              style: GoogleFonts.outfit(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    nameCtrl.dispose();
    if (result == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final hasEvent = _target != null && _name.isNotEmpty;
    return PremiumGlassCard(
      accentColor: _purple,
      onTap: _edit,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const GlassCardHeader(
                title: 'Countdown',
                icon: Icons.hourglass_top_rounded,
                accentColor: _purple,
              ),
              const Spacer(),
              Icon(
                Icons.edit_rounded,
                color: Colors.white.withValues(alpha: 0.3),
                size: LauncherWidgetSpacing.iconMedium - 2,
              ),
            ],
          ),
          const SizedBox(height: LauncherWidgetSpacing.headerSpacing),
          if (!hasEvent)
            _buildEmpty()
          else ...[
            Text(
              _bigLabel,
              style: GoogleFonts.orbitron(
                color: Colors.white.withValues(alpha: 0.95),
                fontSize: 36,
                fontWeight: FontWeight.w800,
                height: 1.0,
              ),
            ),
            const SizedBox(height: LauncherWidgetSpacing.tiny),
            Text(
              _subLabel,
              style: GoogleFonts.outfit(
                color: _purple.withValues(alpha: 0.8),
                fontSize: LauncherWidgetSpacing.fontBody,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: LauncherWidgetSpacing.small),
            Text(
              _name,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: LauncherWidgetSpacing.fontSubtitle,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: LauncherWidgetSpacing.small,
      ),
      child: Row(
        children: [
          Icon(
            Icons.add_circle_outline_rounded,
            color: Colors.white.withValues(alpha: 0.35),
            size: LauncherWidgetSpacing.iconLarge - 2,
          ),
          const SizedBox(width: LauncherWidgetSpacing.small),
          Expanded(
            child: Text(
              'Tap to set an event to count down to',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.45),
                fontSize: LauncherWidgetSpacing.fontBody,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
