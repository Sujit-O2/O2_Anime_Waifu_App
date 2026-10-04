import 'package:http/http.dart' as http;

/// Shared HTTP client used by widget refresh code. The app keeps a single
/// Client so certificate pinning / timeout logic can be centralized in one place
/// without scattering client creation across the codebase.
final http.Client secureHttpClient = http.Client();
