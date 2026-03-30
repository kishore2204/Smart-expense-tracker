import 'package:intl/intl.dart';

/// Local SMS Parser for Flutter (Fallback when FastAPI is unavailable)
/// 
/// This parser implements regex-based transaction parsing
/// matching the Python backend logic in main.py.
/// 
/// Replicates the same parsing steps as FastAPI:
/// 1. Extract amount using regex
/// 2. Detect type (debit/credit/unknown)
/// 3. Extract party (merchant/sender)
/// 4. Convert timestamp to date and time

class LocalParser {
  /// Main parsing function - returns same format as FastAPI
  /// 
  /// Input:
  ///   body: SMS message text
  ///   timestamp: Unix timestamp in milliseconds
  /// 
  /// Output: {amount, type, party, date, time}
  static Map<String, dynamic> parseSMS({
    required String body,
    required String timestamp,
  }) {
    print('[LocalParser] Parsing: "$body"');
    
    final amount = _extractAmount(body);
    final type = _detectTransactionType(body);
    final party = _extractParty(body, type);
    final (date, time) = _convertTimestamp(timestamp);
    
    final result = {
      'amount': amount,
      'type': type,
      'party': party,
      'date': date,
      'time': time,
    };
    
    print('[LocalParser] Result: $result');
    return result;
  }

  // ==================== STEP 1: AMOUNT EXTRACTION ====================

  /// Extract amount from SMS using regex pattern
  /// 
  /// Pattern matches: "Rs. 500", "Rs 500", "Rs.1500.50"
  /// Regex: r'Rs\.?\s*(\d+(?:\.\d+)?)'
  /// 
  /// Examples:
  ///   "Debit of Rs. 500" → 500.0
  ///   "Credited Rs 2000" → 2000.0
  ///   "Rs.1200.75" → 1200.75
  ///   "No amount" → 0.0
  static double _extractAmount(String message) {
    try {
      // Pattern: Rs. or Rs, optional whitespace, digits, optional decimal
      final regex = RegExp(r'Rs\.?\s*(\d+(?:\.\d+)?)');
      final match = regex.firstMatch(message);
      
      if (match != null) {
        return double.parse(match.group(1)!);
      }
      return 0.0;
    } catch (e) {
      print('[LocalParser] Amount extraction error: $e');
      return 0.0;
    }
  }

  // ==================== STEP 2: TYPE DETECTION ====================

  /// Detect transaction type (debit/credit/unknown)
  /// 
  /// Logic:
  /// - If message contains "debit" → debit
  /// - If message contains "credit" → credit
  /// - Otherwise → unknown
  /// 
  /// Keywords:
  ///   Debit: debited, debit, withdrawn, charged, paid
  ///   Credit: credited, credit, deposited, received
  /// 
  /// Examples:
  ///   "Debit of Rs. 500" → "debit"
  ///   "Credited Rs 2000" → "credit"
  ///   "Amount transferred" → "unknown"
  static String _detectTransactionType(String message) {
    try {
      final msgLower = message.toLowerCase();
      
      if (msgLower.contains('debit')) {
        return 'debit';
      } else if (msgLower.contains('credit')) {
        return 'credit';
      } else {
        return 'unknown';
      }
    } catch (e) {
      print('[LocalParser] Type detection error: $e');
      return 'unknown';
    }
  }

  // ==================== STEP 3: PARTY EXTRACTION ====================

  /// Extract party (merchant for debit, sender for credit)
  /// 
  /// Debit: Extract after "to"
  ///   "Debit of Rs. 500 to Starbucks" → "Starbucks"
  /// 
  /// Credit: Extract VPA or sender name
  ///   "Credited Rs. 2000, VPA john@icici" → "john@icici"
  ///   "Credited Rs.5000 by mom" → "mom"
  static String _extractParty(String message, String type) {
    try {
      if (type == 'debit') {
        return _extractPartyDebit(message);
      } else if (type == 'credit') {
        return _extractPartyCredit(message);
      } else {
        return 'Unknown';
      }
    } catch (e) {
      print('[LocalParser] Party extraction error: $e');
      return 'Unknown';
    }
  }

  /// Extract merchant name for debit transactions
  /// 
  /// Pattern: "to <MERCHANT>" 
  /// Regex: r'to\s+([a-zA-Z\s0-9]+?)(?:\.|,|$)'
  /// 
  /// Examples:
  ///   "Debit to Starbucks. Balance" → "Starbucks"
  ///   "paid to Amazon, Ref:" → "Amazon"
  ///   "Debit to Online Shop" → "Online Shop"
  static String _extractPartyDebit(String message) {
    try {
      final regex = RegExp(
        r'to\s+([a-zA-Z\s0-9]+?)(?:\.|,|$)',
        caseSensitive: false,
      );
      final match = regex.firstMatch(message);
      
      if (match != null) {
        return match.group(1)!.trim();
      }
      return 'Unknown';
    } catch (e) {
      print('[LocalParser] Debit party extraction error: $e');
      return 'Unknown';
    }
  }

  /// Extract sender/VPA for credit transactions
  /// 
  /// Priority:
  /// 1. Extract VPA (Virtual Payment Address)
  ///    Pattern: r'vpa\s+([a-zA-Z0-9@._-]+)'
  /// 2. Extract "by <NAME>"
  ///    Pattern: r'by\s+([a-zA-Z0-9\s@._-]+?)(?:\.|$)'
  /// 3. Default: "Unknown"
  /// 
  /// Examples:
  ///   "Credited Rs. 2000, VPA john@icici" → "john@icici"
  ///   "Credited Rs.5000 by mom" → "mom"
  ///   "Amount deposited: Rs.1000" → "Unknown"
  static String _extractPartyCredit(String message) {
    try {
      final msgLower = message.toLowerCase();
      
      // Try VPA pattern first
      final vpaRegex = RegExp(r'vpa\s+([a-zA-Z0-9@._-]+)');
      final vpaMatch = vpaRegex.firstMatch(msgLower);
      if (vpaMatch != null) {
        return vpaMatch.group(1)!;
      }
      
      // Try "by" pattern
      final byRegex = RegExp(
        r'by\s+([a-zA-Z0-9\s@._-]+?)(?:\.|$)',
        caseSensitive: false,
      );
      final byMatch = byRegex.firstMatch(message);
      if (byMatch != null) {
        return byMatch.group(1)!.trim();
      }
      
      return 'Unknown';
    } catch (e) {
      print('[LocalParser] Credit party extraction error: $e');
      return 'Unknown';
    }
  }

  // ==================== STEP 4: TIMESTAMP CONVERSION ====================

  /// Convert Unix timestamp (milliseconds) to date and time
  /// 
  /// Input: Milliseconds since epoch (1000 × seconds)
  /// Output: (date, time) in ISO format
  ///   date: YYYY-MM-DD (e.g., "2026-03-20")
  ///   time: HH:MM:SS (e.g., "14:30:45")
  /// 
  /// Example:
  ///   Input: "1747800645000"
  ///   Output: ("2026-03-20", "14:30:45")
  static (String, String) _convertTimestamp(String timestamp) {
    try {
      if (timestamp.isEmpty) {
        return ('', '');
      }
      
      // Convert milliseconds to seconds
      final timestampMs = int.parse(timestamp);
      final timestampSeconds = timestampMs ~/ 1000;
      
      // Create DateTime from seconds since epoch
      final dateTime = DateTime.fromMillisecondsSinceEpoch(timestampMs);
      
      // Format as YYYY-MM-DD and HH:MM:SS
      final date = DateFormat('yyyy-MM-dd').format(dateTime);
      final time = DateFormat('HH:mm:ss').format(dateTime);
      
      return (date, time);
    } catch (e) {
      print('[LocalParser] Timestamp conversion error: $e');
      return ('', '');
    }
  }
}
