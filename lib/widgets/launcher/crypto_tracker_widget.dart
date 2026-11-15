import 'dart:async';
import 'package:anime_waifu/config/app_palette.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'premium_glass_card.dart';
import 'launcher_widget_spacing.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';

class CryptoTrackerWidget extends StatefulWidget {
  const CryptoTrackerWidget({super.key});

  @override
  State<CryptoTrackerWidget> createState() => _CryptoTrackerWidgetState();
}

class _CryptoTrackerWidgetState extends State<CryptoTrackerWidget>
    with TickerProviderStateMixin {
  List<CryptoCoin> _coins = [];
  bool _isLoading = true;
  Timer? _refreshTimer;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _loadCrypto();
    _startAutoRefresh();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _initAnimations() {
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  void _startAutoRefresh() {
    _refreshTimer = Timer.periodic(
      const Duration(minutes: 2),
      (_) => _loadCrypto(),
    );
  }

  Future<void> _loadCrypto() async {
    if (_coins.isEmpty && mounted) setState(() => _isLoading = true);
    try {
      final uri = Uri.parse(
        'https://api.coingecko.com/api/v3/simple/price?ids=bitcoin,ethereum,solana&vs_currencies=usd&include_24hr_change=true',
      );
      final res = await secureHttpClient
          .get(uri)
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final dynamic parsed = jsonDecode(res.body);
        if (parsed is! Map) return;
        final data = Map<String, dynamic>.from(parsed);
        final coins = <CryptoCoin>[];
        void add(String id, String sym, String name) {
          final m = data[id] as Map<String, dynamic>?;
          if (m == null) return;
          coins.add(
            CryptoCoin(
              symbol: sym,
              name: name,
              price: (m['usd'] as num?)?.toDouble() ?? 0,
              change24h: (m['usd_24h_change'] as num?)?.toDouble() ?? 0,
              sparkline: const [],
            ),
          );
        }

        add('bitcoin', 'BTC', 'Bitcoin');
        add('ethereum', 'ETH', 'Ethereum');
        add('solana', 'SOL', 'Solana');
        if (mounted && coins.isNotEmpty) {
          setState(() {
            _coins = coins;
            _isLoading = false;
          });
          return;
        }
      }
    } catch (e) {
      // Network/API failure — keep last good data, just stop the spinner.
    }
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [LauncherColors.gold, AppPalette.cFFD97706],
      ),
      accentColor: GlassAccents.gold,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: LauncherWidgetSpacing.cardPaddingHorizontal,
          vertical: LauncherWidgetSpacing.cardPaddingVertical,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const GlassCardHeader(
              title: 'CRYPTO',
              icon: Icons.currency_bitcoin_rounded,
            ),
            const SizedBox(height: LauncherWidgetSpacing.headerSpacing),
            if (_isLoading) _buildSkeleton() else _buildCoinList(),
          ],
        ),
      ),
    );
  }

  Widget _buildSkeleton() {
    return Column(
      children: List.generate(
        3,
        (i) => Container(
          height: 18,
          margin: const EdgeInsets.only(bottom: LauncherWidgetSpacing.small),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08 + (i * 0.02)),
            borderRadius: BorderRadius.circular(
              LauncherWidgetSpacing.radiusTiny,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCoinList() {
    return Column(
      children: _coins
          .asMap()
          .entries
          .map(
            (e) => _buildCoinItem(e.value, isLast: e.key == _coins.length - 1),
          )
          .toList(),
    );
  }

  Widget _buildCoinItem(CryptoCoin coin, {bool isLast = false}) {
    final isUp = coin.change24h >= 0;
    return Padding(
      padding: EdgeInsets.only(
        bottom: isLast ? 0 : LauncherWidgetSpacing.itemSpacing,
      ),
      child: Row(
        children: [
          // Coin symbol icon
          Container(
            width: LauncherWidgetSpacing.iconContainerMedium,
            height: LauncherWidgetSpacing.iconContainerMedium,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(
                LauncherWidgetSpacing.radiusTiny,
              ),
            ),
            child: Center(
              child: Text(
                coin.symbol[0],
                style: GoogleFonts.orbitron(
                  fontSize: LauncherWidgetSpacing.fontSmall,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: LauncherWidgetSpacing.small),
          // Name + symbol
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  coin.symbol,
                  style: GoogleFonts.outfit(
                    fontSize: LauncherWidgetSpacing.fontMedium,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  coin.name,
                  style: GoogleFonts.outfit(
                    fontSize: LauncherWidgetSpacing.fontTiny,
                    color: Colors.white.withValues(alpha: 0.4),
                  ),
                ),
              ],
            ),
          ),
          // Price + change
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '\$${coin.price.toStringAsFixed(2)}',
                style: GoogleFonts.orbitron(
                  fontSize: LauncherWidgetSpacing.fontBody,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${isUp ? '+' : ''}${coin.change24h.toStringAsFixed(2)}%',
                style: GoogleFonts.outfit(
                  color: isUp ? LauncherColors.green : AppPalette.cFFFF3B30,
                  fontSize: LauncherWidgetSpacing.fontTiny,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class CryptoCoin {
  final String symbol;
  final String name;
  final double price;
  final double change24h;
  final List<double> sparkline;

  const CryptoCoin({
    required this.symbol,
    required this.name,
    required this.price,
    required this.change24h,
    required this.sparkline,
  });
}
