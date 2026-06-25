import 'package:device_apps/device_apps.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class LauncherSearchBar extends StatefulWidget {
  final VoidCallback? onOpenChat;
  final Function(String)? onCommand;

  const LauncherSearchBar({
    super.key,
    this.onOpenChat,
    this.onCommand,
  });

  @override
  State<LauncherSearchBar> createState() => _LauncherSearchBarState();
}

class _LauncherSearchBarState extends State<LauncherSearchBar> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  List<_SearchResult> _results = [];
  bool _showResults = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _controller.text.trim().toLowerCase();
    if (query.length < 2) {
      setState(() {
        _results = [];
        _showResults = false;
      });
      return;
    }
    _searchApps(query);
  }

  Future<void> _searchApps(String query) async {
    try {
      final apps = await DeviceApps.getInstalledApplications(
        includeAppIcons: true,
        onlyAppsWithLaunchIntent: true,
      );

      final matches = apps
          .where((a) =>
              a.appName.toLowerCase().contains(query) ||
              a.packageName.toLowerCase().contains(query))
          .take(6)
          .map((a) => _SearchResult(
                name: a.appName,
                packageName: a.packageName,
                icon: a is ApplicationWithIcon ? a.icon : null,
              ))
          .toList();

      if (mounted) {
        setState(() {
          _results = matches;
          _showResults = matches.isNotEmpty || query.length >= 2;
        });
      }
    } catch (_) {}
  }

  Future<void> _launchApp(String packageName) async {
    try {
      await DeviceApps.openApp(packageName);
      _controller.clear();
      _focusNode.unfocus();
      setState(() {
        _results = [];
        _showResults = false;
      });
    } catch (_) {}
  }

  void _handleSubmit(String text) {
    if (text.trim().isEmpty) return;
    if (_results.isNotEmpty) {
      _launchApp(_results.first.packageName);
    } else {
      widget.onCommand?.call(text);
      widget.onOpenChat?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Search input
          Container(
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              color: Colors.white.withValues(alpha: 0.05),
              border: Border.all(
                color: _focusNode.hasFocus
                    ? const Color(0xFFFF0057).withValues(alpha: 0.3)
                    : Colors.white.withValues(alpha: 0.08),
              ),
            ),
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              onSubmitted: _handleSubmit,
              onChanged: (_) => setState(() {}),
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 14,
              ),
              decoration: InputDecoration(
                hintText: 'Ask Zero anything...',
                hintStyle: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.35),
                  fontSize: 14,
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: _focusNode.hasFocus
                      ? const Color(0xFFFF0057).withValues(alpha: 0.7)
                      : Colors.white.withValues(alpha: 0.35),
                  size: 20,
                ),
                suffixIcon: _controller.text.isNotEmpty
                    ? GestureDetector(
                        onTap: () {
                          _controller.clear();
                          setState(() {
                            _results = [];
                            _showResults = false;
                          });
                        },
                        child: Icon(
                          Icons.close_rounded,
                          color: Colors.white.withValues(alpha: 0.35),
                          size: 18,
                        ),
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
          ),

          // Search results dropdown
          if (_showResults && _results.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: const Color(0xFF120020).withValues(alpha: 0.95),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.4),
                    blurRadius: 20,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: _results.map((r) {
                  return GestureDetector(
                    onTap: () => _launchApp(r.packageName),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      child: Row(
                        children: [
                          if (r.icon != null)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.memory(
                                r.icon!,
                                width: 28,
                                height: 28,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Icon(
                                  Icons.apps_rounded,
                                  color: Colors.white.withValues(alpha: 0.4),
                                  size: 20,
                                ),
                              ),
                            )
                          else
                            Icon(
                              Icons.apps_rounded,
                              color: Colors.white.withValues(alpha: 0.4),
                              size: 20,
                            ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              r.name,
                              style: GoogleFonts.outfit(
                                fontSize: 14,
                                color: Colors.white.withValues(alpha: 0.8),
                              ),
                            ),
                          ),
                          Icon(
                            Icons.open_in_new_rounded,
                            color: Colors.white.withValues(alpha: 0.25),
                            size: 14,
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}

class _SearchResult {
  final String name;
  final String packageName;
  final Uint8List? icon;

  const _SearchResult({
    required this.name,
    required this.packageName,
    this.icon,
  });
}
