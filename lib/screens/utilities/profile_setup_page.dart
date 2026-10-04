import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/user_profile/user_profile_service.dart';
import 'package:anime_waifu/widgets/waifu_background.dart';
import 'package:anime_waifu/screens/utilities/companion_selection_page.dart';

class ProfileSetupPage extends StatefulWidget {
  final VoidCallback onComplete;
  const ProfileSetupPage({super.key, required this.onComplete});

  @override
  State<ProfileSetupPage> createState() => _ProfileSetupPageState();
}

class _ProfileSetupPageState extends State<ProfileSetupPage>
    with SingleTickerProviderStateMixin {
  int _mainPhase = 0; // 0 = Profile, 1 = Companion

  // Profile State
  final _nameCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  String _gender = '';
  DateTime? _dob;
  int _step = 0;

  late AnimationController _fadeCtrl;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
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

  Future<void> _nextStep() async {
    if (_step < 4) {
      setState(() => _step++);
      _fadeCtrl.reset();
      _fadeCtrl.forward();
    } else {
      if (_nameCtrl.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please tell me your name, Darling!')),
        );
        return;
      }
      // Save Profile
      await UserProfileService.instance.update(
        name: _nameCtrl.text.trim(),
        gender: _gender,
        dob: _dob,
        location: _locationCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
      );
      // Profile done, move to Companion phase
      setState(() => _mainPhase = 1);
      _fadeCtrl.reset();
      _fadeCtrl.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final accent = cs.primary;

    return Scaffold(
      body: WaifuBackground(
        opacity: 0.15,
        child: Stack(
          children: [
            Container(
              color: Colors.black.withValues(alpha: 0.6),
              width: double.infinity,
              height: double.infinity,
            ),
            SafeArea(
              child: Column(
                children: [
                  _buildProgressHeader(accent),
                  Expanded(
                    child: FadeTransition(
                      opacity: _fade,
                      child: _mainPhase == 0
                          ? _buildProfilePhase(accent)
                          : CompanionSelectionPage(
                              isStandalone: false,
                              onComplete: widget.onComplete,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressHeader(Color accent) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Row(
        children: [
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: 4,
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: 4,
              decoration: BoxDecoration(
                color: _mainPhase == 1
                    ? accent
                    : Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---- PROFILE PHASE ----
  Widget _buildProfilePhase(Color accent) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Step ${_step + 1} of 5',
            style: GoogleFonts.outfit(
              color: accent,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 16),
          if (_step == 0)
            _buildInputStep(
              'What should I call you?',
              'Your Name',
              _nameCtrl,
              'So I can call you by name',
              Icons.person,
            ),
          if (_step == 1) _buildGenderStep(accent),
          if (_step == 2) _buildDobStep(accent),
          if (_step == 3)
            _buildInputStep(
              'Where are you from?',
              'City, Country',
              _locationCtrl,
              'Helps personalize weather and greetings',
              Icons.location_on,
            ),
          if (_step == 4)
            _buildInputStep(
              'What is your email?',
              'Email Address',
              _emailCtrl,
              'For account recovery & features',
              Icons.email,
            ),
          const SizedBox(height: 40),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: _nextStep,
              child: Text(
                _step == 4 ? 'Next: AI Companion' : 'Continue',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputStep(
    String title,
    String hint,
    TextEditingController ctrl,
    String desc,
    IconData icon,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontSize: 32,
            fontWeight: FontWeight.w800,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          desc,
          style: GoogleFonts.outfit(color: Colors.white70, fontSize: 16),
        ),
        const SizedBox(height: 32),
        TextField(
          controller: ctrl,
          style: GoogleFonts.outfit(color: Colors.white, fontSize: 20),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.outfit(color: Colors.white30),
            prefixIcon: Icon(icon, color: Colors.white54),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.1),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGenderStep(Color accent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'How do you identify?',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontSize: 32,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Helps me understand you better',
          style: GoogleFonts.outfit(color: Colors.white70, fontSize: 16),
        ),
        const SizedBox(height: 32),
        Row(
          children: [
            Expanded(child: _buildGenderBtn('Male', Icons.male, accent)),
            const SizedBox(width: 16),
            Expanded(child: _buildGenderBtn('Female', Icons.female, accent)),
          ],
        ),
        const SizedBox(height: 16),
        _buildGenderBtn('Non-Binary', Icons.transgender, accent),
      ],
    );
  }

  Widget _buildGenderBtn(String label, IconData icon, Color accent) {
    final selected = _gender == label;
    return GestureDetector(
      onTap: () => setState(() => _gender = label),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: 0.15)
              : Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? accent : Colors.white.withValues(alpha: 0.15),
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: selected ? accent : Colors.white.withValues(alpha: 0.54),
              size: 32,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: GoogleFonts.outfit(
                color: selected ? Colors.white : Colors.white70,
                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDobStep(Color accent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'When is your birthday?',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontSize: 32,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'So I can celebrate with you!',
          style: GoogleFonts.outfit(color: Colors.white70, fontSize: 16),
        ),
        const SizedBox(height: 32),
        GestureDetector(
          onTap: () async {
            final date = await showDatePicker(
              context: context,
              initialDate: DateTime(2000),
              firstDate: DateTime(1900),
              lastDate: DateTime.now(),
            );
            if (date != null) setState(() => _dob = date);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.cake, color: Colors.white54),
                const SizedBox(width: 16),
                Text(
                  _dob != null
                      ? '${_dob!.day}/${_dob!.month}/${_dob!.year}'
                      : 'Tap to select date',
                  style: GoogleFonts.outfit(
                    color: _dob != null ? Colors.white : Colors.white54,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
