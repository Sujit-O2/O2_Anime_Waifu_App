import 'dart:async';
import 'dart:convert';
import 'package:anime_waifu/models/companion/companion_plan.dart';
import 'package:anime_waifu/models/companion/companion_state.dart';
import 'package:anime_waifu/utils/api_call.dart';
import 'package:anime_waifu/services/database_storage/companion_db.dart';
import 'package:anime_waifu/services/launcher/agent_manager.dart';
import 'package:anime_waifu/services/utilities_core/master_state_object.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/widgets.dart';
import 'package:uuid/uuid.dart';

class AutonomousCompanionEngine extends ChangeNotifier
    with WidgetsBindingObserver {
  static final AutonomousCompanionEngine instance =
      AutonomousCompanionEngine._();
  AutonomousCompanionEngine._() {
    WidgetsBinding.instance.addObserver(this);
  }

  static const _uuid = Uuid();
  CompanionPlan? _activePlan;
  CompanionRuntimeState _state = CompanionRuntimeState(
    lastUpdated: DateTime.now(),
  );
  bool _running = false;
  bool _initialized = false;
  bool _initializing = false;
  Timer? _ticker;

  CompanionPlan? get activePlan => _activePlan;
  CompanionRuntimeState get state => _state;
  CompanionAffect get affect => _state.affect;
  bool get isRunning => _running;
  bool get hasActivePlan => _activePlan != null;
  bool get awaitingApproval => _state.hasPendingApproval;
  bool get hasResumablePlan =>
      _activePlan != null && !_running && _state.mode == CompanionMode.paused;

  void setAffect(CompanionAffect affect, {double intensity = 1.0}) {
    if (_state.affect == affect && _state.affectIntensity == intensity) return;
    _updateState(
      _state.copyWith(
        affect: affect,
        affectIntensity: intensity.clamp(0.0, 1.0),
        lastUpdated: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  void _evaluateDiurnalAffect() {
    final hour = DateTime.now().hour;
    if (hour >= 23 || hour < 6) {
      if (_state.mode == CompanionMode.idle) {
        setAffect(CompanionAffect.sleepy, intensity: 0.9);
      }
    } else if (_state.affect == CompanionAffect.sleepy &&
        _state.mode == CompanionMode.idle) {
      setAffect(CompanionAffect.neutral);
    }
  }

  Future<void> resumePlan() async {
    if (!hasResumablePlan) return;
    await start();
  }

  Future<void> initialize() async {
    if (_initialized || _initializing) return;
    _initializing = true;
    try {
      final plans = await CompanionDatabase.instance.getActivePlans();
      if (plans.isNotEmpty) {
        final plan = plans.first;
        _activePlan = plan;
        _updateState(
          CompanionRuntimeState(
            mode: CompanionMode.paused,
            affect: CompanionAffect.relaxed,
            activePlanId: plan.id,
            statusMessage: 'Resumed plan • ${plan.goal}',
            progress: _calcProgress(),
            hasPendingApproval: _hasPendingApproval(),
            lastUpdated: DateTime.now(),
          ),
        );
        AppLogger.info('CompanionEngine', 'Resumed plan ${plan.id}');
      }
      _initialized = true;
      _evaluateDiurnalAffect();
      notifyListeners();
    } catch (e, st) {
      AppLogger.error('CompanionEngine', 'init failed: $e\n$st', e);
    } finally {
      _initializing = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if ((state == AppLifecycleState.paused ||
            state == AppLifecycleState.hidden ||
            state == AppLifecycleState.detached) &&
        _running) {
      unawaited(pause());
    } else if (state == AppLifecycleState.resumed) {
      _evaluateDiurnalAffect();
    }
  }

  Future<CompanionPlan> createPlan(
    String goal, {
    String origin = 'user',
  }) async {
    _updateState(
      _state.copyWith(
        mode: CompanionMode.planning,
        affect: CompanionAffect.focused,
        statusMessage: 'Planning...',
        lastUpdated: DateTime.now(),
      ),
    );
    notifyListeners();

    try {
      final snap = await MasterStateObject.instance.getSnapshot();
      const system = '''You are O2-WAIFU Autonomous Companion Engine.
Goal: Decompose the user request into concrete, safe steps for an Android AI assistant.
Rules:
- Keep steps minimal and actionable
- Mark sensitive steps (send SMS/call/open settings/launch app with intent) as requiresApproval=true
- Prefer using existing agents: device/calendar/notification/planner/coding/search
- Avoid destructive actions
- Return JSON only.

Return this schema:
{
  "reasoning": "...",
  "steps": [
    {"title": "...", "description": "...", "tool": "agent|device|app|file|network|shell|ai|memory|custom", "args": {...}, "requiresApproval": false}
  ]
}''';

      final user =
          '''User goal: "$goal"
Context: mood=${snap.mood}, affection=${snap.personalityAffection.toStringAsFixed(2)}, timeOfDay=${snap.timeOfDay}
Return the plan JSON.''';

      String? raw = await ApiService().sendConversation([
        {'role': 'system', 'content': system},
        {'role': 'user', 'content': user},
      ]);

      if (raw.isEmpty) {
        raw = _fallbackPlan(goal);
      }

      // Strip markdown code fences if present
      if (raw.contains('```')) {
        final m = RegExp(r'```(?:json)?\s*([\s\S]*?)```').firstMatch(raw);
        final g = m?.group(1);
        if (g != null) raw = g.trim();
      }

      Map<String, dynamic> parsed;
      try {
        final d = jsonDecode(raw);
        if (d is Map<String, dynamic>) {
          parsed = d;
        } else if (d is Map) {
          parsed = Map<String, dynamic>.from(d);
        } else {
          final fb = jsonDecode(_fallbackPlan(goal));
          parsed = fb is Map
              ? Map<String, dynamic>.from(fb)
              : <String, dynamic>{};
        }
      } catch (e) {
        final fb = jsonDecode(_fallbackPlan(goal));
        parsed = fb is Map
            ? Map<String, dynamic>.from(fb)
            : <String, dynamic>{};
      }

      final steps = <CompanionStep>[];
      final rawSteps = parsed['steps'];
      final list = rawSteps is List ? rawSteps : const [];
      for (var i = 0; i < list.length; i++) {
        final item = list[i];
        if (item is! Map) continue;
        final s = Map<String, dynamic>.from(item);
        steps.add(
          CompanionStep(
            id: _uuid.v4(),
            title: s['title']?.toString() ?? 'Step ${i + 1}',
            description: s['description']?.toString() ?? '',
            tool: _parseTool(s['tool']?.toString()),
            args: s['args'] is Map
                ? Map<String, dynamic>.from(s['args'] as Map)
                : <String, dynamic>{},
            requiresApproval: s['requiresApproval'] == true,
            createdAt: DateTime.now(),
          ),
        );
      }

      final plan = CompanionPlan(
        id: _uuid.v4(),
        goal: goal,
        reasoning: parsed['reasoning'] ?? '',
        steps: steps,
        status: PlanStatus.pending,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        origin: origin,
        context: {'snapshotAt': DateTime.now().toIso8601String()},
      );

      await CompanionDatabase.instance.savePlan(plan);
      await CompanionDatabase.instance.logAudit(
        planId: plan.id,
        action: 'plan_created',
        message: goal,
      );

      _activePlan = plan;
      _updateState(
        CompanionRuntimeState(
          mode: CompanionMode.idle,
          affect: CompanionAffect.happy,
          activePlanId: plan.id,
          statusMessage: 'Plan ready • ${steps.length} steps',
          progress: 0.0,
          hasPendingApproval: _hasPendingApproval(),
          lastUpdated: DateTime.now(),
        ),
      );
      notifyListeners();
      return plan;
    } catch (e) {
      AppLogger.error('CompanionEngine', 'createPlan failed', e);
      _updateState(
        _state.copyWith(
          mode: CompanionMode.error,
          affect: CompanionAffect.sad,
          statusMessage: 'Failed to plan: $e',
          lastUpdated: DateTime.now(),
        ),
      );
      notifyListeners();
      rethrow;
    }
  }

  Future<void> start() async {
    if (_activePlan == null) return;
    if (_running) return;
    _running = true;
    _updateState(
      _state.copyWith(
        mode: CompanionMode.executing,
        affect: CompanionAffect.focused,
        statusMessage: 'Working...',
        lastUpdated: DateTime.now(),
      ),
    );
    notifyListeners();
    await _tick();
  }

  Future<void> pause() async {
    _running = false;
    _ticker?.cancel();
    final active = _activePlan;
    if (active != null) {
      final p = active.copyWith(
        status: PlanStatus.paused,
        updatedAt: DateTime.now(),
      );
      _activePlan = p;
      await CompanionDatabase.instance.savePlan(p);
    }
    _updateState(
      _state.copyWith(
        mode: CompanionMode.paused,
        affect: CompanionAffect.relaxed,
        statusMessage: 'Paused',
        lastUpdated: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  Future<void> approveCurrent() async {
    final active = _activePlan;
    if (active == null) return;
    final idx = _nextIndex();
    if (idx == -1) return;
    var steps = List<CompanionStep>.from(active.steps);
    steps[idx] = steps[idx].copyWith(
      status: StepStatus.pending,
      requiresApproval: false,
    );
    final updated = active.copyWith(steps: steps, updatedAt: DateTime.now());
    _activePlan = updated;
    await CompanionDatabase.instance.savePlan(updated);
    await CompanionDatabase.instance.logAudit(
      planId: updated.id,
      stepId: steps[idx].id,
      action: 'approved',
      message: steps[idx].title,
    );
    _updateState(
      _state.copyWith(
        hasPendingApproval: _hasPendingApproval(),
        lastUpdated: DateTime.now(),
      ),
    );
    notifyListeners();
    if (!_running) {
      await start();
    }
  }

  Future<void> skipCurrent() async {
    final active = _activePlan;
    if (active == null) return;
    final idx = _nextIndex();
    if (idx == -1) return;
    var steps = List<CompanionStep>.from(active.steps);
    steps[idx] = steps[idx].copyWith(
      status: StepStatus.skipped,
      finishedAt: DateTime.now(),
    );
    final updated = active.copyWith(
      steps: steps,
      updatedAt: DateTime.now(),
      status: PlanStatus.inProgress,
    );
    _activePlan = updated;
    await CompanionDatabase.instance.savePlan(updated);
    await CompanionDatabase.instance.logAudit(
      planId: updated.id,
      stepId: steps[idx].id,
      action: 'skipped',
      message: steps[idx].title,
    );
    _updateState(
      _state.copyWith(
        hasPendingApproval: _hasPendingApproval(),
        progress: _calcProgress(),
        statusMessage: 'Skipped • moving on',
        lastUpdated: DateTime.now(),
      ),
    );
    notifyListeners();
    if (_running) await _tick();
  }

  Future<void> stopAndClear() async {
    _running = false;
    _ticker?.cancel();
    final active = _activePlan;
    if (active != null) {
      final p = active.copyWith(
        status: PlanStatus.cancelled,
        updatedAt: DateTime.now(),
      );
      await CompanionDatabase.instance.savePlan(p);
    }
    _activePlan = null;
    _updateState(
      CompanionRuntimeState(
        lastUpdated: DateTime.now(),
        statusMessage: 'Cleared',
        affect: CompanionAffect.neutral,
      ),
    );
    notifyListeners();
  }

  Future<void> _tick() async {
    final active = _activePlan;
    if (!_running || active == null) return;
    final idx = _nextIndex();
    if (idx == -1) {
      // done
      final p = active.copyWith(
        status: PlanStatus.completed,
        updatedAt: DateTime.now(),
      );
      _activePlan = p;
      await CompanionDatabase.instance.savePlan(p);
      await CompanionDatabase.instance.logAudit(
        planId: p.id,
        action: 'plan_completed',
        message: p.goal,
      );
      _running = false;
      _updateState(
        CompanionRuntimeState(
          mode: CompanionMode.idle,
          affect: CompanionAffect.excited,
          activePlanId: p.id,
          statusMessage: 'Done • ${p.goal}',
          progress: 1.0,
          lastUpdated: DateTime.now(),
        ),
      );
      notifyListeners();
      return;
    }

    var steps = List<CompanionStep>.from(active.steps);
    final step = steps[idx];

    if (step.requiresApproval && step.status != StepStatus.awaitingApproval) {
      steps[idx] = step.copyWith(status: StepStatus.awaitingApproval);
      final updated = active.copyWith(
        steps: steps,
        status: PlanStatus.inProgress,
        updatedAt: DateTime.now(),
      );
      _activePlan = updated;
      await CompanionDatabase.instance.savePlan(updated);
      _running = false;
      _updateState(
        CompanionRuntimeState(
          mode: CompanionMode.awaitingApproval,
          affect: CompanionAffect.surprised,
          activePlanId: updated.id,
          currentStepId: step.id,
          statusMessage: 'Needs approval • ${step.title}',
          progress: _calcProgress(),
          hasPendingApproval: true,
          lastUpdated: DateTime.now(),
        ),
      );
      notifyListeners();
      return;
    }

    // execute step
    steps[idx] = step.copyWith(
      status: StepStatus.running,
      startedAt: DateTime.now(),
    );
    final runningPlan = active.copyWith(
      steps: steps,
      status: PlanStatus.inProgress,
      updatedAt: DateTime.now(),
    );
    _activePlan = runningPlan;
    await CompanionDatabase.instance.savePlan(runningPlan);
    _updateState(
      _state.copyWith(
        affect: CompanionAffect.focused,
        currentStepId: step.id,
        statusMessage: 'Running • ${step.title}',
        progress: _calcProgress(),
        lastUpdated: DateTime.now(),
      ),
    );
    notifyListeners();

    try {
      final result = await _executeStep(step);
      final currentPlan = _activePlan ?? runningPlan;
      steps = List<CompanionStep>.from(currentPlan.steps);
      steps[idx] = steps[idx].copyWith(
        status: StepStatus.completed,
        resultSummary: result,
        finishedAt: DateTime.now(),
      );
      final completedPlan = currentPlan.copyWith(
        steps: steps,
        updatedAt: DateTime.now(),
      );
      _activePlan = completedPlan;
      await CompanionDatabase.instance.savePlan(completedPlan);
      await CompanionDatabase.instance.logAudit(
        planId: completedPlan.id,
        stepId: step.id,
        action: 'completed',
        message: result.length > 120 ? result.substring(0, 120) : result,
      );
    } catch (e) {
      final currentPlan = _activePlan ?? runningPlan;
      steps = List<CompanionStep>.from(currentPlan.steps);
      if (steps[idx].retryCount < steps[idx].maxRetries) {
        steps[idx] = steps[idx].copyWith(
          status: StepStatus.pending,
          retryCount: steps[idx].retryCount + 1,
          error: e.toString(),
        );
        final retryPlan = currentPlan.copyWith(
          steps: steps,
          updatedAt: DateTime.now(),
        );
        _activePlan = retryPlan;
        await CompanionDatabase.instance.savePlan(retryPlan);
        await CompanionDatabase.instance.logAudit(
          planId: retryPlan.id,
          stepId: step.id,
          action: 'retry',
          message: e.toString(),
        );
      } else {
        steps[idx] = steps[idx].copyWith(
          status: StepStatus.failed,
          error: e.toString(),
          finishedAt: DateTime.now(),
        );
        final failedPlan = currentPlan.copyWith(
          steps: steps,
          updatedAt: DateTime.now(),
        );
        _activePlan = failedPlan;
        await CompanionDatabase.instance.savePlan(failedPlan);
        await CompanionDatabase.instance.logAudit(
          planId: failedPlan.id,
          stepId: step.id,
          action: 'failed',
          message: e.toString(),
        );
        _running = false;
        _updateState(
          _state.copyWith(
            mode: CompanionMode.error,
            affect: CompanionAffect.sad,
            statusMessage: 'Failed • ${step.title}',
            progress: _calcProgress(),
            lastUpdated: DateTime.now(),
          ),
        );
        notifyListeners();
        return;
      }
    }

    _updateState(
      _state.copyWith(
        affect: CompanionAffect.happy,
        progress: _calcProgress(),
        statusMessage: 'Working...',
        lastUpdated: DateTime.now(),
      ),
    );
    notifyListeners();
    // small delay for smooth UI
    await Future.delayed(const Duration(milliseconds: 400));
    await _tick();
  }

  Future<String> _executeStep(CompanionStep step) async {
    try {
      switch (step.tool) {
        case StepTool.agent:
          final intent = step.args['intent']?.toString() ?? step.title;
          final resp = await AgentManager.instance.processIntent(intent);
          if (resp != null) {
            try {
              final m =
                  (resp as dynamic).message ??
                  (resp as dynamic).text ??
                  resp.toString();
              if (m.toString().isNotEmpty) return m.toString();
            } catch (e, stackTrace) {
              debugPrint(
                'Ignoring error in autonomous_companion_engine.dart: $e $stackTrace',
              );
            }
          }
          return 'Handled by agent: $intent';
        case StepTool.ai:
          final q = step.args['query']?.toString() ?? step.description;
          final r = await ApiService().sendConversation([
            {'role': 'user', 'content': q},
          ]);
          return r;
        case StepTool.memory:
          return 'Memory action noted: ${step.title}';
        case StepTool.device:
        case StepTool.app:
        case StepTool.network:
        case StepTool.file:
        case StepTool.shell:
        case StepTool.custom:
          // For now, route through agent manager as a safe fallback
          final resp = await AgentManager.instance.processIntent(step.title);
          if (resp != null) {
            try {
              final m =
                  (resp as dynamic).message ??
                  (resp as dynamic).text ??
                  resp.toString();
              if (m.toString().isNotEmpty) return m.toString();
            } catch (e, stackTrace) {
              debugPrint(
                'Ignoring error in autonomous_companion_engine.dart: $e $stackTrace',
              );
            }
          }
          return 'Executed: ${step.title}';
      }
    } catch (e) {
      rethrow;
    }
  }

  int _nextIndex() {
    final active = _activePlan;
    if (active == null) return -1;
    for (var i = 0; i < active.steps.length; i++) {
      final s = active.steps[i];
      if (s.status == StepStatus.pending ||
          s.status == StepStatus.awaitingApproval)
        return i;
      if (s.status == StepStatus.running) return i;
    }
    return -1;
  }

  bool _hasPendingApproval() {
    final active = _activePlan;
    if (active == null) return false;
    return active.steps.any(
      (s) => s.requiresApproval && s.status == StepStatus.awaitingApproval,
    );
  }

  double _calcProgress() {
    final active = _activePlan;
    if (active == null || active.steps.isEmpty) return 0.0;
    final total = active.steps.length;
    final done = active.steps
        .where(
          (s) =>
              s.status == StepStatus.completed ||
              s.status == StepStatus.skipped,
        )
        .length;
    return done / total;
  }

  void _updateState(CompanionRuntimeState s) {
    _state = s;
  }

  StepTool _parseTool(String? t) {
    if (t == null) return StepTool.agent;
    try {
      return StepTool.values.firstWhere((e) => e.name == t.toLowerCase());
    } catch (e) {
      return StepTool.agent;
    }
  }

  String _fallbackPlan(String goal) {
    return jsonEncode({
      'reasoning': 'Quick plan generated locally.',
      'steps': [
        {
          'title': 'Understand goal',
          'description': goal,
          'tool': 'ai',
          'args': {'query': goal},
          'requiresApproval': false,
        },
        {
          'title': 'Suggest actions',
          'description': 'Give practical next steps based on context',
          'tool': 'ai',
          'args': {'query': 'Suggest concrete actions for: $goal'},
          'requiresApproval': false,
        },
      ],
    });
  }
}
