import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/services/user_profile/user_profile_service.dart';
import 'package:anime_waifu/widgets/waifu_background.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// Editable profile page where users can view and update their info.
class EditableProfilePage extends StatefulWidget {
  const EditableProfilePage({super.key});

  @override
  State<EditableProfilePage> createState() => _EditableProfilePageState();
}

class _EditableProfilePageState extends State<EditableProfilePage> {
  late TextEditingController _nameCtrl;
  late TextEditingController _locationCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _bioCtrl;
  String _gender = '';
  DateTime? _dob;
  bool _saving = false;
  bool _editing = false;

  final _profile = UserProfileService.instance;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: _profile.name);
    _locationCtrl = TextEditingController(text: _profile.location);
    _emailCtrl = TextEditingController(text: _profile.email);
    _bioCtrl = TextEditingController(text: _profile.bio);
    _gender = _profile.gender;
    _dob = _profile.dob;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _locationCtrl.dispose();
    _emailCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(now.year - 18, now.month, now.day),
      firstDate: DateTime(1940),
      lastDate: now,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.dark(
              primary: Theme.of(context).colorScheme.primary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => _dob = picked);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await _profile.update(
        name: _nameCtrl.text.trim(),
        gender: _gender,
        dob: _dob,
        location: _locationCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        bio: _bioCtrl.text.trim(),
      );
      if (mounted) {
        setState(() => _editing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated!'),
            backgroundColor: Color(0xFF4CAF50),
          ),
        );
      }
    } catch (e, st) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    final accent = theme.colorScheme.primary;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: WaifuBackground(
        opacity: 0.08,
        tint: theme.scaffoldBackgroundColor,
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: theme.colorScheme.onSurface,
                        size: 20,
                      ),
                      tooltip: 'Back',
                    ),
                    Expanded(
                      child: Text(
                        'My Profile',
                        style: GoogleFonts.outfit(
                          color: theme.colorScheme.onSurface,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => setState(() => _editing = !_editing),
                      icon: Icon(
                        _editing ? Icons.close_rounded : Icons.edit_rounded,
                        size: 18,
                        color: accent,
                      ),
                      label: Text(
                        _editing ? 'Cancel' : 'Edit',
                        style: GoogleFonts.outfit(
                          color: accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      // Avatar + name card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              accent.withValues(alpha: 0.12),
                              tokens.panel.withValues(alpha: 0.35),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 80,
                              height: 80,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: tokens.heroGradient,
                                boxShadow: [
                                  BoxShadow(
                                    color: accent.withValues(alpha: 0.3),
                                    blurRadius: 20,
                                  ),
                                ],
                              ),
                              child: Text(
                                _profile.name.isNotEmpty
                                    ? _profile.name[0].toUpperCase()
                                    : '?',
                                style: GoogleFonts.outfit(
                                  color: Colors.white,
                                  fontSize: 32,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              _profile.name.isNotEmpty
                                  ? _profile.name
                                  : 'No name set',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.outfit(
                                color: theme.colorScheme.onSurface,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (_profile.location.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.location_on_rounded,
                                    size: 13,
                                    color: tokens.textMuted,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      _profile.location,
                                      style: GoogleFonts.outfit(
                                        color: tokens.textMuted,
                                        fontSize: 13,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      // Info fields
                      _editing ? _buildEditMode() : _buildViewMode(),
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildViewMode() {
    return Column(
      children: [
        _infoTile(
          Icons.person_rounded,
          'Name',
          _profile.name.isNotEmpty ? _profile.name : 'Not set',
        ),
        _infoTile(
          Icons.cake_rounded,
          'Birthday',
          _profile.dob != null
              ? '${_profile.dob!.day}/${_profile.dob!.month}/${_profile.dob!.year}'
              : 'Not set',
        ),
        if (_profile.age > 0)
          _infoTile(Icons.numbers_rounded, 'Age', '${_profile.age}'),
        _infoTile(
          Icons.transgender_rounded,
          'Gender',
          _profile.gender.isNotEmpty ? _profile.gender : 'Not set',
        ),
        _infoTile(
          Icons.location_on_rounded,
          'Location',
          _profile.location.isNotEmpty ? _profile.location : 'Not set',
        ),
        _infoTile(
          Icons.email_rounded,
          'Email',
          _profile.email.isNotEmpty ? _profile.email : 'Not set',
        ),
        if (_profile.bio.isNotEmpty)
          _infoTile(Icons.info_rounded, 'Bio', _profile.bio),
      ],
    );
  }

  Widget _buildEditMode() {
    return Column(
      children: [
        _editField(_nameCtrl, 'Name', Icons.person_rounded),
        const SizedBox(height: 14),
        _editField(_locationCtrl, 'Location', Icons.location_on_rounded),
        const SizedBox(height: 14),
        _editField(
          _emailCtrl,
          'Email',
          Icons.email_rounded,
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 14),
        _editField(_bioCtrl, 'Bio', Icons.info_rounded, maxLines: 3),
        const SizedBox(height: 14),
        // Gender
        GestureDetector(
          onTap: () => _showGenderPicker(),
          child: _infoTile(
            Icons.transgender_rounded,
            'Gender',
            _gender.isNotEmpty ? _gender : 'Tap to set',
          ),
        ),
        const SizedBox(height: 14),
        // DOB
        GestureDetector(
          onTap: _pickDob,
          child: _infoTile(
            Icons.cake_rounded,
            'Birthday',
            _dob != null
                ? '${_dob!.day}/${_dob!.month}/${_dob!.year}'
                : 'Tap to set',
          ),
        ),
        const SizedBox(height: 20),
        // Save button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _saving ? null : _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    'Save Changes',
                    style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _infoTile(IconData icon, String label, String value) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    final accent = theme.colorScheme.primary;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.panel.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.outline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: accent, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.outfit(
                    color: tokens.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.outfit(
                    color: theme.colorScheme.onSurface,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _editField(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    final accent = theme.colorScheme.primary;
    return TextField(
      controller: ctrl,
      keyboardType: keyboardType,
      maxLines: maxLines,
      style: GoogleFonts.outfit(
        color: theme.colorScheme.onSurface,
        fontSize: 14,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.outfit(color: tokens.textMuted),
        floatingLabelStyle: GoogleFonts.outfit(
          color: accent,
          fontWeight: FontWeight.w700,
        ),
        prefixIcon: Icon(icon, color: accent.withValues(alpha: 0.8), size: 20),
        filled: true,
        fillColor: tokens.panel.withValues(alpha: 0.4),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: tokens.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: tokens.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
      ),
    );
  }

  void _showGenderPicker() {
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    final accent = theme.colorScheme.primary;
    showModalBottomSheet(
      context: context,
      backgroundColor: tokens.panel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: tokens.outlineStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Select Gender',
                style: GoogleFonts.outfit(
                  color: theme.colorScheme.onSurface,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              for (final g in ['Male', 'Female', 'Other', 'Prefer not to say'])
                ListTile(
                  leading: Icon(
                    g == 'Male'
                        ? Icons.male_rounded
                        : g == 'Female'
                        ? Icons.female_rounded
                        : Icons.transgender_rounded,
                    color: _gender == g ? accent : tokens.textMuted,
                  ),
                  title: Text(
                    g,
                    style: GoogleFonts.outfit(
                      color: _gender == g
                          ? theme.colorScheme.onSurface
                          : tokens.textSoft,
                    ),
                  ),
                  trailing: _gender == g
                      ? Icon(Icons.check_circle, color: accent)
                      : null,
                  onTap: () {
                    HapticGate.run(HapticFeedback.lightImpact);
                    setState(() => _gender = g);
                    Navigator.pop(context);
                  },
                ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}
