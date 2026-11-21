import 'dart:io';

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/services/user_profile/user_profile_service.dart';
import 'package:anime_waifu/widgets/premium_drawer.dart';
import 'package:anime_waifu/widgets/waifu_background.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

/// Account-management screen for the signed-in user.
class EditableProfilePage extends StatefulWidget {
  const EditableProfilePage({super.key});

  @override
  State<EditableProfilePage> createState() => _EditableProfilePageState();
}

class _EditableProfilePageState extends State<EditableProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  late TextEditingController _usernameCtrl;
  late TextEditingController _locationCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _bioCtrl;
  String _gender = '';
  DateTime? _dob;
  File? _pendingAvatar;
  bool _clearAvatar = false;
  bool _saving = false;
  bool _picking = false;
  bool _editing = false;

  final _profile = UserProfileService.instance;

  String get _avatarUrl => _clearAvatar ? '' : (_pendingAvatar?.path ?? _profile.avatarUrl);

  @override
  void initState() {
    super.initState();
    _syncFromProfile();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _usernameCtrl.dispose();
    _locationCtrl.dispose();
    _emailCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  void _syncFromProfile() {
    _nameCtrl = TextEditingController(text: _profile.name);
    _usernameCtrl = TextEditingController(text: _profile.username);
    _locationCtrl = TextEditingController(text: _profile.location);
    _emailCtrl = TextEditingController(text: _profile.email);
    _bioCtrl = TextEditingController(text: _profile.bio);
    _gender = _profile.gender;
    _dob = _profile.dob;
  }

  void _startEditing() {
    _nameCtrl.text = _profile.name;
    _usernameCtrl.text = _profile.username;
    _locationCtrl.text = _profile.location;
    _emailCtrl.text = _profile.email;
    _bioCtrl.text = _profile.bio;
    _gender = _profile.gender;
    _dob = _profile.dob;
    _pendingAvatar = null;
    _clearAvatar = false;
    setState(() => _editing = true);
  }

  void _cancelEditing() {
    _formKey.currentState?.reset();
    _nameCtrl.text = _profile.name;
    _usernameCtrl.text = _profile.username;
    _locationCtrl.text = _profile.location;
    _emailCtrl.text = _profile.email;
    _bioCtrl.text = _profile.bio;
    _gender = _profile.gender;
    _dob = _profile.dob;
    _pendingAvatar = null;
    _clearAvatar = false;
    setState(() => _editing = false);
  }

  void _message(String text, {bool error = false}) {
    if (!mounted) return;
    final colors = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          backgroundColor: error ? colors.error : colors.primary,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _pickAvatar() async {
    if (_picking) return;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      final status = await Permission.photos.request();
      if (!mounted) return;
      if (status.isPermanentlyDenied) {
        _message('Enable photo access in system settings to choose an avatar.', error: true);
        return;
      }
      if (!status.isGranted && !status.isLimited) {
        _message('Photo access was denied.', error: true);
        return;
      }
    }

    setState(() => _picking = true);
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      if (!mounted) return;
      if (picked != null) {
        HapticGate.run(HapticFeedback.selectionClick);
        setState(() {
          _pendingAvatar = File(picked.path);
          _clearAvatar = false;
        });
      }
    } on PlatformException catch (e) {
      if (e.code == 'photo_access_denied' || e.code == 'permission_denied') {
        _message('Photo access was denied.', error: true);
      } else {
        _message('Could not open the gallery: ${e.message ?? e.code}', error: true);
      }
    } catch (e) {
      _message('Could not load that image: $e', error: true);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<String?> _persistAvatar() async {
    final file = _pendingAvatar;
    if (file == null) return null;
    if (!await file.exists()) throw const FileSystemException('Selected image no longer exists');

    final dir = await getApplicationDocumentsDirectory();
    final profileDir = Directory('${dir.path}/profile');
    await profileDir.create(recursive: true);
    final ext = p.extension(file.path).replaceFirst('.', '').toLowerCase();
    final safeExt = ext.isEmpty ? 'jpg' : ext;
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'local';
    final target = '${profileDir.path}/avatar_${uid}_${DateTime.now().microsecondsSinceEpoch}.$safeExt';
    final saved = await file.copy(target);
    return saved.path;
  }

  Future<void> _deletePreviousAvatar(String? newPath) async {
    final old = _profile.avatarUrl;
    if (old.isEmpty || old.startsWith('http') || old == newPath) return;
    if (p.isRelative(old) || !old.startsWith('/')) return;
    try {
      final file = File(old);
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) {
      _message('Please fix the highlighted fields.', error: true);
      return;
    }

    setState(() => _saving = true);
    try {
      final newAvatarPath = _clearAvatar ? null : await _persistAvatar();
      await _profile.update(
        name: _nameCtrl.text.trim(),
        username: _usernameCtrl.text.trim().toLowerCase(),
        gender: _gender,
        dob: _dob,
        location: _locationCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        bio: _bioCtrl.text.trim(),
        avatarUrl: _clearAvatar ? '' : newAvatarPath,
      );
      await _profile.flush();
      if (newAvatarPath != null || _clearAvatar) {
        await _deletePreviousAvatar(newAvatarPath);
      }
      DrawerIdentityNotifier.instance.syncFromProfile();
      if (!mounted) return;
      setState(() {
        _editing = false;
        _pendingAvatar = null;
        _clearAvatar = false;
      });
      _message('Profile saved');
    } catch (e) {
      _message('Could not save profile: $e', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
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
    if (!mounted) return;
    if (picked != null) setState(() => _dob = picked);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    final accent = theme.colorScheme.primary;
    final user = FirebaseAuth.instance.currentUser;
    final created = user?.metadata.creationTime;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: WaifuBackground(
        opacity: 0.08,
        tint: theme.scaffoldBackgroundColor,
        child: SafeArea(
          child: Column(
            children: [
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
                    if (!_editing)
                      TextButton.icon(
                        onPressed: _startEditing,
                        icon: Icon(Icons.edit_rounded, size: 18, color: accent),
                        label: Text(
                          'Edit',
                          style: GoogleFonts.outfit(
                            color: accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    children: [
                      _buildHero(accent, tokens, user),
                      const SizedBox(height: 20),
                      if (_editing)
                        _buildEditMode(accent, tokens)
                      else
                        _buildViewMode(created),
                      const SizedBox(height: 24),
                      if (_editing) _buildActions(accent),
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

  Widget _buildHero(Color accent, AppDesignTokens tokens, User? user) {
    final theme = Theme.of(context);
    final avatar = _avatarUrl;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            accent.withValues(alpha: 0.16),
            tokens.panelElevated.withValues(alpha: 0.85),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accent.withValues(alpha: 0.24)),
        boxShadow: [
          BoxShadow(color: accent.withValues(alpha: 0.12), blurRadius: 24, spreadRadius: -10),
        ],
      ),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: tokens.heroGradient,
                  border: Border.all(color: accent.withValues(alpha: 0.65), width: 2),
                  boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.35), blurRadius: 22)],
                ),
                child: ClipOval(
                  child: _avatarImage(avatar) ??
                      Center(
                        child: Text(
                          _nameCtrl.text.isNotEmpty
                              ? _nameCtrl.text[0].toUpperCase()
                              : '?',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 36,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                ),
              ),
              if (_editing)
                GestureDetector(
                  onTap: _picking ? null : _pickAvatar,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accent,
                      border: Border.all(color: theme.scaffoldBackgroundColor, width: 2),
                    ),
                    child: _picking
                        ? const Padding(
                            padding: EdgeInsets.all(9),
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.camera_alt_rounded, size: 17, color: Colors.white),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            _nameCtrl.text.isNotEmpty ? _nameCtrl.text : 'No name set',
            style: GoogleFonts.outfit(
              color: theme.colorScheme.onSurface,
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _usernameCtrl.text.isNotEmpty
                ? '@${_usernameCtrl.text}'
                : (user?.email ?? 'No username set'),
            style: GoogleFonts.outfit(color: accent, fontSize: 13, fontWeight: FontWeight.w600),
          ),
          if (_editing && avatar.isNotEmpty) ...[
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: () => setState(() {
                _pendingAvatar = null;
                _clearAvatar = true;
              }),
              icon: const Icon(Icons.restore_rounded, size: 16),
              label: Text(
                'Restore default avatar',
                style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget? _avatarImage(String avatar) {
    if (avatar.isEmpty) return null;
    final isRemote = avatar.startsWith('http://') || avatar.startsWith('https://');
    final provider = isRemote ? NetworkImage(avatar) as ImageProvider : FileImage(File(avatar));
    return Image(
      image: provider,
      width: 96,
      height: 96,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => const Icon(Icons.person_rounded, size: 44, color: Colors.white70),
    );
  }

  Widget _buildViewMode(DateTime? created) {
    return Column(
      children: [
        _infoTile(
          Icons.person_rounded,
          'Display Name',
          _profile.name.isNotEmpty ? _profile.name : 'Not set',
        ),
        _infoTile(
          Icons.alternate_email_rounded,
          'Username',
          _profile.username.isNotEmpty ? '@${_profile.username}' : 'Not set',
        ),
        _infoTile(
          Icons.email_rounded,
          'Email',
          _profile.email.isNotEmpty
              ? _profile.email
              : (FirebaseAuth.instance.currentUser?.email ?? 'Not available'),
        ),
        _infoTile(Icons.info_rounded, 'Bio', _profile.bio.isNotEmpty ? _profile.bio : 'Not set'),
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
          Icons.calendar_month_rounded,
          'Account Created',
          created != null
              ? '${created.day}/${created.month}/${created.year}'
              : 'Not available',
        ),
      ],
    );
  }

  Widget _buildEditMode(Color accent, AppDesignTokens tokens) {
    return Column(
      children: [
        _editField(
          controller: _nameCtrl,
          label: 'Display Name',
          icon: Icons.person_rounded,
          validator: (value) {
            final text = value?.trim() ?? '';
            if (text.isEmpty) return 'Display name is required';
            if (text.length < 2 || text.length > 40) return 'Use 2 to 40 characters';
            return null;
          },
        ),
        const SizedBox(height: 14),
        _editField(
          controller: _usernameCtrl,
          label: 'Username',
          icon: Icons.alternate_email_rounded,
          validator: (value) {
            final text = value?.trim() ?? '';
            if (text.isEmpty) return null;
            if (!RegExp(r'^[a-zA-Z0-9_]{3,20}$').hasMatch(text)) {
              return 'Use 3-20 letters, numbers or underscores';
            }
            return null;
          },
        ),
        const SizedBox(height: 14),
        _editField(
          controller: _emailCtrl,
          label: 'Email',
          icon: Icons.email_rounded,
          keyboardType: TextInputType.emailAddress,
          validator: (value) {
            final text = value?.trim() ?? '';
            if (text.isEmpty) return null;
            if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(text)) {
              return 'Enter a valid email address';
            }
            return null;
          },
        ),
        const SizedBox(height: 14),
        _editField(
          controller: _bioCtrl,
          label: 'Bio',
          icon: Icons.info_rounded,
          maxLines: 3,
          maxLength: 300,
          validator: (value) {
            final text = value?.trim() ?? '';
            if (text.length > 300) return 'Keep your bio under 300 characters';
            return null;
          },
        ),
        const SizedBox(height: 14),
        _editField(
          controller: _locationCtrl,
          label: 'Location',
          icon: Icons.location_on_rounded,
        ),
        const SizedBox(height: 14),
        GestureDetector(
          onTap: _showGenderPicker,
          child: _infoTile(Icons.transgender_rounded, 'Gender', _gender.isEmpty ? 'Tap to set' : _gender),
        ),
        const SizedBox(height: 10),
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
        const SizedBox(height: 10),
        _infoTile(
          Icons.calendar_month_rounded,
          'Account Created',
          FirebaseAuth.instance.currentUser?.metadata.creationTime != null
              ? '${FirebaseAuth.instance.currentUser!.metadata.creationTime!.day}/'
                  '${FirebaseAuth.instance.currentUser!.metadata.creationTime!.month}/'
                  '${FirebaseAuth.instance.currentUser!.metadata.creationTime!.year}'
              : 'Not available',
        ),
      ],
    );
  }

  Widget _buildActions(Color accent) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _saving ? null : _cancelEditing,
            icon: const Icon(Icons.close_rounded, size: 17),
            label: Text('Cancel', style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.save_rounded, size: 17),
            label: Text('Save', style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
            style: ElevatedButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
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
        color: tokens.panel.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.outline),
      ),
      child: Row(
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

  Widget _editField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    int maxLines = 1,
    int? maxLength,
  }) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    final accent = theme.colorScheme.primary;
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      maxLines: maxLines,
      maxLength: maxLength,
      style: GoogleFonts.outfit(color: theme.colorScheme.onSurface, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.outfit(color: tokens.textMuted),
        floatingLabelStyle: GoogleFonts.outfit(color: accent, fontWeight: FontWeight.w700),
        prefixIcon: Icon(icon, color: accent.withValues(alpha: 0.8), size: 20),
        filled: true,
        fillColor: tokens.panel.withValues(alpha: 0.45),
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
                      color: _gender == g ? theme.colorScheme.onSurface : tokens.textSoft,
                    ),
                  ),
                  trailing: _gender == g ? Icon(Icons.check_circle, color: accent) : null,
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
