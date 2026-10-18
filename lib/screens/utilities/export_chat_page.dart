import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/core/providers/chat_provider.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';

class ExportChatPage extends StatefulWidget {
  const ExportChatPage({super.key});
  @override
  State<ExportChatPage> createState() => _ExportChatPageState();
}

class _ExportChatPageState extends State<ExportChatPage> {
  String _format = 'Text';
  bool _includeTimestamps = true;
  bool _includeUserLabels = true;

  static const List<String> _formats = <String>['Text', 'Markdown', 'JSON'];

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final theme = Theme.of(context);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [tokens.panelMuted, tokens.panel, tokens.panelMuted],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildHeader(tokens, theme),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildFormatSelector(tokens, theme),
                      const SizedBox(height: 12),
                      _buildOptions(tokens, theme),
                      const SizedBox(height: 20),
                      _buildExportPreview(tokens, theme),
                      const SizedBox(height: 20),
                      PremiumButton(
                        text: 'Copy to Clipboard',
                        icon: Icons.copy,
                        onPressed: _exportChat,
                        width: double.infinity,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(AppDesignTokens tokens, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            tooltip: 'Back',
            icon: Icon(
              Icons.arrow_back_ios_new,
              color: tokens.onSurface,
              size: 20,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: theme.colorScheme.primary.withValues(alpha: 0.12),
            ),
            child: Icon(
              Icons.ios_share,
              color: theme.colorScheme.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'Export Chat',
            style: GoogleFonts.outfit(
              color: tokens.onSurface,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormatSelector(AppDesignTokens tokens, ThemeData theme) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Export Format',
            style: GoogleFonts.outfit(
              color: tokens.onSurface,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          ..._formats.map((String f) {
            final bool selected = _format == f;
            // excludeSemantics keeps the radio row announced as a single node
            // instead of "radio button, Text, Text".
            return Semantics(
              button: true,
              selected: selected,
              label: f,
              excludeSemantics: true,
              child: GestureDetector(
                onTap: () => setState(() => _format = f),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  constraints: const BoxConstraints(minHeight: 48),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: selected
                        ? theme.colorScheme.primary.withValues(alpha: 0.15)
                        : null,
                    border: Border.all(
                      color: selected
                          ? theme.colorScheme.primary
                          : tokens.outline,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        selected
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        color: selected
                            ? theme.colorScheme.primary
                            : tokens.textMuted,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        f,
                        style: GoogleFonts.outfit(
                          color: selected
                              ? theme.colorScheme.primary
                              : tokens.textSoft,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildOptions(AppDesignTokens tokens, ThemeData theme) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _optionRow(
            'Include timestamps',
            _includeTimestamps,
            (bool v) => setState(() => _includeTimestamps = v),
            tokens,
            theme,
          ),
          Divider(color: tokens.outline),
          _optionRow(
            'Include labels',
            _includeUserLabels,
            (bool v) => setState(() => _includeUserLabels = v),
            tokens,
            theme,
          ),
        ],
      ),
    );
  }

  Widget _optionRow(
    String label,
    bool value,
    ValueChanged<bool> onChanged,
    AppDesignTokens tokens,
    ThemeData theme,
  ) {
    // MergeSemantics binds the label to the switch so it is announced as
    // "Include timestamps, on" with a single tap target.
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: GoogleFonts.outfit(color: tokens.textSoft, fontSize: 14),
            ),
            Switch(
              value: value,
              onChanged: onChanged,
              activeColor: theme.colorScheme.primary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExportPreview(AppDesignTokens tokens, ThemeData theme) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.preview, size: 16, color: tokens.textMuted),
              const SizedBox(width: 6),
              Text(
                'Preview',
                style: GoogleFonts.outfit(
                  color: tokens.onSurface,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: theme.colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.35,
              ),
              border: Border.all(color: tokens.outline),
            ),
            child: Text(
              _generatePreview(),
              style: GoogleFonts.firaCode(
                color: theme.colorScheme.primary,
                fontSize: 11,
              ),
              maxLines: 10,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  String _generatePreview() {
    try {
      final List<ChatMessage> messages = context.read<ChatProvider>().messages;
      final Iterable<ChatMessage> preview = messages.take(5);
      final buffer = StringBuffer();
      for (final ChatMessage m in preview) {
        if (_includeTimestamps) buffer.write('[${m.timestamp}] ');
        if (_includeUserLabels)
          buffer.write(
            '${m.role == "user" ? "You" : WaifuProfiles.current.name}: ',
          );
        buffer.writeln(m.content);
      }
      return buffer.toString().isEmpty
          ? 'No messages to export.'
          : buffer.toString();
    } catch (e, st) {
      AppLogger.warn('ExportChat', 'preview generation failed', e, st);
      return 'No messages to export.';
    }
  }

  Future<void> _exportChat() async {
    final ThemeData theme = Theme.of(context);
    final AppDesignTokens tokens = context.appTokens;
    try {
      final List<ChatMessage> messages = context.read<ChatProvider>().messages;
      final buffer = StringBuffer();

      if (_format == 'JSON') {
        buffer.writeln('[');
        for (int i = 0; i < messages.length; i++) {
          final ChatMessage m = messages[i];
          buffer.write('  {');
          buffer.write('"text": "${m.content}", ');
          buffer.write('"role": "${m.role}"');
          if (_includeTimestamps) buffer.write(', "time": "${m.timestamp}"');
          buffer.write('}');
          if (i < messages.length - 1)
            buffer.writeln(',');
          else
            buffer.writeln();
        }
        buffer.write(']');
      } else {
        for (final ChatMessage m in messages) {
          if (_includeTimestamps) buffer.write('[${m.timestamp}] ');
          if (_includeUserLabels)
            buffer.write(
              '${m.role == "user" ? "You" : WaifuProfiles.current.name}: ',
            );
          buffer.writeln(m.content);
          buffer.writeln();
        }
      }

      final String exported = buffer.toString();
      final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
      await Clipboard.setData(ClipboardData(text: exported));
      messenger.showSnackBar(
        // TODO(i18n): Wrap with AppLocalizations
        SnackBar(
          content: Text(
            'Chat exported to clipboard!',
            style: GoogleFonts.outfit(color: theme.colorScheme.onPrimary),
          ),
          backgroundColor: theme.colorScheme.primary,
        ),
      );
    } catch (e, st) {
      AppLogger.error('ExportChat', 'export failed', e, st);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        // TODO(i18n): Wrap with AppLocalizations
        SnackBar(
          content: Text('Error: $e', style: GoogleFonts.outfit()),
          backgroundColor: tokens.glowColor,
        ),
      );
    }
  }
}
