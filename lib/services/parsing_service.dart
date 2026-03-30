import 'dart:convert';
import 'dart:async';
import 'api_service.dart';
import 'local_parser.dart';
import 'error_handler.dart';

class ParsingService {
  // STEP 6: Configuration for error handling
  static const Duration _apiHealthCheckTimeout = Duration(seconds: 3);
  static const Duration _apiParsingTimeout = Duration(seconds: 5);
  static const int _maxRetries = 2;

  /// Main entry point for parsing transactions
  /// 
  /// Returns a transaction in standard format:
  /// {
  ///   "amount": double,
  ///   "type": "debit" or "credit",
  ///   "party": string,
  ///   "date": string,
  ///   "time": string
  /// }
  /// 
  /// Decision logic:
  /// 1. Check if FastAPI backend is available
  /// 2. If YES → use ApiService.parseSMS() with retry
  /// 3. If NO → use LocalParser.parseSMS()
  /// 4. Handle errors gracefully with automatic fallback
  /// 5. Never throw—always provide a result
  
  static Future<Map<String, dynamic>> parseTransaction({
    required String body,
    required String timestamp,
  }) async {
    try {
      ErrorHandler.logInfo(
        source: 'ParsingService',
        message: 'Starting transaction parsing',
      );

      // STEP 1: Check if backend is available (with timeout)
      final isApiAvailable = await _checkBackendWithTimeout();

      if (isApiAvailable) {
        // STEP 2: Route to API parsing with retry logic
        ErrorHandler.logInfo(
          source: 'ParsingService',
          message: 'Backend available, attempting API parsing...',
        );
        return await _parseWithApiRetry(body, timestamp);
      } else {
        // STEP 3: Route to local parsing
        ErrorHandler.logWarning(
          source: 'ParsingService',
          message: 'Backend unavailable, using LOCAL parsing',
        );
        return await _parseWithLocal(body, timestamp);
      }
    } catch (e) {
      // STEP 4: Ultimate fallback—always try local parsing
      ErrorHandler.logError(
        source: 'ParsingService',
        message: 'Unexpected error in routing',
        error: e,
      );
      try {
        return await _parseWithLocal(body, timestamp);
      } catch (localError) {
        // STEP 5: If even local fails, return safe default
        ErrorHandler.logError(
          source: 'ParsingService',
          message: 'Local parsing also failed',
          error: localError,
        );
        return _getSafeDefaultTransaction();
      }
    }
  }

  /// Check backend availability with timeout
  static Future<bool> _checkBackendWithTimeout() async {
    try {
      final result = await ApiService.isBackendAvailable()
          .timeout(_apiHealthCheckTimeout);
      return result;
    } on TimeoutException {
      ErrorHandler.logWarning(
        source: 'ParsingService',
        message: 'Health check timeout (${_apiHealthCheckTimeout.inSeconds}s)',
      );
      return false;
    } catch (e) {
      ErrorHandler.logError(
        source: 'ParsingService',
        message: 'Health check failed',
        error: e,
      );
      return false;
    }
  }

  /// Parse using FastAPI backend with exponential backoff retry
  static Future<Map<String, dynamic>> _parseWithApiRetry(
    String body,
    String timestamp,
  ) async {
    RetryConfig retryConfig = RetryConfig(
      maxAttempts: _maxRetries,
      delay: const Duration(milliseconds: 300),
      backoffMultiplier: 2.0,
    );

    try {
      final result = await retryWithExponentialBackoff(
        () => _parseWithApiOnce(body, timestamp),
        config: retryConfig,
      );
      result['source'] = 'api';
      return result;
    } catch (e) {
      ErrorHandler.logError(
        source: 'ParsingService',
        message: 'API parsing exhausted all retries',
        error: e,
      );
      // Fallback to local
      ErrorHandler.logWarning(
        source: 'ParsingService',
        message: 'Falling back to LOCAL parsing after API failure',
      );
      return await _parseWithLocal(body, timestamp);
    }
  }

  /// Single API parsing attempt (with timeout)
  static Future<Map<String, dynamic>> _parseWithApiOnce(
    String body,
    String timestamp,
  ) async {
    try {
      final result = await ApiService.parseSMS(
        body: body,
        timestamp: timestamp,
      ).timeout(_apiParsingTimeout);

      ErrorHandler.logSuccess(
        source: 'ParsingService',
        message: 'API parsing succeeded',
      );
      return result;
    } on TimeoutException {
      throw ParsingException(
        message: 'API parsing timeout (${_apiParsingTimeout.inSeconds}s)',
      );
    } catch (e) {
      throw ParsingException(
        message: 'API parsing failed',
        originalError: e,
      );
    }
  }

  /// Parse using local Flutter parser
  static Future<Map<String, dynamic>> _parseWithLocal(
    String body,
    String timestamp,
  ) async {
    try {
      final result = LocalParser.parseSMS(
        body: body,
        timestamp: timestamp,
      );
      ErrorHandler.logSuccess(
        source: 'ParsingService',
        message: 'Local parsing succeeded',
      );
      result['source'] = 'local';
      return result;
    } catch (e) {
      ErrorHandler.logError(
        source: 'ParsingService',
        message: 'Local parsing failed',
        error: e,
      );
      // Return safe default instead of rethrowing
      final defaultResult = _getSafeDefaultTransaction();
      defaultResult['source'] = 'fallback';
      return defaultResult;
    }
  }

  /// Safe default transaction (fallback)
  /// Used only when everything fails
  static Map<String, dynamic> _getSafeDefaultTransaction() {
    return {
      'amount': 0.0,
      'type': 'unknown',
      'party': 'Unknown',
      'date': DateTime.now().toString().split(' ')[0],
      'time': DateTime.now().toString().split(' ')[1].split('.')[0],
    };
  }
}
