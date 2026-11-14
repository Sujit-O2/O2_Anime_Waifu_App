import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:anime_waifu/services/database_storage/firestore_service.dart';

import 'package:anime_waifu/widgets/particle_effects_engine.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/core/async/safe_async.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// COUPLES MODE — Shared Relationship Dashboard
///
/// Synced experiences for partners via Firestore real-time sync:
/// shared mood board, countdown timer, love streak, synchronized daily
/// rituals, and "thinking of you" feature.
/// ═══════════════════════════════════════════════════════════════════════════

class CouplesModePage extends StatefulWidget {
  const CouplesModePage({super.key});

  @override
  State<CouplesModePage> createState() => _CouplesModePageState();
}

class _CouplesModePageState extends State<CouplesModePage>
    with TickerProviderStateMixin {
  late final AnimationController _entranceCtrl;
  late final AnimationController _heartCtrl;

  // ── State ──────────────────────────────────────────────────────────────
  String _partnerName = '';
  String _myName = '';
  DateTime? _anniversary;
  int _loveStreak = 0;
  List<String> _sharedNotes = [];
  List<_ThinkingOfYou> _thinkingOfYou = [];
  bool _setupDone = false;
  String? _roomCode;
  bool _isLocalMode = true; // true = SharedPreferences, false = Firestore
  bool _loading = true;
  StreamSubscription<Map<String, dynamic>>? _roomSub;
  final TextEditingController _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();
    _heartCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _initData();
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    _heartCtrl.dispose();
    _roomSub?.cancel();
    _noteController.dispose();
    super.dispose();
  }

  // ── Data loading ───────────────────────────────────────────────────────

  Future<void> _initData() async {
    // Try Firestore first
    if (FirestoreService().isSignedIn) {
      try {
        final code = await FirestoreService().getCoupleRoomCode();
        if (code != null && code.isNotEmpty) {
          _roomCode = code;
          _isLocalMode = false;
          _listenToRoom(code);
          if (!mounted) return;
          setState(() => _loading = false);
          return;
        }
      } catch (e, st) {
        AppLogger.warn('CouplesMode', 'Caught: $e', e, st);
      }
    }
    // Fallback to local SharedPreferences
    await _loadLocalData();
    if (!mounted) return;
    setState(() => _loading = false);
  }

  void _listenToRoom(String code) {
    _roomSub?.cancel();
    _roomSub = FirestoreService().watchCoupleRoom(code)?.listen((data) {
      if (!mounted || data.isEmpty) return;
      final uid = FirebaseAuth.instance.currentUser?.uid;
      // Determine partner name (the "other" person)
      String partner = '';
      if (data['partner1Uid'] == uid) {
        partner = (data['partner2Name'] as String?) ?? '';
      } else {
        partner = (data['partner1Name'] as String?) ?? '';
      }
      final annivStr = data['anniversary'] as String?;
      final notesRaw = data['sharedNotes'] as List<dynamic>? ?? [];
      final thinkingRaw = data['thinkingOfYou'] as List<dynamic>? ?? [];
      setState(() {
        _partnerName = partner;
        _loveStreak = (data['loveStreak'] as num?)?.toInt() ?? 0;
        _anniversary = annivStr != null ? DateTime.tryParse(annivStr) : null;
        _sharedNotes = notesRaw.cast<String>();
        _thinkingOfYou = thinkingRaw
            .map(
              (e) =>
                  _ThinkingOfYou.fromJson(Map<String, dynamic>.from(e as Map)),
            )
            .toList();
        _setupDone = _partnerName.isNotEmpty;
      });
    });
  }

  Future<void> _loadLocalData() async {
    final prefs = PrefsCache.instance;
    setState(() {
      _partnerName = prefs.getString('couple_partner') ?? '';
      _loveStreak = prefs.getInt('couple_streak') ?? 0;
      _myName = prefs.getString('couple_my_name') ?? '';
      _setupDone = _partnerName.isNotEmpty;
      final annivStr = prefs.getString('couple_anniversary');
      _anniversary = annivStr != null ? DateTime.tryParse(annivStr) : null;
      final notesRaw = prefs.getString('couple_notes') ?? '[]';
      try {
        final decodedNotes = jsonDecode(notesRaw);
        if (decodedNotes is List) {
          _sharedNotes = decodedNotes.map((e) => e.toString()).toList();
        }
      } catch (e, st) {
        AppLogger.warn('CouplesMode', 'Caught: $e', e, st);
      }
      final thinkingRaw = prefs.getString('couple_thinking') ?? '[]';
      try {
        final decodedThinking = jsonDecode(thinkingRaw);
        if (decodedThinking is List) {
          _thinkingOfYou = decodedThinking
              .whereType<Map<dynamic, dynamic>>()
              .map((e) => _ThinkingOfYou.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }
      } catch (e, st) {
        AppLogger.warn('CouplesMode', 'Caught: $e', e, st);
      }
    });
  }

  Future<void> _saveLocalData() async {
    final prefs = PrefsCache.instance;
    await prefs.setString('couple_partner', _partnerName);
    await prefs.setInt('couple_streak', _loveStreak);
    await prefs.setString('couple_my_name', _myName);
    if (_anniversary != null) {
      await prefs.setString(
        'couple_anniversary',
        _anniversary!.toIso8601String(),
      );
    }
    await prefs.setString('couple_notes', jsonEncode(_sharedNotes));
    await prefs.setString(
      'couple_thinking',
      jsonEncode(_thinkingOfYou.map((t) => t.toJson()).toList()),
    );
  }

  // ── Actions ────────────────────────────────────────────────────────────

  Future<void> _sendThinkingOfYou() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    final msg = _ThinkingOfYou(
      message: 'Thinking of you! 💕',
      time: DateTime.now(),
      from: _myName,
    );
    setState(() => _thinkingOfYou.insert(0, msg));
    if (_isLocalMode) {
      // In local mode, increment streak directly
      setState(() => _loveStreak++);
      await _saveLocalData();
    } else if (_roomCode != null) {
      // sendThinkingOfYou already does FieldValue.increment(1) — don't double-increment
      await FirestoreService().sendThinkingOfYou(
        _roomCode!,
        _myName,
        msg.message,
      );
    }
  }

  Future<void> _addSharedNote(String note) async {
    setState(() => _sharedNotes.insert(0, note));
    if (_isLocalMode) {
    await _saveLocalData();
    } else if (_roomCode != null) {
      await FirestoreService().addSharedNote(_roomCode!, note);
    }
  }

  Future<void> _setupCouple(String name, DateTime? anniversary) async {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    setState(() {
      _myName = name;
      _partnerName = ''; // Will be set when partner joins via Firestore stream
      _anniversary = anniversary;
      _setupDone = true;
    });
    HapticGate.run(HapticFeedback.mediumImpact);

    // Try to create a Firestore room
    if (FirestoreService().isSignedIn) {
      try {
        final code = await FirestoreService().createCoupleRoom(
          partner1Name: name,
          anniversary: anniversary?.toIso8601String(),
        );
        _roomCode = code;
        _isLocalMode = false;
        _listenToRoom(code);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Room created! Share code: $code',
                style: GoogleFonts.outfit(color: Colors.white),
              ),
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              duration: const Duration(seconds: 6),
              action: SnackBarAction(
                label: 'COPY',
                textColor: tokens.glowColor,
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: code));
                },
              ),
            ),
          );
        }
        return;
      } catch (e) {
        // Fall back to local mode
      }
    }
      await _saveLocalData();
  }

  // ── UI ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    if (_loading) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Center(child: CircularProgressIndicator(color: tokens.glowColor)),
      );
    }
    if (!_setupDone) return _buildSetupPrompt();
    return _buildMainView();
  }

  Widget _buildMainView() {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ParticleEffects(
        preset: ParticlePreset.sakura,
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF2A0A1E), Color(0xFF0A0A1A), Color(0xFF050510)],
            ),
          ),
          child: SafeArea(
            child: AnimatedBuilder(
              animation: _entranceCtrl,
              builder: (_, child) => Opacity(
                opacity: _entranceCtrl.value,
                child: Transform.translate(
                  offset: Offset(0, 20 * (1 - _entranceCtrl.value)),
                  child: child,
                ),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 16),
                    _buildHeartSection(),
                    const SizedBox(height: 24),
                    _buildSyncBadge(),
                    const SizedBox(height: 16),
                    _buildStatsRow(),
                    const SizedBox(height: 24),
                    _buildThinkingOfYouSection(),
                    const SizedBox(height: 24),
                    _buildSharedNotesSection(),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white.withValues(alpha: 0.5),
            size: 20,
          ),
        ),
        const Spacer(),
        Text(
          'COUPLES MODE',
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.4),
            fontSize: 9,
            fontWeight: FontWeight.w700,
            letterSpacing: 2,
          ),
        ),
        const Spacer(),
        const SizedBox(width: 48),
      ],
    );
  }

  Widget _buildHeartSection() {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return AnimatedBuilder(
      animation: _heartCtrl,
      builder: (_, _) {
        final scale = 1.0 + _heartCtrl.value * 0.08;
        return Transform.scale(
          scale: scale,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('💕', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 8),
              Text(
                'You & $_partnerName',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _daysTogether != '--' ? '$_daysTogether days together' : '',
                style: GoogleFonts.outfit(
                  color: tokens.glowColor.withValues(alpha: 0.6),
                  fontSize: 13,
                ),
              ),
              if (_countdownToAnniversary.isNotEmpty)
                Text(
                  _countdownToAnniversary,
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.3),
                    fontSize: 11,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSyncBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: _isLocalMode
            ? Colors.orangeAccent.withValues(alpha: 0.1)
            : Colors.greenAccent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _isLocalMode
              ? Colors.orangeAccent.withValues(alpha: 0.2)
              : Colors.greenAccent.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _isLocalMode
                ? Icons.phone_android_rounded
                : Icons.cloud_done_rounded,
            size: 12,
            color: _isLocalMode
                ? Colors.orangeAccent.withValues(alpha: 0.7)
                : Colors.greenAccent.withValues(alpha: 0.7),
          ),
          const SizedBox(width: 6),
          Text(
            _isLocalMode ? 'LOCAL MODE' : 'SYNCED',
            style: GoogleFonts.outfit(
              fontSize: 8,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
              color: _isLocalMode
                  ? Colors.orangeAccent.withValues(alpha: 0.6)
                  : Colors.greenAccent.withValues(alpha: 0.6),
            ),
          ),
          if (_roomCode != null && !_isLocalMode) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () {
                Clipboard.setData(ClipboardData(text: _roomCode!));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Code $_roomCode copied!',
                      style: GoogleFonts.outfit(color: Colors.white),
                    ),
                    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
              child: Text(
                'CODE: $_roomCode',
                style: GoogleFonts.outfit(
                  fontSize: 8,
                  fontWeight: FontWeight.w700,
                  color: Colors.white.withValues(alpha: 0.4),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return Row(
      children: [
        _statCard(
          Icons.favorite_rounded,
          '$_loveStreak',
          'Day Streak',
          tokens.glowColor,
        ),
        const SizedBox(width: 12),
        _statCard(
          Icons.chat_rounded,
          '${_sharedNotes.length}',
          'Shared Notes',
          const Color(0xFF7C4DFF),
        ),
        const SizedBox(width: 12),
        _statCard(
          Icons.notifications_active_rounded,
          '${_thinkingOfYou.length}',
          'Thinking Of You',
          const Color(0xFFFFB74D),
        ),
      ],
    );
  }

  Widget _buildThinkingOfYouSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('THINKING OF YOU', const Color(0xFFFFB74D)),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: _sendThinkingOfYou,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFB74D), Color(0xFFFF9800)],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('💌', style: TextStyle(fontSize: 18)),
                  const SizedBox(width: 8),
                  Text(
                    'SEND "THINKING OF YOU"',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_thinkingOfYou.isNotEmpty) ...[
          const SizedBox(height: 12),
          ..._thinkingOfYou
              .take(5)
              .map(
                (t) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _glassRow(
                    Icons.favorite_border_rounded,
                    t.message,
                    '${t.time.day}/${t.time.month}',
                    const Color(0xFFFFB74D),
                  ),
                ),
              ),
        ],
      ],
    );
  }

  Widget _buildSharedNotesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('SHARED NOTES', const Color(0xFF7C4DFF)),
        const SizedBox(height: 10),
        _buildNoteInput(),
        const SizedBox(height: 12),
        ..._sharedNotes.map(
          (n) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _glassRow(
              Icons.sticky_note_2_rounded,
              n,
              '',
              const Color(0xFF7C4DFF),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSetupPrompt() {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2A0A1E), Color(0xFF0A0A1A), Color(0xFF050510)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('💕', style: TextStyle(fontSize: 64)),
                const SizedBox(height: 16),
                Text(
                  'Couples Mode',
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Shared experiences for you\nand your partner',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.4),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 32),
                GestureDetector(
                  onTap: _showSetupDialog,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [tokens.glowColor, const Color(0xFFE91E63)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: tokens.glowColor.withValues(alpha: 0.3),
                          blurRadius: 20,
                          spreadRadius: -4,
                        ),
                      ],
                    ),
                    child: Text(
                      'SET UP COUPLES MODE',
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: _showJoinDialog,
                  child: Text(
                    'Already have a code? Join →',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.4),
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showSetupDialog() {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    final nameCtrl = TextEditingController();
    DateTime? pickedDate;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  LauncherColors.surface.withValues(alpha: 0.98),
                  Theme.of(context).scaffoldBackgroundColor,
                ],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: tokens.glowColor.withValues(alpha: 0.15),
                width: 0.5,
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Text('💕', style: TextStyle(fontSize: 22)),
                        const SizedBox(width: 10),
                        Text(
                          'Set Up Couples Mode',
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nameCtrl,
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 14,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Your name (shown to partner)',
                        hintStyle: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.04),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: tokens.glowColor,
                            width: 1.2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: DateTime.now().subtract(
                            const Duration(days: 365),
                          ),
                          firstDate: DateTime(2000),
                          lastDate: DateTime.now(),
                          builder: (ctx, child) => Theme(
                            data: Theme.of(ctx).copyWith(
                              colorScheme: ColorScheme.dark(
                                primary: tokens.glowColor,
                                surface: LauncherColors.surface,
                              ),
                            ),
                            child: child!,
                          ),
                        );
                        if (picked != null) {
                          setSheetState(() => pickedDate = picked);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: pickedDate != null
                              ? tokens.glowColor.withValues(alpha: 0.1)
                              : Colors.white.withValues(alpha: 0.04),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: pickedDate != null
                                ? tokens.glowColor.withValues(alpha: 0.3)
                                : Colors.white.withValues(alpha: 0.06),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.favorite_border_rounded,
                              color: tokens.glowColor.withValues(alpha: 0.7),
                              size: 16,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              pickedDate != null
                                  ? '${pickedDate!.day}/${pickedDate!.month}/${pickedDate!.year}'
                                  : 'Anniversary date (optional)',
                              style: GoogleFonts.outfit(
                                color: pickedDate != null
                                    ? Colors.white.withValues(alpha: 0.8)
                                    : Colors.white.withValues(alpha: 0.35),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    GestureDetector(
                      onTap: () {
                        if (nameCtrl.text.trim().isEmpty) return;
                        _setupCouple(nameCtrl.text.trim(), pickedDate);
                        Navigator.pop(ctx);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 8,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [tokens.glowColor, const Color(0xFFE91E63)],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: tokens.glowColor.withValues(alpha: 0.3),
                              blurRadius: 12,
                              spreadRadius: -4,
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            'START COUPLES MODE 💕',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showJoinDialog() {
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  LauncherColors.surface.withValues(alpha: 0.98),
                  Theme.of(context).scaffoldBackgroundColor,
                ],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: const Color(0xFF7C4DFF).withValues(alpha: 0.15),
                width: 0.5,
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Text('🔗', style: TextStyle(fontSize: 22)),
                        const SizedBox(width: 10),
                        Text(
                          'Join Partner\'s Room',
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nameCtrl,
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 14,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Your name',
                        hintStyle: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.04),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFF7C4DFF),
                            width: 1.2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: codeCtrl,
                      textCapitalization: TextCapitalization.characters,
                      maxLength: 6,
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 18,
                        letterSpacing: 4,
                      ),
                      textAlign: TextAlign.center,
                      decoration: InputDecoration(
                        hintText: 'ENTER CODE',
                        hintStyle: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.25),
                          letterSpacing: 4,
                        ),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.04),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFF7C4DFF),
                            width: 1.2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    GestureDetector(
                      onTap: () async {
                        if (codeCtrl.text.trim().isEmpty ||
                            nameCtrl.text.trim().isEmpty)
                          return;
                        final result = await FirestoreService().joinCoupleRoom(
                          codeCtrl.text.trim(),
                          nameCtrl.text.trim(),
                        );
                        if (result != null && mounted) {
                          setState(() {
                            _myName = nameCtrl.text.trim();
                            _partnerName = result['partner1Name'] ?? '';
                            _anniversary = result['anniversary'] != null
                                ? DateTime.tryParse(result['anniversary'])
                                : null;
                            _roomCode = codeCtrl.text.trim().toUpperCase();
                            _isLocalMode = false;
                            _setupDone = true;
                          });
                          _listenToRoom(_roomCode!);
                          safeUnawaited(
                            () => _saveLocalData(),
                            context: 'couples_mode_page.saveRoomCode',
                          );
                          Navigator.pop(context);
                        } else if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Invalid code or room is full',
                                style: GoogleFonts.outfit(color: Colors.white),
                              ),
                              backgroundColor: Theme.of(
                                context,
                              ).scaffoldBackgroundColor,
                            ),
                          );
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 8,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF7C4DFF), Color(0xFF651FFF)],
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: Text(
                            'JOIN ROOM 🔗',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────────

  String get _daysTogether {
    if (_anniversary == null) return '--';
    return '${DateTime.now().difference(_anniversary!).inDays}';
  }

  String get _countdownToAnniversary {
    if (_anniversary == null) return '';
    final next = DateTime(
      DateTime.now().year,
      _anniversary!.month,
      _anniversary!.day,
    );
    if (next.isBefore(DateTime.now())) {
      final nextYear = DateTime(
        DateTime.now().year + 1,
        _anniversary!.month,
        _anniversary!.day,
      );
      return '${nextYear.difference(DateTime.now()).inDays} days to anniversary 💕';
    }
    return '${next.difference(DateTime.now()).inDays} days to anniversary 💕';
  }

  Widget _buildNoteInput() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _noteController,
            style: GoogleFonts.outfit(color: Colors.white, fontSize: 13),
            onSubmitted: (v) {
              if (v.trim().isEmpty) return;
              _addSharedNote(v.trim());
              _noteController.clear();
            },
            decoration: InputDecoration(
              hintText: 'Add a shared note...',
              hintStyle: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.30),
                fontSize: 12,
              ),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.04),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFF7C4DFF),
                  width: 1.2,
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              isDense: true,
            ),
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: () {
            if (_noteController.text.trim().isEmpty) return;
            _addSharedNote(_noteController.text.trim());
            _noteController.clear();
          },
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFF7C4DFF).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.add_rounded,
              color: Color(0xFF7C4DFF),
              size: 22,
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionHeader(String text, Color color) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: GoogleFonts.outfit(
          color: color.withValues(alpha: 0.5),
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: 2,
        ),
      ),
    );
  }

  Widget _statCard(IconData icon, String value, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.1), width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color.withValues(alpha: 0.6), size: 20),
            const SizedBox(height: 6),
            Text(
              value,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.3),
                fontSize: 9,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _glassRow(IconData icon, String text, String time, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color.withValues(alpha: 0.6), size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (time.isNotEmpty)
            Text(
              time,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.24),
                fontSize: 10,
              ),
            ),
        ],
      ),
    );
  }
}

class _ThinkingOfYou {
  final String message;
  final DateTime time;
  final String from;
  _ThinkingOfYou({required this.message, required this.time, this.from = ''});
  Map<String, dynamic> toJson() => {
    'message': message,
    'time': time.millisecondsSinceEpoch,
    'from': from,
  };
  factory _ThinkingOfYou.fromJson(Map<String, dynamic> json) => _ThinkingOfYou(
    message: json['message'] ?? '',
    time: DateTime.fromMillisecondsSinceEpoch(json['time'] ?? 0),
    from: json['from'] ?? '',
  );
}
