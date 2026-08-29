import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:anime_waifu/core/launcher_colors.dart';
import 'premium_glass_card.dart';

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
      // CoinGecko free public API — no key required.
      final uri = Uri.parse(
          'https://api.coingecko.com/api/v3/simple/price?ids=bitcoin,ethereum,solana&vs_currencies=usd&include_24hr_change=true');
      final res = await http.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final coins = <CryptoCoin>[];
        void add(String id, String sym, String name) {
          final m = data[id] as Map<String, dynamic>?;
          if (m == null) return;
          coins.add(CryptoCoin(
            symbol: sym,
            name: name,
            price: (m['usd'] as num?)?.toDouble() ?? 0,
            change24h: (m['usd_24h_change'] as num?)?.toDouble() ?? 0,
            sparkline: const [],
          ));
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
    } catch (_) {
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
        colors: [LauncherColors.gold, Color(0xFFD97706)],
      ),
      accentColor: GlassAccents.gold,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const GlassCardHeader(title: 'CRYPTO', icon: Icons.currency_bitcoin_rounded),
          const SizedBox(height: 12),
          if (_isLoading)
            Column(crossAxisAlignment: CrossAxisAlignment.center, mainAxisAlignment: MainAxisAlignment.center, children: List.generate(3, (i) => Container(
              height: 20,
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1 + (i / 10)),
                borderRadius: BorderRadius.circular(4)),
            )))
          else
            _buildCoinList(),
        ],
      ),
    );
  }

  Widget _buildCoinList() => Column(crossAxisAlignment: CrossAxisAlignment.center, mainAxisAlignment: MainAxisAlignment.center, 
    children: _coins.map((c) => _buildCoinItem(c)).toList(),
  );

  Widget _buildCoinItem(CryptoCoin coin) {
    final isUp = coin.change24h >= 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 24, height: 24,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6)),
            child: Center(child: Text(coin.symbol[0],
              style: GoogleFonts.orbitron(fontSize: 10, fontWeight: FontWeight.w700))),
          ),
          const SizedBox(width: 8),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(coin.symbol, style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.w600)),
              Text(coin.name, style: GoogleFonts.outfit(fontSize: 9, color: Colors.white.withValues(alpha: 0.4))),
            ],
          )),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('\$${coin.price.toStringAsFixed(2)}', style: GoogleFonts.orbitron(fontSize: 12, fontWeight: FontWeight.w700)),
            Text('${isUp ? '+' : ''}${coin.change24h.toStringAsFixed(2)}%',
              style: GoogleFonts.outfit(color: isUp ? LauncherColors.green : const Color(0xFFFF3B30), fontSize: 9, fontWeight: FontWeight.w600)),
          ]),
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
  CryptoCoin({required this.symbol, required this.name, required this.price, required this.change24h, required this.sparkline});
}
