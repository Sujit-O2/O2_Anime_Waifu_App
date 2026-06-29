import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/launcher_memory_service.dart';

/// CustomizableDock — Interactive dock at the bottom of launcher with editable shortcuts.
///
/// Features:
/// - Long press to enter edit mode
/// - Drag and drop reordering
/// - Add/remove apps
/// - Animated transitions
class CustomizableDock extends StatefulWidget {
  final VoidCallback? onVoiceActivate;
  final VoidCallback? onOpenChat;

  const CustomizableDock({
    super.key,
    this.onVoiceActivate,
    this.onOpenChat,
  });

  @override
  State<CustomizableDock> createState() => _CustomizableDockState();
}

class _CustomizableDockState extends State<CustomizableDock>
    with TickerProviderStateMixin {
  List<DockItem> _dockItems = [];
  bool _isEditing = false;
  int? _draggingIndex;
  
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _loadDockItems();
  }

  void _initAnimations() {
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _loadDockItems() async {
    final savedJson = await LauncherMemoryService.instance.getPreference('dock_items');
    if (savedJson != null && savedJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(savedJson) as List;
        final items = decoded.map((e) => DockItem.fromMap(Map<String, dynamic>.from(e))).toList();
        if (mounted) {
          setState(() {
            _dockItems = items;
          });
        }
        return;
      } catch (_) {
        // Fall through to defaults
      }
    }
    
    if (mounted) {
      setState(() {
        _dockItems = _getDefaultDockItems();
      });
    }
  }

  Future<void> _saveDockItems() async {
    final jsonList = _dockItems.map((e) => e.toMap()).toList();
    await LauncherMemoryService.instance.setPreference(
      'dock_items',
      jsonEncode(jsonList),
    );
  }

  List<DockItem> _getDefaultDockItems() {
    return [
      DockItem(
        id: 'camera',
        iconCodePoint: Icons.camera_alt_rounded.codePoint,
        label: 'Camera',
        color: const Color(0xFF06B6D4),
        packageName: 'com.android.camera',
      ),
      DockItem(
        id: 'chrome',
        iconCodePoint: Icons.language_rounded.codePoint,
        label: 'Browser',
        color: const Color(0xFFF59E0B),
        packageName: 'com.android.chrome',
      ),
      DockItem(
        id: 'mms',
        iconCodePoint: Icons.chat_bubble_rounded.codePoint,
        label: 'Messages',
        color: const Color(0xFF8B5CF6),
        packageName: 'com.android.mms',
      ),
      DockItem(
        id: 'settings',
        iconCodePoint: Icons.settings_rounded.codePoint,
        label: 'Settings',
        color: const Color(0xFFFF2D6F),
        packageName: 'com.android.settings',
      ),
    ];
  }

  void _toggleEditMode() {
    setState(() {
      _isEditing = !_isEditing;
    });
    HapticFeedback.mediumImpact();
    if (!_isEditing) {
      _saveDockItems();
    }
  }

  void _handleDragStart(int index) {
    if (!_isEditing) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _draggingIndex = index;
    });
  }

  void _handleDragEnd() {
    setState(() {
      _draggingIndex = null;
    });
  }

  void _addApp() {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'App picker coming soon!',
            style: GoogleFonts.outfit(color: Colors.white),
          ),
          backgroundColor: const Color(0xFF1A1025),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.04),
            Colors.white.withValues(alpha: 0.01),
          ],
        ),
        border: Border(
          top: BorderSide(
            color: Colors.white.withValues(alpha: 0.06),
            width: 0.5,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildDockBar(),
          if (_isEditing) ...[
            const SizedBox(height: 10),
            _buildEditModeOptions(),
          ],
        ],
      ),
    );
  }

  Widget _buildDockBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        ..._dockItems.asMap().entries.map((entry) {
          final index = entry.key;
          final item = entry.value;
          return _buildDockItem(item, index);
        }),
        // Add button
        if (_isEditing)
          GestureDetector(
            onTap: _addApp,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFF8B5CF6).withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Icon(
                Icons.add_rounded,
                color: Colors.white.withValues(alpha: 0.6),
                size: 24,
              ),
            ),
          ),
        // Edit toggle button
        GestureDetector(
          onTap: _toggleEditMode,
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: _isEditing
                  ? LinearGradient(
                      colors: [
                        const Color(0xFF8B5CF6).withValues(alpha: 0.3),
                        const Color(0xFFFF2D6F).withValues(alpha: 0.2),
                      ],
                    )
                  : null,
              color: _isEditing
                  ? null
                  : Colors.white.withValues(alpha: 0.08),
              shape: BoxShape.circle,
              border: Border.all(
                color: _isEditing
                    ? const Color(0xFF8B5CF6).withValues(alpha: 0.5)
                    : Colors.white.withValues(alpha: 0.15),
                width: 0.8,
              ),
            ),
            child: Icon(
              _isEditing ? Icons.check_rounded : Icons.edit_rounded,
              color: _isEditing
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.6),
              size: 20,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDockItem(DockItem item, int index) {
    return GestureDetector(
      onLongPress: () {
        if (!_isEditing) {
          _toggleEditMode();
        }
      },
      child: Draggable<int>(
        data: index,
        feedback: Material(
          color: Colors.transparent,
          child: _DockItemPreview(item: item),
        ),
        childWhenDragging: Opacity(
          opacity: 0.3,
          child: _DockItemPreview(item: item),
        ),
        onDragStarted: () => _handleDragStart(index),
        onDragEnd: (_) => _handleDragEnd(),
        child: _DockItemPreview(item: item),
      ),
    );
  }

  Widget _buildEditModeOptions() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF8B5CF6).withValues(alpha: 0.2),
          width: 0.5,
        ),
      ),
      child: Text(
        'Drag to reorder • Tap to edit',
        style: GoogleFonts.outfit(
          color: Colors.white.withValues(alpha: 0.4),
          fontSize: 10,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}

/// Preview widget for dock items
class _DockItemPreview extends StatelessWidget {
  final DockItem item;
  const _DockItemPreview({required this.item});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                item.color.withValues(alpha: 0.2),
                item.color.withValues(alpha: 0.1),
              ],
            ),
            shape: BoxShape.circle,
            border: Border.all(
              color: item.color.withValues(alpha: 0.3),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: item.color.withValues(alpha: 0.15),
                blurRadius: 12,
                spreadRadius: -2,
              ),
            ],
          ),
          child: Icon(
            IconData(item.iconCodePoint, fontFamily: 'MaterialIcons'),
            color: item.color,
            size: 22,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          item.label,
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.6),
            fontSize: 9,
            fontWeight: FontWeight.w500,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class DockItem {
  final String id;
  final int iconCodePoint;
  final String label;
  final Color color;
  final String? packageName;

  const DockItem({
    required this.id,
    required this.iconCodePoint,
    required this.label,
    required this.color,
    this.packageName,
  });

  IconData get icon => IconData(iconCodePoint, fontFamily: 'MaterialIcons');

  Map<String, dynamic> toMap() => {
        'id': id,
        'icon': iconCodePoint,
        'label': label,
        'color': color.value,
        'packageName': packageName,
      };

  factory DockItem.fromMap(Map<String, dynamic> m) => DockItem(
        id: m['id'] ?? '',
        iconCodePoint: m['icon'] ?? Icons.apps_rounded.codePoint,
        label: m['label'] ?? '',
        color: Color(m['color'] ?? Colors.white.value),
        packageName: m['packageName'],
      );
}