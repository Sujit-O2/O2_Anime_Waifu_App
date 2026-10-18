import 'dart:async';
import 'package:anime_waifu/core/prefs_keys.dart';

import 'package:flutter/material.dart';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/services/ai_personalization/ai_copilot_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/core/snackbar_helpers.dart';
import 'package:anime_waifu/widgets/ai_provenance_badge.dart';

/// AI Copilot — thin UI over [AICopilotService].
///
/// The page used to be a stub: the switch flipped a local bool and "Get
/// Suggestion" echoed the input back. Both now talk to the real service, and
/// every call is guarded — [AICopilotService] writes through `PrefsCache` and
/// only after [AICopilotService.initialize] has run, so an uninitialised
/// prefs cache or a failed init surfaces as an honest error instead of a
/// `LateInitializationError` crash or a fake result.
class AiCopilotPage extends StatefulWidget {
  const AiCopilotPage({super.key});

  @override
  State<AiCopilotPage> createState() => _AiCopilotPageState();
}

class _AiCopilotPageState extends State<AiCopilotPage> {
  final _controller = TextEditingController();
  final AICopilotService _service = AICopilotService();

  bool _ready = false;
  bool _loading = true;
  bool _asking = false;
  bool _isActive = true;
  String _error = '';
  String _suggestion = '';
  String _suggestionSource = '';
  String _suggestionReason = '';
  SentimentAnalysis? _sentiment;
  CopilotRelationshipLevel? _relationship;
  Map<String, dynamic> _stats = const {};
  List<String> _learnedTopics = const [];
  Map<String, String> _learnedReasons = const {};

  @override
  void initState() {
    super.initState();
    unawaited(_init());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      _isActive = PrefsCache.getBool(PrefsKeys.aiCopilotEnabled) ?? true;
      await _service.initialize();
      if (!mounted) return;
      setState(() {
        _ready = true;
        _loading = false;
      });
      await _refresh();
    } catch (e, st) {
      AppLogger.error('AiCopilotPage', 'initialise failed', e, st);
      if (!mounted) return;
      setState(() {
        _ready = false;
        _loading = false;
        _error =
            'The copilot could not start on this device right now, so nothing '
            'is being tracked or suggested.';
      });
    }
  }

  Future<void> _refresh() async {
    if (!_ready) return;
    try {
      final relationship = await _service.getRelationshipLevel();
      final stats = await _service.getStatistics();
      if (!mounted) return;
      setState(() {
        _relationship = relationship;
        _stats = stats;
        _learnedTopics = _service.getPersonalizedRecommendations(count: 6);
        _learnedReasons = {
          for (final rec
              in _service.getPersonalizedRecommendationsWithReasons(count: 6))
            rec.topic: rec.reason,
        };
      });
    } catch (e, st) {
      AppLogger.error('AiCopilotPage', 'refresh failed', e, st);
      if (!mounted) return;
      setState(() => _error = 'Could not read your copilot profile.');
    }
  }

  Future<void> _setActive(bool value) async {
    final previous = _isActive;
    setState(() => _isActive = value);
    try {
      await PrefsCache.instance.setBool(PrefsKeys.aiCopilotEnabled, value);
    } catch (e, st) {
      AppLogger.error('AiCopilotPage', 'could not persist toggle', e, st);
      if (!mounted) return;
      setState(() => _isActive = previous);
      if (mounted) {
        showErrorSnackbar(context, 'Could not save that setting.');
      }
    }
  }

  /// Real suggestion from the service, driven by the mood the service itself
  /// reads out of the typed text.
  Future<void> _getSuggestion() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      if (!mounted) return;
      showErrorSnackbar(context, 'Type what you want a suggestion for first.');
      return;
    }
    if (!_isActive) {
      if (!mounted) return;
      showErrorSnackbar(
        context,
        'Copilot is off. Turn it on to get suggestions.',
      );
      return;
    }
    if (!_ready || _asking) return;

    setState(() {
      _asking = true;
      _error = '';
      _suggestion = '';
      _suggestionSource = '';
      _suggestionReason = '';
    });

    try {
      final sentiment = _service.analyzeSentiment(text);
      final suggestion = await _service.generateProactiveSuggestion(
        currentTime: DateTime.now(),
        currentMood: sentiment.category.name,
        currentActivity: 'copilot',
      );
      await _service.recordMessage(
        userMessage: text,
        copilotResponse: suggestion.message,
        sentiment: sentiment,
      );
      if (!mounted) return;
      setState(() {
        _sentiment = sentiment;
        _suggestion = suggestion.message;
        _suggestionSource = suggestion.category;
        _suggestionReason = suggestion.reason;
        _asking = false;
      });
      await _refresh();
    } catch (e, st) {
      AppLogger.error('AiCopilotPage', 'suggestion failed', e, st);
      if (!mounted) return;
      setState(() {
        _asking = false;
        _error = 'The suggestion could not be generated. Nothing was recorded.';
      });
    }
  }

  /// Records that the user found a topic useful, which is what
  /// [AICopilotService.getPersonalizedRecommendations] ranks on.
  Future<void> _learnTopic(String topic) async {
    try {
      await _service.learnPreference(topic: topic, score: 0.8);
      await _refresh();
      if (!mounted) return;
      showSuccessSnackbar(context, 'Noted — "$topic" now ranks higher.');
    } catch (e, st) {
      AppLogger.error('AiCopilotPage', 'learnPreference failed', e, st);
      if (!mounted) return;
      showErrorSnackbar(context, 'Could not save that preference.');
    }
  }

  Future<void> _showProfile() async {
    if (!_ready) return;
    try {
      final profile = await _service.exportPersonalityProfile();
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (BuildContext sheetContext) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: SingleChildScrollView(
            child: SelectableText(
              profile,
              style: const TextStyle(fontSize: 12, height: 1.4),
            ),
          ),
        ),
      );
    } catch (e, st) {
      AppLogger.error(
        'AiCopilotPage',
        'exportPersonalityProfile failed',
        e,
        st,
      );
      if (!mounted) return;
      showErrorSnackbar(context, 'Could not export your copilot profile.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('🧠 AI Copilot'),
        backgroundColor: Colors.indigo,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : !_ready
          ? _ErrorState(message: _error, onRetry: _init)
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: ListTile(
                    title: const Text('Copilot Status'),
                    subtitle: Text(
                      _isActive
                          ? 'On — it may use your messages to rank suggestions.'
                          : 'Off — no messages are recorded and no suggestions '
                                'are generated.',
                    ),
                    isThreeLine: true,
                    trailing: Switch(value: _isActive, onChanged: _setActive),
                  ),
                ),
                if (_error.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      _error,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                const SizedBox(height: 16),
                TextField(
                  controller: _controller,
                  decoration: const InputDecoration(
                    labelText: 'Ask Copilot',
                    helperText:
                        'Reads the mood in your text and turns it into one '
                        'suggestion. Nothing leaves your device.',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _isActive && !_asking ? _getSuggestion : null,
                  icon: _asking
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.lightbulb_outline_rounded),
                  label: Text(_asking ? 'Thinking…' : 'Get Suggestion'),
                ),
                if (_suggestion.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Suggestion · $_suggestionSource',
                            style: theme.textTheme.labelMedium,
                          ),
                          const SizedBox(height: 8),
                          AiProvenanceBadge(
                            source: MessageSource.aiGenerated,
                            reason: _suggestionReason.isEmpty
                                ? null
                                : _suggestionReason,
                          ),
                          const SizedBox(height: 8),
                          Text(_suggestion),
                          if (_sentiment != null) ...[
                            const Divider(height: 24),
                            Text(
                              'Tone read from your words: '
                              '${_sentiment!.category.name} '
                              '(keyword score '
                              '${(_sentiment!.score * 100).round()}%)',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                _ProfileCard(
                  relationship: _relationship,
                  stats: _stats,
                  learnedTopics: _learnedTopics,
                  learnedReasons: _learnedReasons,
                  onLearn: _learnTopic,
                  onShowProfile: _showProfile,
                ),
              ],
            ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.relationship,
    required this.stats,
    required this.learnedTopics,
    required this.learnedReasons,
    required this.onLearn,
    required this.onShowProfile,
  });

  final CopilotRelationshipLevel? relationship;
  final Map<String, dynamic> stats;
  final List<String> learnedTopics;
  final Map<String, String> learnedReasons;
  final Future<void> Function(String topic) onLearn;
  final Future<void> Function() onShowProfile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final level = relationship?.level;
    final points = relationship?.points;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'What the copilot has stored',
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            Text(
              level == null
                  ? 'Nothing stored yet.'
                  : 'Level $level · $points points · '
                        '${stats['total_messages'] ?? 0} recorded messages · '
                        '${stats['unique_topics'] ?? 0} topics seen',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Text(
              'Topics it currently favours',
              style: theme.textTheme.labelMedium,
            ),
            const SizedBox(height: 6),
            if (learnedTopics.isEmpty)
              Text(
                'Nothing yet — ask for a suggestion to start building this up.',
                style: theme.textTheme.bodySmall,
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: learnedTopics
                    .map(
                      (String topic) => ActionChip(
                        label: Text(topic),
                        tooltip: learnedReasons[topic] != null
                            ? '${learnedReasons[topic]} Tap to prioritise it further.'
                            : 'Tell the copilot you want more of "$topic"',
                        onPressed: () => onLearn(topic),
                      ),
                    )
                    .toList(),
              ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: onShowProfile,
                icon: const Icon(Icons.description_outlined, size: 18),
                label: const Text('Show the full profile it holds'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.cloud_off_rounded, size: 40),
          const SizedBox(height: 12),
          Text(message),
          const SizedBox(height: 12),
          FilledButton.tonal(
            onPressed: onRetry,
            child: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}
