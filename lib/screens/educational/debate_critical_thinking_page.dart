import 'package:anime_waifu/widgets/list_skeleton.dart';
import 'package:anime_waifu/services/educational/debate_critical_thinking_service.dart';
import 'package:anime_waifu/utils/ai_feedback_l10n.dart';
import 'package:anime_waifu/utils/draft_store.dart';
import 'package:anime_waifu/utils/o2_async_utils.dart';
import 'package:anime_waifu/utils/share_helper.dart';
import 'package:anime_waifu/widgets/common/app_tag.dart';
import 'package:anime_waifu/widgets/common/keep_alive_wrapper.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class DebateCriticalThinkingPage extends StatefulWidget {
  const DebateCriticalThinkingPage({super.key});

  @override
  State<DebateCriticalThinkingPage> createState() =>
      _DebateCriticalThinkingPageState();
}

class _DebateCriticalThinkingPageState extends State<DebateCriticalThinkingPage>
    with SingleTickerProviderStateMixin {
  final _service = DebateCriticalThinkingService.instance;
  late final TabController _tabs;
  final _topicCtrl = TextEditingController();
  final _claimCtrl = TextEditingController();
  final _reasoningCtrl = TextEditingController();
  DebateCategory _category = DebateCategory.technology;
  DifficultyLevel _difficulty = DifficultyLevel.intermediate;
  DebateTopic? _selectedTopic;
  bool _loading = true;
  bool _ready = false; // Y8: true once service.initialize() completed.
  bool _addingArgument = false; // Y7: loading guard for _addArgument.
  DateTime? _lastAddAt; // Y7: debounce window.
  final _topicFormKey = GlobalKey<FormState>(); // Y6
  final _argFormKey = GlobalKey<FormState>(); // Y6
  final _draftDebouncer = Debouncer(
    delay: const Duration(milliseconds: 500),
  ); // Y10

  // Y2: rotating topic suggestions instead of one hardcoded hint.
  static const _topicHints = [
    'e.g. AI will replace most jobs by 2040',
    'e.g. Social media strengthens democracy',
    'e.g. Space exploration is worth the cost',
    'e.g. Exams measure true understanding',
  ];
  int _hintIndex = 0;
  Timer? _hintTimer;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _hintTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (mounted)
        setState(() => _hintIndex = (_hintIndex + 1) % _topicHints.length);
    });
    _topicCtrl.addListener(_scheduleDraftSave);
    _claimCtrl.addListener(_scheduleDraftSave);
    _reasoningCtrl.addListener(_scheduleDraftSave);
    _restoreDrafts(); // Y10
    _load();
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    _draftDebouncer.dispose();
    _tabs.dispose();
    _topicCtrl.dispose();
    _claimCtrl.dispose();
    _reasoningCtrl.dispose();
    super.dispose();
  }

  // Y8: never let getTopics()/getArguments() throw StateError pre-init.
  List<DebateTopic> _safeTopics() {
    if (!_ready) return const [];
    try {
      return _service.getTopics();
    } on StateError {
      return const [];
    }
  }

  List<Argument> _safeArguments(String topicId) {
    if (!_ready) return const [];
    try {
      return _service.getArguments(topicId: topicId);
    } on StateError {
      return const [];
    }
  }

  // Y10: debounced local draft persistence; cleared on successful submit.
  void _scheduleDraftSave() {
    _draftDebouncer.run(() {
      DraftStore.save('debate_topic', _topicCtrl.text);
      DraftStore.save('debate_claim', _claimCtrl.text);
      DraftStore.save('debate_reasoning', _reasoningCtrl.text);
    });
  }

  Future<void> _restoreDrafts() async {
    final results = await Future.wait([
      DraftStore.load('debate_topic'),
      DraftStore.load('debate_claim'),
      DraftStore.load('debate_reasoning'),
    ]);
    if (!mounted) return;
    var restored = false;
    if ((results[0] ?? '').isNotEmpty) {
      _topicCtrl.text = results[0]!;
      restored = true;
    }
    if ((results[1] ?? '').isNotEmpty) {
      _claimCtrl.text = results[1]!;
      restored = true;
    }
    if ((results[2] ?? '').isNotEmpty) {
      _reasoningCtrl.text = results[2]!;
      restored = true;
    }
    // Y14: localized restore confirmation.
    if (restored && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            aiFeedbackMessage(context, AiFeedbackKey.draftRestored),
          ),
        ),
      );
    }
  }

  Future<void> _load() async {
    try {
      await _service.initialize();
    } catch (_) {
      // Y14: localized load-failure copy.
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(aiFeedbackMessage(context, AiFeedbackKey.loadFailed)),
          ),
        );
      }
    }
    if (mounted) {
      setState(() {
        _loading = false;
        _ready = true; // Y8
        final topics = _safeTopics();
        if (topics.isNotEmpty) _selectedTopic ??= topics.first;
      });
    }
  }

  Future<void> _createTopic() async {
    // Y3+Y6: dropdown + text validation via FormState.
    if (!(_topicFormKey.currentState?.validate() ?? false)) return;
    HapticGate.run(HapticFeedback.mediumImpact);
    final topic = await _service.createDebateTopic(
      title: _topicCtrl.text.trim(),
      description: 'Practice debate topic',
      category: _category,
      difficulty: _difficulty,
      position: 'For',
      keyPoints: const ['Define terms', 'Use evidence', 'Address objections'],
    );
    _topicCtrl.clear();
    await DraftStore.clear('debate_topic'); // Y10
    if (mounted) setState(() => _selectedTopic = topic);
  }

  Future<void> _addArgument(double confidence) async {
    // Y7: debounce + loading guard against duplicate taps.
    if (_addingArgument) return;
    final now = DateTime.now();
    if (_lastAddAt != null &&
        now.difference(_lastAddAt!) < const Duration(milliseconds: 800)) {
      return;
    }
    // Y6: validate claim/reasoning before submission.
    if (!(_argFormKey.currentState?.validate() ?? false)) return;
    final topics = _safeTopics(); // Y8
    final topic = _selectedTopic ?? (topics.isEmpty ? null : topics.first);
    if (topic == null) return;
    _lastAddAt = now;
    setState(() => _addingArgument = true);
    HapticGate.run(HapticFeedback.selectionClick);
    try {
      await _service.addArgument(
        topicId: topic.id,
        claim: _claimCtrl.text.trim(),
        evidence: const ['Supporting evidence'],
        reasoning: _reasoningCtrl.text.trim(),
        type: ArgumentType.supporting,
        confidence: confidence,
      );
      _claimCtrl.clear();
      _reasoningCtrl.clear();
      await DraftStore.clear('debate_claim'); // Y10
      await DraftStore.clear('debate_reasoning');
      if (mounted) setState(() => _selectedTopic = topic);
    } finally {
      if (mounted) setState(() => _addingArgument = false);
    }
  }

  // Y15: share/export debate arguments via shared ShareHelper.
  Future<void> _shareTopic() async {
    final topics = _safeTopics();
    final topic = _selectedTopic ?? (topics.isEmpty ? null : topics.first);
    if (topic == null) return;
    final arguments = _safeArguments(topic.id);
    final buf = StringBuffer('${topic.title}\n');
    for (final a in arguments) {
      buf.writeln('• ${a.claim} (${a.logicalValidity.toStringAsFixed(1)}/10)');
    }
    final ok = await ShareHelper.shareText(
      buf.toString(),
      subject: topic.title,
    );
    // Y14: localized share confirmation.
    if (ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(aiFeedbackMessage(context, AiFeedbackKey.shareDone)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final topics = _safeTopics(); // Y8
    final topic = _selectedTopic ?? (topics.isEmpty ? null : topics.first);
    final arguments = topic == null
        ? <Argument>[]
        : _safeArguments(topic.id); // Y8

    return Scaffold(
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [cs.error, cs.tertiary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        title: Text(
          'Debate & Critical Thinking',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            color: cs.onError,
          ),
        ),
        iconTheme: IconThemeData(color: cs.onError),
        actions: [
          // Y15: share/export debate arguments.
          IconButton(
            icon: const Icon(Icons.share_rounded),
            tooltip: 'Share arguments',
            onPressed: topic == null ? null : _shareTopic,
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          labelColor: cs.onError,
          unselectedLabelColor: cs.onError.withValues(alpha: 153 / 255.0),
          indicatorColor: cs.onError,
          tabs: const [
            Tab(text: 'Topics'),
            Tab(text: 'Argue'),
            Tab(text: 'Tips'),
          ],
        ),
      ),
      // Y13: keyboard-aware bottom padding so inputs are never covered.
      body: _loading
          ? const ListSkeleton()
          : Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: TabBarView(
                controller: _tabs,
                children: [
                  // Y1: keep tab form state alive across switches.
                  KeepAliveTab(
                    child: _TopicsTab(
                      topics: topics,
                      selected: topic,
                      category: _category,
                      difficulty: _difficulty,
                      topicCtrl: _topicCtrl,
                      formKey: _topicFormKey, // Y6
                      hint: _topicHints[_hintIndex], // Y2
                      onCategoryChanged: (c) => setState(() => _category = c),
                      onDifficultyChanged: (d) =>
                          setState(() => _difficulty = d),
                      onTopicSelected: (t) =>
                          setState(() => _selectedTopic = t),
                      onCreate: _createTopic,
                      service: _service,
                    ),
                  ),
                  KeepAliveTab(
                    child: _ArgumentsTab(
                      topic: topic,
                      arguments: arguments,
                      claimCtrl: _claimCtrl,
                      reasoningCtrl: _reasoningCtrl,
                      formKey: _argFormKey, // Y6
                      busy: _addingArgument, // Y7
                      onAdd: _addArgument,
                      service: _service,
                    ),
                  ),
                  KeepAliveTab(child: _TipsTab(service: _service)),
                ],
              ),
            ),
    );
  }
}

class _TopicsTab extends StatelessWidget {
  final List<DebateTopic> topics;
  final DebateTopic? selected;
  final DebateCategory category;
  final DifficultyLevel difficulty;
  final TextEditingController topicCtrl;
  final GlobalKey<FormState> formKey; // Y6
  final String hint; // Y2: rotating suggestion driven by parent timer.
  final ValueChanged<DebateCategory> onCategoryChanged;
  final ValueChanged<DifficultyLevel> onDifficultyChanged;
  final ValueChanged<DebateTopic> onTopicSelected;
  final VoidCallback onCreate;
  final DebateCriticalThinkingService service;

  const _TopicsTab({
    required this.topics,
    required this.selected,
    required this.category,
    required this.difficulty,
    required this.topicCtrl,
    required this.formKey,
    required this.hint,
    required this.onCategoryChanged,
    required this.onDifficultyChanged,
    required this.onTopicSelected,
    required this.onCreate,
    required this.service,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          color: cs.errorContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              service.getDebateInsights(),
              style: GoogleFonts.outfit(color: cs.onErrorContainer),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: formKey, // Y6
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'New Debate Topic',
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Y6+Y12: validated field with clear (X) button.
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: topicCtrl,
                    builder: (_, value, child) => TextFormField(
                      controller: topicCtrl,
                      decoration: InputDecoration(
                        labelText: 'Topic statement',
                        hintText: hint, // Y2
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        suffixIcon: value.text.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 18),
                                tooltip: 'Clear topic',
                                onPressed: topicCtrl.clear,
                              ),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<DebateCategory>(
                          value: category,
                          // Y3: require an explicit selection before submit.
                          validator: (v) =>
                              v == null ? 'Select a category' : null,
                          decoration: InputDecoration(
                            labelText: 'Category',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          items: DebateCategory.values
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(
                                    c.label,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) onCategoryChanged(v);
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<DifficultyLevel>(
                          value: difficulty,
                          // Y3: require an explicit selection before submit.
                          validator: (v) =>
                              v == null ? 'Select a difficulty' : null,
                          decoration: InputDecoration(
                            labelText: 'Difficulty',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          items: DifficultyLevel.values
                              .map(
                                (d) => DropdownMenuItem(
                                  value: d,
                                  child: Text(d.name),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) onDifficultyChanged(v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: onCreate,
                      icon: const Icon(Icons.add_rounded),
                      label: Text(
                        'Create Topic',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (topics.isEmpty)
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(
                    Icons.forum_outlined,
                    size: 48,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No topics yet',
                    style: GoogleFonts.outfit(fontSize: 16, color: Colors.grey),
                  ),
                  Text(
                    'Create a debate topic to start practicing',
                    style: GoogleFonts.outfit(color: Colors.grey),
                  ),
                ],
              ),
            ),
          )
        else ...[
          Text(
            'Your Topics',
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          ...topics.map((t) {
            final isSelected = selected?.id == t.id;
            return Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: isSelected
                    ? BorderSide(color: cs.error, width: 2)
                    : BorderSide.none,
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  HapticGate.run(HapticFeedback.selectionClick);
                  onTopicSelected(t);
                },
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              t.title,
                              style: GoogleFonts.outfit(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          if (isSelected)
                            Icon(Icons.check_circle_rounded, color: cs.error),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        // Y4: shared AppTag instead of private _Tag.
                        children: [
                          AppTag(t.category.label),
                          AppTag(t.difficulty.name),
                          AppTag('${t.arguments.length} args'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ],
    );
  }
}

class _ArgumentsTab extends StatefulWidget {
  final DebateTopic? topic;
  final List<Argument> arguments;
  final TextEditingController claimCtrl;
  final TextEditingController reasoningCtrl;
  final GlobalKey<FormState> formKey; // Y6
  final bool busy; // Y7: true while _addArgument is in flight.
  final void Function(double confidence) onAdd;
  final DebateCriticalThinkingService service;

  const _ArgumentsTab({
    required this.topic,
    required this.arguments,
    required this.claimCtrl,
    required this.reasoningCtrl,
    required this.formKey,
    required this.busy,
    required this.onAdd,
    required this.service,
  });

  @override
  State<_ArgumentsTab> createState() => _ArgumentsTabState();
}

class _ArgumentsTabState extends State<_ArgumentsTab> {
  /// Self-assessed confidence in the claim being written. Defaults to a neutral
  /// 50% — the page used to hardcode 0.7, which presented an invented number to
  /// the user as if it had been measured.
  double confidence = 0.5;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (widget.topic == null)
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            color: cs.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.info_outline_rounded, color: cs.onErrorContainer),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Select a topic first',
                      style: GoogleFonts.outfit(color: cs.onErrorContainer),
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            color: cs.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(Icons.forum_rounded),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.topic!.title,
                      style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 16),
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: widget.formKey, // Y6
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Build an Argument',
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  // Y7: loading overlay bar while the argument is analyzed.
                  if (widget.busy) ...[
                    const SizedBox(height: 12),
                    const LinearProgressIndicator(),
                  ],
                  const SizedBox(height: 12),
                  // Y6+Y12: validated claim with clear (X) button.
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: widget.claimCtrl,
                    builder: (_, value, child) => TextFormField(
                      controller: widget.claimCtrl,
                      decoration: InputDecoration(
                        labelText: 'Your claim',
                        hintText: 'State your position clearly',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        suffixIcon: value.text.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 18),
                                tooltip: 'Clear claim',
                                onPressed: widget.claimCtrl.clear,
                              ),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Y6+Y12: validated reasoning with clear (X) button.
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: widget.reasoningCtrl,
                    builder: (_, value, child) => TextFormField(
                      controller: widget.reasoningCtrl,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Reasoning & evidence',
                        alignLabelWithHint: true,
                        hintText: 'Explain why your claim is valid',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        suffixIcon: value.text.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 18),
                                tooltip: 'Clear reasoning',
                                onPressed: widget.reasoningCtrl.clear,
                              ),
                      ),
                      validator: (v) => (v == null || v.trim().length < 10)
                          ? 'Add at least 10 characters'
                          : null,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Semantics(
                    label:
                        'How confident are you in this argument? '
                        '${(confidence * 100).round()} percent',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'How confident are you?',
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: Slider(
                                value: confidence,
                                divisions: 10,
                                label: '${(confidence * 100).round()}%',
                                onChanged: (v) =>
                                    setState(() => confidence = v),
                              ),
                            ),
                            SizedBox(
                              width: 44,
                              child: Text(
                                '${(confidence * 100).round()}%',
                                textAlign: TextAlign.end,
                                style: GoogleFonts.outfit(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'Your own self-assessment, not a measured score. '
                          'Rate how strongly you believe the claim before you '
                          'go looking for counter-arguments.',
                          style: GoogleFonts.outfit(
                            fontSize: 11,
                            color: cs.onSurfaceVariant,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      // Y7: disabled while busy to prevent duplicates.
                      onPressed: (widget.topic != null && !widget.busy)
                          ? () => widget.onAdd(confidence)
                          : null,
                      icon: widget.busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.fact_check_rounded),
                      label: Text(
                        // Y14: localized in-flight copy.
                        widget.busy
                            ? aiFeedbackMessage(
                                context,
                                AiFeedbackKey.generating,
                              )
                            : 'Analyze Argument',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (widget.arguments.isNotEmpty) ...[
          Text(
            'Arguments (${widget.arguments.length})',
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          // Y5: pass only the argument ID so a single card expansion
          // doesn't rebuild siblings holding whole Argument objects.
          ...widget.arguments.map(
            (arg) =>
                _ArgumentCard(argumentId: arg.id, service: widget.service),
          ),
        ],
      ],
    );
  }
}

class _ArgumentCard extends StatefulWidget {
  // Y5: ID only — the card resolves its own snapshot so list rebuilds
  // don't push whole Argument objects into every sibling.
  final String argumentId;
  final DebateCriticalThinkingService service;

  const _ArgumentCard({required this.argumentId, required this.service});

  @override
  State<_ArgumentCard> createState() => _ArgumentCardState();
}

class _ArgumentCardState extends State<_ArgumentCard> {
  bool _expanded = false;

  Argument? _lookup() {
    try {
      return widget.service.getArguments().firstWhere(
        (a) => a.id == widget.argumentId,
      );
    } on StateError {
      return null; // Y8: service not ready or argument removed.
    }
  }

  String _feedback(String id) {
    try {
      return widget.service.getArgumentFeedback(id);
    } on StateError {
      // Y8+Y14: localized fallback instead of a red screen.
      return aiFeedbackMessage(context, AiFeedbackKey.loadFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final argument = _lookup();
    if (argument == null) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    final validity = argument.logicalValidity;
    final confidence = argument.confidence.clamp(0.0, 1.0);
    final color = validity >= 7
        ? Colors.green
        : validity >= 5
        ? Colors.orange
        : Colors.red;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          HapticGate.run(HapticFeedback.selectionClick);
          setState(() => _expanded = !_expanded);
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      argument.claim,
                      style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 30 / 255.0),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${validity.toStringAsFixed(1)}/10',
                      style: GoogleFonts.outfit(
                        color: color,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _expanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    color: cs.onSurface.withValues(alpha: 153 / 255.0),
                  ),
                ],
              ),
              // Y11: animated expand/collapse instead of nested if.
              AnimatedCrossFade(
                firstChild: const SizedBox(width: double.infinity),
                secondChild: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),
                    const Divider(),
                    const SizedBox(height: 8),
                    // Y9: accessible confidence gauge with Semantics.
                    Semantics(
                      label: 'Confidence ${(confidence * 100).round()} percent',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Confidence ${(confidence * 100).round()}%',
                                style: GoogleFonts.outfit(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: LinearProgressIndicator(
                                  value: confidence,
                                  minHeight: 8,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _feedback(argument.id),
                      style: GoogleFonts.outfit(fontSize: 13),
                    ),
                  ],
                ),
                crossFadeState: _expanded
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                duration: const Duration(milliseconds: 200),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TipsTab extends StatelessWidget {
  final DebateCriticalThinkingService service;

  const _TipsTab({required this.service});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tips = service.getCriticalThinkingTips();
    final lines = tips.split('\n').where((l) => l.trim().isNotEmpty).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          color: cs.tertiaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lines.isNotEmpty ? lines.first : 'Tips',
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: cs.onTertiaryContainer,
                  ),
                ),
                const SizedBox(height: 12),
                ...lines.skip(1).map((line) {
                  final tip = line.startsWith('• ') ? line.substring(2) : line;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.psychology_outlined,
                          size: 18,
                          color: cs.onTertiaryContainer.withValues(
                            alpha: 180 / 255.0,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            tip,
                            style: GoogleFonts.outfit(
                              color: cs.onTertiaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
