import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/services/utilities_core/weather_service.dart';
import 'launcher_widget_spacing.dart';
import 'premium_glass_card.dart';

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
          _forecast = data
              .map(
                (d) => WeatherDay(
                  date:
                      DateTime.tryParse(d['date'] as String? ?? '') ??
                      DateTime.now(),
                  highTemp: d['highTemp'] as int? ?? 25,
                  lowTemp: d['lowTemp'] as int? ?? 15,
                  condition: d['condition'] as String? ?? 'Clear',
                  iconCode: d['iconCode'] as String? ?? '☀️',
                ),
              )
              .toList();
          _city = data.isNotEmpty ? (data.first['city'] as String? ?? '') : '';
          _isLoading = false;
        });
        _slideController.forward();
      }
    } catch (_, st) {
      if (mounted) {
        setState(() {
          _hasError = true;
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      accentColor: GlassAccents.cyan,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──────────────────────────────────────────────────
          Row(
            children: [
              const Expanded(
                child: GlassCardHeader(
                  title: 'Weather',
                  icon: Icons.wb_sunny_rounded,
                  accentColor: GlassAccents.cyan,
                ),
              ),
              if (_city.isNotEmpty)
                Text(
                  _city,
                  style: GoogleFonts.outfit(
                    color: LauncherColors.cyan.withValues(alpha: 0.55),
                    fontSize: LauncherWidgetSpacing.fontTiny,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              if (_hasError) ...[
                const SizedBox(width: LauncherWidgetSpacing.small),
                GestureDetector(
                  onTap: _loadWeather,
                  child: Icon(
                    Icons.refresh_rounded,
                    color: LauncherColors.cyan.withValues(alpha: 0.55),
                    size: LauncherWidgetSpacing.iconSmall,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: LauncherWidgetSpacing.headerSpacing),

          // ── Body ─────────────────────────────────────────────────────
          if (_isLoading)
            const SizedBox(
              height: 72,
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (_hasError)
            SizedBox(
              height: 72,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.cloud_off_rounded,
                      color: Colors.white.withValues(alpha: 0.25),
                      size: LauncherWidgetSpacing.iconLarge,
                    ),
                    const SizedBox(height: LauncherWidgetSpacing.tiny),
                    Text(
                      'Could not load forecast',
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.35),
                        fontSize: LauncherWidgetSpacing.fontSmall,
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
        builder: (_, _) => ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: _forecast.length,
          itemBuilder: (_, i) => _buildDayCard(_forecast[i], i),
        ),
      ),
    );
  }

  static const _weekdays = [
    '',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  Widget _buildDayCard(WeatherDay day, int index) {
    final isToday = index == 0;
    return Container(
      width: 52,
      margin: const EdgeInsets.only(right: LauncherWidgetSpacing.small),
      padding: const EdgeInsets.all(LauncherWidgetSpacing.small),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: isToday ? 0.20 : 0.07),
        borderRadius: BorderRadius.circular(LauncherWidgetSpacing.radiusLarge),
        border: Border.all(
          color: Colors.white.withValues(alpha: isToday ? 0.35 : 0.12),
          width: 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            isToday ? 'Today' : _weekdays[day.date.weekday],
            style: GoogleFonts.outfit(
              fontSize: LauncherWidgetSpacing.fontTiny,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: isToday ? 0.9 : 0.6),
            ),
          ),
          const SizedBox(height: LauncherWidgetSpacing.tiny),
          Text(
            day.iconCode,
            style: const TextStyle(
              fontSize: LauncherWidgetSpacing.fontLarge,
              height: 1.2,
            ),
          ),
          const SizedBox(height: LauncherWidgetSpacing.tiny),
          Text(
            '${day.highTemp}°',
            style: GoogleFonts.orbitron(
              fontSize: LauncherWidgetSpacing.fontBody,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          Text(
            '${day.lowTemp}°',
            style: GoogleFonts.orbitron(
              fontSize: LauncherWidgetSpacing.fontSmall,
              color: Colors.white.withValues(alpha: 0.45),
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
