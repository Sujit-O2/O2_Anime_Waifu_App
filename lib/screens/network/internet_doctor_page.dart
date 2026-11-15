// ignore_for_file: prefer_const_constructors, prefer_const_declarations
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/services/network/internet_doctor_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/utils/share_helper.dart';
import 'package:anime_waifu/widgets/common/refreshable.dart';
import 'package:anime_waifu/widgets/common/safe_scroll.dart';
import 'package:anime_waifu/widgets/common/status_dot.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';

// X15: robust hop abbreviation — no substring range crashes on short labels.
String hopAbbrev(String label) {
  final clean = label.replaceAll(RegExp(r'[^A-Za-z0-9 ]'), ' ').trim();
  if (clean.isEmpty) return '?';
  if (clean.length <= 3) return clean.toUpperCase();
  final words = clean.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.length > 1) {
    return words.take(2).map((w) => w[0]).join().toUpperCase();
  }
  return clean.substring(0, 3).toUpperCase();
}

// X16: explicit timeline painter — replaces error-prone `i ~/ 2` indexing.
class _HopLinkPainter extends CustomPainter {
  final Color color;
  _HopLinkPainter(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      p,
    );
  }

  @override
  bool shouldRepaint(covariant _HopLinkPainter old) => old.color != color;
}

class InternetDoctorPage extends StatefulWidget {
  const InternetDoctorPage({super.key});
  @override
  State<InternetDoctorPage> createState() => _InternetDoctorPageState();
}

class _InternetDoctorPageState extends State<InternetDoctorPage> {
  static const String _tag = 'InternetDoctorPage';
  InternetDiagnosis? _diag;
  bool _loading = false;
  final List<InternetDiagnosis> _history = [];
  // X20: 30s auto-refresh with user toggle.
  Timer? _autoTimer;
  bool _autoRefresh = false;
  // X21: permission-denial state.
  bool _permDenied = false;
  String? _permMessage;

  Future<void> _diagnose({bool forceRefresh = true}) async {
    // X23: haptics already gated on user preference via HapticGate.
    HapticGate.run(HapticFeedback.mediumImpact);
    setState(() {
      _loading = true;
      _permDenied = false;
      _permMessage = null;
    });
    try {
      final d = await InternetDoctorService.instance.diagnose(
        forceRefresh: forceRefresh,
      );
      // X22: severe failures go to error-level logging for aggregate debugging.
      if (d.overall.isSevereFailure) {
        AppLogger.error(
          _tag,
          'severe network failure: ${d.failedHopLabel ?? d.overall.name} :: ${d.summary}',
        );
      }
      if (mounted)
        setState(() {
          _diag = d;
          _history.insert(0, d);
          _loading = false;
        });
    } on PlatformException catch (e, st) {
      // X21: network permission denial (location / nearby-wifi) is surfaced,
      // not swallowed.
      if (mounted) {
        setState(() {
          _loading = false;
          _permDenied = true;
          _permMessage =
              e.code.toLowerCase().contains('permission') ||
                  (e.message ?? '').toLowerCase().contains('permission')
              ? 'Network permission denied: ${e.message ?? e.code}. Grant Location/Nearby Wi-Fi access, then retry.'
              : 'Platform error: ${e.message ?? e.code}';
        });
      }
      AppLogger.warn(_tag, 'diagnose permission/platform failure: $e', e, st);
    } catch (e, st) {
      // X21: socket/timeout failures degrade gracefully.
      final msg = e.toString().toLowerCase();
      final denied =
          msg.contains('permission') || msg.contains('not permitted');
      if (mounted) {
        setState(() {
          _loading = false;
          _permDenied = denied;
          _permMessage = denied
              ? 'Network permission denied. Grant access, then retry.'
              : 'Diagnosis failed: $e';
        });
      }
      AppLogger.warn(_tag, 'diagnose failed: $e', e, st);
    }
  }

  void _setAutoRefresh(bool v) {
    setState(() => _autoRefresh = v);
    _autoTimer?.cancel();
    _autoTimer = null;
    if (v) {
      _autoTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        if (!_loading) _diagnose();
      });
    }
  }

  // X25: export diagnosis as shareable text.
  Future<void> _shareDiagnosis() async {
    final d = _diag;
    if (d == null) return;
    HapticGate.run(HapticFeedback.selectionClick);
    final buf = StringBuffer()
      ..writeln('Internet Doctor — ${d.overall.displayLabel}')
      ..writeln(d.summary)
      ..writeln('Duration: ${d.totalDuration.inMilliseconds}ms');
    for (final h in d.hops) {
      buf.write('- ${h.label}: ${h.status.name}');
      if (h.latencyMs != null) buf.write(' ${h.latencyMs}ms');
      final det = h.details ?? h.error;
      if (det != null && det.isNotEmpty) buf.write(' ($det)');
      buf.writeln();
    }
    await ShareHelper.shareText(buf.toString(), subject: 'Internet diagnosis');
  }

  @override
  void initState() {
    super.initState();
    _diagnose();
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    super.dispose();
  }

  Color _hopColor(HopStatus s) {
    switch (s) {
      case HopStatus.ok:
        return Colors.greenAccent;
      case HopStatus.warning:
        return Colors.orangeAccent;
      case HopStatus.failed:
        return Colors.redAccent;
      case HopStatus.skipped:
        return Colors.white24;
    }
  }

  @override
  Widget build(BuildContext context) {
    // X18: status presentation via DiagnosisStatusX extension (no ternaries).
    const accent = LauncherColors.cyan;
    final diag = _diag;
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
                    color: LauncherColors.glassStrong(accent),
                    width: 0.9,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: LauncherColors.glass(accent),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: LauncherColors.glassStrong(accent),
                          width: 0.8,
                        ),
                      ),
                      child: Icon(
                        Icons.wifi_tethering_rounded,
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
                            /* TODO(i18n) */ 'INTERNET DOCTOR',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.4,
                            ),
                          ),
                          Text(
                            /* TODO(i18n) */ 'Phone → Internet path',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.55),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // X25: share/export + close.
                    if (diag != null)
                      Tooltip(
                        message: 'Share diagnosis results',
                        child: IconButton(
                          onPressed: _shareDiagnosis,
                          icon: Icon(
                            Icons.ios_share_rounded,
                            color: Colors.white.withValues(alpha: 0.7),
                            size: 20,
                          ),
                        ),
                      ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(
                        Icons.close_rounded,
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _loading ? null : () => _diagnose(),
                      icon: _loading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.healing_rounded, size: 16),
                      label: Text(
                        _loading ? 'Diagnosing…' : 'Diagnose Now',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  // X20: auto-refresh toggle.
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          /* TODO(i18n) */ 'Auto-refresh (30s)',
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.6),
                            fontSize: 11,
                          ),
                        ),
                      ),
                      Semantics(
                        label: 'Auto-refresh diagnosis every 30 seconds',
                        toggled: _autoRefresh,
                        child: Switch(
                          value: _autoRefresh,
                          onChanged: _setAutoRefresh,
                          activeColor: accent,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: SafeBottomScroll(
                child: AppRefresh(
                  onRefresh: () => _diagnose(),
                  // X19: CustomScrollView + SliverLists for hops & history.
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    slivers: [
                      // X21: permission-denial banner.
                      if (_permDenied)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.orangeAccent.withValues(
                                  alpha: 0.08,
                                ),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.orangeAccent.withValues(
                                    alpha: 0.18,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.lock_outline_rounded,
                                    color: Colors.orangeAccent,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _permMessage ?? 'Permission denied.',
                                      style: GoogleFonts.outfit(
                                        color: Colors.white.withValues(
                                          alpha: 0.75,
                                        ),
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: _loading
                                        ? null
                                        : () => _diagnose(),
                                    child: Text(
                                      /* TODO(i18n) */ 'Retry',
                                      style: GoogleFonts.outfit(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      if (diag != null)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                            child: PremiumGlassCard(
                              accentColor: diag.overall.displayColor,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        diag.overall.icon,
                                        color: diag.overall.displayColor,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          diag.overall.displayLabel,
                                          style: GoogleFonts.outfit(
                                            color: Colors.white.withValues(
                                              alpha: 0.9,
                                            ),
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        /* TODO(i18n) */ '${diag.totalDuration.inMilliseconds}ms',
                                        style: GoogleFonts.orbitron(
                                          color: Colors.white.withValues(
                                            alpha: 0.5,
                                          ),
                                          fontSize: 10,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    diag.summary,
                                    style: GoogleFonts.outfit(
                                      color: Colors.white.withValues(
                                        alpha: 0.7,
                                      ),
                                      fontSize: 12,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      // X16+X17: explicit hop timeline with empty guard.
                      if (diag != null && diag.hops.isEmpty)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                            child: Text(
                              /* TODO(i18n) */ 'No hops recorded for this run.',
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.5),
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ),
                      if (diag != null && diag.hops.isNotEmpty)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.04),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.06),
                                ),
                              ),
                              child: Row(children: _buildTimeline(diag)),
                            ),
                          ),
                        ),
                      const SliverToBoxAdapter(child: SizedBox(height: 12)),
                      // X19: hops as SliverList.
                      if (diag != null)
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate((ctx, i) {
                              final h = diag.hops[i];
                              final c = _hopColor(h.status);
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.05),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: c.withValues(alpha: 0.18),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    // AM5: semantic status dot announces hop state.
                                    StatusDot(
                                      color: c,
                                      statusLabel:
                                          '${h.label}: ${h.status.name}',
                                      size: 8,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            h.label,
                                            style: GoogleFonts.outfit(
                                              color: Colors.white.withValues(
                                                alpha: 0.9,
                                              ),
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          // X24: selectable hop details (copy IPs).
                                          SelectableText(
                                            h.details ?? h.error ?? '',
                                            style: GoogleFonts.outfit(
                                              color: Colors.white.withValues(
                                                alpha: 0.4,
                                              ),
                                              fontSize: 10,
                                            ),
                                            maxLines: 2,
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (h.latencyMs != null)
                                      Text(
                                        /* TODO(i18n) */ '${h.latencyMs}ms',
                                        style: GoogleFonts.orbitron(
                                          color: c,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            }, childCount: diag.hops.length),
                          ),
                        ),
                      // X19: diagnosis history as SliverList.
                      if (_history.length > 1)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                            child: Text(
                              /* TODO(i18n) */ 'HISTORY',
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.5),
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2,
                              ),
                            ),
                          ),
                        ),
                      if (_history.length > 1)
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate((ctx, i) {
                              if (i + 1 >= _history.length) return null;
                              final hd = _history[i + 1];
                              return Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.03),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.05),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    StatusDot(
                                      color: hd.overall.displayColor,
                                      statusLabel:
                                          'History: ${hd.overall.name}',
                                      size: 7,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        hd.summary,
                                        style: GoogleFonts.outfit(
                                          color: Colors.white.withValues(
                                            alpha: 0.6,
                                          ),
                                          fontSize: 10,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Text(
                                      /* TODO(i18n) */ '${hd.totalDuration.inMilliseconds}ms',
                                      style: GoogleFonts.orbitron(
                                        color: Colors.white.withValues(
                                          alpha: 0.4,
                                        ),
                                        fontSize: 9,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }, childCount: _history.length - 1),
                          ),
                        )
                      else
                        const SliverToBoxAdapter(child: SizedBox(height: 24)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // X16: builds [dot, link, dot, …] explicitly — no index arithmetic.
  List<Widget> _buildTimeline(InternetDiagnosis diag) {
    final out = <Widget>[];
    for (var i = 0; i < diag.hops.length; i++) {
      final h = diag.hops[i];
      final c = _hopColor(h.status);
      out.add(
        Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // AM5: semantic status dot announces hop state.
            StatusDot(
              color: c,
              statusLabel: '${h.label}: ${h.status.name}',
              size: 10,
            ),
            const SizedBox(height: 4),
            Text(
              hopAbbrev(h.label),
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 8,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      );
      if (i < diag.hops.length - 1) {
        final next = diag.hops[i + 1];
        final lc =
            h.status == HopStatus.failed || next.status == HopStatus.failed
            ? Colors.redAccent.withValues(alpha: 0.5)
            : Colors.greenAccent.withValues(alpha: 0.3);
        out.add(
          Expanded(
            child: SizedBox(
              height: 14,
              child: CustomPaint(painter: _HopLinkPainter(lc)),
            ),
          ),
        );
      }
    }
    return out;
  }
}
