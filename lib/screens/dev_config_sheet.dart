import 'package:anime_waifu/core/constants.dart';
import 'package:flutter/material.dart';
import 'package:anime_waifu/config/app_themes.dart';

class DevConfigSheet extends StatefulWidget {
  final String initialApiKey;
  final String initialModel;
  final String initialApiUrl;
  final String initialSystemQuery;
  final String initialWakeKey;
  final String initialTtsApiKey;
  final String initialTtsModel;
  final String initialTtsVoice;
  final String initialBrevoApiKey;

  final Future<void> Function(Map<String, String> values) onSave;
  final Future<void> Function() onClear;

  const DevConfigSheet({
    super.key,
    required this.initialApiKey,
    required this.initialModel,
    required this.initialApiUrl,
    required this.initialSystemQuery,
    required this.initialWakeKey,
    required this.initialTtsApiKey,
    required this.initialTtsModel,
    required this.initialTtsVoice,
    required this.initialBrevoApiKey,
    required this.onSave,
    required this.onClear,
  });

  @override
  State<DevConfigSheet> createState() => _DevConfigSheetState();
}

class _DevConfigSheetState extends State<DevConfigSheet> {
  late final TextEditingController _keyController;
  late final TextEditingController _modelController;
  late final TextEditingController _urlController;
  late final TextEditingController _queryController;
  late final TextEditingController _wakeKeyController;
  late final TextEditingController _ttsApiController;
  late final TextEditingController _ttsModelController;
  late final TextEditingController _ttsVoiceController;
  late final TextEditingController _brevoApiController;

  // Popular Groq-compatible models — default 120b first in all areas
  static const _quickModels = [
    'openai/gpt-oss-120b',
    'openai/gpt-oss-20b',
    'meta-llama/llama-4-maverick-17b-128e-instruct',
    'meta-llama/llama-4-scout-17b-16e-instruct',
    'llama-3.3-70b-versatile',
    'qwen/qwen3-32b',
    'moonshotai/kimi-k2-instruct',
    'deepseek-r1-distill-llama-70b',
    'compound-beta',
  ];

  @override
  void initState() {
    super.initState();
    _keyController = TextEditingController(text: widget.initialApiKey);
    _modelController = TextEditingController(text: widget.initialModel);
    _urlController = TextEditingController(text: widget.initialApiUrl);
    _queryController = TextEditingController(text: widget.initialSystemQuery);
    _wakeKeyController = TextEditingController(text: widget.initialWakeKey);
    _ttsApiController = TextEditingController(text: widget.initialTtsApiKey);
    _ttsModelController = TextEditingController(text: widget.initialTtsModel);
    _ttsVoiceController = TextEditingController(text: widget.initialTtsVoice);
    _brevoApiController =
        TextEditingController(text: widget.initialBrevoApiKey);
  }

  @override
  void dispose() {
    _keyController.dispose();
    _modelController.dispose();
    _urlController.dispose();
    _queryController.dispose();
    _wakeKeyController.dispose();
    _ttsApiController.dispose();
    _ttsModelController.dispose();
    _ttsVoiceController.dispose();
    _brevoApiController.dispose();
    super.dispose();
  }

  Map<String, String> _getValues() => {
        'apiKey': _keyController.text.trim(),
        'model': _modelController.text.trim(),
        'apiUrl': _urlController.text.trim(),
        'systemQuery': _queryController.text.trim(),
        'wakeKey': _wakeKeyController.text.trim(),
        'ttsApiKey': _ttsApiController.text.trim(),
        'ttsModel': _ttsModelController.text.trim(),
        'ttsVoice': _ttsVoiceController.text.trim(),
        'brevoApiKey': _brevoApiController.text.trim(),
      };

  InputDecoration _dec(String label, String hint) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.30)),
      labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
      enabledBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.24)),
      ),
    );
  }

  Widget _sectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.54),
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _exampleBox(String text) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white12),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.60),
          fontSize: 11,
          fontFamily: 'monospace',
        ),
      ),
    );
  }

  /// Quick-pick model chip row — tap to instantly fill the model field.
  Widget _modelPicker(AppDesignTokens tokens) {
    return AnimatedBuilder(
      animation: _modelController,
      builder: (context, _) {
        final current = _modelController.text.trim();
        return Wrap(
          spacing: 6,
          runSpacing: 6,
          children: _quickModels.map((model) {
            final selected = current == model;
            return GestureDetector(
              onTap: () {
                setState(() => _modelController.text = model);
                _modelController.selection = TextSelection.fromPosition(
                  TextPosition(offset: model.length),
                );
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: selected
                      ? tokens.glowColor.withValues(alpha: 0.85)
                      : Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: selected
                        ? tokens.glowColor
                        : Colors.white.withValues(alpha: 0.18),
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: Text(
                  // Show shortened name — only last segment after '/'
                  model.contains('/') ? model.split('/').last : model,
                  style: TextStyle(
                    color: selected
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.75),
                    fontSize: 11,
                    fontWeight:
                        selected ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, bottom + 16),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Developer Config',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Leave fields empty to use default .env values.',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.54), fontSize: 12),
            ),
            const SizedBox(height: 12),
            _sectionTitle(
              'Chat API',
              'Main LLM for chat completions',
            ),
            _exampleBox(
              'API Key: gsk_xxx...\n'
              'Model: meta-llama/llama-4-maverick-17b-128e-instruct\n'
              'URL: ${ApiConfig.groqChatUrl}',
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _keyController,
              style: const TextStyle(color: Colors.white),
              decoration: _dec(
                  'Chat API Key', 'gsk_xxx... (Groq/OpenAI-compatible)'),
            ),
            const SizedBox(height: 14),

            // ── Model picker ──────────────────────────────────────────────
            Text(
              'Chat Model',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 8),
            _modelPicker(tokens),
            const SizedBox(height: 10),
            TextField(
              controller: _modelController,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: _dec(
                'Custom model name',
                'Type any model ID, e.g. openai/gpt-oss-120b',
              ),
              onChanged: (_) => setState(() {}), // refresh chip highlight
            ),
            // ─────────────────────────────────────────────────────────────

            const SizedBox(height: 10),
            TextField(
              controller: _urlController,
              style: const TextStyle(color: Colors.white),
              decoration: _dec(
                'Chat URL',
                ApiConfig.groqChatUrl,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _queryController,
              style: const TextStyle(color: Colors.white),
              decoration: _dec('System Prompt Override', 'Leave empty for default'),
            ),
            const SizedBox(height: 10),
            _sectionTitle(
              'Wake Word',
              'Picovoice wake word detection',
            ),
            _exampleBox(
              'AccessKey: your-picovoice-key',
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _wakeKeyController,
              style: const TextStyle(color: Colors.white),
              decoration: _dec('Wake Word Key', 'Picovoice AccessKey'),
            ),
            const SizedBox(height: 10),
            _sectionTitle(
              'Text-to-Speech',
              'Voice synthesis service',
            ),
            _exampleBox(
              'API Key: glq_xxx...\n'
              'Model: canopylabs/orpheus-v1-english\n'
              'Voice: autumn',
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _ttsApiController,
              style: const TextStyle(color: Colors.white),
              decoration: _dec('TTS API Key', 'e.g. glq_xxx... (Gladia)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _ttsModelController,
              style: const TextStyle(color: Colors.white),
              decoration: _dec(
                'TTS Model',
                'e.g. canopylabs/orpheus-arabic-saudi',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _ttsVoiceController,
              style: const TextStyle(color: Colors.white),
              decoration: _dec('TTS Voice', 'e.g. lulwa'),
            ),
            const SizedBox(height: 10),
            _sectionTitle(
              'Email Service (Brevo)',
              'SMTP email service for notifications',
            ),
            _exampleBox(
              'BREVO_API_KEY: xkeysib-xxx',
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _brevoApiController,
              style: const TextStyle(color: Colors.white),
              decoration: _dec('Brevo API Key', 'xkeysib-xxx'),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      await widget.onClear();
                      if (context.mounted) Navigator.pop(context);
                    },
                    child: const Text('Clear'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      await widget.onSave(_getValues());
                      if (context.mounted) Navigator.pop(context);
                    },
                    child: const Text('Save'),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}

Future<void> openDevConfigSheet(
  BuildContext context, {
  required String initialApiKey,
  required String initialModel,
  required String initialApiUrl,
  required String initialSystemQuery,
  required String initialWakeKey,
  required String initialTtsApiKey,
  required String initialTtsModel,
  required String initialTtsVoice,
  required String initialBrevoApiKey,
  required Future<void> Function(Map<String, String> values) onSave,
  required Future<void> Function() onClear,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    builder: (_) => DevConfigSheet(
      initialApiKey: initialApiKey,
      initialModel: initialModel,
      initialApiUrl: initialApiUrl,
      initialSystemQuery: initialSystemQuery,
      initialWakeKey: initialWakeKey,
      initialTtsApiKey: initialTtsApiKey,
      initialTtsModel: initialTtsModel,
      initialTtsVoice: initialTtsVoice,
      initialBrevoApiKey: initialBrevoApiKey,
      onSave: onSave,
      onClear: onClear,
    ),
  );
}