import 'package:equatable/equatable.dart';

enum PlanStatus { pending, inProgress, paused, completed, failed, cancelled }
enum StepStatus { pending, running, awaitingApproval, completed, failed, skipped, cancelled }
enum StepTool { agent, device, app, file, network, shell, ai, memory, custom }

class CompanionStep extends Equatable {
  final String id;
  final String title;
  final String description;
  final StepTool tool;
  final Map<String, dynamic> args;
  final StepStatus status;
  final String? resultSummary;
  final String? error;
  final bool requiresApproval;
  final DateTime createdAt;
  final DateTime? startedAt;
  final DateTime? finishedAt;
  final int retryCount;
  final int maxRetries;

  const CompanionStep({
    required this.id,
    required this.title,
    required this.description,
    required this.tool,
    required this.args,
    this.status = StepStatus.pending,
    this.resultSummary,
    this.error,
    this.requiresApproval = false,
    required this.createdAt,
    this.startedAt,
    this.finishedAt,
    this.retryCount = 0,
    this.maxRetries = 2,
  });

  CompanionStep copyWith({
    String? id,
    String? title,
    String? description,
    StepTool? tool,
    Map<String, dynamic>? args,
    StepStatus? status,
    String? resultSummary,
    String? error,
    bool? requiresApproval,
    DateTime? createdAt,
    DateTime? startedAt,
    DateTime? finishedAt,
    int? retryCount,
    int? maxRetries,
  }) {
    return CompanionStep(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      tool: tool ?? this.tool,
      args: args ?? this.args,
      status: status ?? this.status,
      resultSummary: resultSummary ?? this.resultSummary,
      error: error ?? this.error,
      requiresApproval: requiresApproval ?? this.requiresApproval,
      createdAt: createdAt ?? this.createdAt,
      startedAt: startedAt ?? this.startedAt,
      finishedAt: finishedAt ?? this.finishedAt,
      retryCount: retryCount ?? this.retryCount,
      maxRetries: maxRetries ?? this.maxRetries,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'tool': tool.name,
        'args': args,
        'status': status.name,
        'resultSummary': resultSummary,
        'error': error,
        'requiresApproval': requiresApproval,
        'createdAt': createdAt.toIso8601String(),
        'startedAt': startedAt?.toIso8601String(),
        'finishedAt': finishedAt?.toIso8601String(),
        'retryCount': retryCount,
        'maxRetries': maxRetries,
      };

  factory CompanionStep.fromJson(Map<String, dynamic> json) => CompanionStep(
        id: json['id'],
        title: json['title'],
        description: json['description'],
        tool: StepTool.values.firstWhere((e) => e.name == json['tool']),
        args: Map<String, dynamic>.from(json['args'] ?? {}),
        status: StepStatus.values.firstWhere((e) => e.name == json['status']),
        resultSummary: json['resultSummary'],
        error: json['error'],
        requiresApproval: json['requiresApproval'] ?? false,
        createdAt: DateTime.parse(json['createdAt']),
        startedAt: json['startedAt'] != null ? DateTime.parse(json['startedAt']) : null,
        finishedAt: json['finishedAt'] != null ? DateTime.parse(json['finishedAt']) : null,
        retryCount: json['retryCount'] ?? 0,
        maxRetries: json['maxRetries'] ?? 2,
      );

  @override
  List<Object?> get props => [id, status, resultSummary, error];
}

class CompanionPlan extends Equatable {
  final String id;
  final String goal;
  final String reasoning;
  final List<CompanionStep> steps;
  final PlanStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? origin;
  final Map<String, dynamic> context;

  const CompanionPlan({
    required this.id,
    required this.goal,
    required this.reasoning,
    required this.steps,
    this.status = PlanStatus.pending,
    required this.createdAt,
    required this.updatedAt,
    this.origin,
    this.context = const {},
  });

  CompanionPlan copyWith({
    String? id,
    String? goal,
    String? reasoning,
    List<CompanionStep>? steps,
    PlanStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? origin,
    Map<String, dynamic>? context,
  }) {
    return CompanionPlan(
      id: id ?? this.id,
      goal: goal ?? this.goal,
      reasoning: reasoning ?? this.reasoning,
      steps: steps ?? this.steps,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      origin: origin ?? this.origin,
      context: context ?? this.context,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'goal': goal,
        'reasoning': reasoning,
        'steps': steps.map((e) => e.toJson()).toList(),
        'status': status.name,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'origin': origin,
        'context': context,
      };

  factory CompanionPlan.fromJson(Map<String, dynamic> json) => CompanionPlan(
        id: json['id'],
        goal: json['goal'],
        reasoning: json['reasoning'] ?? '',
        steps: (json['steps'] as List).map((e) => CompanionStep.fromJson(Map<String, dynamic>.from(e))).toList(),
        status: PlanStatus.values.firstWhere((e) => e.name == json['status']),
        createdAt: DateTime.parse(json['createdAt']),
        updatedAt: DateTime.parse(json['updatedAt']),
        origin: json['origin'],
        context: Map<String, dynamic>.from(json['context'] ?? {}),
      );

  @override
  List<Object?> get props => [id, status, steps];
}
