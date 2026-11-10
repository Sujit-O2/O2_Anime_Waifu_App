import 'package:flutter/material.dart';
import 'package:anime_waifu/core/accessibility/semantic_helpers.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/services/launcher/live_wallpaper_service.dart';

/// FEAT-OS-002 — Live Wallpaper settings page.
///
/// Lets the user check device support and set the system wallpaper to the
/// native waifu live wallpaper (companion image + floating hearts/sparkles,
/// tap for a burst) via [LiveWallpaperService].
class LiveWallpaperPage extends StatefulWidget {
  const LiveWallpaperPage({super.key});

  @override
  State<LiveWallpaperPage> createState() => _LiveWallpaperPageState();
}

class _LiveWallpaperPageState extends State<LiveWallpaperPage> {
  bool _supported = false;
  bool _checking = true;
  bool _enabling = false;
  bool _enabled = false;

  @override
  void initState() {
    super.initState();
    _checkSupport();
  }

  Future<void> _checkSupport() async {
    final supported = await LiveWallpaperService.instance.isWallpaperSupported();
    if (!mounted) return;
    setState(() {
      _supported = supported;
      _checking = false;
    });
  }

  Future<void> _enable() async {
    setState(() => _enabling = true);
    final ok = await LiveWallpaperService.instance.setWallpaperToWaifu();
    if (!mounted) return;
    setState(() {
      _enabling = false;
      _enabled = ok;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Live wallpaper set — tap your home screen for a burst!'
              : 'Could not set the live wallpaper. Your device may not support it.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  semanticIconButton(
                    label: 'Back',
                    icon: Icon(
                      Icons.arrow_back_ios_new,
                      color: tokens.onSurface,
                      size: 20,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.wallpaper, color: theme.colorScheme.primary, size: 24),
                  const SizedBox(width: 8),
                  Text(
                    'Live Wallpaper',
                    style: GoogleFonts.outfit(
                      color: tokens.onSurface,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  if (_checking)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (!_supported)
                    const _InfoCard(
                      icon: Icons.warning_amber_rounded,
                      title: 'Not supported',
                      body:
                          'This device does not report live wallpaper support. '
                          'The toggle is unavailable here.',
                    )
                  else ...[
                    const _InfoCard(
                      icon: Icons.favorite,
                      title: 'Zero Two Live Wallpaper',
                      body:
                          'Your companion image with floating hearts and sparkles. '
                          'Tap the home screen to trigger a burst.',
                    ),
                    const SizedBox(height: 16),
                    SwitchListTile(
                      title: Text(
                        'Enable live wallpaper',
                        style: GoogleFonts.outfit(
                          color: tokens.onSurface,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        _enabled
                            ? 'Active — tap the home screen for a burst'
                            : 'Set as the current system wallpaper',
                        style: GoogleFonts.outfit(
                          color: tokens.textMuted,
                          fontSize: 13,
                        ),
                      ),
                      value: _enabled,
                      onChanged: _enabling
                          ? null
                          : (value) {
                              if (value) _enable();
                            },
                    ),
                    if (_enabling)
                      const Padding(
                        padding: EdgeInsets.all(12),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _InfoCard({required this.icon, required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: tokens.panelElevated,
        border: Border.all(color: tokens.outline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: theme.colorScheme.primary, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.outfit(
                    color: tokens.onSurface,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: GoogleFonts.outfit(
                    color: tokens.textMuted,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}