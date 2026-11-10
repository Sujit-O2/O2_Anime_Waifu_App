import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// FEAT-GAME-007 — Waifu Passport & Social Share Card.
///
/// Renders a shareable passport card: waifu avatar, friendship level
/// (AffectionService), favorite anime (prefs, editable) and streak.
/// Exported as PNG via RepaintBoundary and shared with share_plus.
class WaifuPassportPage extends StatefulWidget {
  const WaifuPassportPage({super.key});
  @override
  State<WaifuPassportPage> createState() => _WaifuPassportPageState();
}

class _WaifuPassportPageState extends State<WaifuPassportPage> {
  final _repaintKey = GlobalKey();
  late final TextEditingController _favCtrl;

  static const _favKey = 'passport_favorite_anime';

  @override
  void initState() {
    super.initState();
    String fav = '';
    try {
      fav = PrefsCache.instance.getString(_favKey) ?? '';
    } catch (e) {
      if (kDebugMode) AppLogger.debug('WaifuPassport', 'prefs read failed: $e');
    }
    _favCtrl = TextEditingController(text: fav);
  }

  @override
  void dispose() {
    _favCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveAndShare() async {
    final fav = _favCtrl.text.trim();
    try {
      await PrefsCache.instance.setString(_favKey, fav);
    } catch (e) {
      if (kDebugMode) AppLogger.debug('WaifuPassport', 'prefs write failed: $e');
    }
    final boundary = _repaintKey.currentContext?.findRenderObject()
        as RenderRepaintBoundary?;
    if (boundary == null) return;
    try {
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final Uint8List png = byteData.buffer.asUint8List();
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/waifu_passport.png');
      await file.writeAsBytes(png);
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'My Waifu Passport 🌸 — Shared from Anime Waifu',
      );
    } catch (e) {
      if (kDebugMode) AppLogger.debug('WaifuPassport', 'share failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not export passport image')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final waifu = WaifuProfiles.current;
    final aff = AffectionService.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('Waifu Passport')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RepaintBoundary(
              key: _repaintKey,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: LinearGradient(
                    colors: [
                      waifu.accentColor,
                      waifu.accentColor.withValues(alpha: 0.6),
                    ],
                  ),
                ),
                child: Column(
                  children: [
                    ClipOval(child: Image.asset(waifu.avatar, width: 96, height: 96, fit: BoxFit.cover)),
                    const SizedBox(height: 12),
                    Text(
                      waifu.name,
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Friendship Lv.${aff.level} · ${aff.points} pts',
                      style: GoogleFonts.outfit(color: Colors.white, fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '🔥 ${aff.streakDays}-day streak',
                      style: GoogleFonts.outfit(color: Colors.white, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _favCtrl.text.trim().isEmpty
                          ? 'Favorite anime: —'
                          : 'Favorite anime: ${_favCtrl.text.trim()}',
                      style: GoogleFonts.outfit(color: Colors.white, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _favCtrl,
              decoration: const InputDecoration(
                labelText: 'Favorite anime',
                hintText: 'e.g. Darling in the Franxx',
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _saveAndShare,
              icon: const Icon(Icons.share),
              label: const Text('Share Passport'),
            ),
          ],
        ),
      ),
    );
  }
}
