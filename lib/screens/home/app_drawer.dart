import 'dart:typed_data';

import 'package:device_apps/device_apps.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class AppDrawer extends StatefulWidget {
  final VoidCallback? onClose;
  const AppDrawer({super.key, this.onClose});

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer> {
  List<_AppEntry> _apps = [];
  List<_AppEntry> _filtered = [];
  bool _isLoading = true;
  final _searchController = TextEditingController();
  String _selectedCategory = 'All';

  static const _categories = ['All', 'Social', 'Games', 'Tools', 'Media'];

  @override
  void initState() {
    super.initState();
    _loadApps();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadApps() async {
    try {
      final apps = await DeviceApps.getInstalledApplications(
        includeAppIcons: true,
        onlyAppsWithLaunchIntent: true,
      );
      apps.sort((a, b) => a.appName.compareTo(b.appName));

      if (mounted) {
        setState(() {
          _apps = apps.map((a) => _AppEntry(
            name: a.appName,
            packageName: a.packageName,
            icon: a is ApplicationWithIcon ? a.icon : null,
            category: _categorize(a.packageName),
          )).toList();
          _filtered = _apps;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _categorize(String pkg) {
    final social = ['whatsapp', 'instagram', 'twitter', 'facebook', 'telegram', 'discord', 'reddit', 'snapchat'];
    final games = ['game', 'puzzle', 'chess', 'wordle', 'minecraft', 'pubg', 'cod'];
    final media = ['spotify', 'youtube', 'netflix', 'music', 'video', 'camera', 'gallery', 'photos'];
    final tools = ['chrome', 'firefox', 'browser', 'calculator', 'calendar', 'drive', 'maps', 'gmail'];

    final lower = pkg.toLowerCase();
    if (social.any((s) => lower.contains(s))) return 'Social';
    if (games.any((g) => lower.contains(g))) return 'Games';
    if (media.any((m) => lower.contains(m))) return 'Media';
    if (tools.any((t) => lower.contains(t))) return 'Tools';
    return 'Other';
  }

  void _filterApps() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filtered = _apps.where((a) {
        final matchesSearch = query.isEmpty ||
            a.name.toLowerCase().contains(query) ||
            a.packageName.toLowerCase().contains(query);
        final matchesCategory = _selectedCategory == 'All' ||
            a.category == _selectedCategory;
        return matchesSearch && matchesCategory;
      }).toList();
    });
  }

  Future<void> _launchApp(String packageName) async {
    try {
      await DeviceApps.openApp(packageName);
      widget.onClose?.call();
    } catch (_) {}
  }

  void _showAppContextMenu(_AppEntry app, Offset position) {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF120020),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                color: Colors.white.withValues(alpha: 0.2),
              ),
            ),

            // App header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  if (app.icon != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(
                        app.icon!,
                        width: 40,
                        height: 40,
                        fit: BoxFit.cover,
                      ),
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          app.name,
                          style: GoogleFonts.outfit(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          app.packageName,
                          style: GoogleFonts.outfit(
                            fontSize: 11,
                            color: Colors.white.withValues(alpha: 0.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const Divider(color: Colors.white10, height: 1),

            // Actions
            _ContextAction(
              icon: Icons.open_in_new_rounded,
              label: 'Open',
              onTap: () {
                Navigator.pop(context);
                _launchApp(app.packageName);
              },
            ),
            _ContextAction(
              icon: Icons.info_outline_rounded,
              label: 'App Info',
              onTap: () {
                Navigator.pop(context);
                DeviceApps.openAppSettings(app.packageName);
              },
            ),
            _ContextAction(
              icon: Icons.delete_outline_rounded,
              label: 'Uninstall',
              isDestructive: true,
              onTap: () {
                Navigator.pop(context);
                DeviceApps.uninstallApp(app.packageName);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF05000A),
      body: SafeArea(
        child: Column(
          children: [
            // Header with search
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Column(
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => widget.onClose?.call(),
                        child: Icon(
                          Icons.arrow_back_rounded,
                          color: Colors.white.withValues(alpha: 0.6),
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          height: 44,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(22),
                            color: Colors.white.withValues(alpha: 0.06),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.08),
                            ),
                          ),
                          child: TextField(
                            controller: _searchController,
                            onChanged: (_) => _filterApps(),
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 14,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Search apps...',
                              hintStyle: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.3),
                                fontSize: 14,
                              ),
                              prefixIcon: Icon(
                                Icons.search_rounded,
                                color: Colors.white.withValues(alpha: 0.3),
                                size: 20,
                              ),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Category tabs
                  SizedBox(
                    height: 32,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _categories.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        final cat = _categories[i];
                        final selected = cat == _selectedCategory;
                        return GestureDetector(
                          onTap: () {
                            HapticFeedback.lightImpact();
                            setState(() => _selectedCategory = cat);
                            _filterApps();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              color: selected
                                  ? const Color(0xFFFF0057).withValues(alpha: 0.2)
                                  : Colors.white.withValues(alpha: 0.05),
                              border: Border.all(
                                color: selected
                                    ? const Color(0xFFFF0057).withValues(alpha: 0.3)
                                    : Colors.white.withValues(alpha: 0.06),
                              ),
                            ),
                            child: Center(
                              child: Text(
                                cat,
                                style: GoogleFonts.outfit(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: selected
                                      ? const Color(0xFFFF0057)
                                      : Colors.white.withValues(alpha: 0.5),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // App grid
            Expanded(
              child: _isLoading
                  ? Center(
                      child: CircularProgressIndicator(
                        color: const Color(0xFFFF0057).withValues(alpha: 0.6),
                        strokeWidth: 2,
                      ),
                    )
                  : _filtered.isEmpty
                      ? Center(
                          child: Text(
                            'No apps found',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.4),
                              fontSize: 14,
                            ),
                          ),
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            mainAxisSpacing: 16,
                            crossAxisSpacing: 12,
                            childAspectRatio: 0.8,
                          ),
                          itemCount: _filtered.length,
                          itemBuilder: (context, i) {
                            final app = _filtered[i];
                            return GestureDetector(
                              onTap: () => _launchApp(app.packageName),
                              onLongPressStart: (details) {
                                _showAppContextMenu(app, details.globalPosition);
                              },
                              child: _AppTile(app: app),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AppTile extends StatelessWidget {
  final _AppEntry app;
  const _AppTile({required this.app});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: Colors.white.withValues(alpha: 0.06),
          ),
          child: app.icon != null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.memory(
                    app.icon!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Icon(
                      Icons.apps_rounded,
                      color: Colors.white.withValues(alpha: 0.4),
                      size: 24,
                    ),
                  ),
                )
              : Icon(
                  Icons.apps_rounded,
                  color: Colors.white.withValues(alpha: 0.4),
                  size: 24,
                ),
        ),
        const SizedBox(height: 6),
        Text(
          app.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: GoogleFonts.outfit(
            fontSize: 10,
            color: Colors.white.withValues(alpha: 0.65),
          ),
        ),
      ],
    );
  }
}

class _ContextAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool isDestructive;

  const _ContextAction({
    required this.icon,
    required this.label,
    this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isDestructive
        ? const Color(0xFFFF4444)
        : Colors.white.withValues(alpha: 0.8);
    return ListTile(
      leading: Icon(icon, color: color, size: 22),
      title: Text(
        label,
        style: GoogleFonts.outfit(
          fontSize: 14,
          color: color,
        ),
      ),
      onTap: onTap,
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
    );
  }
}

class _AppEntry {
  final String name;
  final String packageName;
  final Uint8List? icon;
  final String category;

  const _AppEntry({
    required this.name,
    required this.packageName,
    this.icon,
    required this.category,
  });
}
