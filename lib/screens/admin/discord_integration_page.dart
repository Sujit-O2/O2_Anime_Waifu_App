import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/widgets/list_skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/integrations/discord_integration_manager.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class DiscordIntegrationPage extends StatefulWidget {
  const DiscordIntegrationPage({super.key});

  @override
  State<DiscordIntegrationPage> createState() => _DiscordIntegrationPageState();
}

class _DiscordIntegrationPageState extends State<DiscordIntegrationPage> {
  final DiscordIntegrationManager _discord = DiscordIntegrationManager();
  final TextEditingController _webhookCtrl = TextEditingController();
  bool _webhookEnabled = false;
  bool _streamAchievements = true;
  bool _streamGameVictories = true;
  bool _streamMilestones = true;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _webhookCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      await _discord.initialize();
      if (!mounted) return;
      setState(() {
        _webhookEnabled = _discord.isWebhookEnabled;
        _webhookCtrl.text = _discord.webhookUrl ?? '';
        _loading = false;
      });
    } catch (_, st) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Discord Integration',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
        ),
      ),
      body: _loading
          ? const ListSkeleton()
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildStatusCard(),
                const SizedBox(height: 16),
                _buildWebhookSection(),
                const SizedBox(height: 16),
                _buildStreamSection(),
              ],
            ),
    );
  }

  Widget _buildStatusCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            _webhookEnabled
                ? const Color(0xFF5865F2).withValues(alpha: 0.1)
                : Colors.white.withValues(alpha: 0.03),
            Colors.transparent,
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _webhookEnabled
              ? const Color(0xFF5865F2).withValues(alpha: 0.2)
              : Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFF5865F2).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.discord,
              color: Color(0xFF5865F2),
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Discord',
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                Text(
                  _webhookEnabled ? 'Webhook connected' : 'Not connected',
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    color: _webhookEnabled
                        ? const Color(0xFF22C55E)
                        : Colors.white.withValues(alpha: 0.38),
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.check_circle_rounded,
            color: _webhookEnabled
                ? const Color(0xFF22C55E)
                : Colors.white.withValues(alpha: 0.24),
          ),
        ],
      ),
    );
  }

  Widget _buildWebhookSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Webhook URL',
            style: GoogleFonts.outfit(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _webhookCtrl,
            style: GoogleFonts.outfit(fontSize: 12, color: Colors.white),
            decoration: InputDecoration(
              hintText: 'https://discord.com/api/webhooks/...',
              hintStyle: GoogleFonts.outfit(
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.24),
              ),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.05),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    await _discord.setWebhookUrl('admin', _webhookCtrl.text);
                    setState(() => _webhookEnabled = true);
                    HapticGate.run(HapticFeedback.lightImpact);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF5865F2), Color(0xFF7983F5)],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text(
                        'Connect',
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    await _discord.disableWebhook();
                    setState(() => _webhookEnabled = false);
                    HapticGate.run(HapticFeedback.lightImpact);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.1),
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text(
                        'Disconnect',
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.54),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStreamSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Stream Events',
            style: GoogleFonts.outfit(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 12),
          _toggleTile(
            'Achievements',
            Icons.emoji_events_rounded,
            _streamAchievements,
            (v) => setState(() => _streamAchievements = v),
          ),
          _toggleTile(
            'Game Victories',
            Icons.sports_esports_rounded,
            _streamGameVictories,
            (v) => setState(() => _streamGameVictories = v),
          ),
          _toggleTile(
            'Milestones',
            Icons.trending_up_rounded,
            _streamMilestones,
            (v) => setState(() => _streamMilestones = v),
          ),
        ],
      ),
    );
  }

  Widget _toggleTile(
    String label,
    IconData icon,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.white.withValues(alpha: 0.38)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.60),
              ),
            ),
          ),
          Switch(
            value: value,
            activeColor: const Color(0xFF5865F2),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
