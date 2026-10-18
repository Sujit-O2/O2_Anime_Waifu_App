import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';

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
    required this.tier,
    required this.stage,
    this.dependencies = const [],
    required this.initAction,
    this.description = '',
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
      if (node == null) {
        throw StateError('Dependency "$id" is referenced but not registered in StartupDependencyGraph');
      }

      for (final dep in node.dependencies) {
        if (!_nodes.containsKey(dep)) {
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

  /// Executes services assigned to the given [stage] in topological order (BOOT-010).
  Future<void> executeStage(StartupStage stage) async {
    validate();
    final stageNodes = _nodes.values.where((n) => n.stage == stage).toList();

    // Sort nodes so prerequisites run first
    stageNodes.sort((a, b) {
      if (a.dependencies.contains(b.id)) return 1;
      if (b.dependencies.contains(a.id)) return -1;
      return 0;
    });

    for (final node in stageNodes) {
      if (node.isInitialized) continue;

      // Verify all prerequisites across any stage are satisfied
      for (final dep in node.dependencies) {
        final parent = _nodes[dep];
        if (parent == null || !parent.isInitialized) {
          if (node.tier == ServiceTier.required) {
            throw StateError('Required service "${node.id}" cannot start: missing dependency "$dep"');
          } else {
            AppLogger.warn('StartupDependencyGraph', 'Skipping optional service "${node.id}": prerequisite "$dep" not ready');
            continue;
          }
        }
      }

      final sw = Stopwatch()..start();
      try {
        await node.initAction();
        sw.stop();
        node.isInitialized = true;
        node.initializedAt = DateTime.now();
        node.duration = sw.elapsed;
        _executionOrder.add(node.id);
        AppLogger.debug('Startup', 'Initialized ${node.id} (${node.tier.name}) in ${sw.elapsedMilliseconds}ms');
      } catch (e, st) {
        sw.stop();
        node.error = e;
        node.duration = sw.elapsed;
        AppLogger.error('Startup', 'Failed to initialize ${node.id} (${node.tier.name})', e, st);

        if (node.tier == ServiceTier.required) {
          rethrow;
        }
      }
    }
  }

  /// Summary of all services and their initialization status.
  Map<String, dynamic> getDiagnosticSummary() {
    return {
      'totalServices': _nodes.length,
      'initializedCount': _nodes.values.where((n) => n.isInitialized).length,
      'failedCount': _nodes.values.where((n) => n.error != null).length,
      'services': _nodes.map((k, v) => MapEntry(k, {
        'tier': v.tier.name,
        'stage': v.stage.name,
        'isInitialized': v.isInitialized,
        'durationMs': v.duration?.inMilliseconds,
        'error': v.error?.toString(),
      })),
    };
  }
}
