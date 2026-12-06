import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async' show unawaited;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/utils/api_call.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/core/async/safe_async.dart';
import 'package:anime_waifu/screens/utilities/companion_builder_page.dart';
import 'package:anime_waifu/screens/utilities/companion_profiles_page.dart';
import 'package:anime_waifu/services/waifu_profile_applier.dart';
import 'package:anime_waifu/utils/app_logger.dart';

class MultiplePersonasPage extends StatefulWidget {
  const MultiplePersonasPage({super.key});
  @override
  State<MultiplePersonasPage> createState() => _MultiplePersonasPageState();
}

class _Persona {
  final String id, name, emoji, description, sampleLine;
  final Color color;
  const _Persona({
    required this.id,
    required this.name,
    required this.emoji,
    required this.description,
    required this.sampleLine,
    required this.color,
  });
}

class _MultiplePersonasPageState extends State<MultiplePersonasPage> {
  static const Map<String, String> _personaEmoji = {
    'zero_two': '💕',
    'rem': '💙',
    'celty': '📱',
    'mikasa': '🧣',
  };

  static const Map<String, String> _personaLines = {
    'zero_two': '"My Darling~ I\'d conquer the universe for you! 🌸"',
    'rem': '"Rem will always be by your side~ 💙"',
    'celty': '*types on PDA* "...Let\'s go somewhere together."',
    'mikasa': '"I\'ll protect you. That\'s all I need to do."',
  };

  static const Map<String, Color> _personaColors = {
    'zero_two': Color(0xFFFF1744),
    'rem': Color(0xFF7DD8FF),
    'celty': Color(0xFF00E5FF),
    'mikasa': Color(0xFFFF6D00),
  };

  static List<_Persona> _personas(AppDesignTokens tokens) =>
      WaifuProfiles.all.map((profile) {
        final color = _personaColors[profile.id] ?? tokens.glowColor;
        return _Persona(
          id: profile.id,
          name: profile.name,
          emoji: _personaEmoji[profile.id] ?? '✨',
          description: profile.description,
          sampleLine: _personaLines[profile.id] ?? '',
          color: color,
        );
      }).toList();

  String _activeId = WaifuProfiles.defaultId;
  String _preview = '';
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    unawaited(AppDB.instance.recordUsage('multiple_personas'));
    _loadActive();
  }

  Future<void> _loadActive() async {
    final prefs = PrefsCache.instance;
    final saved =
        prefs.getString(PrefsKeys.selectedPersona) ??
        prefs.getString('active_persona');
    if (saved == null) return;
    final normalized = WaifuProfiles.normalize(saved);
    if (!mounted) return;
    setState(() => _activeId = normalized);
  }

  Future<void> _activatePersona(_Persona p) async {
    setState(() {
      _activeId = p.id;
      _loading = true;
      _preview = '';
    });
    final prefs = PrefsCache.instance;
    await prefs.setString('active_persona', p.id);
    await prefs.setString('persona_name', p.name);
    await prefs.setString('persona_desc', p.description);
    // Persist the pick and re-skin the whole app (theme, avatar, chat header,
    // isolated history). Falls back to the headless path when this page is
    // shown without the provider tree (e.g. previews/tests).
    if (!mounted) return;
    try {
      await WaifuProfileApplier.apply(context, p.id);
    } catch (e, st) {
      AppLogger.warn('MultiplePersonas', 'apply failed: $e', e, st);
      try {
        await WaifuProfileApplier.applyHeadless(p.id);
      } catch (e, st) {
        AppLogger.warn('MultiplePersonas', 'headless apply failed: $e', e, st);
      }
    }
    try {
      final reply = await ApiService().sendConversation([
        {
          'role': 'user',
          'content':
              'You are Zero Two but in the "${p.name}" personality mode: ${p.description}. '
              'Say a quick greeting to your Darling in this persona. '
              'Keep it 1-2 sentences, use emojis, stay in character.',
        },
      ]);
      if (!mounted) return;
      setState(() => _preview = reply);
      safeUnawaited(
        () => AffectionService.instance.addPoints(2),
        context: 'multiple_personas_page.addPoints',
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _preview = p.sampleLine);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    final active = _personas(tokens).firstWhere(
      (p) => p.id == _activeId,
      orElse: () => _personas(tokens).first,
    );

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new,
            color: Colors.white.withValues(alpha: 0.7),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'PERSONAS',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            letterSpacing: 2,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Build a custom companion',
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () async {
              final navigator = Navigator.of(context);
              final id = await navigator.push<String>(
                MaterialPageRoute<String>(
                  builder: (_) => const CompanionBuilderPage(),
                ),
              );
              if (id != null && mounted) {
                await navigator.push(
                  MaterialPageRoute<void>(
                    builder: (_) => const CompanionProfilesPage(),
                  ),
                );
              }
            },
          ),
          IconButton(
            tooltip: 'Manage companion profiles',
            icon: const Icon(Icons.manage_accounts_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const CompanionProfilesPage(),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Active preview
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            margin: const EdgeInsets.fromLTRB(20, 8, 20, 4),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: active.color.withValues(alpha: 0.1),
              border: Border.all(color: active.color.withValues(alpha: 0.4)),
            ),
            child: Row(
              children: [
                Text(active.emoji, style: const TextStyle(fontSize: 28)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Active: ${active.name}',
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _loading
                            ? 'Switching persona~'
                            : (_preview.isNotEmpty
                                  ? _preview
                                  : active.sampleLine),
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.60),
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (_loading)
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white.withValues(alpha: 0.54),
                    ),
                  ),
              ],
            ),
          ),

          // Grid
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.4,
              ),
              itemCount: _personas(tokens).length,
              itemBuilder: (ctx, i) {
                final p = _personas(tokens)[i];
                final isActive = p.id == _activeId;
                return GestureDetector(
                  onTap: isActive ? null : () => _activatePersona(p),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: isActive
                          ? p.color.withValues(alpha: 0.18)
                          : p.color.withValues(alpha: 0.06),
                      border: Border.all(
                        color: isActive
                            ? p.color.withValues(alpha: 0.7)
                            : p.color.withValues(alpha: 0.2),
                        width: isActive ? 2 : 1,
                      ),
                      boxShadow: isActive
                          ? [
                              BoxShadow(
                                color: p.color.withValues(alpha: 0.2),
                                blurRadius: 12,
                              ),
                            ]
                          : [],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(p.emoji, style: const TextStyle(fontSize: 22)),
                            const Spacer(),
                            if (isActive)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(6),
                                  color: p.color.withValues(alpha: 0.2),
                                ),
                                child: Text(
                                  'ON',
                                  style: GoogleFonts.outfit(
                                    color: p.color,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          p.name,
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          p.description,
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.38),
                            fontSize: 10,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Text(
              'Tap a persona to switch character! Chat will reflect the new personality.',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.24),
                fontSize: 11,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
