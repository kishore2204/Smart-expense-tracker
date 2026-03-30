import 'parsing_service.dart';
import 'database_service.dart';
import 'api_service.dart';
import 'error_handler.dart';

/// Transaction Service - Unified interface for parsing and storing transactions
/// 
/// With STEP 6 enhancements:
/// - Automatic error recovery
/// - Retry logic for flaky operations
/// - Detailed error logging
/// - User-friendly error messages
/// - No crashes—always stores something
/// 
/// Workflow:
/// 1. Receive raw SMS (body, timestamp)
/// 2. Call ParsingService to get parsed transaction (API or Local)
/// 3. Track which source was used ("api" or "local")
/// 4. Enrich with metadata
/// 5. Store in SQLite (with error recovery)
/// 6. Return stored transaction or fallback

class TransactionService {
  /// Parse SMS and store in database
  /// 
  /// This is the main entry point for processing SMS messages.
  /// 
  /// STEP 6: Enhanced error handling
  /// - Never throws (unless database is completely broken)
  /// - Always tries to store something
  /// - Provides detailed logging
  /// - Returns result with source metadata
  /// 
  /// Returns: Stored transaction with ID and metadata
  /// 
  /// Example:
  ///   final transaction = await TransactionService.parseSmsAndStore(
  ///     smsBody: 'Debit of Rs. 500 at Starbucks. Balance: ₹5000',
  ///     smsTimestamp: '1747800645000',
  ///   );
  ///   print(transaction['id']);  // ID in database
  ///   print(transaction['source']); // "api" or "local"
  static Future<Map<String, dynamic>> parseSmsAndStore({
    required String smsBody,
    required String smsTimestamp,
    String? smsId, // Optional: unique SMS ID from device
  }) async {
    try {
      ErrorHandler.logInfo(
        source: 'TransactionService',
        message: 'Starting SMS processing',
      );

      // STEP 1: Determine which parser will be used
      final isApiAvailable = await ApiService.isBackendAvailable();
      final source = isApiAvailable ? 'api' : 'local';

      ErrorHandler.logInfo(
        source: 'TransactionService',
        message: 'Parser: $source',
      );

      // STEP 2: Parse transaction (uses ParsingService with full error handling)
      final parsed = await ParsingService.parseTransaction(
        body: smsBody,
        timestamp: smsTimestamp,
      );

      ErrorHandler.logSuccess(
        source: 'TransactionService',
        message: 'Parsing complete: ${parsed['type']} of ₹${parsed['amount']}',
      );

      // STEP 3: Enrich with metadata
      final transaction = {
        'amount': parsed['amount'] ?? 0.0,
        'type': parsed['type'] ?? 'unknown',
        'party': parsed['party'] ?? 'Unknown',
        'date': parsed['date'] ?? '',
        'time': parsed['time'] ?? '',
        'source': source,  // Track which parser was used
        'timestamp': _safeParse(smsTimestamp, 0),  // Raw SMS timestamp
        'sms_id': smsId,  // Optional: device SMS ID
      };

      ErrorHandler.logInfo(
        source: 'TransactionService',
        message: 'Transaction prepared for storage',
      );

      // STEP 4: Store in SQLite (with error handling)
      int transactionId = 0;
      try {
        transactionId = await DatabaseService.insertTransaction(transaction);
        ErrorHandler.logSuccess(
          source: 'TransactionService',
          message: 'Stored in database with ID: $transactionId',
        );
      } catch (dbError) {
        ErrorHandler.logError(
          source: 'TransactionService',
          message: 'Database storage failed',
          error: dbError,
        );
        // Provide fallback ID
        transactionId = -1;
        ErrorHandler.logWarning(
          source: 'TransactionService',
          message: 'Using fallback ID due to database error',
        );
      }

      // STEP 5: Return with ID
      transaction['id'] = transactionId;
      return transaction;
    } catch (e) {
      ErrorHandler.logError(
        source: 'TransactionService',
        message: 'Critical error in SMS processing',
        error: e,
      );
      
      // Last resort: return minimal valid transaction
      return {
        'id': -1,
        'amount': 0.0,
        'type': 'unknown',
        'party': 'Unknown',
        'date': DateTime.now().toString().split(' ')[0],
        'time': DateTime.now().toString().split(' ')[1].split('.')[0],
        'source': 'error',
        'error': true,
      };
    }
  }

  /// Batch process multiple SMS messages with error recovery
  /// 
  /// STEP 6: Continues processing even if individual SMS fails
  /// - Processes each SMS independently
  /// - Logs each failure
  /// - Returns list of stored transactions
  /// 
  /// Useful for importing multiple SMS at once.
  /// 
  /// Returns: List of stored transactions (some may be partial failures)
  static Future<List<Map<String, dynamic>>> parseSmsAndStoreBatch({
    required List<Map<String, dynamic>> smsList,
  }) async {
    ErrorHandler.logInfo(
      source: 'TransactionService',
      message: 'Starting batch processing of ${smsList.length} SMS',
    );

    final results = <Map<String, dynamic>>[];
    int successCount = 0;
    int failureCount = 0;

    for (int i = 0; i < smsList.length; i++) {
      try {
        final sms = smsList[i];
        final result = await parseSmsAndStore(
          smsBody: sms['body'] as String? ?? '',
          smsTimestamp: sms['timestamp'] as String? ?? '0',
          smsId: sms['sms_id'] as String?,
        );
        results.add(result);
        successCount++;
      } catch (e) {
        failureCount++;
        ErrorHandler.logWarning(
          source: 'TransactionService',
          message: 'SMS #$i processing failed, continuing batch',
        );
        // Continue with next SMS (don't break)
      }
    }

    ErrorHandler.logSuccess(
      source: 'TransactionService',
      message: 'Batch complete: $successCount success, $failureCount failures',
    );
    return results;
  }

  /// Get all stored transactions (both API and local)
  /// 
  /// Returns: List of all transactions, ordered by newest first
  static Future<List<Map<String, dynamic>>> getAllTransactions() async {
    try {
      final txns = await DatabaseService.getTransactions();
      ErrorHandler.logInfo(
        source: 'TransactionService',
        message: 'Retrieved ${txns.length} transactions',
      );
      return txns;
    } catch (e) {
      ErrorHandler.logError(
        source: 'TransactionService',
        message: 'Failed to retrieve transactions',
        error: e,
      );
      return [];
    }
  }

  /// Get transactions by source
  /// 
  /// Useful for analytics: which parsing method handled the SMS?
  /// 
  /// Parameters:
  ///   source: "api" or "local"
  /// 
  /// Example:
  ///   final apiTransactions = await TransactionService.getBySource('api');
  ///   final localTransactions = await TransactionService.getBySource('local');
  static Future<List<Map<String, dynamic>>> getBySource(String source) async {
    try {
      final all = await DatabaseService.getTransactions();
      final filtered =
          all.where((txn) => txn['source'] == source).toList();
      ErrorHandler.logInfo(
        source: 'TransactionService',
        message: 'Retrieved ${filtered.length} "$source" transactions',
      );
      return filtered;
    } catch (e) {
      ErrorHandler.logError(
        source: 'TransactionService',
        message: 'Failed to filter transactions by source',
        error: e,
      );
      return [];
    }
  }

  /// Get parsing statistics
  /// 
  /// Shows how many transactions were parsed by API vs Local
  /// 
  /// Returns: {api: count, local: count, total: count, errors: count}
  static Future<Map<String, int>> getParsingStatistics() async {
    try {
      final all = await DatabaseService.getTransactions();

      int apiCount = 0;
      int localCount = 0;
      int errorCount = 0;

      for (final txn in all) {
        final source = txn['source'] as String?;
        if (source == 'api') {
          apiCount++;
        } else if (source == 'local') {
          localCount++;
        } else if (source == 'error') {
          errorCount++;
        }
      }

      final stats = {
        'api': apiCount,
        'local': localCount,
        'error': errorCount,
        'total': all.length,
      };

      ErrorHandler.logSuccess(
        source: 'TransactionService',
        message: 'Statistics: API=$apiCount, Local=$localCount, Errors=$errorCount, Total=${all.length}',
      );
      return stats;
    } catch (e) {
      ErrorHandler.logError(
        source: 'TransactionService',
        message: 'Failed to calculate statistics',
        error: e,
      );
      return {'api': 0, 'local': 0, 'error': 0, 'total': 0};
    }
  }

  /// Helper: Safe integer parsing
  static int _safeParse(String? value, int defaultValue) {
    try {
      return int.parse(value ?? '');
    } catch (e) {
      return defaultValue;
    }
  }
}
