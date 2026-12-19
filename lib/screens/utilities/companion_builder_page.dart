import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:io';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:anime_waifu/services/database_storage/firestore_service.dart';
import 'package:anime_waifu/services/cloudinary_persona_avatar_service.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/models/custom_persona.dart';
import 'package:anime_waifu/widgets/waifu_background.dart';

class CompanionBuilderPage extends StatefulWidget {
  const CompanionBuilderPage({super.key});
  @override
  State<CompanionBuilderPage> createState() => _CompanionBuilderPageState();
}

class _CompanionBuilderPageState extends State<CompanionBuilderPage> {
  final _nameCtrl = TextEditingController();
  final _backstoryCtrl = TextEditingController();

  String _gender = 'Female';
  String _relationship = 'Best Friend';
  final List<String> _traits = [];

  File? _avatarImage;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _backstoryCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 1024,
      maxHeight: 1024,
    );
    if (pickedFile != null) {
      if (!mounted) return;
      setState(() => _avatarImage = File(pickedFile.path));
    }
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) return;

    final id = 'custom_${DateTime.now().millisecondsSinceEpoch}';

    String? finalAvatarPath;
    if (_avatarImage != null) {
      try {
        final dir = await getApplicationDocumentsDirectory();
        final path = '${dir.path}/personas';
        await Directory(path).create(recursive: true);
        final ext = _avatarImage!.path.split('.').last;
        final newFile = await _avatarImage!.copy('$path/$id.$ext');
        finalAvatarPath = newFile.path;
      } catch (e) {
        AppLogger.debug('Auto', 'Image save error: $e');
      }
    }

    String? avatarUrl;
    if (finalAvatarPath != null) {
      final uploader = CloudinaryPersonaAvatarService();
      try {
        avatarUrl = await uploader.uploadAvatar(finalAvatarPath);
      } catch (e, st) {
        AppLogger.warn('CompanionBuilder', 'Avatar upload failed: $e', e, st);
      } finally {
        uploader.close();
      }
    }

    final persona = CustomPersona(
      id: id,
      name: _nameCtrl.text.trim(),
      gender: _gender,
      relationship: _relationship,
      traits: _traits,
      backstory: _backstoryCtrl.text.trim(),
      avatarPath: finalAvatarPath,
      avatarUrl: avatarUrl,
    );

    final prefs = PrefsCache.instance;
    final saved = prefs.getString(PrefsKeys.customPersonasList);
    List<dynamic> list = [];
    if (saved != null) {
      try {
        list = json.decode(saved);
      } catch (e, st) {
        AppLogger.warn('CompanionBuilder', 'Caught: $e', e, st);
      }
    }
    list.add(persona.toMap());
    final encoded = json.encode(list);
    await prefs.setString(PrefsKeys.customPersonasList, encoded);

    try {
      await FirestoreService().saveSetting('customPersonasList', encoded);
    } catch (e, st) {
      AppLogger.warn('CompanionBuilder', 'Caught: $e', e, st);
    }

    if (mounted) Navigator.pop(context, id);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'Build AI',
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          TextButton(
            onPressed: _save,
            child: Text(
              'SAVE',
              style: GoogleFonts.outfit(
                color: accent,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
      body: WaifuBackground(
        opacity: 0.05,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: GestureDetector(
                onTap: _pickImage,
                child: CircleAvatar(
                  radius: 50,
                  backgroundColor: Colors.white.withValues(alpha: 0.1),
                  backgroundImage: _avatarImage != null
                      ? FileImage(_avatarImage!)
                      : null,
                  child: _avatarImage == null
                      ? const Icon(
                          Icons.add_a_photo,
                          size: 30,
                          color: Colors.white54,
                        )
                      : null,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                'Tap to set avatar',
                style: GoogleFonts.outfit(color: Colors.white54, fontSize: 12),
              ),
            ),
            const SizedBox(height: 24),

            Text(
              'Basic Info',
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameCtrl,
              style: GoogleFonts.outfit(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Companion Name',
                labelStyle: const TextStyle(color: Colors.white54),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.05),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildDropdown('Gender', _gender, [
                    'Female',
                    'Male',
                    'Non-Binary',
                    'AI',
                  ], (v) => setState(() => _gender = v!)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildDropdown('Relationship', _relationship, [
                    'Best Friend',
                    'Girlfriend',
                    'Boyfriend',
                    'Wife',
                    'Husband',
                    'Mentor',
                    'Rival',
                  ], (v) => setState(() => _relationship = v!)),
                ),
              ],
            ),

            const SizedBox(height: 24),
            Text(
              'Personality Traits (Pick up to 3)',
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children:
                  [
                        'Sweet',
                        'Tsundere',
                        'Yandere',
                        'Sarcastic',
                        'Shy',
                        'Energetic',
                        'Protective',
                        'Logical',
                        'Flirty',
                        'Clingy',
                      ]
                      .map(
                        (t) => FilterChip(
                          label: Text(t),
                          selected: _traits.contains(t),
                          onSelected: (sel) {
                            setState(() {
                              if (sel && _traits.length < 3)
                                _traits.add(t);
                              else if (!sel)
                                _traits.remove(t);
                            });
                          },
                        ),
                      )
                      .toList(),
            ),

            const SizedBox(height: 24),
            Text(
              'Backstory & Context (Optional)',
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _backstoryCtrl,
              maxLines: 4,
              style: GoogleFonts.outfit(color: Colors.white),
              decoration: InputDecoration(
                hintText:
                    'e.g. We met in high school. She loves stargazing and always makes fun of my music taste...',
                hintStyle: const TextStyle(color: Colors.white30),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.05),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdown(
    String label,
    String val,
    List<String> items,
    ValueChanged<String?> onChanged,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: val,
          isExpanded: true,
          dropdownColor: Colors.grey[900],
          style: GoogleFonts.outfit(color: Colors.white),
          items: items
              .map((i) => DropdownMenuItem(value: i, child: Text(i)))
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
