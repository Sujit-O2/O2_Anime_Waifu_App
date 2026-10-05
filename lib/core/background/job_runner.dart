import 'dart:async';

/// Background job runner.
class JobRunner {
  const JobRunner();

  static const JobRunner instance = JobRunner();

  /// Basic empty run job method.
  Future<void> runJob([String? jobId]) async {
    // Basic empty job runner implementation
  }
}

/// Top-level helper function for running background jobs.
Future<void> runJob([String? jobId]) async {
  await JobRunner.instance.runJob(jobId);
}
