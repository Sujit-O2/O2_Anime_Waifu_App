import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anime_waifu/widgets/particle_effects_engine.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// MEMORY CAPSULE — Time-Locked Messages to Your Future Self
///
/// Write a message, choose an unlock date, and it "freezes" into a
/// beautiful crystal animation. The capsule only reveals its contents
/// when the date arrives. Until then, it shows as a mysterious sealed pod.
/// ═══════════════════════════════════════════════════════════════════════════

class MemoryCapsulePage extends StatefulWidget {
  const MemoryCapsulePage({super.key});

  @override
  State<MemoryCapsulePage> createState() => _MemoryCapsulePageState();
}

class _MemoryCapsulePageState extends State<MemoryCapsulePage>
    with TickerProviderStateMixin {
  late AnimationController _entranceCtrl;
  List<_Capsule> _capsules = [];

  @override
  void initState() {
    super.initState();
    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();
    _loadCapsules();
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCapsules() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString('memory_capsules_v1');
    if (json != null) {
      try {
        final decoded = jsonDecode(json);
        if (decoded is List) {
          if (!mounted) return;
          setState(() {
            _capsules = decoded
                .whereType<Map<dynamic, dynamic>>()
                .map((e) => _Capsule.fromJson(Map<String, dynamic>.from(e)))
                .toList();
          });
        }
      } catch (e, st) {
        AppLogger.warn('MemoryCapsule', 'Caught: $e', e, st);
      }
    }
  }

  Future<void> _saveCapsules() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'memory_capsules_v1',
      jsonEncode(_capsules.map((c) => c.toJson()).toList()),
    );
  }

  void _showCreateDialog() {
    final msgCtrl = TextEditingController();
    DateTime? selectedDate;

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
                  Theme.of(
                    context,
                  ).scaffoldBackgroundColor.withValues(alpha: 1.0),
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
                        const Text('💎', style: TextStyle(fontSize: 22)),
                        const SizedBox(width: 10),
                        Text(
                          'Create Memory Capsule',
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Write a message to your future self.',
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.35),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Message input
                    TextField(
                      controller: msgCtrl,
                      maxLines: 4,
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 14,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Dear future me...',
                        hintStyle: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.25),
                          fontSize: 14,
                        ),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.04),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                            color: const Color(
                              0xFF7C4DFF,
                            ).withValues(alpha: 0.15),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                            color: Colors.white.withValues(alpha: 0.06),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: Color(0xFF7C4DFF),
                            width: 1.2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Date picker button
                    GestureDetector(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now().add(
                            const Duration(days: 7),
                          ),
                          firstDate: DateTime.now().add(
                            const Duration(days: 1),
                          ),
                          lastDate: DateTime.now().add(
                            const Duration(days: 3650),
                          ),
                          builder: (context, child) => Theme(
                            data: Theme.of(context).copyWith(
                              colorScheme: const ColorScheme.dark(
                                primary: Color(0xFF7C4DFF),
                                surface: LauncherColors.surface,
                              ),
                            ),
                            child: child!,
                          ),
                        );
                        if (picked != null)
                          setSheetState(() => selectedDate = picked);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: selectedDate != null
                              ? const Color(0xFF7C4DFF).withValues(alpha: 0.1)
                              : Colors.white.withValues(alpha: 0.04),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selectedDate != null
                                ? const Color(0xFF7C4DFF).withValues(alpha: 0.3)
                                : Colors.white.withValues(alpha: 0.06),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.calendar_today_rounded,
                              color: const Color(
                                0xFF7C4DFF,
                              ).withValues(alpha: 0.7),
                              size: 16,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              selectedDate != null
                                  ? _formatDate(selectedDate!)
                                  : 'Choose unlock date',
                              style: GoogleFonts.outfit(
                                color: selectedDate != null
                                    ? Colors.white.withValues(alpha: 0.8)
                                    : Colors.white.withValues(alpha: 0.35),
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    // Create button
                    GestureDetector(
                      onTap: () {
                        if (msgCtrl.text.trim().isEmpty || selectedDate == null)
                          return;
                        setState(() {
                          _capsules.add(
                            _Capsule(
                              message: msgCtrl.text.trim(),
                              unlockDate: selectedDate!,
                              createdAt: DateTime.now(),
                            ),
                          );
                        });
                        _saveCapsules();
                        HapticGate.run(HapticFeedback.mediumImpact);
                        Navigator.pop(ctx);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF7C4DFF), Color(0xFFE040FB)],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(
                                0xFF7C4DFF,
                              ).withValues(alpha: 0.25),
                              blurRadius: 12,
                              spreadRadius: -4,
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            'FREEZE CAPSULE 💎',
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

  void _revealCapsule(_Capsule capsule) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF7C4DFF).withValues(alpha: 0.15),
              Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.98),
            ],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: const Color(0xFF7C4DFF).withValues(alpha: 0.2),
            width: 0.5,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('💎', style: TextStyle(fontSize: 48)),
                const SizedBox(height: 16),
                Text(
                  'CAPSULE UNLOCKED',
                  style: GoogleFonts.outfit(
                    color: const Color(0xFF7C4DFF),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 3,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                  ),
                  child: Text(
                    capsule.message,
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      height: 1.6,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Written ${_formatDate(capsule.createdAt)}',
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.25),
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 18),
                GestureDetector(
                  onTap: () => Navigator.pop(ctx),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 32,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF7C4DFF), Color(0xFFE040FB)],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Beautiful ✨',
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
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

  String _formatDate(DateTime d) {
    const months = [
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
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final sealed = _capsules.where((c) => c.unlockDate.isAfter(now)).toList();
    final unlocked = _capsules
        .where((c) => !c.unlockDate.isAfter(now))
        .toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ParticleEffects(
        preset: ParticlePreset.cosmic,
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF1A0A2E), Color(0xFF0A0A1A), Color(0xFF050510)],
            ),
          ),
          child: SafeArea(
            child: AnimatedBuilder(
              animation: _entranceCtrl,
              builder: (_, child) =>
                  Opacity(opacity: _entranceCtrl.value, child: child),
              child: CustomScrollView(
                slivers: [
                  SliverAppBar(
                    backgroundColor: Colors.transparent,
                    pinned: true,
                    expandedHeight: 100,
                    flexibleSpace: FlexibleSpaceBar(
                      title: Text(
                        'Memory Capsule',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
                      ),
                      background: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFF7C4DFF), Color(0xFF0A0A1A)],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                    ),
                    actions: [
                      IconButton(
                        onPressed: _showCreateDialog,
                        icon: const Icon(Icons.add_rounded),
                        tooltip: 'Create capsule',
                      ),
                    ],
                  ),
                  if (sealed.isEmpty && unlocked.isEmpty)
                    SliverFillRemaining(
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('💎', style: TextStyle(fontSize: 56)),
                            const SizedBox(height: 16),
                            Text(
                              'No capsules yet',
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.4),
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Tap + to create your first\nmemory capsule for your future self',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.25),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else ...[
                    if (sealed.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                          child: Text(
                            'SEALED (${sealed.length})',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.3),
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2,
                            ),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        sliver: SliverList.separated(
                          itemCount: sealed.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, i) => _SealedCapsuleCard(
                            capsule: sealed[i],
                            format: _formatDate,
                          ),
                        ),
                      ),
                    ],
                    if (unlocked.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
                          child: Text(
                            'UNLOCKED (${unlocked.length})',
                            style: GoogleFonts.outfit(
                              color: LauncherColors.green.withValues(
                                alpha: 0.5,
                              ),
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2,
                            ),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        sliver: SliverList.separated(
                          itemCount: unlocked.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, i) => GestureDetector(
                            onTap: () => _revealCapsule(unlocked[i]),
                            child: _UnlockedCapsuleCard(
                              capsule: unlocked[i],
                              format: _formatDate,
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SliverToBoxAdapter(child: SizedBox(height: 32)),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Capsule {
  final String message;
  final DateTime unlockDate;
  final DateTime createdAt;

  _Capsule({
    required this.message,
    required this.unlockDate,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'message': message,
    'unlockDate': unlockDate.toIso8601String(),
    'createdAt': createdAt.toIso8601String(),
  };

  factory _Capsule.fromJson(Map<String, dynamic> json) => _Capsule(
    message: json['message']?.toString() ?? '',
    unlockDate:
        DateTime.tryParse(json['unlockDate']?.toString() ?? '') ??
        DateTime.now(),
    createdAt:
        DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
        DateTime.now(),
  );
}

class _SealedCapsuleCard extends StatefulWidget {
  final _Capsule capsule;
  final String Function(DateTime) format;
  const _SealedCapsuleCard({required this.capsule, required this.format});

  @override
  State<_SealedCapsuleCard> createState() => _SealedCapsuleCardState();
}

class _SealedCapsuleCardState extends State<_SealedCapsuleCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = widget.capsule.unlockDate.difference(DateTime.now());
    final days = remaining.inDays;
    final hours = remaining.inHours % 24;

    return AnimatedBuilder(
      animation: _pulseCtrl,
      builder: (_, _) {
        final glow = 0.06 + _pulseCtrl.value * 0.04;
        return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFF7C4DFF).withValues(alpha: glow),
                Colors.white.withValues(alpha: 0.03),
              ],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFF7C4DFF).withValues(alpha: 0.12),
              width: 0.8,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF7C4DFF).withValues(alpha: 0.2),
                      const Color(0xFFE040FB).withValues(alpha: 0.1),
                    ],
                  ),
                  border: Border.all(
                    color: const Color(0xFF7C4DFF).withValues(alpha: 0.15),
                  ),
                ),
                child: const Center(
                  child: Text('💎', style: TextStyle(fontSize: 20)),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sealed Capsule',
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Unlocks in $days days, $hours hours',
                      style: GoogleFonts.outfit(
                        color: const Color(0xFF7C4DFF).withValues(alpha: 0.6),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.lock_outline_rounded,
                color: const Color(0xFF7C4DFF).withValues(alpha: 0.4),
                size: 20,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _UnlockedCapsuleCard extends StatelessWidget {
  final _Capsule capsule;
  final String Function(DateTime) format;
  const _UnlockedCapsuleCard({required this.capsule, required this.format});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            LauncherColors.green.withValues(alpha: 0.08),
            Colors.white.withValues(alpha: 0.03),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: LauncherColors.green.withValues(alpha: 0.12),
          width: 0.8,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  LauncherColors.green.withValues(alpha: 0.2),
                  LauncherColors.green.withValues(alpha: 0.05),
                ],
              ),
            ),
            child: const Center(
              child: Text('💎', style: TextStyle(fontSize: 20)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ready to Open!',
                  style: GoogleFonts.outfit(
                    color: LauncherColors.green,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tap to reveal your message',
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.35),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.lock_open_rounded,
            color: LauncherColors.green.withValues(alpha: 0.5),
            size: 20,
          ),
        ],
      ),
    );
  }
}
