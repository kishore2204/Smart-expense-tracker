import 'dart:async';

/// Custom exception for parsing errors
class ParsingException implements Exception {
  final String message;
  final dynamic originalError;
  final StackTrace? stackTrace;

  ParsingException({
    required this.message,
    this.originalError,
    this.stackTrace,
  });

  @override
  String toString() => '[ParsingError] $message';
}

/// Error handler utility for parsing and database operations
class ErrorHandler {
  /// Log error with context
  static void logError({
    required String source,
    required String message,
    dynamic error,
    StackTrace? stackTrace,
  }) {
    print('❌ [$source] $message');
    if (error != null) {
      print('   Error: $error');
    }
    if (stackTrace != null) {
      print('   Stack: $stackTrace');
    }
  }

  /// Log warning (non-critical issue)
  static void logWarning({
    required String source,
    required String message,
  }) {
    print('⚠️  [$source] $message');
  }

  /// Log info (debug information)
  static void logInfo({
    required String source,
    required String message,
  }) {
    print('ℹ️  [$source] $message');
  }

  /// Log success
  static void logSuccess({
    required String source,
    required String message,
  }) {
    print('✓ [$source] $message');
  }

  /// Format error message for user display
  static String getUserFriendlyMessage(dynamic error) {
    if (error is TimeoutException) {
      return 'Server is taking too long. Using local parsing...';
    } else if (error is ParsingException) {
      return 'Unable to process transaction. Please try again.';
    } else {
      return 'Connection issue. Data saved locally.';
    }
  }
}

/// Retry configuration
class RetryConfig {
  final int maxAttempts;
  final Duration delay;
  final double backoffMultiplier;

  RetryConfig({
    this.maxAttempts = 3,
    this.delay = const Duration(milliseconds: 500),
    this.backoffMultiplier = 1.5,
  });
}

/// Retry helper function
Future<T> retryWithExponentialBackoff<T>(
  Future<T> Function() operation, {
  RetryConfig? config,
}) async {
  config ??= RetryConfig();
  
  int attempt = 0;
  Duration currentDelay = config.delay;

  while (attempt < config.maxAttempts) {
    try {
      attempt++;
      ErrorHandler.logInfo(
        source: 'RetryHelper',
        message: 'Attempt $attempt/${config.maxAttempts}',
      );
      return await operation();
    } catch (e) {
      if (attempt >= config.maxAttempts) {
        ErrorHandler.logError(
          source: 'RetryHelper',
          message: 'All $attempt attempts failed',
          error: e,
        );
        rethrow;
      }

      ErrorHandler.logWarning(
        source: 'RetryHelper',
        message: 'Attempt $attempt failed, retrying in ${currentDelay.inMilliseconds}ms...',
      );

      await Future.delayed(currentDelay);
      currentDelay =
          Duration(milliseconds: (currentDelay.inMilliseconds * config.backoffMultiplier).toInt());
    }
  }

  throw ParsingException(message: 'All retry attempts exhausted');
}
