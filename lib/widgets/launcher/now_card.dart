import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/services/utilities_core/weather_service.dart';
import 'package:anime_waifu/widgets/launcher/launcher_card.dart';

class NowCard extends StatefulWidget {
  final String? suggestion;
  const NowCard({super.key, this.suggestion});

  @override
  State<NowCard> createState() => _NowCardState();
}

class _NowCardState extends State<NowCard> {
  String _temp = '--';
  String _weatherIcon = '';
  String _nextEvent = '';
  String _battery = '--';
  bool _isCharging = false;
  String _greeting = '';
  bool _loaded = false;
  bool _refreshing = false;
  DateTime? _updatedAt;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _load();
    // Keep the at-a-glance information useful without polling aggressively.
    _refreshTimer = Timer.periodic(const Duration(minutes: 10), (_) => _load());
  }

  Future<void> _load() async {
    if (_refreshing) return;
    if (mounted) {
      setState(() => _refreshing = true);
    } else {
      _refreshing = true;
    }
    try {
      final bridge = AndroidBridge.instance;
      final results = await Future.wait([
        WeatherService.getWeather(),
        bridge.getBatteryInfo(),
        bridge.getTodayEvents(),
      ]);

      if (!mounted) return;

      final weatherStr = results[0] as String;
      final battery = results[1] as BatteryInfo;
      final events = results[2] as List<CalendarEvent>;

      String temp = '--';
      if (weatherStr.isNotEmpty &&
          !weatherStr.startsWith('Weather unavailable')) {
        final regex = RegExp(r'(-?[\d.]+)\s*°?\s*([CF])');
        final match = regex.firstMatch(weatherStr);
        if (match != null) temp = '${match.group(1)}°';
        _weatherIcon = weatherStr.toLowerCase().contains('rain')
            ? '🌧'
            : weatherStr.toLowerCase().contains('cloud')
            ? '☁️'
            : weatherStr.toLowerCase().contains('sun') ||
                  weatherStr.toLowerCase().contains('clear')
            ? '☀️'
            : '🌤';
      }

      final nextEvent = events.isNotEmpty
          ? '${events.first.start.hour.toString().padLeft(2, '0')}:${events.first.start.minute.toString().padLeft(2, '0')}  ${events.first.title}'
          : '';

      final hour = DateTime.now().hour;
      final greeting = hour < 12
          ? 'Good morning'
          : hour < 17
          ? 'Good afternoon'
          : 'Good evening';

      setState(() {
        _temp = temp;
        _nextEvent = nextEvent;
        _battery = '${battery.level}%';
        _isCharging = battery.isCharging;
        _greeting = greeting;
        _loaded = true;
        _updatedAt = DateTime.now();
      });
    } catch (_, st) {
      if (mounted) setState(() => _loaded = true);
    } finally {
      if (mounted) {
        setState(() => _refreshing = false);
      } else {
        _refreshing = false;
      }
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const SizedBox(
        height: 120,
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    return LauncherCard(
      accentColor: LauncherColors.cyan,
      onTap: _load,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _greeting,
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: LauncherColors.green,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _refreshing ? 'SYNCING' : 'LIVE',
                      style: GoogleFonts.orbitron(
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.7,
                        color: LauncherColors.green,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _isCharging
                      ? LauncherColors.green.withValues(alpha: 0.15)
                      : Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _isCharging
                          ? Icons.bolt_rounded
                          : Icons.battery_std_rounded,
                      size: 14,
                      color: _isCharging
                          ? LauncherColors.green
                          : Colors.white70,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _battery,
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _isCharging
                            ? LauncherColors.green
                            : Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      LauncherColors.cyan.withValues(alpha: 0.2),
                      LauncherColors.cyan.withValues(alpha: 0.05),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(
                    _weatherIcon,
                    style: const TextStyle(fontSize: 22),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _temp,
                      style: GoogleFonts.outfit(
                        fontSize: 28,
                        fontWeight: FontWeight.w300,
                        color: Colors.white,
                      ),
                    ),
                    if (_nextEvent.isNotEmpty)
                      Text(
                        _nextEvent,
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          color: Colors.white54,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              if (_nextEvent.isEmpty) ...[
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        widget.suggestion != null
                            ? LauncherColors.secondary.withValues(alpha: 0.2)
                            : LauncherColors.accent.withValues(alpha: 0.2),
                        Colors.white.withValues(alpha: 0.04),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color:
                          (widget.suggestion != null
                                  ? LauncherColors.secondary
                                  : LauncherColors.accent)
                              .withValues(alpha: 0.15),
                      width: 0.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        widget.suggestion != null
                            ? Icons.lightbulb_rounded
                            : Icons.auto_awesome_rounded,
                        size: 12,
                        color: widget.suggestion != null
                            ? LauncherColors.secondary
                            : LauncherColors.accent,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        widget.suggestion ?? 'No events',
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          color: widget.suggestion != null
                              ? LauncherColors.secondary.withValues(alpha: 0.8)
                              : Colors.white54,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                Icons.sync_rounded,
                size: 11,
                color: Colors.white.withValues(alpha: 0.35),
              ),
              const SizedBox(width: 5),
              Text(
                _updatedAt == null
                    ? 'Tap to refresh your day'
                    : 'Updated ${_updatedAt!.hour.toString().padLeft(2, '0')}:${_updatedAt!.minute.toString().padLeft(2, '0')} · tap to refresh',
                style: GoogleFonts.outfit(
                  fontSize: 10,
                  color: Colors.white.withValues(alpha: 0.38),
                ),
              ),
              const Spacer(),
              if (_refreshing)
                const SizedBox(
                  height: 12,
                  width: 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.5,
                    color: LauncherColors.cyan,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
