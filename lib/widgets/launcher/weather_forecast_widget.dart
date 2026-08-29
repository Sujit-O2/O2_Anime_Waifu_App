import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/core/launcher_colors.dart';
import 'package:anime_waifu/services/utilities_core/weather_service.dart';
import 'package:anime_waifu/widgets/launcher/launcher_card.dart';

class WeatherForecastWidget extends StatefulWidget {
  const WeatherForecastWidget({super.key});

  @override
  State<WeatherForecastWidget> createState() => _WeatherForecastWidgetState();
}

class _WeatherForecastWidgetState extends State<WeatherForecastWidget>
    with TickerProviderStateMixin {
  List<WeatherDay> _forecast = [];
  bool _isLoading = true;
  bool _hasError = false;
  String _city = '';
  late AnimationController _slideController;

  @override
  void initState() {
    super.initState();
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _loadWeather();
  }

  @override
  void dispose() {
    _slideController.dispose();
    super.dispose();
  }

  Future<void> _loadWeather() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });
    try {
      final data = await WeatherService.getForecast();
      if (mounted) {
        if (data.isEmpty) {
          setState(() {
            _hasError = true;
            _isLoading = false;
          });
          return;
        }
        setState(() {
          _forecast = data.map((d) => WeatherDay(
            date: DateTime.tryParse(d['date'] as String? ?? '') ?? DateTime.now(),
            highTemp: d['highTemp'] as int? ?? 25,
            lowTemp: d['lowTemp'] as int? ?? 15,
            condition: d['condition'] as String? ?? 'Clear',
            iconCode: d['iconCode'] as String? ?? '☀️',
          )).toList();
          _city = data.isNotEmpty ? (data.first['city'] as String? ?? '') : '';
          _isLoading = false;
        });
        _slideController.forward();
      }
    } catch (_) {
      if (mounted) setState(() {
        _hasError = true;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return LauncherCard(
      accentColor: LauncherColors.cyan,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: LauncherColors.cyan.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.wb_sunny_rounded,
                  color: LauncherColors.cyan.withValues(alpha: 0.8),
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
              if (_city.isNotEmpty) ...[
                const SizedBox(width: 6),
                Text(
                  _city,
                  style: GoogleFonts.outfit(
                    color: LauncherColors.cyan.withValues(alpha: 0.5),
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              const Spacer(),
              if (_hasError)
                GestureDetector(
                  onTap: _loadWeather,
                  child: Icon(
                    Icons.refresh_rounded,
                    color: LauncherColors.cyan.withValues(alpha: 0.5),
                    size: 14,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (_isLoading)
            const SizedBox(
              height: 80,
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (_hasError)
            SizedBox(
              height: 80,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.cloud_off_rounded,
                      color: Colors.white.withValues(alpha: 0.25),
                      size: 24,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Could not load forecast',
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.35),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            _buildForecastList(),
        ],
      ),
    );
  }

  Widget _buildForecastList() {
    return SizedBox(
      height: 80,
      child: AnimatedBuilder(
        animation: _slideController,
        builder: (_, __) => ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: _forecast.length,
          itemBuilder: (_, i) => _buildDayCard(_forecast[i], i),
        ),
      ),
    );
  }

  Widget _buildDayCard(WeatherDay day, int index) {
    final isToday = index == 0;
    return Container(
      width: 56,
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: isToday ? 0.25 : 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: isToday ? 0.4 : 0.2),
          width: 0.5,
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.center, mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(
            isToday ? 'Today' : ['', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][day.date.weekday],
            style: GoogleFonts.outfit(fontSize: 9, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(day.iconCode, style: const TextStyle(fontSize: 20, height: 1.2)),
          const SizedBox(height: 4),
          Text(
            '${day.highTemp}°',
            style: GoogleFonts.orbitron(fontSize: 12, fontWeight: FontWeight.w700),
          ),
          Text(
            '${day.lowTemp}°',
            style: GoogleFonts.orbitron(
              fontSize: 10,
              color: Colors.white.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }
}

class WeatherDay {
  final DateTime date;
  final int highTemp;
  final int lowTemp;
  final String condition;
  final String iconCode;
  const WeatherDay({
    required this.date,
    required this.highTemp,
    required this.lowTemp,
    required this.condition,
    required this.iconCode,
  });
}
