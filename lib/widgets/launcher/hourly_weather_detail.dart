import 'package:flutter/material.dart';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'premium_glass_card.dart';

class HourlyWeatherDetail extends StatefulWidget {
  const HourlyWeatherDetail({super.key});

  @override
  State<HourlyWeatherDetail> createState() => _HourlyWeatherDetailState();
}

class _HourlyWeatherDetailState extends State<HourlyWeatherDetail>
    with TickerProviderStateMixin {
  late AnimationController _slideController;
  late AnimationController _barController;

  @override
  void initState() {
    super.initState();
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    )..forward();
    _barController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _slideController.dispose();
    _barController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _slideController,
      builder: (context, child) {
        final t = _slideController.value;
        return Transform.translate(
          offset: Offset(
            0,
            MediaQuery.of(context).size.height * (0.3 * (1 - t)),
          ),
          child: Opacity(opacity: t, child: child),
        );
      },
      child: _buildDetailPanel(),
    );
  }

  Widget _buildDetailPanel() => PremiumGlassCard(
    gradient: const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [LauncherColors.cyan, AppPalette.cFF0891B2],
    ),
    accentColor: GlassAccents.cyan,
    padding: const EdgeInsets.all(20),
    child: SizedBox(
      height: 300,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '24-Hour Forecast',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '22°',
                  style: GoogleFonts.orbitron(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(child: _buildHourlyChart(_getHourlyForecast())),
        ],
      ),
    ),
  );

  Widget _buildHourlyChart(List<HourlyForecast> hourly) {
    return AnimatedBuilder(
      animation: _barController,
      builder: (context, child) => child ?? const SizedBox.shrink(),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: hourly.length,
        itemBuilder: (context, index) => _buildHourBar(hourly[index], index),
      ),
    );
  }

  Widget _buildHourBar(HourlyForecast hour, int index) {
    final barHeight = 80 + (hour.temp - 18) * 4.0;
    return Container(
      width: 36,
      margin: const EdgeInsets.only(right: 8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            '${hour.temp}°',
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 9,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            width: 8,
            height: barHeight,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  LauncherColors.accent.withValues(alpha: 0.8),
                  LauncherColors.secondary.withValues(alpha: 0.5),
                ],
              ),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hour.time,
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 9,
            ),
          ),
          Icon(_getWeatherIcon(hour.condition), color: Colors.white, size: 14),
        ],
      ),
    );
  }

  IconData _getWeatherIcon(String condition) {
    switch (condition) {
      case 'sunny':
        return Icons.wb_sunny_rounded;
      case 'cloudy':
        return Icons.cloud_rounded;
      case 'rainy':
        return Icons.water_drop_rounded;
      case 'storm':
        return Icons.thunderstorm_rounded;
      default:
        return Icons.wb_sunny_rounded;
    }
  }

  List<HourlyForecast> _getHourlyForecast() {
    final now = TimeOfDay.now();
    return List.generate(12, (i) {
      final hour = (now.hour + i) % 24;
      final time = hour.toString().padLeft(2, '0');
      return HourlyForecast(
        time: '$time:00',
        temp: 18 + (i % 5),
        condition: ['sunny', 'cloudy', 'sunny', 'rainy', 'sunny'][i % 5],
      );
    });
  }
}

class HourlyForecast {
  final String time;
  final int temp;
  final String condition;

  HourlyForecast({
    required this.time,
    required this.temp,
    required this.condition,
  });
}
