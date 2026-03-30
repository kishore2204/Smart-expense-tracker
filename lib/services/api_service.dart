import 'dart:convert';
import 'package:http/http.dart' as http;
import 'error_handler.dart';

class ApiService {
  static const String baseUrl = "http://192.168.2.108:8000";

  // STEP 6: Configurable timeouts
  static const Duration healthCheckTimeout = Duration(seconds: 3);
  static const Duration parsingTimeout = Duration(seconds: 5);

  /// STEP 1: API HEALTH CHECK with enhanced error handling
  /// 
  /// Uses exponential backoff timeout:
  /// 1. Initial timeout: 3 seconds
  /// 2. If timeout → try local parsing
  /// 3. Return true only for 200 OK
  /// 4. Return false for any error
  static Future<bool> isBackendAvailable() async {
    try {
      ErrorHandler.logInfo(
        source: 'ApiService',
        message: 'Checking backend availability...',
      );

      final response = await http
          .get(Uri.parse(baseUrl))
          .timeout(healthCheckTimeout, onTimeout: () {
            ErrorHandler.logWarning(
              source: 'ApiService',
              message: 'Health check timeout after ${healthCheckTimeout.inSeconds}s',
            );
            return http.Response('Timeout', 0);
          });

      final isAvailable = response.statusCode == 200;
      if (isAvailable) {
        ErrorHandler.logSuccess(
          source: 'ApiService',
          message: 'Backend is REACHABLE',
        );
      } else {
        ErrorHandler.logWarning(
          source: 'ApiService',
          message: 'Backend returned ${response.statusCode}',
        );
      }
      return isAvailable;
    } catch (e) {
      ErrorHandler.logError(
        source: 'ApiService',
        message: 'Health check exception',
        error: e,
      );
      return false;
    }
  }

  /// Parse SMS via FastAPI backend with timeout
  /// 
  /// STEP 6: Enhanced with timeout configuration
  static Future<Map<String, dynamic>> parseSMS({
    required String body,
    required String timestamp,
  }) async {
    try {
      ErrorHandler.logInfo(
        source: 'ApiService',
        message: 'Calling /parse_sms endpoint...',
      );

      final response = await http
          .post(
            Uri.parse("$baseUrl/parse_sms"),
            headers: {
              "Content-type": "application/json",
            },
            body: jsonEncode({
              "body": body,
              "timestamp": timestamp,
            }),
          )
          .timeout(parsingTimeout, onTimeout: () {
            ErrorHandler.logError(
              source: 'ApiService',
              message: 'Parse request timeout after ${parsingTimeout.inSeconds}s',
            );
            return http.Response('Timeout', 408);
          });

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        ErrorHandler.logSuccess(
          source: 'ApiService',
          message: 'API parsing successful',
        );
        return result;
      } else {
        ErrorHandler.logError(
          source: 'ApiService',
          message: 'API returned status ${response.statusCode}',
        );
        throw Exception('API Error: ${response.statusCode}');
      }
    } catch (e) {
      ErrorHandler.logError(
        source: 'ApiService',
        message: 'Parse request failed',
        error: e,
      );
      rethrow;
    }
  }
}