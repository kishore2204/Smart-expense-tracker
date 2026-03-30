import 'package:shared_preferences/shared_preferences.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/services.dart';
import '../services/sms_storage_service.dart';

class MessageScraper {
  // Platform channel for SMS reading
  static late final MethodChannel platform = MethodChannel('com.kishore.expense_tracker/sms');
  // Stores the timestamp when app was installed and permissions granted
  static DateTime? _appInstallationTime;

  /// Request SMS permission from user (Android/iOS)
  /// Call this on first app start before initializing installation time
  static Future<bool> requestSMSPermission() async {
    try {
      // Request SMS read permission
      final status = await Permission.sms.request();

      if (status.isGranted) {
        print('✓ SMS permission GRANTED');
        return true;
      } else if (status.isDenied) {
        print('✗ SMS permission DENIED by user');
        return false;
      } else if (status.isPermanentlyDenied) {
        print('✗ SMS permission PERMANENTLY DENIED - Open app settings');
        openAppSettings();
        return false;
      }
      return false;
    } catch (e) {
      print('✗ Error requesting SMS permission: $e');
      return false;
    }
  }

  /// Check if SMS permission is already granted
  static Future<bool> hasSMSPermission() async {
    try {
      final status = await Permission.sms.status;
      return status.isGranted;
    } catch (e) {
      print('✗ Error checking SMS permission: $e');
      return false;
    }
  }

  /// Retrieves ALL SMS messages from device
  /// Returns list of SMS as Map objects
  /// Uses platform channel to read from device SMS database
  static Future<List<Map<String, dynamic>>> retrieveAllSMS() async {
    try {
      print('📱 Reading SMS from device...');

      // Check if permission is granted
      final hasPermission = await hasSMSPermission();
      if (!hasPermission) {
        print('✗ SMS permission not granted - Cannot read messages');
        return [];
      }

      try {
        // Call native Android code to read SMS
        final List<dynamic> result =
            await platform.invokeMethod('getSMS') as List<dynamic>;

        print('✓ Found ${result.length} total SMS messages on device');

        // Convert to List<Map> format
        List<Map<String, dynamic>> messages = result
            .map((msg) {
              if (msg is Map) {
                return {
                  'sender': msg['sender'] ?? 'Unknown',
                  'body': msg['body'] ?? '',
                  'timestamp': msg['timestamp']?.toString() ?? '0',
                };
              }
              return {
                'sender': 'Unknown',
                'body': '',
                'timestamp': '0',
              };
            })
            .toList();

        return messages;
      } on PlatformException catch (e) {
        print('✗ Failed to read SMS from platform: ${e.message}');
        print('⚠ Falling back to mock data for testing');

        // Fallback to mock data if platform channel fails
        return _getMockSMS();
      }
    } catch (e) {
      print('✗ Error retrieving SMS: $e');
      return [];
    }
  }

  /// Mock SMS data for testing (fallback when device SMS not available)
  static List<Map<String, dynamic>> _getMockSMS() {
    return [
      {
        'sender': 'INDBNK',
        'body': 'Debit of ₹500 at Starbucks Cafe. Balance: ₹5000',
        'timestamp': (DateTime.now().millisecondsSinceEpoch - 3600000).toString(),
      },
      {
        'sender': 'INDBNK',
        'body': 'Debit of ₹1200 at Uber. Balance: ₹4500',
        'timestamp': (DateTime.now().millisecondsSinceEpoch - 7200000).toString(),
      },
      {
        'sender': 'INDBNK',
        'body': 'Debit of ₹3500 at Amazon.com. Balance: ₹1000',
        'timestamp': (DateTime.now().millisecondsSinceEpoch - 86400000).toString(),
      },
      {
        'sender': 'OtherBank',
        'body': 'Debit of ₹100. Balance: ₹2000',
        'timestamp': (DateTime.now().millisecondsSinceEpoch - 172800000).toString(),
      },
    ];
  }

  /// Initialize installation time from storage or create new one
  static Future<void> initializeFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getInt('app_installation_ms');

      if (stored == null) {
        // First time: App just installed, save installation time NOW
        _appInstallationTime = DateTime.now();
        await prefs.setInt(
          'app_installation_ms',
          _appInstallationTime!.millisecondsSinceEpoch,
        );
        print('✓ App installation time recorded (NEW): $_appInstallationTime');
      } else {
        // App already initialized before, restore the saved installation time
        _appInstallationTime =
            DateTime.fromMillisecondsSinceEpoch(stored);
        print('✓ App installation time restored (EXISTING): $_appInstallationTime');
      }
    } catch (e) {
      print('✗ Error initializing from storage: $e');
      _appInstallationTime = DateTime.now();
    }
  }

  /// Sets custom installation time (for testing or manual setting)
  static Future<void> setInstallationTime(DateTime time) async {
    try {
      _appInstallationTime = time;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('app_installation_ms', time.millisecondsSinceEpoch);
      print('✓ Installation time set to: $_appInstallationTime');
    } catch (e) {
      print('✗ Error setting installation time: $e');
    }
  }

  /// Gets the app installation time
  static DateTime? getInstallationTime() {
    return _appInstallationTime;
  }

  /// Filters messages ONLY from after app installation
  /// Returns messages received from installation time onwards
  static List<Map<String, dynamic>> filterMessagesFromInstallation(
    List<Map<String, dynamic>> messages,
  ) {
    if (_appInstallationTime == null) {
      print('⚠ Warning: Installation time not set!');
      return [];
    }

    return messages
        .where((message) {
          try {
            // Parse message timestamp
            final timestamp = int.tryParse(message['timestamp'].toString()) ?? 0;
            final messageTime = DateTime.fromMillisecondsSinceEpoch(timestamp);

            // Only include messages received after app installation
            return messageTime.isAfter(_appInstallationTime!);
          } catch (e) {
            print('Error parsing timestamp: $e');
            return false;
          }
        })
        .toList();
  }

  /// Filters messages from senders containing 'INDBNK' in their name
  /// Returns raw SMS data for Python parsing
  static List<Map<String, dynamic>> filterINDBNKMessages(
    List<Map<String, dynamic>> messages,
  ) {
    return messages
        .where((message) {
          final senderName = message['sender']?.toString().toUpperCase() ?? '';
          return senderName.contains('INDBNK');
        })
        .toList();
  }

  /// Main method: Filters INDBNK messages received AFTER app installation
  static List<Map<String, dynamic>> getValidINDBNKMessages(
    List<Map<String, dynamic>> allMessages,
  ) {
    // First filter by installation time
    final messagesFromInstallation = filterMessagesFromInstallation(allMessages);

    // Then filter by INDBNK sender
    final indbnkMessages = filterINDBNKMessages(messagesFromInstallation);

    return indbnkMessages;
  }

  /// Retrieves all valid INDBNK messages from device
  /// Returns raw SMS messages as JSON for Python backend
  static Future<List<Map<String, dynamic>>> getINDBNKMessages(
    List<Map<String, dynamic>> allMessages,
  ) async {
    try {
      final filteredMessages = getValidINDBNKMessages(allMessages);
      print(
          '✓ Retrieved ${filteredMessages.length} INDBNK messages (from installation)');
      return filteredMessages;
    } catch (e) {
      print('✗ Error retrieving INDBNK messages: $e');
      return [];
    }
  }

  /// Automatically loads ALL SMS from device and filters for INDBNK messages
  /// This is the main method to use - combines retrieval + filtering + SAVING
  static Future<List<Map<String, dynamic>>> loadAndFilterINDBNKMessages() async {
    try {
      print('🔄 Loading SMS from device...');

      // Step 1: Retrieve all SMS from device
      final allSMS = await retrieveAllSMS();
      if (allSMS.isEmpty) {
        print('⚠ No SMS found on device');
        return [];
      }

      print('✓ Retrieved ${allSMS.length} SMS from device');

      // Step 2: Filter for INDBNK messages received after installation
      final validINDBNKMessages = getValidINDBNKMessages(allSMS);

      print('✓ Found ${validINDBNKMessages.length} valid INDBNK messages');

      // Step 3: SAVE to JSON file storage
      if (validINDBNKMessages.isNotEmpty) {
        await SMSStorageService.saveINDBNKMessages(validINDBNKMessages);
        final storagePath = await SMSStorageService.getStoragePath();
        print('✓ Saved to JSON storage');
        print('📍 Storage path: $storagePath');
      }

      return validINDBNKMessages;
    } catch (e) {
      print('✗ Error loading and filtering SMS: $e');
      return [];
    }
  }

  /// Handles incoming SMS message in real-time
  /// This is called when a new SMS is received
  static Future<void> onSMSReceived(Map<String, dynamic> incomingSMS) async {
    try {
      // Check if message is from INDBNK
      final senderName = incomingSMS['sender']?.toString().toUpperCase() ?? '';
      if (!senderName.contains('INDBNK')) {
        print('Received SMS from $senderName (not INDBNK, ignored)');
        return;
      }

      // Check if message is received after app installation
      final timestamp = int.tryParse(incomingSMS['timestamp'].toString()) ?? 0;
      final messageTime = DateTime.fromMillisecondsSinceEpoch(timestamp);

      if (_appInstallationTime != null &&
          messageTime.isBefore(_appInstallationTime!)) {
        print('Message received before app installation (ignored)');
        return;
      }

      // Valid INDBNK message received after installation
      print('✓ New INDBNK message received: ${incomingSMS['body']}');
      print('  From: ${incomingSMS['sender']}');
      print('  Time: $messageTime');


      // TODO: Send to Python backend for parsing
      // You can emit an event or callback here to notify the UI
      await _notifyNewTransaction(incomingSMS);
    } catch (e) {
      print('✗ Error processing incoming SMS: $e');
    }
  }

  /// Notification callback for new valid transaction
  /// Override this or use callbacks/streams for UI updates
  static Future<void> _notifyNewTransaction(
      Map<String, dynamic> message) async {
    print('📱 New transaction to process: ${message['body']}');
    // This will be called when a new INDBNK SMS is received
    // You can integrate with your UI/state management here
  }

  /// Exports filtered messages as JSON string for Python backend
  static String exportAsJSON(List<Map<String, dynamic>> messages) {
    final filtered = getValidINDBNKMessages(messages);
    return filtered.toString();
  }

  /// Mark SMS messages as processed (status: 'pending' -> 'processed')
  /// This updates the JSON storage file
  static Future<void> markAsProcessed(List<String> messageIds) async {
    try {
      for (var id in messageIds) {
        await SMSStorageService.markAsProcessed(id);
      }
      print('✓ Marked ${messageIds.length} messages as processed');
    } catch (e) {
      print('✗ Error marking messages as processed: $e');
    }
  }

  /// Debug method: Prints raw message details
  static void debugPrintRawMessages(List<Map<String, dynamic>> messages) {
    final filtered = getValidINDBNKMessages(messages);
    print('\n========== INDBNK MESSAGES (After Installation) ==========');
    print('Installation time: $_appInstallationTime');
    print('Total INDBNK messages: ${filtered.length}\n');

    for (var i = 0; i < filtered.length; i++) {
      print('[$i] FROM: ${filtered[i]['sender']}');
      print('    TIME: ${filtered[i]['timestamp']}');
      print('    MSG: ${filtered[i]['body']}\n');
    }
    print('==============================================================\n');
  }
}


