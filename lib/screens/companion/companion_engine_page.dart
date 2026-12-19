import 'dart:async';
import 'dart:ui';
import 'package:anime_waifu/models/companion/companion_plan.dart';
import 'package:anime_waifu/models/companion/companion_state.dart';
import 'package:anime_waifu/services/companion/autonomous_companion_engine.dart';
import 'package:anime_waifu/services/companion/pc_bridge_service.dart';
import 'package:flutter/material.dart';

class CompanionEnginePage extends StatefulWidget {
  const CompanionEnginePage({super.key});

  @override
  State<CompanionEnginePage> createState() => _CompanionEnginePageState();
}

class _CompanionEnginePageState extends State<CompanionEnginePage> {
  final _ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    unawaited(AutonomousCompanionEngine.instance.initialize());
    unawaited(_loadPcBridge());
  }

  Future<void> _loadPcBridge() async {
    await PcBridgeService.instance.load();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0614),
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.topCenter,
                radius: 1.2,
                colors: [Color(0x332A1B3D), Color(0xFF0B0614)],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _header(context),
                Expanded(
                  child: AnimatedBuilder(
                    animation: AutonomousCompanionEngine.instance,
                    builder: (context, _) {
                      final eng = AutonomousCompanionEngine.instance;
                      final plan = eng.activePlan;
                      final state = eng.state;
                      return ListView(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                        children: [
                          if (plan == null) _newGoalCard(context),
                          if (plan != null)
                            _planCard(context, plan, state, eng),
                          const SizedBox(height: 14),
                          _pcPairingCard(context),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 4),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'O2 COMPANION',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                  fontSize: 12,
                ),
              ),
              Text(
                'Plan · Approve · Execute',
                style: TextStyle(color: Colors.white70, fontSize: 10),
              ),
            ],
          ),
          const Spacer(),
          IconButton(
            onPressed: () async {
              await AutonomousCompanionEngine.instance.stopAndClear();
              if (mounted) setState(() {});
            },
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: Colors.white54,
            ),
          ),
        ],
      ),
    );
  }

  Widget _newGoalCard(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(
              colors: [Color(0x33B57BFF), Color(0x151A1025)],
            ),
            border: Border.all(color: const Color(0x66B57BFF)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Give O2 a goal',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'e.g. "Prepare everything I need for tomorrow", "Summarize my day", "Set up a focus routine"',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: Colors.white.withOpacity(0.06),
                    border: Border.all(color: Colors.white.withOpacity(0.16)),
                  ),
                  child: TextField(
                    controller: _ctrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Tell her what to do...',
                      hintStyle: TextStyle(
                        color: Colors.white.withOpacity(0.4),
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      suffixIcon: IconButton(
                        icon: const Icon(
                          Icons.auto_awesome_rounded,
                          color: Color(0xFFB57BFF),
                        ),
                        onPressed: () async {
                          final text = _ctrl.text.trim();
                          if (text.isEmpty) return;
                          FocusScope.of(context).unfocus();
                          final messenger = ScaffoldMessenger.of(context);
                          try {
                            await AutonomousCompanionEngine.instance.createPlan(
                              text,
                            );
                            await AutonomousCompanionEngine.instance.start();
                            _ctrl.clear();
                            if (mounted) setState(() {});
                          } catch (e) {
                            messenger.showSnackBar(
                              SnackBar(content: Text('Failed: $e')),
                            );
                          }
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _chip('Prepare for tomorrow'),
                    _chip('Plan my study session'),
                    _chip('Organize reminders'),
                    _chip('Give me a daily briefing'),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _chip(String label) {
    return GestureDetector(
      onTap: () {
        _ctrl.text = label;
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: Colors.white.withOpacity(0.08),
          border: Border.all(color: Colors.white.withOpacity(0.18)),
        ),
        child: Text(
          label,
          style: const TextStyle(color: Colors.white, fontSize: 11),
        ),
      ),
    );
  }

  Widget _planCard(
    BuildContext context,
    CompanionPlan plan,
    CompanionRuntimeState state,
    AutonomousCompanionEngine eng,
  ) {
    final needsApproval =
        state.mode == CompanionMode.awaitingApproval || eng.awaitingApproval;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              colors: needsApproval
                  ? [const Color(0x33FF6B9D), const Color(0x151A1025)]
                  : [const Color(0x33B57BFF), const Color(0x151A1025)],
            ),
            border: Border.all(
              color: needsApproval
                  ? const Color(0xAAFF6B9D)
                  : const Color(0x66B57BFF),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  plan.goal,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              _affectBadge(state.affect),
                              const SizedBox(width: 6),
                              _modeBadge(state.mode),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            state.statusMessage ?? plan.reasoning,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.75),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (state.mode == CompanionMode.executing)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation(Color(0xFFB57BFF)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: state.progress.clamp(0.0, 1.0),
                    minHeight: 5,
                    backgroundColor: Colors.white.withOpacity(0.12),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      needsApproval
                          ? const Color(0xFFFF6B9D)
                          : const Color(0xFFB57BFF),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                ...plan.steps.map((s) => _stepTile(s)),
                if (needsApproval) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _btn(
                          'Approve & Continue',
                          const Color(0xFF22C55E),
                          () async {
                            await eng.approveCurrent();
                            if (mounted) setState(() {});
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _btn('Skip', Colors.white24, () async {
                          await eng.skipCurrent();
                          if (mounted) setState(() {});
                        }),
                      ),
                    ],
                  ),
                ],
                if (state.mode == CompanionMode.executing) ...[
                  const SizedBox(height: 12),
                  _btn('Pause Execution', Colors.white24, () async {
                    await eng.pause();
                    if (mounted) setState(() {});
                  }),
                ],
                if (state.mode == CompanionMode.paused && !needsApproval) ...[
                  const SizedBox(height: 12),
                  _btn('Resume Plan', const Color(0xFFB57BFF), () async {
                    await eng.resumePlan();
                    if (mounted) setState(() {});
                  }),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _modeBadge(CompanionMode m) {
    String label;
    Color color;
    switch (m) {
      case CompanionMode.idle:
        label = 'IDLE';
        color = const Color(0xFF22C55E);
        break;
      case CompanionMode.planning:
        label = 'PLANNING';
        color = const Color(0xFFB57BFF);
        break;
      case CompanionMode.executing:
        label = 'EXECUTING';
        color = const Color(0xFFB57BFF);
        break;
      case CompanionMode.awaitingApproval:
        label = 'APPROVAL';
        color = const Color(0xFFFF6B9D);
        break;
      case CompanionMode.paused:
        label = 'PAUSED';
        color = const Color(0xFFFFC107);
        break;
      case CompanionMode.error:
        label = 'ERROR';
        color = const Color(0xFFEF4444);
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: color.withOpacity(0.2),
        border: Border.all(color: color.withOpacity(0.6)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _affectBadge(CompanionAffect a) {
    final (label, icon, color) = switch (a) {
      CompanionAffect.neutral => (
        'CALM',
        Icons.favorite_rounded,
        Theme.of(context).colorScheme.primary,
      ),
      CompanionAffect.happy => (
        'HAPPY',
        Icons.sentiment_satisfied_alt_rounded,
        Colors.amberAccent,
      ),
      CompanionAffect.excited => (
        'EXCITED',
        Icons.auto_awesome_rounded,
        Colors.greenAccent,
      ),
      CompanionAffect.sleepy => (
        'SLEEPY',
        Icons.bedtime_rounded,
        Colors.indigoAccent,
      ),
      CompanionAffect.focused => (
        'FOCUSED',
        Icons.psychology_alt_rounded,
        Colors.cyanAccent,
      ),
      CompanionAffect.surprised => (
        'SURPRISED',
        Icons.sentiment_very_satisfied_rounded,
        Colors.orangeAccent,
      ),
      CompanionAffect.relaxed => (
        'RELAXED',
        Icons.self_improvement_rounded,
        Colors.lightBlueAccent,
      ),
      CompanionAffect.sad => (
        'SAD',
        Icons.sentiment_dissatisfied_rounded,
        Colors.blueGrey,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: color.withOpacity(0.2),
        border: Border.all(color: color.withOpacity(0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepTile(CompanionStep s) {
    IconData icon;
    Color color;
    switch (s.status) {
      case StepStatus.completed:
        icon = Icons.check_circle_rounded;
        color = const Color(0xFF22C55E);
        break;
      case StepStatus.running:
        icon = Icons.sync_rounded;
        color = const Color(0xFFB57BFF);
        break;
      case StepStatus.awaitingApproval:
        icon = Icons.priority_high_rounded;
        color = const Color(0xFFFF6B9D);
        break;
      case StepStatus.failed:
        icon = Icons.error_rounded;
        color = const Color(0xFFEF4444);
        break;
      case StepStatus.skipped:
        icon = Icons.skip_next_rounded;
        color = Colors.white38;
        break;
      default:
        icon = Icons.radio_button_unchecked_rounded;
        color = Colors.white38;
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
                if (s.resultSummary != null && s.resultSummary!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      s.resultSummary!,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.6),
                        fontSize: 11,
                      ),
                    ),
                  ),
                if (s.error != null && s.error!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      s.error!,
                      style: const TextStyle(
                        color: Color(0xFFEF4444),
                        fontSize: 11,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (s.requiresApproval && s.status == StepStatus.pending)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: Colors.white.withOpacity(0.08),
              ),
              child: const Text(
                'approval',
                style: TextStyle(color: Colors.white70, fontSize: 10),
              ),
            ),
        ],
      ),
    );
  }

  Widget _pcPairingCard(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(
              colors: [Color(0x33B57BFF), Color(0x151A1025)],
            ),
            border: Border.all(color: const Color(0x66B57BFF)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.computer_rounded,
                      color: Color(0xFFB57BFF),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'PC Companion (Fedora)',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    const Spacer(),
                    FutureBuilder<Map<String, dynamic>?>(
                      future: PcBridgeService.instance.health(),
                      builder: (context, snap) {
                        final ok = snap.data != null;
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color:
                                (ok ? const Color(0xFF22C55E) : Colors.white24)
                                    .withOpacity(0.2),
                          ),
                          child: Text(
                            ok ? 'Connected' : 'Not paired',
                            style: TextStyle(
                              color: ok
                                  ? const Color(0xFF22C55E)
                                  : Colors.white54,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  PcBridgeService.instance.isPaired
                      ? 'Paired with ${PcBridgeService.instance.host}:${PcBridgeService.instance.port}'
                      : 'Pair your Fedora laptop to delegate heavy tasks.',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _btn(
                        'Pair PC',
                        const Color(0xFFB57BFF),
                        () => _showPairDialog(context),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _btn('Test Connection', Colors.white24, () async {
                        final connected = await PcBridgeService.instance
                            .testConnection();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              connected
                                  ? 'Secure PC connection verified'
                                  : 'Connection failed. Check HTTPS host and token.',
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
                if (PcBridgeService.instance.isPaired) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _btn(
                          'Open Firefox',
                          Colors.white24,
                          () => _runPcAction(
                            context,
                            () => PcBridgeService.instance.runDesktopAction(
                              app: 'firefox',
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _btn(
                          'Media Play/Pause',
                          Colors.white24,
                          () => _runPcAction(
                            context,
                            () => PcBridgeService.instance.runDesktopAction(
                              mediaCommand: 'play-pause',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _btn(
                          'Run Code Task',
                          const Color(0xFF6366F1),
                          () => _showCodeTaskDialog(context),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _btn(
                          'Shared Files',
                          Colors.white24,
                          () => _showSyncFilesDialog(context),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showCodeTaskDialog(BuildContext context) async {
    await showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        backgroundColor: const Color(0xFF1A1025),
        title: const Text(
          'Run PC Code Task',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        children: [
          SimpleDialogOption(
            onPressed: () => unawaited(_executeCodeTask(ctx, 'git_status')),
            child: const Row(
              children: [
                Icon(Icons.commit_rounded, color: Color(0xFFB57BFF), size: 18),
                SizedBox(width: 10),
                Text('git status', style: TextStyle(color: Colors.white)),
              ],
            ),
          ),
          SimpleDialogOption(
            onPressed: () => unawaited(_executeCodeTask(ctx, 'git_diff')),
            child: const Row(
              children: [
                Icon(
                  Icons.difference_rounded,
                  color: Color(0xFFB57BFF),
                  size: 18,
                ),
                SizedBox(width: 10),
                Text('git diff', style: TextStyle(color: Colors.white)),
              ],
            ),
          ),
          SimpleDialogOption(
            onPressed: () => unawaited(_executeCodeTask(ctx, 'check')),
            child: const Row(
              children: [
                Icon(Icons.rule_rounded, color: Color(0xFF22C55E), size: 18),
                SizedBox(width: 10),
                Text('flutter analyze', style: TextStyle(color: Colors.white)),
              ],
            ),
          ),
          SimpleDialogOption(
            onPressed: () => unawaited(_executeCodeTask(ctx, 'test')),
            child: const Row(
              children: [
                Icon(
                  Icons.checklist_rounded,
                  color: Color(0xFF22C55E),
                  size: 18,
                ),
                SizedBox(width: 10),
                Text('flutter test', style: TextStyle(color: Colors.white)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _executeCodeTask(BuildContext ctx, String taskType) async {
    Navigator.pop(ctx);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(content: Text('Dispatching $taskType to PC daemon...')),
    );
    final result = await PcBridgeService.instance.runCodeTask(taskType);
    if (!mounted) return;
    final out = result?['stdout'] as String? ?? '';
    final err =
        result?['stderr'] as String? ?? result?['error'] as String? ?? '';
    final code = result?['exit_code'];
    await showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1025),
        title: Text(
          'PC Task: $taskType (exit: $code)',
          style: const TextStyle(color: Colors.white, fontSize: 15),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Text(
              out.isNotEmpty
                  ? out
                  : (err.isNotEmpty ? err : 'No output returned.'),
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 11,
                color: Colors.white70,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _showSyncFilesDialog(BuildContext context) async {
    final list = await PcBridgeService.instance.listFiles('');
    if (!mounted || !context.mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1025),
        title: const Text(
          'PC Shared Directory',
          style: TextStyle(color: Colors.white, fontSize: 14),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: (list == null || list.isEmpty)
              ? const Text(
                  'No files in O2_SHARED_DIR yet.',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: list.length,
                  itemBuilder: (_, i) => ListTile(
                    dense: true,
                    leading: const Icon(
                      Icons.insert_drive_file_rounded,
                      color: Color(0xFFB57BFF),
                      size: 18,
                    ),
                    title: Text(
                      list[i],
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _runPcAction(
    BuildContext context,
    Future<Map<String, dynamic>?> Function() action,
  ) async {
    final result = await action();
    if (!mounted || !context.mounted) return;
    final completed = result?['status'] == 'completed';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          completed
              ? 'PC action completed'
              : 'PC action failed or was rejected',
        ),
      ),
    );
  }

  void _showPairDialog(BuildContext context) {
    final hostCtrl = TextEditingController();
    final portCtrl = TextEditingController(text: '8765');
    final tokenCtrl = TextEditingController();
    final qrCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1025),
        title: const Text(
          'Pair PC Companion',
          style: TextStyle(color: Colors.white),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: qrCtrl,
                style: const TextStyle(color: Colors.white, fontSize: 12),
                decoration: InputDecoration(
                  labelText: 'Paste QR Data or o2waifu:// URI',
                  labelStyle: const TextStyle(
                    color: Colors.white54,
                    fontSize: 12,
                  ),
                  hintText: 'o2waifu://pair?host=... or JSON',
                  hintStyle: TextStyle(
                    color: Colors.white.withOpacity(0.3),
                    fontSize: 10,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Row(
                children: [
                  Expanded(child: Divider(color: Colors.white24)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      'OR MANUAL',
                      style: TextStyle(color: Colors.white38, fontSize: 10),
                    ),
                  ),
                  Expanded(child: Divider(color: Colors.white24)),
                ],
              ),
              TextField(
                controller: hostCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'HTTPS host or Tailscale domain',
                  labelStyle: TextStyle(color: Colors.white54),
                ),
              ),
              TextField(
                controller: portCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Port',
                  labelStyle: TextStyle(color: Colors.white54),
                ),
                keyboardType: TextInputType.number,
              ),
              TextField(
                controller: tokenCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Token (min 32 chars)',
                  labelStyle: TextStyle(color: Colors.white54),
                ),
                obscureText: true,
              ),
              const SizedBox(height: 8),
              const Text(
                'Use an HTTPS endpoint. The daemon token is stored in secure device storage.',
                style: TextStyle(color: Colors.white60, fontSize: 11),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final qrText = qrCtrl.text.trim();
              if (qrText.isNotEmpty) {
                try {
                  await PcBridgeService.instance.pairFromQr(qrText);
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) setState(() {});
                  return;
                } on FormatException catch (err) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(
                      ctx,
                    ).showSnackBar(SnackBar(content: Text(err.message)));
                  }
                  return;
                }
              }
              try {
                await PcBridgeService.instance.pair(
                  host: hostCtrl.text.trim(),
                  port: int.tryParse(portCtrl.text.trim()) ?? 8765,
                  token: tokenCtrl.text.trim(),
                );
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) setState(() {});
              } on FormatException catch (error) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(
                    ctx,
                  ).showSnackBar(SnackBar(content: Text(error.message)));
                }
              }
            },
            child: const Text('Pair'),
          ),
        ],
      ),
    );
  }

  Widget _btn(String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: color.withOpacity(0.9),
        ),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }
}
