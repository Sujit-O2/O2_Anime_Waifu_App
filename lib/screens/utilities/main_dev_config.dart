import 'package:anime_waifu/core/providers/chat_provider.dart';
import 'package:anime_waifu/core/providers/settings_provider.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/email/email_service.dart';
import 'package:flutter/material.dart';
import 'package:anime_waifu/utils/full_bleed_image_resolution.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

/// Dev config page extracted from `part of main.dart` (#306).
///
/// Standalone widget — reads shared state via Provider instead of
/// accessing `_ChatHomePageState` privates.
class DevConfigPage extends StatefulWidget {
  const DevConfigPage({super.key});

  @override
  State<DevConfigPage> createState() => _DevConfigPageState();
}

class _DevConfigPageState extends State<DevConfigPage> {
  SettingsProvider get _sp => context.read<SettingsProvider>();

  String get _devApiKeyOverride => _sp.devApiKeyOverride;
  String get _devModelOverride => _sp.devModelOverride;
  String get _devApiUrlOverride => _sp.devApiUrlOverride;
  String get _devSystemQuery => _sp.devSystemQuery;
  String get _devTtsVoiceOverride => _sp.devTtsVoiceOverride;
  String get _devTtsApiKeyOverride => _sp.devTtsApiKeyOverride;
  String get _devTtsModelOverride => _sp.devTtsModelOverride;
  String get _devWakeKeyOverride => _sp.devWakeKeyOverride;
  String get _devSttLangOverride => _sp.devSttLangOverride;
  int get _devSttTimeoutOverride => _sp.devSttTimeoutOverride;
  String get _devBrevoApiKeyOverride => _sp.devBrevoApiKeyOverride;
  int get _advancedMemoryLimit => _sp.advancedMemoryLimit;
  bool get _advancedDebugLogs => _sp.advancedDebugLogs;
  bool get _advancedStrictWake => _sp.advancedStrictWake;
  String get _selectedPersona => context.read<ChatProvider>().selectedPersona;
  bool get _sleepModeEnabled => context.read<ChatProvider>().sleepModeEnabled;

  void updateState(void Function() fn) {
    if (mounted) setState(fn);
  }

  @override
  Widget build(BuildContext context) {
    return _buildDevConfigPage();
  }

  Widget _buildDevConfigPage() {
    return SafeArea(
      top: false,
      child: Column(
        children: [
          SizedBox(height: MediaQuery.paddingOf(context).top + 60),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: Text(
              'DEV CONFIG' /* TODO(i18n): extract string */,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: _buildDevConfigHero(),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ElevatedButton.icon(
                    icon: const Icon(Icons.edit_note_rounded),
                    label: const Text(
                      'Edit All Config Fields' /* TODO(i18n): extract string */,
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white10,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _openDevConfigSheet,
                  ),
                  const SizedBox(height: 16),
                  // ── AI / API ──────────────────────────────────────────────
                  _devSectionLabel('AI / API'),
                  _devInfoCard(
                    'API Key',
                    _devApiKeyOverride.isNotEmpty
                        ? '${_devApiKeyOverride.substring(0, _devApiKeyOverride.length.clamp(0, 12))}...'
                        : 'Using .env default',
                    _devApiKeyOverride.isNotEmpty,
                  ),
                  _devInfoCard(
                    'Model',
                    _devModelOverride.isNotEmpty
                        ? _devModelOverride
                        : 'Using .env default',
                    _devModelOverride.isNotEmpty,
                  ),
                  _devInfoCard(
                    'API URL',
                    _devApiUrlOverride.isNotEmpty
                        ? _devApiUrlOverride
                        : 'Default endpoint',
                    _devApiUrlOverride.isNotEmpty,
                  ),
                  _devInfoCard(
                    'System Persona',
                    _devSystemQuery.isNotEmpty
                        ? 'Custom active (${_devSystemQuery.length} chars)'
                        : 'Default persona',
                    _devSystemQuery.isNotEmpty,
                  ),
                  const SizedBox(height: 8),
                  // ── TTS ───────────────────────────────────────────────────
                  _devSectionLabel('TTS'),
                  _devInfoCard(
                    'TTS Voice',
                    _devTtsVoiceOverride.isNotEmpty
                        ? _devTtsVoiceOverride
                        : 'aisha (default)',
                    _devTtsVoiceOverride.isNotEmpty,
                  ),
                  _devInfoCard(
                    'TTS API Key',
                    _devTtsApiKeyOverride.isNotEmpty
                        ? '${_devTtsApiKeyOverride.substring(0, _devTtsApiKeyOverride.length.clamp(0, 10))}...'
                        : 'Using .env default',
                    _devTtsApiKeyOverride.isNotEmpty,
                  ),
                  _devInfoCard(
                    'TTS Model',
                    _devTtsModelOverride.isNotEmpty
                        ? _devTtsModelOverride
                        : 'Using .env default',
                    _devTtsModelOverride.isNotEmpty,
                  ),
                  const SizedBox(height: 8),
                  // ── Wake Word ─────────────────────────────────────────────
                  _devSectionLabel('WAKE WORD'),
                  _devInfoCard(
                    'Wake Key',
                    _devWakeKeyOverride.isNotEmpty
                        ? 'Custom key set'
                        : 'Using .env default',
                    _devWakeKeyOverride.isNotEmpty,
                  ),
                  const SizedBox(height: 8),
                  // ── STT ───────────────────────────────────────────────────
                  _devSectionLabel('STT (Speech-to-Text)'),
                  _devInfoCard(
                    'STT Lang',
                    _devSttLangOverride.isNotEmpty
                        ? _devSttLangOverride
                        : 'System Default',
                    _devSttLangOverride.isNotEmpty,
                  ),
                  _devInfoCard(
                    'STT Timeout',
                    _devSttTimeoutOverride > 0
                        ? '$_devSttTimeoutOverride seconds'
                        : 'System Default',
                    _devSttTimeoutOverride > 0,
                  ),
                  const SizedBox(height: 8),
                  // ── Email Service ─────────────────────────────────────────
                  _devSectionLabel('EMAIL (Brevo)'),
                  _devInfoCard(
                    'Brevo API Key',
                    _devBrevoApiKeyOverride.isNotEmpty
                        ? '${_devBrevoApiKeyOverride.substring(0, _devBrevoApiKeyOverride.length.clamp(0, 10))}...'
                        : (const bool.hasEnvironment('BREVO_API_KEY')
                                      ? const String.fromEnvironment(
                                          'BREVO_API_KEY',
                                        )
                                      : null)
                                  ?.startsWith('xkeysib-') ==
                              true
                        ? '✅ .env configured'
                        : '❌ Not configured',
                    _devBrevoApiKeyOverride.isNotEmpty ||
                        (const bool.hasEnvironment('BREVO_API_KEY')
                                    ? const String.fromEnvironment(
                                        'BREVO_API_KEY',
                                      )
                                    : null)
                                ?.startsWith('xkeysib-') ==
                            true,
                  ),
                  _devInfoCard(
                    'Sender Email',
                    (const bool.hasEnvironment('SENDER_EMAIL')
                                    ? const String.fromEnvironment(
                                        'SENDER_EMAIL',
                                      )
                                    : null)
                                ?.trim()
                                .isNotEmpty ==
                            true
                        ? const String.fromEnvironment('SENDER_EMAIL').trim()
                        : '❌ Not set — add to .env',
                    (const bool.hasEnvironment('SENDER_EMAIL')
                                ? const String.fromEnvironment('SENDER_EMAIL')
                                : null)
                            ?.trim()
                            .isNotEmpty ==
                        true,
                  ),
                  _devInfoCard(
                    'Test Email',
                    'Send to ${EmailService.instance.configuredSenderEmail.isNotEmpty ? EmailService.instance.configuredSenderEmail : '— set SENDER_EMAIL first'}',
                    true,
                    () async {
                      final result = await EmailService.instance.sendTestMail();
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(result.message),
                            duration: const Duration(seconds: 5),
                            backgroundColor: result.success
                                ? Colors.green.shade800
                                : Colors.red.shade800,
                          ),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 8),

                  // ── SYSTEM LIMITS & DEBUG ─────────────────────────────────
                  _devSectionLabel('SYSTEM LIMITS (Advanced)'),
                  _devInfoCard(
                    'Context Memory (Tokens)',
                    '$_advancedMemoryLimit max messages retained',
                    _advancedMemoryLimit != 15,
                  ),
                  _devInfoCard(
                    'Debug Logs (Console)',
                    _advancedDebugLogs ? 'Enabled ⚠️' : 'Disabled',
                    _advancedDebugLogs,
                  ),
                  _devInfoCard(
                    'Strict Wake Word',
                    _advancedStrictWake
                        ? 'Enabled (Lower false positives)'
                        : 'Disabled',
                    _advancedStrictWake,
                  ),
                  const SizedBox(height: 8),

                  // ── FEATURE STATUS ────────────────────────────────────────
                  _devSectionLabel('FEATURE STATUS'),
                  _devInfoCard('API Key Rotation', () {
                    final keys =
                        ((const bool.hasEnvironment('API_KEY')
                                    ? const String.fromEnvironment('API_KEY')
                                    : null) ??
                                '')
                            .split(',')
                            .where((k) => k.trim().isNotEmpty)
                            .toList();
                    return '${keys.length} key${keys.length == 1 ? '' : 's'} configured (round-robin)';
                  }(), true),
                  _devInfoCard(
                    'Weather API',
                    ((const bool.hasEnvironment('OPENWEATHER_API_KEY')
                                    ? const String.fromEnvironment(
                                        'OPENWEATHER_API_KEY',
                                      )
                                    : null) ??
                                '')
                            .isNotEmpty
                        ? 'OPENWEATHER_API_KEY set ✅'
                        : '❌ Missing — add to .env',
                    ((const bool.hasEnvironment('OPENWEATHER_API_KEY')
                                ? const String.fromEnvironment(
                                    'OPENWEATHER_API_KEY',
                                  )
                                : null) ??
                            '')
                        .isNotEmpty,
                  ),
                  _devInfoCard('AI Persona', _selectedPersona, true),
                  _devInfoCard(
                    'Sleep Mode',
                    _sleepModeEnabled
                        ? 'Enabled (mutes midnight–7AM)'
                        : 'Disabled',
                    _sleepModeEnabled,
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _devSectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label,
        style: GoogleFonts.outfit(
          color: Colors.white.withValues(alpha: 0.38),
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.5,
        ),
      ),
    );
  }

  Widget _buildDevConfigHero() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 250,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              WaifuProfiles.current.outfit,
              cacheWidth: fullBleedImageCacheWidth(context, heightFactor: 0.25),
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.1),
                    Colors.black.withValues(alpha: 0.55),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'Runtime Controls' /* TODO(i18n): extract string */,
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'Live override values and diagnostics' /* TODO(i18n): extract string */,
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _devInfoCard(
    String label,
    String value, [
    bool isOverriding = false,
    VoidCallback? onTap,
  ]) {
    final content = Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isOverriding
            ? Colors.greenAccent.withValues(alpha: 0.06)
            : Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isOverriding
              ? Colors.greenAccent.withValues(alpha: 0.3)
              : Colors.white12,
        ),
      ),
      child: Row(
        children: [
          Text(
            label,
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.54),
              fontSize: 12,
            ),
          ),
          if (isOverriding) ...[
            const SizedBox(width: 6),
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: Colors.greenAccent,
                shape: BoxShape.circle,
              ),
            ),
          ],
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                color: isOverriding ? Colors.greenAccent : Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
    if (onTap != null) {
      return GestureDetector(onTap: onTap, child: content);
    }
    return content;
  }

  void _openDevConfigSheet() {
    final apiKeyC = TextEditingController(text: _devApiKeyOverride);
    final modelC = TextEditingController(text: _devModelOverride);
    final apiUrlC = TextEditingController(text: _devApiUrlOverride);
    final ttsVoiceC = TextEditingController(text: _devTtsVoiceOverride);
    final ttsApiKeyC = TextEditingController(text: _devTtsApiKeyOverride);
    final ttsModelC = TextEditingController(text: _devTtsModelOverride);
    final wakeKeyC = TextEditingController(text: _devWakeKeyOverride);
    final systemC = TextEditingController(text: _devSystemQuery);
    final sttLangC = TextEditingController(text: _devSttLangOverride);
    final sttTimeoutC = TextEditingController(
      text: _devSttTimeoutOverride > 0 ? _devSttTimeoutOverride.toString() : '',
    );
    final brevoApiC = TextEditingController(text: _devBrevoApiKeyOverride);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
            left: 20,
            right: 20,
            top: 20,
          ),
          decoration: const BoxDecoration(
            color: Color(0xFF1A1A2E),
            borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.tune_rounded,
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Runtime Config' /* TODO(i18n): extract string */,
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _cfgLabel('AI / API'),
                  _buildConfigTextField('Gemini API Key Override', apiKeyC),
                  const SizedBox(height: 10),
                  _buildConfigTextField('Model Override', modelC),
                  const SizedBox(height: 10),
                  _buildConfigTextField('API URL Override', apiUrlC),
                  const SizedBox(height: 10),
                  _buildConfigTextField(
                    'System Persona Prompt',
                    systemC,
                    maxLines: 3,
                  ),
                  const SizedBox(height: 14),
                  _cfgLabel('TTS (Text-to-Speech)'),
                  _buildConfigTextField('TTS Voice Override', ttsVoiceC),
                  const SizedBox(height: 10),
                  _buildConfigTextField('TTS API Key Override', ttsApiKeyC),
                  const SizedBox(height: 10),
                  _buildConfigTextField('TTS Model Override', ttsModelC),
                  const SizedBox(height: 14),
                  _cfgLabel('WAKE WORD'),
                  _buildConfigTextField('Wake-Word API Key Override', wakeKeyC),
                  const SizedBox(height: 14),
                  _cfgLabel('STT (Speech-to-Text)'),
                  _buildConfigTextField(
                    'STT Language Code (e.g., en-US)',
                    sttLangC,
                  ),
                  const SizedBox(height: 10),
                  _buildConfigTextField(
                    'STT Timeout (seconds, e.g., 5)',
                    sttTimeoutC,
                  ),
                  const SizedBox(height: 14),
                  _cfgLabel('EMAIL SERVICE'),
                  _buildConfigTextField('Brevo API Key', brevoApiC),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            updateState(() {
                              _sp.devApiKeyOverride = '';
                              _sp.devModelOverride = '';
                              _sp.devApiUrlOverride = '';
                              _sp.devSystemQuery = '';
                              _sp.devTtsVoiceOverride = '';
                              _sp.devTtsApiKeyOverride = '';
                              _sp.devTtsModelOverride = '';
                              _sp.devWakeKeyOverride = '';
                              _sp.devSttLangOverride = '';
                              _sp.devSttTimeoutOverride = 0;
                            });
                            await _sp.applyDevConfig(brevoApiKey: '');
                            EmailService.instance.resetOverrides();
                            if (!mounted) return;
                            Navigator.pop(context);
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white.withValues(
                              alpha: 0.54,
                            ),
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.24),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Text(
                            'Reset All' /* TODO(i18n): extract string */,
                            style: GoogleFonts.outfit(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          onPressed: () async {
                            updateState(() {
                              _sp.devApiKeyOverride = apiKeyC.text.trim();
                              _sp.devModelOverride = modelC.text.trim();
                              _sp.devApiUrlOverride = apiUrlC.text.trim();
                              _sp.devSystemQuery = systemC.text.trim();
                              _sp.devTtsVoiceOverride = ttsVoiceC.text.trim();
                              _sp.devTtsApiKeyOverride = ttsApiKeyC.text.trim();
                              _sp.devTtsModelOverride = ttsModelC.text.trim();
                              _sp.devWakeKeyOverride = wakeKeyC.text.trim();
                              _sp.devSttLangOverride = sttLangC.text.trim();
                              _sp.devSttTimeoutOverride =
                                  int.tryParse(sttTimeoutC.text.trim()) ?? 0;
                            });
                            await _sp.applyDevConfig(
                              brevoApiKey: brevoApiC.text.trim(),
                            );
                            if (!mounted) return;
                            Navigator.pop(context);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(context).primaryColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Text(
                            'Apply Changes' /* TODO(i18n): extract string */,
                            style: GoogleFonts.outfit(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _cfgLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label,
        style: GoogleFonts.outfit(
          color: Colors.cyanAccent,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.5,
        ),
      ),
    );
  }

  Widget _buildConfigTextField(
    String label,
    TextEditingController controller, {
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: GoogleFonts.outfit(color: Colors.white, fontSize: 13),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.outfit(
          color: Colors.white.withValues(alpha: 0.54),
          fontSize: 12,
        ),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.05),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.cyanAccent),
        ),
      ),
    );
  }
}
