import 'dart:async';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/utilities_core/weather_service.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'premium_glass_card.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// Single unified Date & Weather widget combining calendar date and live weather
/// into an elegant, high-visibility glass card.
class CombinedDateWeatherWidget extends StatefulWidget {
  final String? city;

  const CombinedDateWeatherWidget({super.key, this.city});

  @override
  State<CombinedDateWeatherWidget> createState() =>
      _CombinedDateWeatherWidgetState();
}

class _CombinedDateWeatherWidgetState extends State<CombinedDateWeatherWidget> {
  String _weatherText = 'Loading...';
  String _temp = '--';
  bool _isLoaded = false;
  Timer? _retryTimer;

  @override
  void initState() {
    super.initState();
    _loadWeather();
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadWeather() async {
    try {
      final weather = await WeatherService.getWeather(widget.city);
      if (mounted) {
        if (weather.isNotEmpty && !weather.startsWith('Weather unavailable')) {
          setState(() {
            _weatherText = weather;
            _temp = _extractTemperature(weather);
            _isLoaded = true;
          });
        } else {
          setState(() {
            _weatherText = '--';
            _temp = '--';
            _isLoaded = true;
          });
          _retryTimer = Timer(const Duration(seconds: 30), _loadWeather);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _weatherText = '--';
          _temp = '--';
          _isLoaded = true;
        });
        _retryTimer = Timer(const Duration(seconds: 30), _loadWeather);
      }
    }
  }

  String _extractTemperature(String text) {
    final regex = RegExp(r'(-?[\d.]+)\s*°?\s*([CF])');
    final match = regex.firstMatch(text);
    if (match == null) return '--';
    return '${match.group(1)}°${match.group(2)}';
  }

  IconData get _weatherIcon {
    final lower = _weatherText.toLowerCase();
    if (lower.contains('sun') || lower.contains('clear')) {
      return Icons.wb_sunny_rounded;
    }
    if (lower.contains('cloud')) return Icons.cloud_rounded;
    if (lower.contains('rain')) return Icons.grain_rounded;
    if (lower.contains('snow')) return Icons.ac_unit_rounded;
    if (lower.contains('storm') || lower.contains('thunder')) {
      return Icons.thunderstorm_rounded;
    }
    return Icons.wb_cloudy_rounded;
  }

  Color get _weatherIconColor {
    final lower = _weatherText.toLowerCase();
    if (lower.contains('sun') || lower.contains('clear')) {
      return AppPalette.cFFFFB300;
    }
    if (lower.contains('cloud')) return AppPalette.cFF90CAF9;
    if (lower.contains('rain')) return AppPalette.cFF4FC3F7;
    if (lower.contains('snow')) return AppPalette.cFFE0F7FA;
    if (lower.contains('storm') || lower.contains('thunder')) {
      return AppPalette.cFFFFB74D;
    }
    return AppPalette.cFF81D4FA;
  }

  String get _weatherDescription {
    final regex = RegExp(r'([^:]+):\s*([^,]+)');
    final match = regex.firstMatch(_weatherText);
    return match != null
        ? match.group(2)?.trim() ?? _weatherText
        : _weatherText;
  }

  String _getDayName(int weekday) {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return days[(weekday - 1) % 7];
  }

  String _getMonthName(int month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return months[(month - 1) % 12];
  }

  String _getDaySuffix(int day) {
    if (day >= 11 && day <= 13) return 'th';
    switch (day % 10) {
      case 1:
        return 'st';
      case 2:
        return 'nd';
      case 3:
        return 'rd';
      default:
        return 'th';
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dayName = _getDayName(now.weekday);
    final monthName = _getMonthName(now.month);
    final suffix = _getDaySuffix(now.day);

    return PremiumGlassCard(
      accentColor: LauncherColors.secondary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header Row ──
          Row(
            children: [
              const Expanded(
                child: GlassCardHeader(
                  title: 'DATE & WEATHER',
                  icon: Icons.calendar_today_rounded,
                  accentColor: LauncherColors.secondary,
                ),
              ),
              GestureDetector(
                onTap: () {
                  HapticGate.run(HapticFeedback.lightImpact);
                  _loadWeather();
                },
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.10),
                    ),
                  ),
                  child: const Icon(
                    Icons.refresh_rounded,
                    size: 14,
                    color: Colors.white70,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ── Combined Content: Date block + Divider + Weather block ──
          Row(
            children: [
              // Date Box
              Expanded(
                flex: 5,
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            LauncherColors.secondary.withValues(alpha: 0.22),
                            LauncherColors.secondaryDeep.withValues(alpha: 0.12),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: LauncherColors.secondary.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            dayName.substring(0, 3).toUpperCase(),
                            style: GoogleFonts.outfit(
                              color: LauncherColors.secondary.withValues(alpha: 0.85),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${now.day}',
                            style: GoogleFonts.orbitron(
                              color: Colors.white.withValues(alpha: 0.95),
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            dayName,
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.95),
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$monthName ${now.day}$suffix',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.55),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Subtle Vertical Divider
              Container(
                width: 1,
                height: 48,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                color: Colors.white.withValues(alpha: 0.10),
              ),

              // Weather Box
              Expanded(
                flex: 5,
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: _weatherIconColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _weatherIconColor.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Icon(
                        _weatherIcon,
                        color: _weatherIconColor,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isLoaded ? _temp : '--',
                            style: GoogleFonts.orbitron(
                              color: Colors.white.withValues(alpha: 0.95),
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _isLoaded ? _weatherDescription : 'Loading...',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.55),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
