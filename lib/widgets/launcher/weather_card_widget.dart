import 'dart:async';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/utilities_core/weather_service.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'premium_glass_card.dart';
import 'launcher_widget_spacing.dart';

class WeatherCardWidget extends StatefulWidget {
  final String? city;

  const WeatherCardWidget({super.key, this.city});

  @override
  State<WeatherCardWidget> createState() => _WeatherCardWidgetState();
}

class _WeatherCardWidgetState extends State<WeatherCardWidget>
    with SingleTickerProviderStateMixin {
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

  String get _weatherDescription {
    final regex = RegExp(r'([^:]+):\s*([^,]+)');
    final match = regex.firstMatch(_weatherText);
    return match != null
        ? match.group(2)?.trim() ?? _weatherText
        : _weatherText;
  }

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [LauncherColors.cyan, AppPalette.cFF0891B4],
      ),
      accentColor: GlassAccents.cyan,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const GlassCardHeader(
            title: 'WEATHER',
            icon: Icons.cloud_rounded,
            accentColor: Colors.white,
          ),
          const SizedBox(height: LauncherWidgetSpacing.headerSpacing),
          if (!_isLoaded)
            const Center(
              child: SizedBox(
                height: 40,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            Row(
              children: [
                Icon(_weatherIcon, color: LauncherColors.gold, size: 28),
                const SizedBox(width: LauncherWidgetSpacing.medium),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _temp,
                        style: GoogleFonts.orbitron(
                          color: Colors.white,
                          fontSize: LauncherWidgetSpacing.fontLarge + 2,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        _weatherDescription,
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.45),
                          fontSize: LauncherWidgetSpacing.fontMedium,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
