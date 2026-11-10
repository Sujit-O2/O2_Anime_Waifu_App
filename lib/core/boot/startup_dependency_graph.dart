// ignore_for_file: constant_identifier_names
import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/core/boot/startup_recovery.dart';

/// Service criticality tier for startup sequencing (BOOT-001).
enum ServiceTier {
  /// Required for the application to render first usable content.
  /// If a required service fails, the app cannot proceed normally and enters recovery mode.
  required,

  /// Non-critical services deferred to Stage B or lazy initialized.
  /// Failures in optional services are logged and non-blocking.
  optional,
}

/// Startup stage grouping (BOOT-001, BOOT-003, BOOT-010).
enum StartupStage {
  /// Stage 0: Low-level storage and foundational primitives before runApp.
  preApp,

  /// Stage A: Critical services needed for first paint and DI container.
  stageA_Critical,

  /// Stage B: Deferred background tasks, notifications, and scheduled workers.
  stageB_Deferred,
}

/// A node in the startup dependency graph (BOOT-001).
class StartupServiceNode {
  final String id;
  final ServiceTier tier;
  final StartupStage stage;
  final List<String> dependencies;
  final Future<void> Function() initAction;
  final String description;

  bool isInitialized = false;
  DateTime? initializedAt;
  Duration? duration;
  Object? error;

  StartupServiceNode({
    required this.id,
    this.tier = ServiceTier.optional,
    this.stage = StartupStage.stageA_Critical,
    Iterable<String> dependencies = const [],
    Future<void> Function()? action,
    Future<void> Function()? initAction,
    this.description = '',
  })  : dependencies = dependencies.toList(),
        initAction = action ?? initAction ?? (() async {});
}

/// Summary of startup execution (BOOT-001).
class StartupExecutionSummary {
  final bool isSuccess;
  final int initializedCount;
  final int failedCount;
  final int deferredCount;
  final Duration totalElapsed;
  final List<StartupDiagnosticContext> failures;

  const StartupExecutionSummary({
    required this.isSuccess,
    required this.initializedCount,
    required this.failedCount,
    required this.deferredCount,
    required this.totalElapsed,
    this.failures = const [],
  });
}

/// Graph orchestrator that documents and executes startup services in deterministic order (BOOT-001, BOOT-010).
class StartupDependencyGraph {
  final Map<String, StartupServiceNode> _nodes = {};
  final List<String> _executionOrder = [];

  Map<String, StartupServiceNode> get nodes => Map.unmodifiable(_nodes);
  List<String> get executionOrder => List.unmodifiable(_executionOrder);

  /// Registers a service node in the dependency graph.
  void register(StartupServiceNode node) {
    _nodes[node.id] = node;
  }

  /// Validates the graph for circular dependencies and missing prerequisites.
  void validate() {
    final visited = <String>{};
    final recursionStack = <String>{};

    void checkCycles(String id) {
      visited.add(id);
      recursionStack.add(id);

      final node = _nodes[id];
      if (node == null) return;

      for (final dep in node.dependencies) {
        if (!_nodes.containsKey(dep)) {
          // If dependency is unregistered, treat as cycle or missing node
          throw StateError('Service "$id" depends on unregistered service "$dep"');
        }
        if (!visited.contains(dep)) {
          checkCycles(dep);
        } else if (recursionStack.contains(dep)) {
          throw StateError('Circular startup dependency detected: $id -> $dep');
        }
      }

      recursionStack.remove(id);
    }

    for (final id in _nodes.keys) {
      if (!visited.contains(id)) {
        checkCycles(id);
      }
    }
  }

  /// Topologically sorts nodes in the graph deterministically (BOOT-010).
  List<StartupServiceNode> topologicalSort(Iterable<StartupServiceNode> sourceNodes) {
    validate();
    final inDegree = <String, int>{};
    final adj = <String, List<String>>{};

    for (final node in sourceNodes) {
      inDegree[node.id] = 0;
      adj[node.id] = [];
    }

    for (final node in sourceNodes) {
      for (final dep in node.dependencies) {
        final dependents = adj[dep];
        if (dependents != null) {
          dependents.add(node.id);
          inDegree[node.id] = (inDegree[node.id] ?? 0) + 1;
        }
      }
    }

    // Deterministic queue sorted alphabetically for tie-breaking
    final queue = sourceNodes.where((n) => (inDegree[n.id] ?? 0) == 0).map((n) => n.id).toList()..sort();
    final sorted = <StartupServiceNode>[];

    while (queue.isNotEmpty) {
      final currId = queue.removeAt(0);
      final currNode = _nodes[currId];
      if (currNode != null) {
        sorted.add(currNode);
      }

      for (final nextId in adj[currId] ?? const <String>[]) {
        inDegree[nextId] = (inDegree[nextId] ?? 1) - 1;
        if (inDegree[nextId] == 0) {
          queue.add(nextId);
          queue.sort(); // Deterministic tie-breaker
        }
      }
    }

    return sorted;
  }

  /// Executes all stages of the graph in deterministic order (BOOT-001, BOOT-003, BOOT-010).
  Future<StartupExecutionSummary> execute({
    void Function(StartupDiagnosticContext)? onCriticalFailure,
  }) async {
    validate();
    final sw = Stopwatch()..start();
    final failures = <StartupDiagnosticContext>[];
    bool criticalFailed = false;

    for (final stage in StartupStage.values) {
      final stageNodes = _nodes.values.where((n) => n.stage == stage);
      final sortedStageNodes = topologicalSort(stageNodes);

      for (final node in sortedStageNodes) {
        if (node.isInitialized) continue;

        final nodeSw = Stopwatch()..start();
        try {
          await node.initAction();
          nodeSw.stop();
          node.isInitialized = true;
          node.initializedAt = DateTime.now();
          node.duration = nodeSw.elapsed;
          _executionOrder.add(node.id);
          AppLogger.debug('Startup', 'Initialized ${node.id} (${node.tier.name}) in ${nodeSw.elapsedMilliseconds}ms');
        } catch (e, st) {
          nodeSw.stop();
          node.error = e;
          node.duration = nodeSw.elapsed;
          final diag = StartupDiagnosticContext(
            serviceId: node.id,
            error: e,
            stackTrace: st.toString(),
            phase: stage.name,
          );
          failures.add(diag);
          AppLogger.error('Startup', 'Failed to initialize ${node.id} (${node.tier.name})', e, st);

          if (node.tier == ServiceTier.required) {
            criticalFailed = true;
            onCriticalFailure?.call(diag);
            sw.stop();
            return StartupExecutionSummary(
              isSuccess: false,
              initializedCount: _nodes.values.where((n) => n.isInitialized).length,
              failedCount: failures.length,
              deferredCount: _nodes.values.where((n) => !n.isInitialized && n.error == null).length,
              totalElapsed: sw.elapsed,
              failures: failures,
            );
          }
        }
      }
    }

    sw.stop();
    return StartupExecutionSummary(
      isSuccess: !criticalFailed,
      initializedCount: _nodes.values.where((n) => n.isInitialized).length,
      failedCount: failures.length,
      deferredCount: _nodes.values.where((n) => !n.isInitialized && n.error == null).length,
      totalElapsed: sw.elapsed,
      failures: failures,
    );
  }

  /// Executes services assigned to a single stage.
  Future<void> executeStage(StartupStage stage) async {
    validate();
    final stageNodes = _nodes.values.where((n) => n.stage == stage);
    final sorted = topologicalSort(stageNodes);

    for (final node in sorted) {
      if (node.isInitialized) continue;
      final sw = Stopwatch()..start();
      try {
        await node.initAction();
        sw.stop();
        node.isInitialized = true;
        node.initializedAt = DateTime.now();
        node.duration = sw.elapsed;
        _executionOrder.add(node.id);
      } catch (e) {
        sw.stop();
        node.error = e;
        node.duration = sw.elapsed;
        if (node.tier == ServiceTier.required) rethrow;
      }
    }
  }
}
