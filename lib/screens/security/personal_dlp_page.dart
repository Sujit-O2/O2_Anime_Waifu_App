import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/config/app_palette.dart';
import 'dart:async';
import 'dart:io';

// ignore_for_file: prefer_const_constructors, prefer_const_declarations
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/security/personal_dlp_service.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/widgets/list_skeleton.dart';

// Z8: severity color lives on the finding model (not inline in the list).
// Z14: single switch expression — no nested ternaries.
extension DlpFindingColor on DlpFinding {
  Color get severityColor => switch (severity) {
    'critical' => Colors.redAccent,
    'high' => Colors.orangeAccent,
    'low' => Colors.lightBlueAccent,
    _ => Colors.amberAccent,
  };
}

class PersonalDlpPage extends StatefulWidget {
  const PersonalDlpPage({super.key});
  @override
  State<PersonalDlpPage> createState() => _PersonalDlpPageState();
}

class _PersonalDlpPageState extends State<PersonalDlpPage> {
  // Z1: strictly typed — no `dynamic`, no `(e as dynamic).severity`.
  final List<DlpFinding> _findings = [];
  // Z12: AnimatedList key is recreated on full refresh.
  GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();
  bool _loading = true;
  bool _optIn = false;
  // Z11: init failure surfaces as retryable error UI.
  String? _initError;
  // Z10: guards concurrent scans; Z9: pagination state.
  bool _scanning = false;
  bool _loadingMore = false;
  bool _hasMore = true;
  static const int _pageSize = 20;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await PersonalDlpService.instance.init();
      final opt = PersonalDlpService.instance.isOptIn;
      final f = await PersonalDlpService.instance.getFindings(limit: _pageSize);
      if (!mounted) return;
      setState(() {
        _optIn = opt;
        _findings
          ..clear()
          ..addAll(f);
        _hasMore = f.length >= _pageSize;
        _loading = false;
        _initError = null;
        _listKey = GlobalKey<AnimatedListState>();
      });
    } catch (e, st) {
      AppLogger.error('Auto', 'Error in personal_dlp_page.dart', e, st);
      // Z11: specific error state instead of silent spinner/empty.
      if (mounted)
        setState(() {
          _loading = false;
          _initError = e.toString();
        });
    }
  }

  // Z9: lazy-load next page; appended via insertItem so removal anims stay valid.
  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore || _loading) return;
    setState(() => _loadingMore = true);
    try {
      final more = await PersonalDlpService.instance.getFindings(
        limit: _pageSize,
        offset: _findings.length,
      );
      if (!mounted) return;
      for (final f in more) {
        _findings.add(f);
        _listKey.currentState?.insertItem(_findings.length - 1);
      }
      setState(() {
        _hasMore = more.length >= _pageSize;
        _loadingMore = false;
      });
    } catch (error, stackTrace) {
      AppLogger.error('Auto', 'Error in personal_dlp_page.dart', error, stackTrace);
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _toggleOpt(bool v) async {
    HapticGate.run(HapticFeedback.mediumImpact);
    await PersonalDlpService.instance.setOptIn(v);
    await _load();
  }

  // Z10: timeout prevents UI hang when media scan stalls.
  Future<void> _scanNow() async {
    if (_scanning) return;
    HapticGate.run(HapticFeedback.mediumImpact);
    setState(() {
      _scanning = true;
      _loading = true;
    });
    try {
      await PersonalDlpService.instance.scanNow().timeout(
        const Duration(seconds: 20),
      );
      await _load();
    } on TimeoutException {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Scan timed out — showing cached findings',
              style: GoogleFonts.outfit(color: Colors.white),
            ),
            backgroundColor: Colors.orangeAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  // Z5: confirm before deleting; Z4: typed `f.id` — no tryParse fallback.
  Future<void> _deleteFinding(int index) async {
    if (index < 0 || index >= _findings.length) return;
    final f = _findings[index];
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppPalette.cFF1A1D29,
        title: Text(
          'Delete finding?',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          'Remove this "${f.type}" finding from the log?',
          style: GoogleFonts.outfit(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: LauncherColors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    final removed = _findings.removeAt(index);
    _listKey.currentState?.removeItem(
      index,
      (ctx, anim) =>
          SizeTransition(sizeFactor: anim, child: _findingRow(removed, -1)),
    );
    final id = f.id;
    if (id != null) await PersonalDlpService.instance.deleteFinding(id);
    if (mounted) setState(() {});
  }

  // Z13: whitelist a noisy type (deletes existing + skips future matches).
  Future<void> _ignoreType(DlpFinding f) async {
    HapticGate.run(HapticFeedback.selectionClick);
    await PersonalDlpService.instance.ignoreType(f.type);
    await _load();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Ignoring "${f.type}" from now on',
            style: GoogleFonts.outfit(color: Colors.white),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // Z7: export redacted findings (hashes only) as CSV via share sheet.
  Future<void> _exportCsv() async {
    // Z3: bail before mapping an empty list.
    if (_findings.isEmpty) return;
    HapticGate.run(HapticFeedback.mediumImpact);
    try {
      final csv = PersonalDlpService.findingsToCsv(_findings);
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/dlp_findings_${DateTime.now().millisecondsSinceEpoch}.csv',
      );
      await file.writeAsString(csv);
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'DLP findings',
        text: 'Security findings export (${_findings.length})',
      );
    } catch (e, st) {
      AppLogger.error('Auto', 'Error in personal_dlp_page.dart', e, st);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Export failed: $e',
              style: GoogleFonts.outfit(color: Colors.white),
            ),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const accent = LauncherColors.red;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            SizedBox(height: MediaQuery.paddingOf(context).top + 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.08),
                      Colors.white.withValues(alpha: 0.04),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.14),
                    width: 0.9,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.18),
                          width: 0.8,
                        ),
                      ),
                      child: Icon(
                        Icons.shield_rounded,
                        color: accent,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PERSONAL DLP',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.4,
                            ),
                          ),
                          Text(
                            'Leak detector',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.55),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Z6: screen-reader label for the screenshot-scanning toggle.
                    Semantics(
                      label: 'Screenshot scanning',
                      hint:
                          'When on, screenshots are scanned on-device for leaked secrets',
                      toggled: _optIn,
                      child: Switch(
                        value: _optIn,
                        onChanged: _toggleOpt,
                        activeColor: accent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: PremiumGlassCard(
                      accentColor: accent,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PROTECTION',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.4),
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _optIn
                                ? 'Active — scanning screenshots'
                                : 'Disabled — enable to protect',
                            style: GoogleFonts.outfit(
                              color: _optIn
                                  ? Colors.greenAccent
                                  : Colors.white.withValues(alpha: 0.6),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Never logs raw secrets — only type + hash',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.35),
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: _scanning ? null : _scanNow,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            LauncherColors.red,
                            LauncherColors.secondary,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: _scanning
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Icon(
                              Icons.search_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                    ),
                  ),
                  // Z7: export findings as CSV.
                  if (_findings.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: _exportCsv,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.1),
                          ),
                        ),
                        child: Icon(
                          Icons.download_rounded,
                          color: Colors.white.withValues(alpha: 0.8),
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            _statsBar(accent),
            const SizedBox(height: 12),
            Expanded(child: _body()),
          ],
        ),
      ),
    );
  }

  // Z3: isEmpty checked first — no where/map on an empty list.
  Widget _statsBar(Color accent) {
    if (_loading || _findings.isEmpty) return const SizedBox.shrink();
    // Z2: filtering lives in PersonalDlpService helpers.
    final critical = PersonalDlpService.countBySeverity(_findings, 'critical');
    final high = PersonalDlpService.countBySeverity(_findings, 'high');
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        ),
        child: Row(
          children: [
            Icon(
              Icons.analytics_rounded,
              color: accent.withValues(alpha: 0.7),
              size: 12,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${_findings.length} total • critical:$critical high:$high',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 10,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    if (_loading) return const ListSkeleton();
    // Z11: explicit error state with retry.
    if (_initError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline_rounded,
                color: Colors.redAccent.withValues(alpha: 0.8),
                size: 48,
              ),
              const SizedBox(height: 12),
              Text(
                'Protection failed to start',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _initError!,
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontSize: 11,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              FilledButton.tonal(
                onPressed: () {
                  setState(() {
                    _loading = true;
                    _initError = null;
                  });
                  _load();
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    // Z3 + Z15: empty state checked before any list mapping, with glowing shield.
    if (_findings.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _GlowingShield(),
            const SizedBox(height: 12),
            Text(
              'No leaks found',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'You\'re safe, ${WaifuProfiles.currentPetName} ♡',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.4),
                fontSize: 11,
              ),
            ),
          ],
        ),
      );
    }
    // Z9: infinite scroll pads the list; Z12: AnimatedList animates deletions.
    return Column(
      children: [
        Expanded(
          child: NotificationListener<ScrollNotification>(
            onNotification: (n) {
              if (n.metrics.pixels >= n.metrics.maxScrollExtent - 200)
                _loadMore();
              return false;
            },
            child: AnimatedList(
              key: _listKey,
              initialItemCount: _findings.length,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              physics: const BouncingScrollPhysics(),
              itemBuilder: (ctx, i, anim) {
                if (i >= _findings.length) return const SizedBox.shrink();
                return SizeTransition(
                  sizeFactor: anim,
                  child: _findingRow(_findings[i], i),
                );
              },
            ),
          ),
        ),
        if (_loadingMore)
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
      ],
    );
  }

  // Z1: typed DlpFinding — direct field access, no dynamic casts.
  Widget _findingRow(DlpFinding f, int index) {
    final sevColor = f.severityColor;
    return PremiumGlassCard(
      accentColor: sevColor,
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: sevColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.warning_rounded, color: sevColor, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  f.type,
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${f.source} • ${f.severity}',
                  style: GoogleFonts.outfit(
                    color: sevColor.withValues(alpha: 0.7),
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: Icon(
              Icons.more_vert_rounded,
              color: Colors.white.withValues(alpha: 0.4),
              size: 18,
            ),
            color: AppPalette.cFF1A1D29,
            onSelected: (v) {
              if (v == 'delete' && index >= 0) _deleteFinding(index);
              if (v == 'ignore') _ignoreType(f);
            },
            itemBuilder: (ctx) => [
              PopupMenuItem(
                value: 'delete',
                child: Text(
                  'Delete',
                  style: GoogleFonts.outfit(color: Colors.white),
                ),
              ),
              // Z13: whitelist noisy types.
              PopupMenuItem(
                value: 'ignore',
                child: Text(
                  'Ignore "${f.type}"',
                  style: GoogleFonts.outfit(color: Colors.white70),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Z15: subtle pulsing glow around the empty-state shield.
class _GlowingShield extends StatefulWidget {
  const _GlowingShield();
  @override
  State<_GlowingShield> createState() => _GlowingShieldState();
}

class _GlowingShieldState extends State<_GlowingShield>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        final t = _ctrl.value;
        return Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.greenAccent.withValues(alpha: 0.08 + 0.06 * t),
            boxShadow: [
              BoxShadow(
                color: Colors.greenAccent.withValues(alpha: 0.2 + 0.25 * t),
                blurRadius: 20 + 22 * t,
                spreadRadius: 2 * t,
              ),
            ],
          ),
          child: Icon(
            Icons.verified_user_rounded,
            color: Colors.greenAccent.withValues(alpha: 0.6 + 0.3 * t),
            size: 48,
          ),
        );
      },
    );
  }
}
