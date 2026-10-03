/// Central registry of every user-facing error string produced by the error
/// handling layer.
///
/// Keeping these strings in one place makes them easy to audit, translate or
/// route through a localization delegate without hunting through the error
/// handlers themselves.
class ErrorMessages {
  const ErrorMessages._();

  // ---------------------------------------------------------------------------
  // Generic
  // ---------------------------------------------------------------------------

  /// Fallback when nothing more specific could be determined.
  static const String unexpectedError = 'An unexpected error occurred.';

  // ---------------------------------------------------------------------------
  // Network / connectivity
  // ---------------------------------------------------------------------------

  /// Generic connectivity failure.
  static const String networkError =
      'Network error. Please check your connection.';

  /// The server could not be reached on the current connection.
  static const String socketError =
      'Could not reach the server. Please check your internet connection.';

  /// TLS/HTTPS handshake failed (expired cert, MITM proxy, protocol mismatch).
  static const String handshakeError =
      'Secure connection failed. Please try again later.';

  /// A request exceeded its deadline.
  static const String networkTimeout = 'Request timed out. Please try again.';

  /// Short detail used when an async timeout carries no message of its own.
  static const String requestTimedOut = 'Request timed out';

  /// Firebase reported the backend as unavailable.
  static const String serviceUnavailable =
      'Service temporarily unavailable. Please try again.';

  /// Too many requests / quota exhausted.
  static const String tooManyRequests =
      'Too many requests. Please try again later.';

  /// A single Firebase request failed at the transport layer.
  static const String networkRequestFailed =
      'Network request failed. Please check your connection.';

  // ---------------------------------------------------------------------------
  // Auth / permissions
  // ---------------------------------------------------------------------------

  /// Session expired or never existed.
  static const String unauthorized = 'Session expired. Please sign in again.';

  /// The action requires a signed-in user.
  static const String signInRequired = 'Please sign in to continue.';

  /// Signed in, but not allowed to perform the action.
  static const String forbidden = 'Access denied.';

  /// The caller is not allowed to read/write the document.
  static const String permissionDenied =
      'You do not have permission to perform this action.';

  /// The auth provider rejected the credentials.
  static const String invalidCredential =
      'Incorrect email or password. Please try again.';

  /// The account exists but has been disabled.
  static const String accountDisabled =
      'This account has been disabled. Contact support for help.';

  // ---------------------------------------------------------------------------
  // Resources
  // ---------------------------------------------------------------------------

  /// Document, file or route does not exist.
  static const String notFound = 'Resource not found.';

  /// Auth lookup found no user for the supplied identifier.
  static const String userNotFound = 'No account found for those details.';

  /// The resource already exists (duplicate email, duplicate doc id...).
  static const String alreadyExists = 'This item already exists.';

  // ---------------------------------------------------------------------------
  // Validation
  // ---------------------------------------------------------------------------

  /// Caller supplied malformed or out-of-range arguments.
  static const String invalidInput = 'Invalid input provided.';

  /// Rules/security rejects the operation for the current server state.
  static const String failedPrecondition =
      'This operation is not allowed right now.';

  /// Server-side deadline hit before the operation could finish.
  static const String deadlineExceeded =
      'The operation took too long. Please try again.';

  // ---------------------------------------------------------------------------
  // Lifecycle / cancellation
  // ---------------------------------------------------------------------------

  /// The operation was cancelled on purpose.
  static const String cancelled = 'Operation cancelled.';

  /// The operation was aborted and is safe to retry.
  static const String aborted = 'Operation aborted. Please try again.';

  // ---------------------------------------------------------------------------
  // Storage / platform
  // ---------------------------------------------------------------------------

  /// Firestore (or any other database) round-trip failed.
  static const String databaseError = 'Database operation failed.';

  /// Internal/unexpected Firebase failure.
  static const String internalError = 'Internal error. Please try again.';

  /// Data could not be recovered (quota/corruption class failure).
  static const String dataLoss = 'Some data could not be read. Please retry.';

  /// The requested capability is not implemented by the backend/platform.
  static const String notSupported = 'This action is not supported.';

  /// Local cache read/write failed.
  static const String cacheError = 'Cache operation failed';
}
