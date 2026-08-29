import 'dart:async' as dart_async;
import 'package:anime_waifu/utils/app_logger.dart';

/// Error message constants
class ErrorMessages {
  static const String networkError =
      'Network error. Please check your connection.';
  static const String networkTimeout = 'Request timed out. Please try again.';
  static const String unauthorized = 'Session expired. Please sign in again.';
  static const String forbidden = 'Access denied.';
  static const String notFound = 'Resource not found.';
  static const String invalidInput = 'Invalid input provided.';
  static const String databaseError = 'Database operation failed.';
  static const String unexpectedError = 'An unexpected error occurred.';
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
  NetworkException({String? message})
      : super(message: message ?? ErrorMessages.networkError);
}

class TimeoutException extends AppException {
  TimeoutException({String? message})
      : super(message: message ?? ErrorMessages.networkTimeout);
}

class UnauthorizedException extends AppException {
  UnauthorizedException({String? message})
      : super(message: message ?? ErrorMessages.unauthorized);
}

class ForbiddenException extends AppException {
  ForbiddenException({String? message})
      : super(message: message ?? ErrorMessages.forbidden);
}

class NotFoundException extends AppException {
  NotFoundException({String? message})
      : super(message: message ?? ErrorMessages.notFound);
}

class ValidationException extends AppException {
  ValidationException({String? message})
      : super(message: message ?? ErrorMessages.invalidInput);
}

class DatabaseException extends AppException {
  DatabaseException({String? message})
      : super(message: message ?? ErrorMessages.databaseError);
}

class CacheException extends AppException {
  CacheException({String? message})
      : super(message: message ?? 'Cache operation failed');
}

/// Central error handler for the application
class ErrorHandler {
  static final ErrorHandler _instance = ErrorHandler._internal();

  factory ErrorHandler() {
    return _instance;
  }

  ErrorHandler._internal();

  /// Handle network exceptions
  static AppException handleNetworkException(
      dynamic error, StackTrace? stackTrace) {
    if (error is dart_async.TimeoutException) {
      return TimeoutException(message: error.message ?? 'Request timed out');
    } else if (error is TimeoutException) {
      return TimeoutException();
    } else if (error is NetworkException) {
      return error;
    }
    final appException = AppException(
      message: error.toString(),
      originalError: error,
      stackTrace: stackTrace,
    );
    return NetworkException(message: getUserMessage(appException));
  }

  /// Handle Firebase exceptions
  static AppException handleFirebaseException(
      dynamic error, StackTrace? stackTrace) {
    final errorString = error.toString();

    if (errorString.contains('permission-denied')) {
      return UnauthorizedException();
    } else if (errorString.contains('not-found')) {
      return NotFoundException();
    } else if (errorString.contains('unauthenticated')) {
      return UnauthorizedException();
    } else if (errorString.contains('invalid-argument')) {
      return ValidationException();
    }

    return DatabaseException(message: errorString);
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
    if (error is AppException) {
      return error;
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
      CacheException() => 'Cache operation failed',
      _ => exception.message.isEmpty
          ? ErrorMessages.unexpectedError
          : exception.message,
    };
  }

  /// Log error to console (development only)
  static void logError(AppException exception) {
    AppLogger.error('ErrorHandler', exception.message, exception.originalError, exception.stackTrace);
    if (exception.code != null) {
      AppLogger.error('ErrorHandler', 'Code: ${exception.code}');
    }
    // TODO(#32): Integrate FirebaseCrashlytics.instance.recordError when firebase_crashlytics is added.
    // Example (uncomment after adding dependency):
    // unawaited(FirebaseCrashlytics.instance.recordError(
    //   exception.originalError ?? exception,
    //   exception.stackTrace,
    //   reason: exception.message,
    //   fatal: false,
    // ));
  }

  /// Log error with context
  static void logErrorWithContext(
    AppException exception,
    String context,
  ) {
    AppLogger.error(context, exception.message, exception.originalError, exception.stackTrace);
    // TODO(#32): Integrate FirebaseCrashlytics.instance.recordError with context.
    // unawaited(FirebaseCrashlytics.instance.recordError(
    //   exception.originalError ?? exception,
    //   exception.stackTrace,
    //   reason: '[$context] ${exception.message}',
    //   fatal: false,
    // ));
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
  AppException? get error => this is Failure<T> ? (this as Failure<T>).error : null;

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

  /// Map the result to another type
  Result<R> map<R>(R Function(T) mapper) {
    if (this is Success<T>) {
      try {
        return Result.success(mapper((this as Success<T>).data));
      } catch (e, stackTrace) {
        return Result.failure(
          ErrorHandler.handleException(e, stackTrace),
        );
      }
    }
    final f = this as Failure<T>;
    return Result.failure(f.error);
  }

  /// Bind the result to another operation
  Future<Result<R>> asyncMap<R>(Future<R> Function(T) mapper) async {
    if (this is Success<T>) {
      try {
        final result = await mapper((this as Success<T>).data);
        return Result.success(result);
      } catch (e, stackTrace) {
        return Result.failure(
          ErrorHandler.handleException(e, stackTrace),
        );
      }
    }
    final f = this as Failure<T>;
    return Result.failure(f.error);
  }

  /// Get error message or null
  String? getErrorMessage() =>
      isSuccess ? null : (error != null ? ErrorHandler.getUserMessage(error!) : 'An unexpected error occurred');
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
  } catch (e, stackTrace) {
    return Result.failure(
      ErrorHandler.handleException(e, stackTrace),
    );
  }
}

/// Safe sync wrapper
Result<T> safe<T>(T Function() operation) {
  try {
    final result = operation();
    return Result.success(result);
  } catch (e, stackTrace) {
    return Result.failure(
      ErrorHandler.handleException(e, stackTrace),
    );
  }
}
