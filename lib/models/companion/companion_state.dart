import 'package:equatable/equatable.dart';

enum CompanionMode { idle, planning, executing, awaitingApproval, paused, error }

/// Independent emotional affect signals for live companion reactivity.
enum CompanionAffect {
  neutral,
  happy,
  excited,
  sleepy,
  focused,
  surprised,
  relaxed,
  sad,
}

class CompanionRuntimeState extends Equatable {
  final CompanionMode mode;
  final CompanionAffect affect;
  final double affectIntensity; // 0.0 - 1.0
  final String? activePlanId;
  final String? currentStepId;
  final String? statusMessage;
  final double progress; // 0.0 - 1.0
  final bool hasPendingApproval;
  final DateTime lastUpdated;

  const CompanionRuntimeState({
    this.mode = CompanionMode.idle,
    this.affect = CompanionAffect.neutral,
    this.affectIntensity = 1.0,
    this.activePlanId,
    this.currentStepId,
    this.statusMessage,
    this.progress = 0.0,
    this.hasPendingApproval = false,
    required this.lastUpdated,
  });

  CompanionRuntimeState copyWith({
    CompanionMode? mode,
    CompanionAffect? affect,
    double? affectIntensity,
    String? activePlanId,
    String? currentStepId,
    String? statusMessage,
    double? progress,
    bool? hasPendingApproval,
    DateTime? lastUpdated,
  }) {
    return CompanionRuntimeState(
      mode: mode ?? this.mode,
      affect: affect ?? this.affect,
      affectIntensity: affectIntensity ?? this.affectIntensity,
      activePlanId: activePlanId ?? this.activePlanId,
      currentStepId: currentStepId ?? this.currentStepId,
      statusMessage: statusMessage ?? this.statusMessage,
      progress: progress ?? this.progress,
      hasPendingApproval: hasPendingApproval ?? this.hasPendingApproval,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }

  @override
  List<Object?> get props => [
    mode,
    affect,
    affectIntensity,
    activePlanId,
    currentStepId,
    statusMessage,
    progress,
    hasPendingApproval,
  ];
}
