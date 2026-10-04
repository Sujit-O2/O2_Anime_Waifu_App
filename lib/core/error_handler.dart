import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'dart:async' as dart_async;
import 'dart:async' show unawaited;
import 'dart:io' show HandshakeException, HttpException, SocketException;
import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseException;
import 'package:flutter/services.dart' show PlatformException;
import '../utils/pii_sanitizer.dart';
import 'error_messages.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Re-exported so `import 'error_handler.dart'` keeps providing the message
/// constants (backwards compatibility with existing call sites).
export 'error_messages.dart';

/// Internal discriminator used while mapping Firebase / platform error codes to
/// concrete [AppException] subclasses. Keeps the code tables below declarative.
enum _ExceptionKind {
  forbidden,
  unauthorized,
  validation,
  notFound,
  network,
  unavailable,
  timeout,
  rateLimit,
  cancelled,
  database,
}

/// Custom exception classes for the application
class AppException implements Exception {
  final String message;
  final String? code;
  final dynamic originalError;
  final StackTrace? stackTrace;

  AppException({
    required this.message,
    this.code,
    this.originalError,
    this.stackTrace,
  });

  @override
  String toString() => message;
}

class NetworkException extends AppException {
  NetworkException({
    String? message,
    super.code,
    super.originalError,
    super.stackTrace,
  }) : super(message: message ?? ErrorMessages.networkError);
}

class TimeoutException extends AppException {
  TimeoutException({
    String? message,
    super.code,
    super.originalError,
    super.stackTrace,
  }) : super(message: message ?? ErrorMessages.networkTimeout);
}

class UnauthorizedException extends AppException {
  UnauthorizedException({
    String? message,
    super.code,
    super.originalError,
    super.stackTrace,
  }) : super(message: message ?? ErrorMessages.unauthorized);
}

class ForbiddenException extends AppException {
  ForbiddenException({
    String? message,
    super.code,
    super.originalError,
    super.stackTrace,
  }) : super(message: message ?? ErrorMessages.forbidden);
}

class NotFoundException extends AppException {
  NotFoundException({
    String? message,
    super.code,
    super.originalError,
    super.stackTrace,
  }) : super(message: message ?? ErrorMessages.notFound);
}

class ValidationException extends AppException {
  ValidationException({
    String? message,
    super.code,
    super.originalError,
    super.stackTrace,
  }) : super(message: message ?? ErrorMessages.invalidInput);
}

class DatabaseException extends AppException {
  DatabaseException({
    String? message,
    super.code,
    super.originalError,
    super.stackTrace,
  }) : super(message: message ?? ErrorMessages.databaseError);
}

class CacheException extends AppException {
  CacheException({
    String? message,
    super.code,
    super.originalError,
    super.stackTrace,
  }) : super(message: message ?? ErrorMessages.cacheError);
}

/// The backend reported itself as temporarily unavailable (transient failure).
class ServiceUnavailableException extends AppException {
  ServiceUnavailableException({
    String? message,
    super.code,
    super.originalError,
    super.stackTrace,
  }) : super(message: message ?? ErrorMessages.serviceUnavailable);
}

/// The caller exceeded a quota / rate limit (quota-exceeded, too-many-requests).
class RateLimitException extends AppException {
  RateLimitException({
    String? message,
    super.code,
    super.originalError,
    super.stackTrace,
  }) : super(message: message ?? ErrorMessages.tooManyRequests);
}

/// The operation was cancelled or aborted before completing.
class CancelledException extends AppException {
  CancelledException({
    String? message,
    super.code,
    super.originalError,
    super.stackTrace,
  }) : super(message: message ?? ErrorMessages.cancelled);
}

/// Central error handler for the application
class ErrorHandler {
  static void handle(Object e, StackTrace st) {
    AppLogger.error('ErrorHandler', 'Unhandled error', e, st);
  }

  static final ErrorHandler _instance = ErrorHandler._internal();

  factory ErrorHandler() {
    return _instance;
  }

  ErrorHandler._internal();

  /// Build the concrete exception for a resolved (message, kind) mapping while
  /// keeping the originating error code / error / stack trace attached.
  static AppException _buildAppException(
    _ExceptionKind kind,
    String message,
    String? code,
    Object? originalError,
    StackTrace? stackTrace,
  ) {
    return switch (kind) {
      _ExceptionKind.forbidden => ForbiddenException(
        message: message,
        code: code,
        originalError: originalError,
        stackTrace: stackTrace,
      ),
      _ExceptionKind.unauthorized => UnauthorizedException(
        message: message,
        code: code,
        originalError: originalError,
        stackTrace: stackTrace,
      ),
      _ExceptionKind.validation => ValidationException(
        message: message,
        code: code,
        originalError: originalError,
        stackTrace: stackTrace,
      ),
      _ExceptionKind.notFound => NotFoundException(
        message: message,
        code: code,
        originalError: originalError,
        stackTrace: stackTrace,
      ),
      _ExceptionKind.network => NetworkException(
        message: message,
        code: code,
        originalError: originalError,
        stackTrace: stackTrace,
      ),
      _ExceptionKind.unavailable => ServiceUnavailableException(
        message: message,
        code: code,
        originalError: originalError,
        stackTrace: stackTrace,
      ),
      _ExceptionKind.timeout => TimeoutException(
        message: message,
        code: code,
        originalError: originalError,
        stackTrace: stackTrace,
      ),
      _ExceptionKind.rateLimit => RateLimitException(
        message: message,
        code: code,
        originalError: originalError,
        stackTrace: stackTrace,
      ),
      _ExceptionKind.cancelled => CancelledException(
        message: message,
        code: code,
        originalError: originalError,
        stackTrace: stackTrace,
      ),
      _ExceptionKind.database => DatabaseException(
        message: message,
        code: code,
        originalError: originalError,
        stackTrace: stackTrace,
      ),
    };
  }

  /// Handle network exceptions.
  ///
  /// [SocketException] and [HandshakeException] are matched by type (never by
  /// message text) so TLS/certificate failures are reported separately from a
  /// plain connectivity loss.
  static AppException handleNetworkException(
    dynamic error,
    StackTrace? stackTrace,
  ) {
    if (error is AppException) {
      return error;
    } else if (error is dart_async.TimeoutException) {
      return TimeoutException(
        message: error.message ?? ErrorMessages.requestTimedOut,
        originalError: error,
        stackTrace: stackTrace,
      );
    } else if (error is HandshakeException) {
      // HandshakeException extends TlsException extends IOException, so it has
      // to be checked before SocketException.
      return NetworkException(
        message: ErrorMessages.handshakeError,
        originalError: error,
        stackTrace: stackTrace,
      );
    } else if (error is SocketException) {
      return NetworkException(
        message: ErrorMessages.socketError,
        originalError: error,
        stackTrace: stackTrace,
      );
    } else if (error is HttpException) {
      return NetworkException(
        message: ErrorMessages.socketError,
        originalError: error,
        stackTrace: stackTrace,
      );
    }
    final appException = AppException(
      message: error.toString(),
      originalError: error,
      stackTrace: stackTrace,
    );
    return NetworkException(
      message: getUserMessage(appException),
      originalError: error,
      stackTrace: stackTrace,
    );
  }

  /// Handle Firebase exceptions using the typed [FirebaseException] contract
  /// (`error.code`) instead of brittle string matching.
  static AppException handleFirebaseException(
    dynamic error,
    StackTrace? stackTrace,
  ) {
    if (error is AppException) {
      return error;
    }
    if (error is FirebaseException) {
      return _fromFirebaseCode(error.code, error.message, error, stackTrace);
    }

    // Non-Firebase errors carry no typed code, so a conservative substring
    // fallback over the known platform codes is the only option left.
    final errorString = error.toString();
    return _fromErrorText(errorString) ??
        DatabaseException(
          message: errorString,
          originalError: error,
          stackTrace: stackTrace,
        );
  }

  /// Map a Firebase platform error code to an application-level exception.
  static AppException _fromFirebaseCode(
    String code,
    String? firebaseMessage,
    Object? originalError,
    StackTrace? stackTrace,
  ) {
    final (String, _ExceptionKind)? mapping = switch (code) {
      // ---- cloud_firestore / google.rpc codes ----
      'permission-denied' => (
        ErrorMessages.permissionDenied,
        _ExceptionKind.forbidden,
      ),
      'unauthenticated' => (
        ErrorMessages.signInRequired,
        _ExceptionKind.unauthorized,
      ),
      'not-found' => (ErrorMessages.notFound, _ExceptionKind.notFound),
      'invalid-argument' ||
      'out-of-range' => (ErrorMessages.invalidInput, _ExceptionKind.validation),
      'already-exists' => (
        ErrorMessages.alreadyExists,
        _ExceptionKind.validation,
      ),
      'failed-precondition' => (
        ErrorMessages.failedPrecondition,
        _ExceptionKind.validation,
      ),
      'unavailable' => (
        ErrorMessages.serviceUnavailable,
        _ExceptionKind.unavailable,
      ),
      'deadline-exceeded' => (
        ErrorMessages.deadlineExceeded,
        _ExceptionKind.timeout,
      ),
      'resource-exhausted' || 'quota-exceeded' || 'too-many-requests' => (
        ErrorMessages.tooManyRequests,
        _ExceptionKind.rateLimit,
      ),
      'network-request-failed' => (
        ErrorMessages.networkRequestFailed,
        _ExceptionKind.network,
      ),
      'cancelled' => (ErrorMessages.cancelled, _ExceptionKind.cancelled),
      'aborted' => (ErrorMessages.aborted, _ExceptionKind.cancelled),
      'data-loss' => (ErrorMessages.dataLoss, _ExceptionKind.database),
      'internal' => (ErrorMessages.internalError, _ExceptionKind.database),
      'unimplemented' => (ErrorMessages.notSupported, _ExceptionKind.database),
      'unknown' => (ErrorMessages.databaseError, _ExceptionKind.database),
      // ---- firebase_auth codes ----
      'user-not-found' => (ErrorMessages.userNotFound, _ExceptionKind.notFound),
      'invalid-credential' ||
      'invalid-login-credentials' ||
      'wrong-password' ||
      'wrong-email' => (
        ErrorMessages.invalidCredential,
        _ExceptionKind.unauthorized,
      ),
      'user-disabled' => (
        ErrorMessages.accountDisabled,
        _ExceptionKind.forbidden,
      ),
      'session-expired' || 'requires-recent-login' => (
        ErrorMessages.unauthorized,
        _ExceptionKind.unauthorized,
      ),
      'invalid-email' ||
      'weak-password' ||
      'invalid-verification-code' ||
      'invalid-verification-id' ||
      'invalid-phone-number' => (
        ErrorMessages.invalidInput,
        _ExceptionKind.validation,
      ),
      'email-already-in-use' ||
      'account-exists-with-different-credential' ||
      'credential-already-in-use' => (
        ErrorMessages.alreadyExists,
        _ExceptionKind.validation,
      ),
      'operation-not-allowed' || 'popup-blocked' => (
        ErrorMessages.permissionDenied,
        _ExceptionKind.forbidden,
      ),
      'popup-closed-by-user' ||
      'cancelled-popup-request' ||
      'user-cancelled' => (ErrorMessages.cancelled, _ExceptionKind.cancelled),
      _ => null,
    };

    final resolved = mapping;
    if (resolved != null) {
      final (String message, _ExceptionKind kind) = resolved;
      return _buildAppException(kind, message, code, originalError, stackTrace);
    }

    // Unknown code: surface the Firebase detail when it carries one.
    final detail = (firebaseMessage == null || firebaseMessage.trim().isEmpty)
        ? ErrorMessages.databaseError
        : firebaseMessage.trim();
    return DatabaseException(
      message: detail,
      code: code,
      originalError: originalError,
      stackTrace: stackTrace,
    );
  }

  /// Last-resort substring mapping for errors that expose no typed code.
  static AppException? _fromErrorText(String errorString) {
    if (errorString.contains('permission-denied')) {
      return UnauthorizedException();
    } else if (errorString.contains('not-found')) {
      return NotFoundException();
    } else if (errorString.contains('unauthenticated')) {
      return UnauthorizedException();
    } else if (errorString.contains('invalid-argument')) {
      return ValidationException();
    } else if (errorString.contains('unavailable')) {
      return ServiceUnavailableException();
    } else if (errorString.contains('deadline-exceeded')) {
      return TimeoutException();
    } else if (errorString.contains('resource-exhausted')) {
      return RateLimitException();
    } else if (errorString.contains('already-exists')) {
      return ValidationException();
    } else if (errorString.contains('failed-precondition')) {
      return ValidationException();
    }
    return null;
  }

  /// Handle platform-channel exceptions (plugin channels, permission_handler,
  /// file/media pickers, speech engines, ...) by their `code` / `message`.
  static AppException handlePlatformException(
    PlatformException error, [
    StackTrace? stackTrace,
  ]) {
    final String normalized = error.code.toLowerCase().replaceAll('-', '_');
    final platformMessage = error.message;

    final (String, _ExceptionKind)? mapping = switch (normalized) {
      'permission_denied' || 'error_permission_denied' || 'access_denied' => (
        ErrorMessages.permissionDenied,
        _ExceptionKind.forbidden,
      ),
      'unauthenticated' || 'unauthorized' => (
        ErrorMessages.signInRequired,
        _ExceptionKind.unauthorized,
      ),
      'not_found' ||
      'file_not_found' => (ErrorMessages.notFound, _ExceptionKind.notFound),
      'invalid_argument' ||
      'invalid_parameters' ||
      'bad_request' => (ErrorMessages.invalidInput, _ExceptionKind.validation),
      'already_exists' => (
        ErrorMessages.alreadyExists,
        _ExceptionKind.validation,
      ),
      'failed_precondition' || 'error_not_allowed' => (
        ErrorMessages.failedPrecondition,
        _ExceptionKind.validation,
      ),
      'deadline_exceeded' ||
      'request_timeout' ||
      'timeout' => (ErrorMessages.deadlineExceeded, _ExceptionKind.timeout),
      'unavailable' || 'service_unavailable' || 'network_error' || 'io_error' =>
        (ErrorMessages.serviceUnavailable, _ExceptionKind.unavailable),
      'resource_exhausted' || 'quota_exceeded' || 'too_many_requests' => (
        ErrorMessages.tooManyRequests,
        _ExceptionKind.rateLimit,
      ),
      'cancelled' ||
      'canceled' ||
      'user_cancelled' => (ErrorMessages.cancelled, _ExceptionKind.cancelled),
      'aborted' => (ErrorMessages.aborted, _ExceptionKind.cancelled),
      'internal' || 'internal_error' => (
        ErrorMessages.internalError,
        _ExceptionKind.database,
      ),
      _ => null,
    };

    if (mapping != null) {
      final (String message, _ExceptionKind kind) = mapping;
      return _buildAppException(kind, message, error.code, error, stackTrace);
    }

    // permission_handler and friends use many plugin-specific codes; any
    // `*_denied` / `*_not_granted` code still means "forbidden".
    if (normalized.endsWith('_denied') ||
        normalized.endsWith('_not_granted') ||
        normalized.endsWith('_not_available')) {
      return _buildAppException(
        _ExceptionKind.forbidden,
        ErrorMessages.permissionDenied,
        error.code,
        error,
        stackTrace,
      );
    }

    final detail = (platformMessage == null || platformMessage.trim().isEmpty)
        ? ErrorMessages.unexpectedError
        : platformMessage.trim();
    return AppException(
      message: detail,
      code: error.code,
      originalError: error,
      stackTrace: stackTrace,
    );
  }

  /// Handle validation errors
  static AppException handleValidationException(String message) {
    return ValidationException(message: message);
  }

  /// Handle generic exceptions
  static AppException handleException(
    dynamic error,
    StackTrace? stackTrace, {
    String? customMessage,
  }) {
    // AB29: never double-wrap — an AppException (including one nested as
    // another AppException's originalError) is returned as-is, flattened.
    var current = error;
    while (current is AppException && current.originalError is AppException) {
      current = current.originalError;
    }
    if (current is AppException) {
      return current;
    }

    if (error is PlatformException) {
      return handlePlatformException(error, stackTrace);
    }

    if (error is SocketException || error is HttpException) {
      return handleNetworkException(error, stackTrace);
    }

    if (error is dart_async.TimeoutException) {
      return handleNetworkException(error, stackTrace);
    }

    final message = customMessage ?? error.toString();

    return AppException(
      message: message.isEmpty ? ErrorMessages.unexpectedError : message,
      originalError: error,
      stackTrace: stackTrace,
    );
  }

  /// #301: one-call entry point to standardize error handling. Normalizes any
  /// thrown value into an [AppException], logs it, and returns a user-safe
  /// message so screens don't each re-implement catch/print/snackbar logic.
  static String report(Object error, [StackTrace? stackTrace]) {
    final exception = handleException(error, stackTrace);
    logError(exception);
    return getUserMessage(exception);
  }

  /// Determine user-friendly message from exception
  static String getUserMessage(AppException exception) {
    return switch (exception) {
      NetworkException() => ErrorMessages.networkError,
      TimeoutException() => ErrorMessages.networkTimeout,
      UnauthorizedException() => ErrorMessages.unauthorized,
      ForbiddenException() => ErrorMessages.forbidden,
      NotFoundException() => ErrorMessages.notFound,
      ValidationException() => exception.message,
      DatabaseException() => ErrorMessages.databaseError,
      CacheException() => ErrorMessages.cacheError,
      ServiceUnavailableException() => ErrorMessages.serviceUnavailable,
      RateLimitException() => ErrorMessages.tooManyRequests,
      CancelledException() => ErrorMessages.cancelled,
      _ =>
        exception.message.isEmpty
            ? ErrorMessages.unexpectedError
            : exception.message,
    };
  }

  /// Log error to console (development only)
  /// AB28: [fatal] marks crashes (vs handled non-fatals) in Crashlytics.
  static void logError(AppException exception, {bool fatal = false}) {
    AppLogger.error(
      'ErrorHandler',
      exception.message,
      exception.originalError,
      exception.stackTrace,
    );
    if (exception.code != null) {
      AppLogger.error('ErrorHandler', 'Code: ${exception.code}');
    }

    // Sanitize reason before sending to Crashlytics to prevent PII/API key leaks
    final sanitizedReason = PiiSanitizer.sanitize(exception.message);

    unawaited(
      FirebaseCrashlytics.instance.recordError(
        exception.originalError ?? exception,
        exception.stackTrace,
        reason: sanitizedReason,
        fatal: fatal,
      ),
    );
  }

  /// Log error with context
  /// AB28: [fatal] marks crashes (vs handled non-fatals) in Crashlytics.
  static void logErrorWithContext(
    AppException exception,
    String context, {
    bool fatal = false,
  }) {
    AppLogger.error(
      context,
      exception.message,
      exception.originalError,
      exception.stackTrace,
    );

    // Sanitize reason before sending to Crashlytics
    final sanitizedReason = PiiSanitizer.sanitize(
      '[$context] ${exception.message}',
    );

    unawaited(
      FirebaseCrashlytics.instance.recordError(
        exception.originalError ?? exception,
        exception.stackTrace,
        reason: sanitizedReason,
        fatal: fatal,
      ),
    );
  }
}

/// Result wrapper for better error handling — sealed to prevent invalid states.
/// Only [Success] (with non-null data when T non-nullable) or [Failure]
/// (with [AppException]) are valid. Factory constructors assert invariants.
sealed class Result<T> {
  const Result();

  factory Result.success(T data) = Success<T>;
  factory Result.failure(AppException error) = Failure<T>;

  bool get isSuccess => this is Success<T>;
  bool get isFailure => this is Failure<T>;

  T? get data => this is Success<T> ? (this as Success<T>).data : null;
  AppException? get error =>
      this is Failure<T> ? (this as Failure<T>).error : null;

  /// Execute callback on success — passes [Success.data] even when nullable.
  void onSuccess(void Function(T) callback) {
    if (this is Success<T>) {
      callback((this as Success<T>).data);
    }
  }

  /// Execute callback on failure
  void onFailure(void Function(AppException) callback) {
    if (this is Failure<T>) {
      callback((this as Failure<T>).error);
    }
  }

  /// Map the result to another type. A success that cannot be mapped is a
  /// failure, so the stack trace is logged immediately at the conversion site.
  Result<R> map<R>(R Function(T) mapper) {
    if (this is Success<T>) {
      try {
        return Result.success(mapper((this as Success<T>).data));
      } on Exception catch (e, stackTrace) {
        final exception = ErrorHandler.handleException(e, stackTrace);
        AppLogger.error(
          'Result.map',
          'Success to Failure conversion failed: ${exception.message}',
          e,
          stackTrace,
        );
        return Result.failure(exception);
      }
    }
    final f = this as Failure<T>;
    return Result.failure(f.error);
  }

  /// Bind the result to another operation. A success that throws is converted
  /// into a failure with the stack trace logged immediately.
  ///
  /// AB30: only [Exception] is caught — [Error]s (programming bugs: StateError
  /// misuse excluded, assertion failures, OOM, stack overflow) rethrow so
  /// they surface in Crashlytics instead of masquerading as data failures.
  Future<Result<R>> asyncMap<R>(Future<R> Function(T) mapper) async {
    if (this is Success<T>) {
      try {
        final result = await mapper((this as Success<T>).data);
        return Result.success(result);
      } on Exception catch (e, stackTrace) {
        final exception = ErrorHandler.handleException(e, stackTrace);
        AppLogger.error(
          'Result.asyncMap',
          'Success to Failure conversion failed: ${exception.message}',
          e,
          stackTrace,
        );
        return Result.failure(exception);
      }
    }
    final f = this as Failure<T>;
    return Result.failure(f.error);
  }

  /// Get error message or null
  String? getErrorMessage() => isSuccess
      ? null
      : (error != null
            ? ErrorHandler.getUserMessage(error!)
            : ErrorMessages.unexpectedError);
}

/// Success holds [data]. Use [Result.success] factory.
final class Success<T> extends Result<T> {
  @override
  final T data;
  const Success(this.data);
}

/// Failure holds [error]. Use [Result.failure] factory.
final class Failure<T> extends Result<T> {
  @override
  final AppException error;
  const Failure(this.error);

  /// String view for callers expecting `String error` (see ALL_ISSUES #7 spec).
  String get message => error.message;
}

// Backwards-compat alias: some older code may reference `Result<T>` as data/error container.
// The sealed hierarchy above is the canonical API; factories preserve call sites.

/// Safe async wrapper
Future<Result<T>> safeAsync<T>(Future<T> Function() operation) async {
  try {
    final result = await operation();
    return Result.success(result);
  } on Exception catch (e, stackTrace) {
    return Result.failure(ErrorHandler.handleException(e, stackTrace));
  }
}

/// Safe sync wrapper
Result<T> safe<T>(T Function() operation) {
  try {
    final result = operation();
    return Result.success(result);
  } on Exception catch (e, stackTrace) {
    return Result.failure(ErrorHandler.handleException(e, stackTrace));
  }
}
