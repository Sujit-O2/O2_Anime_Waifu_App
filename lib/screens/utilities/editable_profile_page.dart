import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/user_profile/user_profile_service.dart';
import 'package:anime_waifu/widgets/waifu_background.dart';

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
        return Theme(data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(primary: Color(0xFFFF4FA8)),
        ), child: child!);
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
          const SnackBar(content: Text('Profile updated!'), backgroundColor: Color(0xFF4CAF50)),
        );
      }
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
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white70, size: 20),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('My Profile', style: GoogleFonts.outfit(
                        color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _editing = !_editing),
                      child: Text(_editing ? 'Cancel' : 'Edit', style: GoogleFonts.outfit(
                        color: const Color(0xFFFF4FA8), fontWeight: FontWeight.w600)),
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
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [const Color(0xFFFF4FA8).withValues(alpha: 0.12), Colors.white.withValues(alpha: 0.04)],
                            begin: Alignment.topLeft, end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFFF4FA8).withValues(alpha: 0.2)),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 80, height: 80,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(colors: [Color(0xFFFF4FA8), Color(0xFF7C4DFF)]),
                                boxShadow: [BoxShadow(color: const Color(0xFFFF4FA8).withValues(alpha: 0.3), blurRadius: 20)],
                              ),
                              child: Center(
                                child: Text(
                                  _profile.name.isNotEmpty ? _profile.name[0].toUpperCase() : '?',
                                  style: GoogleFonts.outfit(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(_profile.name.isNotEmpty ? _profile.name : 'No name set',
                              style: GoogleFonts.outfit(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                            if (_profile.location.isNotEmpty)
                              Text(_profile.location, style: GoogleFonts.outfit(color: Colors.white54, fontSize: 13),
                                maxLines: 1, overflow: TextOverflow.ellipsis),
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
        _infoTile(Icons.person_rounded, 'Name', _profile.name.isNotEmpty ? _profile.name : 'Not set'),
        _infoTile(Icons.cake_rounded, 'Birthday', _profile.dob != null ? '${_profile.dob!.day}/${_profile.dob!.month}/${_profile.dob!.year}' : 'Not set'),
        if (_profile.age > 0) _infoTile(Icons.numbers_rounded, 'Age', '${_profile.age}'),
        _infoTile(Icons.transgender_rounded, 'Gender', _profile.gender.isNotEmpty ? _profile.gender : 'Not set'),
        _infoTile(Icons.location_on_rounded, 'Location', _profile.location.isNotEmpty ? _profile.location : 'Not set'),
        _infoTile(Icons.email_rounded, 'Email', _profile.email.isNotEmpty ? _profile.email : 'Not set'),
        if (_profile.bio.isNotEmpty) _infoTile(Icons.info_rounded, 'Bio', _profile.bio),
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
        _editField(_emailCtrl, 'Email', Icons.email_rounded, keyboardType: TextInputType.emailAddress),
        const SizedBox(height: 14),
        _editField(_bioCtrl, 'Bio', Icons.info_rounded, maxLines: 3),
        const SizedBox(height: 14),
        // Gender
        GestureDetector(
          onTap: () => _showGenderPicker(),
          child: _infoTile(Icons.transgender_rounded, 'Gender',
            _gender.isNotEmpty ? _gender : 'Tap to set'),
        ),
        const SizedBox(height: 14),
        // DOB
        GestureDetector(
          onTap: _pickDob,
            child: _infoTile(Icons.cake_rounded, 'Birthday',
              _dob != null ? '${_dob!.day}/${_dob!.month}/${_dob!.year}' : 'Tap to set'),
        ),
        const SizedBox(height: 20),
        // Save button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _saving ? null : _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF4FA8),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: _saving
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text('Save Changes', style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }

  Widget _infoTile(IconData icon, String label, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFFFF4FA8).withValues(alpha: 0.7), size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: GoogleFonts.outfit(color: Colors.white38, fontSize: 11, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(value, style: GoogleFonts.outfit(color: Colors.white, fontSize: 14)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _editField(TextEditingController ctrl, String label, IconData icon, {TextInputType? keyboardType, int maxLines = 1}) {
    return TextField(
      controller: ctrl,
      keyboardType: keyboardType,
      maxLines: maxLines,
      style: GoogleFonts.outfit(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.outfit(color: Colors.white54),
        prefixIcon: Icon(icon, color: const Color(0xFFFF4FA8).withValues(alpha: 0.7), size: 20),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.05),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFFF4FA8), width: 1.5),
        ),
      ),
    );
  }

  void _showGenderPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A2E),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 16),
              Text('Select Gender', style: GoogleFonts.outfit(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              for (final g in ['Male', 'Female', 'Other', 'Prefer not to say'])
                ListTile(
                  leading: Icon(
                    g == 'Male' ? Icons.male_rounded : g == 'Female' ? Icons.female_rounded : Icons.transgender_rounded,
                    color: _gender == g ? const Color(0xFFFF4FA8) : Colors.white54,
                  ),
                  title: Text(g, style: GoogleFonts.outfit(color: _gender == g ? Colors.white : Colors.white70)),
                  trailing: _gender == g ? const Icon(Icons.check_circle, color: Color(0xFFFF4FA8)) : null,
                  onTap: () {
                    HapticFeedback.lightImpact();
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
