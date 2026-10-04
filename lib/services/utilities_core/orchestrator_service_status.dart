/// Shared status model for the domain orchestrators owned by
/// [MegaPowerfulServicesOrchestrator].
///
/// Extracted into its own file so the domain orchestrators can report
/// readiness without importing the facade (avoids a circular import).
/// Re-exported from `mega_powerful_services_orchestrator.dart`, so existing
/// `ServiceStatus` call sites keep working with zero changes.
class ServiceStatus {
  final String name;
  final String category;
  final bool initialized;
  final DateTime initTime;
  final String description;

  const ServiceStatus({
    required this.name,
    required this.category,
    required this.initialized,
    required this.initTime,
    required this.description,
  });
}
