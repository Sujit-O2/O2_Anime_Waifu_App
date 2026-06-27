import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/utilities_core/weather_service.dart';

/// Weather card widget with animated weather icon and temperature.
class WeatherCardWidget extends StatefulWidget {
  const WeatherCardWidget({super.key});

  @override
  State<WeatherCardWidget> createState() => _WeatherCardWidgetState();
}

class _WeatherCardWidgetState extends State<WeatherCardWidget>
    with SingleTickerProviderStateMixin {
  String _weatherText = 'Loading...';
  String _temp = '--';
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadWeather();
  }

  Future<void> _loadWeather() async {
    try {
      if (WeatherService.isConfigured) {
        final weather = await WeatherService.getWeather();
        if (mounted && weather.isNotEmpty) {
          setState(() {
            _weatherText = weather;
            _temp = _extractTemperature(weather);
            _isLoaded = true;
          });
          return;
        }
      }
    } catch (_) {}
    if (mounted && !_isLoaded) {
      setState(() {
        _weatherText = 'Weather unavailable';
        _isLoaded = true;
      });
    }
  }

  String _extractTemperature(String text) {
    final regex = RegExp(r'([\d.]+)\s*C');
    final match = regex.firstMatch(text);
    if (match != null) {
      return '${match.group(1)}°C';
    }
    return '--';
  }

  IconData get _weatherIcon {
    final lower = _weatherText.toLowerCase();
    if (lower.contains('sun') || lower.contains('clear')) return Icons.wb_sunny_rounded;
    if (lower.contains('cloud')) return Icons.cloud_rounded;
    if (lower.contains('rain') || lower.contains('drizzle')) return Icons.grain_rounded;
    if (lower.contains('snow')) return Icons.ac_unit_rounded;
    if (lower.contains('storm') || lower.contains('thunder')) return Icons.thunderstorm_rounded;
    if (lower.contains('fog') || lower.contains('mist')) return Icons.cloud_queue_rounded;
    if (lower.contains('wind')) return Icons.air_rounded;
    return Icons.wb_cloudy_rounded;
  }

  String get _weatherDescription {
    final regex = RegExp(r'([^:]+):\s*([^,]+)');
    final match = regex.firstMatch(_weatherText);
    if (match != null) {
      return match.group(2)?.trim() ?? _weatherText;
    }
    return _weatherText;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF06B6D4).withValues(alpha: 0.06),
            Colors.white.withValues(alpha: 0.02),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF06B6D4).withValues(alpha: 0.1),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF06B6D4).withValues(alpha: 0.04),
            blurRadius: 12,
            spreadRadius: -4,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 10,
            spreadRadius: -4,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: const Color(0xFF06B6D4).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.cloud_rounded,
                  color: const Color(0xFF06B6D4).withValues(alpha: 0.8),
                  size: 13,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'WEATHER',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                _weatherIcon,
                color: const Color(0xFFF59E0B).withValues(alpha: 0.8),
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _temp,
                      style: GoogleFonts.orbitron(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _weatherDescription,
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.45),
                        fontSize: 11,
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
