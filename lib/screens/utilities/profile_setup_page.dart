import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/user_profile/user_profile_service.dart';
import 'package:anime_waifu/widgets/waifu_background.dart';

/// First-time profile setup page shown after login.
class ProfileSetupPage extends StatefulWidget {
  final VoidCallback onComplete;
  const ProfileSetupPage({super.key, required this.onComplete});

  @override
  State<ProfileSetupPage> createState() => _ProfileSetupPageState();
}

class _ProfileSetupPageState extends State<ProfileSetupPage>
    with SingleTickerProviderStateMixin {
  final _nameCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  String _gender = '';
  DateTime? _dob;
  bool _saving = false;
  int _step = 0; // 0=name, 1=gender, 2=dob, 3=location, 4=email

  late AnimationController _fadeCtrl;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _fade = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _locationCtrl.dispose();
    _emailCtrl.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_step < 4) {
      setState(() => _step++);
      _fadeCtrl.reset();
      _fadeCtrl.forward();
    } else {
      _saveProfile();
    }
  }

  void _prevStep() {
    if (_step > 0) {
      setState(() => _step--);
      _fadeCtrl.reset();
      _fadeCtrl.forward();
    }
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(now.year - 18, now.month, now.day),
      firstDate: DateTime(1940),
      lastDate: now,
      builder: (context, child) {
        return Theme(data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.dark(primary: Theme.of(context).colorScheme.primary),
        ), child: child!);
      },
    );
    if (picked != null) setState(() => _dob = picked);
  }

  Future<void> _saveProfile() async {
    if (_nameCtrl.text.trim().isEmpty) return;
    setState(() => _saving = true);
    try {
      await UserProfileService.instance.update(
        name: _nameCtrl.text.trim(),
        gender: _gender,
        dob: _dob,
        location: _locationCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
      );
      await UserProfileService.instance.markSetupComplete();
      if (!mounted) return;
      widget.onComplete();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: WaifuBackground(
        opacity: 0.08,
        tint: theme.scaffoldBackgroundColor,
        child: SafeArea(
          child: Column(
            children: [
              // Progress dots
              Padding(
                padding: const EdgeInsets.only(top: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (i) => Container(
                    width: i == _step ? 24 : 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: i <= _step
                          ? accent
                          : Colors.white.withValues(alpha: 0.15),
                    ),
                  )),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                ['What\'s your name?', 'Your gender?', 'When were you born?', 'Where are you from?', 'Your email?'][_step],
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                [
                  'So Zero Two can call you by name',
                  'Helps personalize your experience',
                  'For birthday surprises and age-appropriate content',
                  'For weather and location-based features',
                  'For email tasks and account recovery'
                ][_step],
                style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.54), fontSize: 13),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 30),
              Expanded(
                child: FadeTransition(
                  opacity: _fade,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: _buildStepContent(),
                  ),
                ),
              ),
              // Navigation buttons
              Padding(
                padding: const EdgeInsets.fromLTRB(32, 0, 32, 24),
                child: Row(
                  children: [
                    if (_step > 0)
                      TextButton(
                        onPressed: _prevStep,
                        child: Text('Back', style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.54))),
                      ),
                    const Spacer(),
                    ElevatedButton(
                      onPressed: _saving ? null : _nextStep,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: _saving
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : Text(_step == 4 ? 'Get Started' : 'Next', style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepContent() {
    final accent = Theme.of(context).colorScheme.primary;
    switch (_step) {
      case 0: // Name
        return TextField(
          controller: _nameCtrl,
          autofocus: true,
          style: GoogleFonts.outfit(color: Colors.white, fontSize: 18),
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            hintText: 'Your name',
            hintStyle: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.30)),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.06),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: accent, width: 2),
            ),
          ),
          onSubmitted: (_) => _nextStep(),
        );

      case 1: // Gender
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _genderOption('Male', Icons.male_rounded),
            const SizedBox(height: 12),
            _genderOption('Female', Icons.female_rounded),
            const SizedBox(height: 12),
            _genderOption('Other', Icons.transgender_rounded),
            const SizedBox(height: 12),
            _genderOption('Prefer not to say', Icons.remove_circle_outline_rounded),
          ],
        );

      case 2: // DOB
        return GestureDetector(
          onTap: _pickDob,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.cake_rounded, color: _dob != null ? accent : Colors.white.withValues(alpha: 0.38), size: 28),
                const SizedBox(width: 12),
                Text(
                  _dob != null
                      ? '${_dob!.day}/${_dob!.month}/${_dob!.year}'
                      : 'Tap to select your birthday',
                  style: GoogleFonts.outfit(
                    color: _dob != null ? Colors.white : Colors.white.withValues(alpha: 0.38),
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        );

      case 3: // Location
        return TextField(
          controller: _locationCtrl,
          autofocus: true,
          style: GoogleFonts.outfit(color: Colors.white, fontSize: 18),
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            hintText: 'City, Country',
            hintStyle: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.30)),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.06),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: accent, width: 2),
            ),
          ),
          onSubmitted: (_) => _nextStep(),
        );

      case 4: // Email
        return TextField(
          controller: _emailCtrl,
          autofocus: true,
          keyboardType: TextInputType.emailAddress,
          style: GoogleFonts.outfit(color: Colors.white, fontSize: 18),
          decoration: InputDecoration(
            hintText: 'your@email.com',
            hintStyle: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.30)),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.06),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: accent, width: 2),
            ),
          ),
          onSubmitted: (_) => _nextStep(),
        );

      default:
        return const SizedBox.shrink();
    }
  }

  Widget _genderOption(String label, IconData icon) {
    final accent = Theme.of(context).colorScheme.primary;
    final selected = _gender == label;
    return GestureDetector(
      onTap: () { HapticFeedback.lightImpact(); setState(() => _gender = label); },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.15) : Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? accent : Colors.white.withValues(alpha: 0.15),
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: selected ? accent : Colors.white.withValues(alpha: 0.54), size: 24),
            const SizedBox(width: 14),
            Text(label, style: GoogleFonts.outfit(
              color: selected ? Colors.white : Colors.white.withValues(alpha: 0.7),
              fontSize: 16,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            )),
          ],
        ),
      ),
    );
  }
}
