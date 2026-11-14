import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/launcher_memory_service.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/widgets/launcher/app_icon.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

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

  const CustomizableDock({super.key, this.onVoiceActivate, this.onOpenChat});

  @override
  State<CustomizableDock> createState() => _CustomizableDockState();
}

class _CustomizableDockState extends State<CustomizableDock>
    with TickerProviderStateMixin {
  List<DockItem> _dockItems = [];
  bool _isEditing = false;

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
    final savedJson = await LauncherMemoryService.instance.getPreference(
      'dock_items',
    );
    if (savedJson != null && savedJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(savedJson);
        if (decoded is List) {
          final items = decoded
              .whereType<Map<dynamic, dynamic>>()
              .map((e) => DockItem.fromMap(Map<String, dynamic>.from(e)))
              .toList();
          if (mounted) {
            setState(() {
              _dockItems = items;
            });
          }
          return;
        }
      } catch (e) {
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
      const DockItem(
        id: 'camera',
        iconName: 'camera_alt_rounded',
        label: 'Camera',
        color: LauncherColors.cyan,
        packageName: 'com.android.camera',
      ),
      const DockItem(
        id: 'chrome',
        iconName: 'language_rounded',
        label: 'Browser',
        color: LauncherColors.gold,
        packageName: 'com.android.chrome',
      ),
      const DockItem(
        id: 'mms',
        iconName: 'chat_bubble_rounded',
        label: 'Messages',
        color: LauncherColors.secondary,
        packageName: 'com.android.mms',
      ),
      const DockItem(
        id: 'settings',
        iconName: 'settings_rounded',
        label: 'Settings',
        color: LauncherColors.accent,
        packageName: 'com.android.settings',
      ),
    ];
  }

  void _toggleEditMode() {
    setState(() {
      _isEditing = !_isEditing;
    });
    HapticGate.run(HapticFeedback.mediumImpact);
    if (!_isEditing) {
      _saveDockItems();
    }
  }

  void _handleDragStart(int index) {
    if (!_isEditing) return;
    HapticGate.run(HapticFeedback.mediumImpact);
  }

  Future<void> _showAppPicker() async {
    HapticGate.run(HapticFeedback.lightImpact);
    final app = await showModalBottomSheet<InstalledApp>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const _AppPickerSheet(),
    );
    if (app == null) return;
    if (!mounted) return;
    setState(() {
      _dockItems.add(
        DockItem(
          id: app.packageName,
          iconName: 'android_rounded',
          label: app.name,
          color: LauncherColors.secondary,
          packageName: app.packageName,
        ),
      );
    });
    await _saveDockItems();
    HapticGate.run(HapticFeedback.mediumImpact);
  }

  void _removeItem(int index) {
    HapticGate.run(HapticFeedback.mediumImpact);
    setState(() => _dockItems.removeAt(index));
    _saveDockItems();
  }

  void _launch(DockItem item) {
    HapticGate.run(HapticFeedback.lightImpact);
    // In-app AI chat takes priority over the external SMS app when a chat
    // entry is tapped and the shell provided an onOpenChat callback.
    final wantsChat = item.id == 'mms' ||
        item.id == 'chat' ||
        item.id == 'ai_chat' ||
        item.id == 'chat_bubble_rounded';
    if (wantsChat && widget.onOpenChat != null) {
      widget.onOpenChat!();
      return;
    }
    final pkg = item.packageName;
    if (pkg == null || pkg.isEmpty) return;
    AndroidBridge.instance.openApp(pkg);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Floating frosted-glass dock pill.
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: LauncherColors.secondary.withValues(alpha: 0.18),
                  blurRadius: 30,
                  spreadRadius: -8,
                  offset: const Offset(0, 12),
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 22,
                  spreadRadius: -6,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withValues(alpha: 0.11),
                        Colors.white.withValues(alpha: 0.04),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: LauncherColors.secondary.withValues(alpha: 0.14),
                      width: 0.9,
                    ),
                  ),
                  child: _buildDockBar(),
                ),
              ),
            ),
          ),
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
            onTap: _showAppPicker,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                shape: BoxShape.circle,
                border: Border.all(
                  color: LauncherColors.secondary.withValues(alpha: 0.3),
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
                        LauncherColors.secondary.withValues(alpha: 0.3),
                        LauncherColors.accent.withValues(alpha: 0.2),
                      ],
                    )
                  : null,
              color: _isEditing ? null : Colors.white.withValues(alpha: 0.08),
              shape: BoxShape.circle,
              border: Border.all(
                color: _isEditing
                    ? LauncherColors.secondary.withValues(alpha: 0.5)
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
    final preview = _DockItemPreview(item: item);
    final childNode = GestureDetector(
      onTap: _isEditing ? null : () => _launch(item),
      onLongPress: () {
        if (!_isEditing) _toggleEditMode();
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Draggable<int>(
            data: index,
            feedback: Material(color: Colors.transparent, child: preview),
            childWhenDragging: Opacity(opacity: 0.3, child: preview),
            onDragStarted: () => _handleDragStart(index),
            onDragEnd: (_) {},
            child: preview,
          ),
          // Delete badge while editing.
          if (_isEditing)
            Positioned(
              top: -4,
              right: -2,
              child: GestureDetector(
                onTap: () => _removeItem(index),
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: LauncherColors.red,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: LauncherColors.darkSurface,
                      width: 1.5,
                    ),
                  ),
                  child: const Icon(Icons.close, color: Colors.white, size: 12),
                ),
              ),
            ),
        ],
      ),
    );

    return DragTarget<int>(
      onAcceptWithDetails: (details) {
        if (!_isEditing) return;
        final fromIndex = details.data;
        if (fromIndex != index) {
          setState(() {
            final movedItem = _dockItems.removeAt(fromIndex);
            _dockItems.insert(index, movedItem);
          });
        }
      },
      builder: (context, candidateData, rejectedData) {
        return childNode;
      },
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
          color: LauncherColors.secondary.withValues(alpha: 0.2),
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
    final pkg = item.packageName;
    final hasApp = pkg != null && pkg.isNotEmpty;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasApp)
          // Real launcher icon for a picked app.
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 10,
                  spreadRadius: -3,
                ),
              ],
            ),
            child: AppIcon(
              packageName: pkg,
              name: item.label,
              size: 48,
              borderRadius: 14,
            ),
          )
        else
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
            child: Icon(item.icon, color: item.color, size: 22),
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

/// Bottom sheet that lists installed apps (with search) and returns the one
/// the user taps, so it can be added to the dock.
class _AppPickerSheet extends StatefulWidget {
  const _AppPickerSheet();

  @override
  State<_AppPickerSheet> createState() => _AppPickerSheetState();
}

class _AppPickerSheetState extends State<_AppPickerSheet> {
  List<InstalledApp> _all = [];
  List<InstalledApp> _filtered = [];
  bool _loading = true;
  final TextEditingController _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final apps = await AndroidBridge.instance.getInstalledApps();
    apps.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    if (!mounted) return;
    setState(() {
      _all = apps;
      _filtered = apps;
      _loading = false;
    });
  }

  void _onSearch(String q) {
    final query = q.trim().toLowerCase();
    setState(() {
      _filtered = query.isEmpty
          ? _all
          : _all.where((a) => a.name.toLowerCase().contains(query)).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      decoration: BoxDecoration(
        color: LauncherColors.darkSurface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: LauncherColors.secondary.withValues(alpha: 0.25),
          width: 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(
                'Add an app',
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              if (!_loading)
                Text(
                  '${_filtered.length}',
                  style: GoogleFonts.orbitron(
                    color: Colors.white.withValues(alpha: 0.4),
                    fontSize: 11,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _search,
            onChanged: _onSearch,
            style: GoogleFonts.outfit(color: Colors.white, fontSize: 14),
            cursorColor: LauncherColors.secondary,
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Search apps…',
              hintStyle: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.3),
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                color: Colors.white.withValues(alpha: 0.4),
                size: 20,
              ),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.05),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: LauncherColors.secondary,
                    ),
                  )
                : ListView.builder(
                    itemCount: _filtered.length,
                    itemBuilder: (context, i) {
                      final app = _filtered[i];
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 4,
                        ),
                        leading: AppIcon(
                          packageName: app.packageName,
                          name: app.name,
                          size: 40,
                          borderRadius: 12,
                        ),
                        title: Text(
                          app.name,
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 14,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => Navigator.pop(context, app),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class DockItem {
  final String id;
  final String iconName;
  final String label;
  final Color color;
  final String? packageName;

  const DockItem({
    required this.id,
    required this.iconName,
    required this.label,
    required this.color,
    this.packageName,
  });

  static const Map<String, IconData> _iconMap = {
    'apps_rounded': Icons.apps_rounded,
    'home_rounded': Icons.home_rounded,
    'search_rounded': Icons.search_rounded,
    'settings_rounded': Icons.settings_rounded,
    'add_rounded': Icons.add_rounded,
    'close_rounded': Icons.close_rounded,
    'check_rounded': Icons.check_rounded,
    'edit_rounded': Icons.edit_rounded,
    'delete_rounded': Icons.delete_rounded,
    'share_rounded': Icons.share_rounded,
    'info_rounded': Icons.info_rounded,
    'warning_rounded': Icons.warning_rounded,
    'error_rounded': Icons.error_rounded,
    'favorite_rounded': Icons.favorite_rounded,
    'star_rounded': Icons.star_rounded,
    'bookmark_rounded': Icons.bookmark_rounded,
    'notifications_rounded': Icons.notifications_rounded,
    'lock_rounded': Icons.lock_rounded,
    'lock_open_rounded': Icons.lock_open_rounded,
    'visibility_rounded': Icons.visibility_rounded,
    'visibility_off_rounded': Icons.visibility_off_rounded,
    'refresh_rounded': Icons.refresh_rounded,
    'sync_rounded': Icons.sync_rounded,
    'download_rounded': Icons.download_rounded,
    'upload_rounded': Icons.upload_rounded,
    'cloud_rounded': Icons.cloud_rounded,
    'link_rounded': Icons.link_rounded,
    'content_copy_rounded': Icons.content_copy_rounded,
    'content_paste_rounded': Icons.content_paste_rounded,
    'undo_rounded': Icons.undo_rounded,
    'redo_rounded': Icons.redo_rounded,
    'menu_rounded': Icons.menu_rounded,
    'more_vert_rounded': Icons.more_vert_rounded,
    'arrow_back_rounded': Icons.arrow_back_rounded,
    'arrow_forward_rounded': Icons.arrow_forward_rounded,
    'expand_more_rounded': Icons.expand_more_rounded,
    'expand_less_rounded': Icons.expand_less_rounded,
    'filter_list_rounded': Icons.filter_list_rounded,
    'sort_rounded': Icons.sort_rounded,
    'chat_rounded': Icons.chat_rounded,
    'mail_rounded': Icons.mail_rounded,
    'phone_rounded': Icons.phone_rounded,
    'phone_android_rounded': Icons.phone_android_rounded,
    'contacts_rounded': Icons.contacts_rounded,
    'videocam_rounded': Icons.videocam_rounded,
    'mic_rounded': Icons.mic_rounded,
    'mic_off_rounded': Icons.mic_off_rounded,
    'volume_up_rounded': Icons.volume_up_rounded,
    'volume_off_rounded': Icons.volume_off_rounded,
    'send_rounded': Icons.send_rounded,
    'call_rounded': Icons.call_rounded,
    'sms_rounded': Icons.sms_rounded,
    'alternate_email_rounded': Icons.alternate_email_rounded,
    'camera_alt_rounded': Icons.camera_alt_rounded,
    'camera_rounded': Icons.camera_rounded,
    'photo_rounded': Icons.photo_rounded,
    'photo_library_rounded': Icons.photo_library_rounded,
    'image_rounded': Icons.image_rounded,
    'video_library_rounded': Icons.video_library_rounded,
    'movie_rounded': Icons.movie_rounded,
    'music_note_rounded': Icons.music_note_rounded,
    'library_music_rounded': Icons.library_music_rounded,
    'playlist_play_rounded': Icons.playlist_play_rounded,
    'queue_music_rounded': Icons.queue_music_rounded,
    'album_rounded': Icons.album_rounded,
    'audiotrack_rounded': Icons.audiotrack_rounded,
    'play_circle_rounded': Icons.play_circle_rounded,
    'pause_circle_rounded': Icons.pause_circle_rounded,
    'skip_next_rounded': Icons.skip_next_rounded,
    'skip_previous_rounded': Icons.skip_previous_rounded,
    'stop_circle_rounded': Icons.stop_circle_rounded,
    'fast_forward_rounded': Icons.fast_forward_rounded,
    'fast_rewind_rounded': Icons.fast_rewind_rounded,
    'repeat_rounded': Icons.repeat_rounded,
    'shuffle_rounded': Icons.shuffle_rounded,
    'equalizer_rounded': Icons.equalizer_rounded,
    'tune_rounded': Icons.tune_rounded,
    'cast_rounded': Icons.cast_rounded,
    'airplay_rounded': Icons.airplay_rounded,
    'live_tv_rounded': Icons.live_tv_rounded,
    'tv_rounded': Icons.tv_rounded,
    'theaters_rounded': Icons.theaters_rounded,
    'slideshow_rounded': Icons.slideshow_rounded,
    'video_file_rounded': Icons.video_file_rounded,
    'audio_file_rounded': Icons.audio_file_rounded,
    'store_rounded': Icons.store_rounded,
    'shopping_cart_rounded': Icons.shopping_cart_rounded,
    'games_rounded': Icons.games_rounded,
    'videogame_asset_rounded': Icons.videogame_asset_rounded,
    'sports_esports_rounded': Icons.sports_esports_rounded,
    'computer_rounded': Icons.computer_rounded,
    'laptop_rounded': Icons.laptop_rounded,
    'tablet_rounded': Icons.tablet_rounded,
    'smartphone_rounded': Icons.smartphone_rounded,
    'watch_rounded': Icons.watch_rounded,
    'desktop_windows_rounded': Icons.desktop_windows_rounded,
    'language_rounded': Icons.language_rounded,
    'public_rounded': Icons.public_rounded,
    'wifi_rounded': Icons.wifi_rounded,
    'wifi_off_rounded': Icons.wifi_off_rounded,
    'bluetooth_rounded': Icons.bluetooth_rounded,
    'nfc_rounded': Icons.nfc_rounded,
    'signal_cellular_alt_rounded': Icons.signal_cellular_alt_rounded,
    'battery_full_rounded': Icons.battery_full_rounded,
    'battery_alert_rounded': Icons.battery_alert_rounded,
    'power_settings_new_rounded': Icons.power_settings_new_rounded,
    'flash_on_rounded': Icons.flash_on_rounded,
    'flash_off_rounded': Icons.flash_off_rounded,
    'screenshot_rounded': Icons.screenshot_rounded,
    'camera_front_rounded': Icons.camera_front_rounded,
    'camera_rear_rounded': Icons.camera_rear_rounded,
    'qr_code_rounded': Icons.qr_code_rounded,
    'qr_code_scanner_rounded': Icons.qr_code_scanner_rounded,
    'map_rounded': Icons.map_rounded,
    'location_on_rounded': Icons.location_on_rounded,
    'location_off_rounded': Icons.location_off_rounded,
    'near_me_rounded': Icons.near_me_rounded,
    'directions_rounded': Icons.directions_rounded,
    'directions_car_rounded': Icons.directions_car_rounded,
    'directions_bus_rounded': Icons.directions_bus_rounded,
    'directions_walk_rounded': Icons.directions_walk_rounded,
    'directions_bike_rounded': Icons.directions_bike_rounded,
    'directions_run_rounded': Icons.directions_run_rounded,
    'local_taxi_rounded': Icons.local_taxi_rounded,
    'flight_rounded': Icons.flight_rounded,
    'flight_takeoff_rounded': Icons.flight_takeoff_rounded,
    'flight_land_rounded': Icons.flight_land_rounded,
    'train_rounded': Icons.train_rounded,
    'tram_rounded': Icons.tram_rounded,
    'local_shipping_rounded': Icons.local_shipping_rounded,
    'hotel_rounded': Icons.hotel_rounded,
    'local_parking_rounded': Icons.local_parking_rounded,
    'traffic_rounded': Icons.traffic_rounded,
    'access_time_rounded': Icons.access_time_rounded,
    'timer_rounded': Icons.timer_rounded,
    'timer_off_rounded': Icons.timer_off_rounded,
    'alarm_rounded': Icons.alarm_rounded,
    'alarm_add_rounded': Icons.alarm_add_rounded,
    'alarm_off_rounded': Icons.alarm_off_rounded,
    'alarm_on_rounded': Icons.alarm_on_rounded,
    'av_timer_rounded': Icons.av_timer_rounded,
    'watch_later_rounded': Icons.watch_later_rounded,
    'event_rounded': Icons.event_rounded,
    'event_available_rounded': Icons.event_available_rounded,
    'event_busy_rounded': Icons.event_busy_rounded,
    'event_note_rounded': Icons.event_note_rounded,
    'schedule_rounded': Icons.schedule_rounded,
    'today_rounded': Icons.today_rounded,
    'date_range_rounded': Icons.date_range_rounded,
    'calendar_today_rounded': Icons.calendar_today_rounded,
    'calendar_month_rounded': Icons.calendar_month_rounded,
    'calendar_view_day_rounded': Icons.calendar_view_day_rounded,
    'calendar_view_week_rounded': Icons.calendar_view_week_rounded,
    'calendar_view_month_rounded': Icons.calendar_view_month_rounded,
    'schedule_send_rounded': Icons.schedule_send_rounded,
    'hourglass_empty_rounded': Icons.hourglass_empty_rounded,
    'hourglass_top_rounded': Icons.hourglass_top_rounded,
    'hourglass_bottom_rounded': Icons.hourglass_bottom_rounded,
    'hourglass_disabled_rounded': Icons.hourglass_disabled_rounded,
    'nightlight_rounded': Icons.nightlight_rounded,
    'nights_stay_rounded': Icons.nights_stay_rounded,
    'wb_sunny_rounded': Icons.wb_sunny_rounded,
    'wb_cloudy_rounded': Icons.wb_cloudy_rounded,
    'water_drop_rounded': Icons.water_drop_rounded,
    'air_rounded': Icons.air_rounded,
    'ac_unit_rounded': Icons.ac_unit_rounded,
    'thunderstorm_rounded': Icons.thunderstorm_rounded,
    'dark_mode_rounded': Icons.dark_mode_rounded,
    'light_mode_rounded': Icons.light_mode_rounded,
    'brightness_6_rounded': Icons.brightness_6_rounded,
    'brightness_7_rounded': Icons.brightness_7_rounded,
    'brightness_auto_rounded': Icons.brightness_auto_rounded,
    'brightness_high_rounded': Icons.brightness_high_rounded,
    'brightness_low_rounded': Icons.brightness_low_rounded,
    'brightness_medium_rounded': Icons.brightness_medium_rounded,
    'landscape_rounded': Icons.landscape_rounded,
    'forest_rounded': Icons.forest_rounded,
    'park_rounded': Icons.park_rounded,
    'beach_access_rounded': Icons.beach_access_rounded,
    'eco_rounded': Icons.eco_rounded,
    'recycling_rounded': Icons.recycling_rounded,
    'nature_rounded': Icons.nature_rounded,
    'nature_people_rounded': Icons.nature_people_rounded,
    'terrain_rounded': Icons.terrain_rounded,
    'grass_rounded': Icons.grass_rounded,
    'pets_rounded': Icons.pets_rounded,
    'water_rounded': Icons.water_rounded,
    'person_rounded': Icons.person_rounded,
    'people_rounded': Icons.people_rounded,
    'group_rounded': Icons.group_rounded,
    'family_restroom_rounded': Icons.family_restroom_rounded,
    'wc_rounded': Icons.wc_rounded,
    'face_rounded': Icons.face_rounded,
    'child_care_rounded': Icons.child_care_rounded,
    'elderly_rounded': Icons.elderly_rounded,
    'accessible_rounded': Icons.accessible_rounded,
    'engineering_rounded': Icons.engineering_rounded,
    'school_rounded': Icons.school_rounded,
    'psychology_rounded': Icons.psychology_rounded,
    'emoji_events_rounded': Icons.emoji_events_rounded,
    'military_tech_rounded': Icons.military_tech_rounded,
    'workspace_premium_rounded': Icons.workspace_premium_rounded,
    'credit_card_rounded': Icons.credit_card_rounded,
    'account_balance_rounded': Icons.account_balance_rounded,
    'account_balance_wallet_rounded': Icons.account_balance_wallet_rounded,
    'attach_money_rounded': Icons.attach_money_rounded,
    'receipt_long_rounded': Icons.receipt_long_rounded,
    'savings_rounded': Icons.savings_rounded,
    'paid_rounded': Icons.paid_rounded,
    'monetization_on_rounded': Icons.monetization_on_rounded,
    'local_offer_rounded': Icons.local_offer_rounded,
    'inventory_rounded': Icons.inventory_rounded,
    'local_mall_rounded': Icons.local_mall_rounded,
    'restaurant_rounded': Icons.restaurant_rounded,
    'restaurant_menu_rounded': Icons.restaurant_menu_rounded,
    'local_cafe_rounded': Icons.local_cafe_rounded,
    'local_bar_rounded': Icons.local_bar_rounded,
    'local_dining_rounded': Icons.local_dining_rounded,
    'bakery_dining_rounded': Icons.bakery_dining_rounded,
    'lunch_dining_rounded': Icons.lunch_dining_rounded,
    'dinner_dining_rounded': Icons.dinner_dining_rounded,
    'breakfast_dining_rounded': Icons.breakfast_dining_rounded,
    'takeout_dining_rounded': Icons.takeout_dining_rounded,
    'icecream_rounded': Icons.icecream_rounded,
    'cake_rounded': Icons.cake_rounded,
    'cookie_rounded': Icons.cookie_rounded,
    'coffee_rounded': Icons.coffee_rounded,
    'local_drink_rounded': Icons.local_drink_rounded,
    'liquor_rounded': Icons.liquor_rounded,
    'wine_bar_rounded': Icons.wine_bar_rounded,
    'set_meal_rounded': Icons.set_meal_rounded,
    'local_grocery_store_rounded': Icons.local_grocery_store_rounded,
    'egg_rounded': Icons.egg_rounded,
    'rice_bowl_rounded': Icons.rice_bowl_rounded,
    'local_pizza_rounded': Icons.local_pizza_rounded,
    'blender_rounded': Icons.blender_rounded,
    'microwave_rounded': Icons.microwave_rounded,
    'coffee_maker_rounded': Icons.coffee_maker_rounded,
    'sports_rounded': Icons.sports_rounded,
    'fitness_center_rounded': Icons.fitness_center_rounded,
    'sports_football_rounded': Icons.sports_football_rounded,
    'sports_basketball_rounded': Icons.sports_basketball_rounded,
    'sports_soccer_rounded': Icons.sports_soccer_rounded,
    'sports_tennis_rounded': Icons.sports_tennis_rounded,
    'sports_golf_rounded': Icons.sports_golf_rounded,
    'sports_mma_rounded': Icons.sports_mma_rounded,
    'sports_cricket_rounded': Icons.sports_cricket_rounded,
    'sports_baseball_rounded': Icons.sports_baseball_rounded,
    'sports_volleyball_rounded': Icons.sports_volleyball_rounded,
    'sports_hockey_rounded': Icons.sports_hockey_rounded,
    'pool_rounded': Icons.pool_rounded,
    'sports_motorsports_rounded': Icons.sports_motorsports_rounded,
    'science_rounded': Icons.science_rounded,
    'biotech_rounded': Icons.biotech_rounded,
    'precision_manufacturing_rounded': Icons.precision_manufacturing_rounded,
    'architecture_rounded': Icons.architecture_rounded,
    'design_services_rounded': Icons.design_services_rounded,
    'dns_rounded': Icons.dns_rounded,
    'memory_rounded': Icons.memory_rounded,
    'developer_mode_rounded': Icons.developer_mode_rounded,
    'code_rounded': Icons.code_rounded,
    'terminal_rounded': Icons.terminal_rounded,
    'data_usage_rounded': Icons.data_usage_rounded,
    'storage_rounded': Icons.storage_rounded,
    'cloud_upload_rounded': Icons.cloud_upload_rounded,
    'cloud_download_rounded': Icons.cloud_download_rounded,
    'brush_rounded': Icons.brush_rounded,
    'palette_rounded': Icons.palette_rounded,
    'color_lens_rounded': Icons.color_lens_rounded,
    'format_paint_rounded': Icons.format_paint_rounded,
    'create_rounded': Icons.create_rounded,
    'draw_rounded': Icons.draw_rounded,
    'auto_awesome_rounded': Icons.auto_awesome_rounded,
    'animation_rounded': Icons.animation_rounded,
    'medical_services_rounded': Icons.medical_services_rounded,
    'local_hospital_rounded': Icons.local_hospital_rounded,
    'local_pharmacy_rounded': Icons.local_pharmacy_rounded,
    'emergency_rounded': Icons.emergency_rounded,
    'healing_rounded': Icons.healing_rounded,
    'health_and_safety_rounded': Icons.health_and_safety_rounded,
    'spa_rounded': Icons.spa_rounded,
    'psychology_alt_rounded': Icons.psychology_alt_rounded,
    'monitor_heart_rounded': Icons.monitor_heart_rounded,
    'vaccines_rounded': Icons.vaccines_rounded,
    'medication_rounded': Icons.medication_rounded,
    'kitchen_rounded': Icons.kitchen_rounded,
    'bed_rounded': Icons.bed_rounded,
    'king_bed_rounded': Icons.king_bed_rounded,
    'single_bed_rounded': Icons.single_bed_rounded,
    'chair_rounded': Icons.chair_rounded,
    'bathtub_rounded': Icons.bathtub_rounded,
    'shower_rounded': Icons.shower_rounded,
    'dry_cleaning_rounded': Icons.dry_cleaning_rounded,
    'iron_rounded': Icons.iron_rounded,
    'local_laundry_service_rounded': Icons.local_laundry_service_rounded,
    'cleaning_services_rounded': Icons.cleaning_services_rounded,
    'home_repair_service_rounded': Icons.home_repair_service_rounded,
    'plumbing_rounded': Icons.plumbing_rounded,
    'electrical_services_rounded': Icons.electrical_services_rounded,
    'garage_rounded': Icons.garage_rounded,
    'roofing_rounded': Icons.roofing_rounded,
    'construction_rounded': Icons.construction_rounded,
    'apartment_rounded': Icons.apartment_rounded,
    'house_rounded': Icons.house_rounded,
    'cottage_rounded': Icons.cottage_rounded,
    'domain_rounded': Icons.domain_rounded,
    'location_city_rounded': Icons.location_city_rounded,
    'business_rounded': Icons.business_rounded,
    'meeting_room_rounded': Icons.meeting_room_rounded,
    'fingerprint_rounded': Icons.fingerprint_rounded,
    'shield_rounded': Icons.shield_rounded,
    'verified_user_rounded': Icons.verified_user_rounded,
    'admin_panel_settings_rounded': Icons.admin_panel_settings_rounded,
    'vpn_key_rounded': Icons.vpn_key_rounded,
    'wifi_tethering_rounded': Icons.wifi_tethering_rounded,
    'airplanemode_active_rounded': Icons.airplanemode_active_rounded,
    'airplanemode_inactive_rounded': Icons.airplanemode_inactive_rounded,
    'do_not_disturb_on_rounded': Icons.do_not_disturb_on_rounded,
    'screen_rotation_rounded': Icons.screen_rotation_rounded,
    'settings_brightness_rounded': Icons.settings_brightness_rounded,
    'settings_input_antenna_rounded': Icons.settings_input_antenna_rounded,
    'settings_remote_rounded': Icons.settings_remote_rounded,
    'restart_alt_rounded': Icons.restart_alt_rounded,
    'system_update_rounded': Icons.system_update_rounded,
    'build_rounded': Icons.build_rounded,
    'handyman_rounded': Icons.handyman_rounded,
    'auto_fix_high_rounded': Icons.auto_fix_high_rounded,
    'bug_report_rounded': Icons.bug_report_rounded,
    'menu_book_rounded': Icons.menu_book_rounded,
    'auto_stories_rounded': Icons.auto_stories_rounded,
    'library_books_rounded': Icons.library_books_rounded,
    'calculate_rounded': Icons.calculate_rounded,
    'history_edu_rounded': Icons.history_edu_rounded,
    'translate_rounded': Icons.translate_rounded,
    'record_voice_over_rounded': Icons.record_voice_over_rounded,
    'thumb_up_rounded': Icons.thumb_up_rounded,
    'thumb_down_rounded': Icons.thumb_down_rounded,
    'tag_rounded': Icons.tag_rounded,
    'push_pin_rounded': Icons.push_pin_rounded,
    'flag_rounded': Icons.flag_rounded,
    'report_rounded': Icons.report_rounded,
    'block_rounded': Icons.block_rounded,
    'gavel_rounded': Icons.gavel_rounded,
    'policy_rounded': Icons.policy_rounded,
    'bolt_rounded': Icons.bolt_rounded,
    'celebration_rounded': Icons.celebration_rounded,
    'extension_rounded': Icons.extension_rounded,
    'widgets_rounded': Icons.widgets_rounded,
    'category_rounded': Icons.category_rounded,
    'dashboard_rounded': Icons.dashboard_rounded,
    'analytics_rounded': Icons.analytics_rounded,
    'bar_chart_rounded': Icons.bar_chart_rounded,
    'pie_chart_rounded': Icons.pie_chart_rounded,
    'trending_up_rounded': Icons.trending_up_rounded,
    'trending_down_rounded': Icons.trending_down_rounded,
    'show_chart_rounded': Icons.show_chart_rounded,
    'insert_chart_rounded': Icons.insert_chart_rounded,
    'assessment_rounded': Icons.assessment_rounded,
    'leaderboard_rounded': Icons.leaderboard_rounded,
    'task_rounded': Icons.task_rounded,
    'checklist_rounded': Icons.checklist_rounded,
    'note_rounded': Icons.note_rounded,
    'sticky_note_2_rounded': Icons.sticky_note_2_rounded,
    'description_rounded': Icons.description_rounded,
    'folder_rounded': Icons.folder_rounded,
    'folder_open_rounded': Icons.folder_open_rounded,
    'drive_file_move_rounded': Icons.drive_file_move_rounded,
    'table_chart_rounded': Icons.table_chart_rounded,
    'collections_rounded': Icons.collections_rounded,
    'web_rounded': Icons.web_rounded,
    'g_mobiledata_rounded': Icons.g_mobiledata_rounded,
    'smart_toy_rounded': Icons.smart_toy_rounded,
    'android_rounded': Icons.android_rounded,
    'apple_rounded': Icons.apple_rounded,
    'satellite_rounded': Icons.satellite_rounded,
    'rocket_launch_rounded': Icons.rocket_launch_rounded,
    'explore_rounded': Icons.explore_rounded,
    'travel_explore_rounded': Icons.travel_explore_rounded,
    'diamond_rounded': Icons.diamond_rounded,
    'auto_delete_rounded': Icons.auto_delete_rounded,
    'no_meals_rounded': Icons.no_meals_rounded,
    'no_food_rounded': Icons.no_food_rounded,
    'no_accounts_rounded': Icons.no_accounts_rounded,
    'add_task_rounded': Icons.add_task_rounded,
    'bookmark_add_rounded': Icons.bookmark_add_rounded,
    'bookmark_added_rounded': Icons.bookmark_added_rounded,
    'smart_display_rounded': Icons.smart_display_rounded,
    'screen_search_desktop_rounded': Icons.screen_search_desktop_rounded,
    'desktop_mac_rounded': Icons.desktop_mac_rounded,
    'splitscreen_rounded': Icons.splitscreen_rounded,
    'picture_in_picture_alt_rounded': Icons.picture_in_picture_alt_rounded,
    'web_asset_rounded': Icons.web_asset_rounded,
    'dynamic_feed_rounded': Icons.dynamic_feed_rounded,
    'view_carousel_rounded': Icons.view_carousel_rounded,
    'view_module_rounded': Icons.view_module_rounded,
    'view_quilt_rounded': Icons.view_quilt_rounded,
    'view_sidebar_rounded': Icons.view_sidebar_rounded,
    'grid_view_rounded': Icons.grid_view_rounded,
    'drag_indicator_rounded': Icons.drag_indicator_rounded,
    'reorder_rounded': Icons.reorder_rounded,
    'swipe_rounded': Icons.swipe_rounded,
    'gesture_rounded': Icons.gesture_rounded,
    'pan_tool_rounded': Icons.pan_tool_rounded,
    'auto_awesome_mosaic_rounded': Icons.auto_awesome_mosaic_rounded,
    'flip_rounded': Icons.flip_rounded,
    'rotate_right_rounded': Icons.rotate_right_rounded,
    'rotate_left_rounded': Icons.rotate_left_rounded,
    'zoom_in_rounded': Icons.zoom_in_rounded,
    'zoom_out_rounded': Icons.zoom_out_rounded,
    'center_focus_strong_rounded': Icons.center_focus_strong_rounded,
    'photo_camera_back_rounded': Icons.photo_camera_back_rounded,
    'photo_camera_front_rounded': Icons.photo_camera_front_rounded,
    'switch_video_rounded': Icons.switch_video_rounded,
    'switch_camera_rounded': Icons.switch_camera_rounded,
    'flip_camera_ios_rounded': Icons.flip_camera_ios_rounded,
    'videocam_off_rounded': Icons.videocam_off_rounded,
    'settings_input_component_rounded': Icons.settings_input_component_rounded,
    'settings_input_hdmi_rounded': Icons.settings_input_hdmi_rounded,
    'settings_bluetooth_rounded': Icons.settings_bluetooth_rounded,
    'settings_ethernet_rounded': Icons.settings_ethernet_rounded,
    'settings_cell_rounded': Icons.settings_cell_rounded,
    'settings_display_rounded': Icons.settings_display_rounded,
    'settings_voice_rounded': Icons.settings_voice_rounded,
  };

  IconData get icon => _iconMap[iconName] ?? Icons.apps_rounded;

  Map<String, dynamic> toMap() => {
    'id': id,
    'iconName': iconName,
    'label': label,
    'color': color.value,
    'packageName': packageName,
  };

  factory DockItem.fromMap(Map<String, dynamic> m) => DockItem(
    id: m['id'] ?? '',
    iconName: m['iconName'] ?? 'apps_rounded',
    label: m['label'] ?? '',
    color: Color(m['color'] ?? Colors.white.value),
    packageName: m['packageName'],
  );
}
