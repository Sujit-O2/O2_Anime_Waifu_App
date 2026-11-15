import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:anime_waifu/services/ai_personalization/ai_content_service.dart';
import 'package:anime_waifu/widgets/waifu_background.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class ZeroTwoFactsPage extends StatefulWidget {
  const ZeroTwoFactsPage({super.key});
  @override
  State<ZeroTwoFactsPage> createState() => _ZeroTwoFactsPageState();
}

class _ZeroTwoFactsPageState extends State<ZeroTwoFactsPage>
    with TickerProviderStateMixin {
  List<String> _facts = [];
  int _currentIdx = 0;
  bool _loading = true;
  final Set<int> _favorites = {};
  late AnimationController _slideCtrl;
  late Animation<Offset> _slideAnim;
  late AnimationController _bgCtrl;
  late Animation<double> _bgScale;
  late Animation<double> _bgOpacity;
  int _affectionLevel = 0;
  final Map<int, bool> _unlockedFacts = {};

  @override
  void initState() {
    super.initState();
    _slideCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(1, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOut));

    _bgCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    );
    _bgScale = Tween<double>(
      begin: 1.0,
      end: 1.05,
    ).animate(CurvedAnimation(parent: _bgCtrl, curve: Curves.easeInOut));
    _bgOpacity = Tween<double>(
      begin: 0.04,
      end: 0.08,
    ).animate(CurvedAnimation(parent: _bgCtrl, curve: Curves.easeInOut));

    _bgCtrl.repeat(reverse: true);
    _loadFacts();
    _loadAffection();
  }

  @override
  void dispose() {
    _slideCtrl.dispose();
    _bgCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAffection() async {
    try {
      setState(() => _affectionLevel = AffectionService.instance.points);
      _initializeUnlocks();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[ZeroTwoFacts] Affection load failed: $e');
    }
  }

  void _initializeUnlocks() {
    _unlockedFacts[0] = true;
    _unlockedFacts[1] = _affectionLevel >= 100;
    _unlockedFacts[2] = _affectionLevel >= 250;
    _unlockedFacts[3] = _affectionLevel >= 500;
    _unlockedFacts[4] = _affectionLevel >= 1000;
  }

  Future<void> _loadFacts() async {
    try {
      final facts = await AiContentService.getZeroTwoFacts();
      if (mounted) {
        setState(() {
          _facts = facts;
          _loading = false;
        });
        _slideCtrl.forward();
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _isFactLocked(int index) {
    return _unlockedFacts[index] == false;
  }

  void _next() {
    if (_facts.isEmpty) return;
    HapticGate.run(HapticFeedback.selectionClick);
    _slideCtrl.reset();
    setState(() => _currentIdx = (_currentIdx + 1) % _facts.length);
    _slideCtrl.forward();
  }

  void _prev() {
    if (_facts.isEmpty) return;
    HapticGate.run(HapticFeedback.selectionClick);
    _slideCtrl.reset();
    setState(
      () => _currentIdx = (_currentIdx - 1 + _facts.length) % _facts.length,
    );
    _slideCtrl.forward();
  }

  void _toggleFavorite() {
    HapticGate.run(HapticFeedback.mediumImpact);
    setState(() {
      if (_favorites.contains(_currentIdx)) {
        _favorites.remove(_currentIdx);
      } else {
        _favorites.add(_currentIdx);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppDesignTokens>() ?? AppDesignTokens.fallback();
    final fact = _facts.isEmpty ? null : _facts[_currentIdx];
    final isFav = _favorites.contains(_currentIdx);
    final isLocked = _isFactLocked(_currentIdx);
    final progress = _facts.isEmpty ? 0.0 : (_currentIdx + 1) / _facts.length;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: WaifuBackground(
        opacity: 0.12,
        tint: const Color(0xFF090714),
        child: GestureDetector(
          onHorizontalDragEnd: (d) {
            final vel = d.primaryVelocity;
            if (vel != null) {
              if (vel < -200) {
                _next();
              } else if (vel > 200) {
                _prev();
              }
            }
          },
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.white12),
                          ),
                          child: Icon(
                            Icons.arrow_back_ios_new,
                            color: Colors.white.withValues(alpha: 0.60),
                            size: 16,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ZERO TWO LORE',
                              style: GoogleFonts.outfit(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.5,
                              ),
                            ),
                            Text(
                              _loading
                                  ? 'AI generating facts...'
                                  : _facts.isNotEmpty
                                  ? 'Fact ${_currentIdx + 1} of ${_facts.length}'
                                  : 'No facts available',
                              style: GoogleFonts.outfit(
                                color: tokens.glowColor.withValues(alpha: 0.6),
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!_loading)
                        GestureDetector(
                          onTap: _toggleFavorite,
                          child: Icon(
                            isFav
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: isFav
                                ? tokens.glowColor
                                : Colors.white.withValues(alpha: 0.38),
                            size: 24,
                          ),
                        ),
                    ],
                  ),
                ),
                if (_facts.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        backgroundColor: Colors.white.withValues(alpha: 0.07),
                        valueColor: AlwaysStoppedAnimation(tokens.glowColor),
                        minHeight: 3,
                      ),
                    ),
                  ),
                Expanded(
                  child: Stack(
                    children: [
                      Center(
                        child: AnimatedBuilder(
                          animation: _bgCtrl,
                          builder: (context, child) {
                            return Transform.scale(
                              scale: _bgScale.value,
                              child: Opacity(
                                opacity: _bgOpacity.value,
                                child: Text(
                                  '02',
                                  style: GoogleFonts.outfit(
                                    color: tokens.glowColor,
                                    fontSize: 250,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      _loading
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: tokens.glowColor,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Generating lore with AI...',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.54,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : _facts.isEmpty
                          ? Center(
                              child: Text(
                                'Could not load facts.',
                                style: GoogleFonts.outfit(
                                  color: Colors.white.withValues(alpha: 0.54),
                                ),
                              ),
                            )
                          : SlideTransition(
                              position: _slideAnim,
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    if (isLocked)
                                      Container(
                                        padding: const EdgeInsets.all(24),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            24,
                                          ),
                                          color: Colors.red.withValues(
                                            alpha: 0.08,
                                          ),
                                          border: Border.all(
                                            color: Colors.red.withValues(
                                              alpha: 0.4,
                                            ),
                                            width: 2,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.red.withValues(
                                                alpha: 0.1,
                                              ),
                                              blurRadius: 24,
                                              spreadRadius: -4,
                                            ),
                                          ],
                                        ),
                                        child: Column(
                                          children: [
                                            const Icon(
                                              Icons.lock_rounded,
                                              color: Colors.red,
                                              size: 48,
                                            ),
                                            const SizedBox(height: 16),
                                            Text(
                                              'Fact Locked',
                                              textAlign: TextAlign.center,
                                              style: GoogleFonts.outfit(
                                                color: Colors.red,
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              'Reach ${(_currentIdx + 1) * 250} affection to unlock',
                                              textAlign: TextAlign.center,
                                              style: GoogleFonts.outfit(
                                                color: Colors.white.withValues(
                                                  alpha: 0.54,
                                                ),
                                                fontSize: 12,
                                              ),
                                            ),
                                            const SizedBox(height: 16),
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              child: LinearProgressIndicator(
                                                value:
                                                    _affectionLevel /
                                                    ((_currentIdx + 1) * 250),
                                                backgroundColor: Colors.white
                                                    .withValues(alpha: 0.1),
                                                valueColor:
                                                    const AlwaysStoppedAnimation(
                                                      Colors.red,
                                                    ),
                                                minHeight: 6,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              '$_affectionLevel / ${(_currentIdx + 1) * 250}',
                                              style: GoogleFonts.outfit(
                                                color: Colors.white.withValues(
                                                  alpha: 0.54,
                                                ),
                                                fontSize: 11,
                                              ),
                                            ),
                                          ],
                                        ),
                                      )
                                    else
                                      Container(
                                        padding: const EdgeInsets.all(24),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            24,
                                          ),
                                          color: Colors.white.withValues(
                                            alpha: 0.04,
                                          ),
                                          border: Border.all(
                                            color: tokens.glowColor.withValues(
                                              alpha: 0.25,
                                            ),
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: tokens.glowColor
                                                  .withValues(alpha: 0.08),
                                              blurRadius: 24,
                                              spreadRadius: -4,
                                            ),
                                          ],
                                        ),
                                        child: Column(
                                          children: [
                                            Text(
                                              '✦',
                                              style: TextStyle(
                                                fontSize: 36,
                                                color: tokens.glowColor,
                                              ),
                                            ),
                                            const SizedBox(height: 16),
                                            Text(
                                              fact ?? '',
                                              textAlign: TextAlign.center,
                                              style: GoogleFonts.outfit(
                                                color: Colors.white,
                                                fontSize: 16,
                                                height: 1.7,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    const SizedBox(height: 24),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        _navBtn(
                                          Icons.arrow_back_ios_rounded,
                                          _prev,
                                        ),
                                        const SizedBox(width: 20),
                                        if (!isLocked)
                                          GestureDetector(
                                            onTap: () {
                                              HapticGate.run(
                                                HapticFeedback.lightImpact,
                                              );
                                              if (fact != null) {
                                                Clipboard.setData(
                                                  ClipboardData(text: fact),
                                                );
                                                ScaffoldMessenger.of(
                                                  context,
                                                ).showSnackBar(
                                                  SnackBar(
                                                    content: Text(
                                                      'Copied to clipboard~',
                                                      style:
                                                          GoogleFonts.outfit(),
                                                    ),
                                                    backgroundColor:
                                                        tokens.glowColor,
                                                    behavior: SnackBarBehavior
                                                        .floating,
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            12,
                                                          ),
                                                    ),
                                                    duration: const Duration(
                                                      seconds: 2,
                                                    ),
                                                  ),
                                                );
                                              }
                                            },
                                            child: Container(
                                              height: 44,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 20,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: tokens.glowColor
                                                    .withValues(alpha: 0.12),
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                border: Border.all(
                                                  color: tokens.glowColor
                                                      .withValues(alpha: 0.3),
                                                ),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    Icons.copy_outlined,
                                                    color: tokens.glowColor,
                                                    size: 16,
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Text(
                                                    'Copy',
                                                    style: GoogleFonts.outfit(
                                                      color: tokens.glowColor,
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        const SizedBox(width: 20),
                                        _navBtn(
                                          Icons.arrow_forward_ios_rounded,
                                          _next,
                                        ),
                                      ],
                                    ),
                                    if (_favorites.isNotEmpty) ...[
                                      const SizedBox(height: 16),
                                      Text(
                                        '${_favorites.length} fact${_favorites.length > 1 ? "s" : ""} favorited ✦',
                                        style: GoogleFonts.outfit(
                                          color: Colors.white.withValues(
                                            alpha: 0.24,
                                          ),
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navBtn(IconData icon, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Icon(icon, color: Colors.white.withValues(alpha: 0.54), size: 18),
    ),
  );
}
