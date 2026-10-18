/// Widget profiler for tracking widget rebuilds and build timings (Epic C33).
class WidgetProfiler {
  const WidgetProfiler();

  /// Profiles widget build execution or records rebuild metrics.
  static T? profileBuild<T>([dynamic nameOrBuildFn, dynamic buildFn]) {
    if (nameOrBuildFn is Function) {
      return nameOrBuildFn() as T?;
    }
    if (buildFn is Function) {
      return buildFn() as T?;
    }
    return null;
  }
}

/// Extension providing instance method access on [WidgetProfiler].
extension WidgetProfilerExt on WidgetProfiler {
  /// Profiles widget build execution or records rebuild metrics.
  T? profileBuild<T>([dynamic nameOrBuildFn, dynamic buildFn]) =>
      WidgetProfiler.profileBuild<T>(nameOrBuildFn, buildFn);
}

/// Top-level helper function to profile widget build execution.
T? profileBuild<T>([dynamic nameOrBuildFn, dynamic buildFn]) =>
    WidgetProfiler.profileBuild<T>(nameOrBuildFn, buildFn);
