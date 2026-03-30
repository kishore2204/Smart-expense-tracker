import 'dart:io';
import 'dart:convert';
import 'package:path_provider/path_provider.dart';

/// SMS Storage Service
/// JSON FILE FULL PATH:
/// /sdcard/Android/data/com.kishore.expense_tracker/files/sms_data/sms_storage.json
///
/// On your phone, you can access via:
/// 1. USB File Transfer: Connect phone to PC and navigate to this folder
/// 2. File Manager App: Open file manager on phone > Android > data > com.kishore.expense_tracker > files > sms_data > sms_storage.json
class SMSStorageService {
  static const String _SMS_FILE_NAME = 'sms_storage.json';
  static const String _STORAGE_FOLDER = 'sms_data';

  static Future<File> _getStorageFile() async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final storageDir = Directory('${appDir.path}/$_STORAGE_FOLDER');

      if (!storageDir.existsSync()) {
        await storageDir.create(recursive: true);
        print('✓ Created storage folder: ${storageDir.path}');
      }

      return File('${storageDir.path}/$_SMS_FILE_NAME');
    } catch (e) {
      print('✗ Error getting storage file path: $e');
      rethrow;
    }
  }

  static Future<String> getStoragePath() async {
    try {
      final file = await _getStorageFile();
      return file.path;
    } catch (e) {
      return 'Error: $e';
    }
  }

  static Future<bool> _initializeStorageFile() async {
    try {
      final file = await _getStorageFile();

      if (!file.existsSync()) {
        await file.writeAsString('[]');
        print('✓ Created new SMS storage file at: ${file.path}');
        return true;
      }
      return true;
    } catch (e) {
      print('✗ Error initializing storage file: $e');
      return false;
    }
  }

  static Future<List<Map<String, dynamic>>> _readMessagesFromFile() async {
    try {
      final file = await _getStorageFile();

      if (!file.existsSync()) {
        await _initializeStorageFile();
        return [];
      }

      final content = await file.readAsString();

      if (content.isEmpty || content == '[]') {
        return [];
      }

      final decoded = jsonDecode(content) as List<dynamic>;
      return decoded
          .map((msg) => Map<String, dynamic>.from(msg as Map))
          .toList();
    } catch (e) {
      print('✗ Error reading messages from file: $e');
      return [];
    }
  }

  static Future<bool> _writeMessagesToFile(
      List<Map<String, dynamic>> messages) async {
    try {
      final file = await _getStorageFile();

      if (!file.existsSync()) {
        await file.create(recursive: true);
      }

      final jsonString = jsonEncode(messages);
      await file.writeAsString(jsonString);

      print('✓ Saved ${messages.length} messages to file');
      return true;
    } catch (e) {
      print('✗ Error writing messages to file: $e');
      return false;
    }
  }

  static Future<bool> saveINDBNKMessages(
    List<Map<String, dynamic>> messages,
  ) async {
    try {
      await _initializeStorageFile();
      final existingMessages = await _readMessagesFromFile();

      int addedCount = 0;
      for (var newMsg in messages) {
        final isDuplicate = existingMessages.any((existing) =>
            existing['sender'] == newMsg['sender'] &&
            existing['body'] == newMsg['body'] &&
            existing['timestamp'] == newMsg['timestamp']);

        if (!isDuplicate) {
          final messageWithMetadata = {
            'id': _generateMessageID(newMsg),
            'sender': newMsg['sender'] ?? 'Unknown',
            'body': newMsg['body'] ?? '',
            'timestamp': newMsg['timestamp'] ?? 0,
            'saved_at': DateTime.now().millisecondsSinceEpoch,
            'status': 'pending',
          };
          existingMessages.insert(0, messageWithMetadata);
          addedCount++;
        }
      }

      if (addedCount > 0) {
        await _writeMessagesToFile(existingMessages);
        print('✓ Added $addedCount new messages (Total: ${existingMessages.length})');
      } else {
        print('✓ No new messages to add (duplicates detected)');
      }

      return true;
    } catch (e) {
      print('✗ Error saving SMS: $e');
      return false;
    }
  }

  static Future<List<Map<String, dynamic>>> getStoredINDBNKMessages() async {
    try {
      await _initializeStorageFile();
      final messages = await _readMessagesFromFile();
      print('✓ Retrieved ${messages.length} messages from storage');
      return messages;
    } catch (e) {
      print('✗ Error retrieving SMS: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getPendingMessages() async {
    try {
      final allMessages = await getStoredINDBNKMessages();
      final pending =
          allMessages.where((msg) => msg['status'] == 'pending').toList();
      print('✓ Retrieved ${pending.length} pending messages');
      return pending;
    } catch (e) {
      print('✗ Error getting pending messages: $e');
      return [];
    }
  }

  static Future<bool> markAsProcessed(String messageId) async {
    try {
      final messages = await _readMessagesFromFile();

      bool found = false;
      for (var msg in messages) {
        if (msg['id'] == messageId && msg['status'] == 'pending') {
          msg['status'] = 'processed';
          found = true;
          break;
        }
      }

      if (found) {
        await _writeMessagesToFile(messages);
        print('✓ Marked message $messageId as processed');
        return true;
      } else {
        print('⚠ Message $messageId not found or already processed');
        return false;
      }
    } catch (e) {
      print('✗ Error marking message as processed: $e');
      return false;
    }
  }

  static Future<bool> markMultipleAsProcessed(List<String> messageIds) async {
    try {
      final messages = await _readMessagesFromFile();

      int markedCount = 0;
      for (var messageId in messageIds) {
        for (var msg in messages) {
          if (msg['id'] == messageId && msg['status'] == 'pending') {
            msg['status'] = 'processed';
            markedCount++;
            break;
          }
        }
      }

      if (markedCount > 0) {
        await _writeMessagesToFile(messages);
        print('✓ Marked $markedCount messages as processed');
        return true;
      } else {
        print('⚠ No messages found to process');
        return false;
      }
    } catch (e) {
      print('✗ Error marking multiple messages: $e');
      return false;
    }
  }

  static Future<bool> removeProcessedMessages() async {
    try {
      final messages = await _readMessagesFromFile();
      final beforeCount = messages.length;

      messages.removeWhere((msg) => msg['status'] == 'processed');

      final removedCount = beforeCount - messages.length;

      if (removedCount > 0) {
        await _writeMessagesToFile(messages);
        print('✓ Removed $removedCount processed messages');
        return true;
      } else {
        print('✓ No processed messages to remove');
        return true;
      }
    } catch (e) {
      print('✗ Error removing processed messages: $e');
      return false;
    }
  }

  static Future<bool> clearStoredMessages() async {
    try {
      await _writeMessagesToFile([]);
      print('✓ Cleared all stored SMS messages');
      return true;
    } catch (e) {
      print('✗ Error clearing SMS storage: $e');
      return false;
    }
  }

  static Future<int> getStoredMessageCount() async {
    try {
      final messages = await getStoredINDBNKMessages();
      return messages.length;
    } catch (e) {
      return 0;
    }
  }

  static Future<int> getPendingMessageCount() async {
    try {
      final pending = await getPendingMessages();
      return pending.length;
    } catch (e) {
      return 0;
    }
  }

  static Future<int> getProcessedMessageCount() async {
    try {
      final messages = await getStoredINDBNKMessages();
      final processed =
          messages.where((msg) => msg['status'] == 'processed').length;
      return processed;
    } catch (e) {
      return 0;
    }
  }

  static Future<String> exportAsJSON() async {
    try {
      final messages = await getStoredINDBNKMessages();
      return jsonEncode(messages);
    } catch (e) {
      print('✗ Error exporting SMS as JSON: $e');
      return '[]';
    }
  }

  static Future<String> exportPendingAsJSON() async {
    try {
      final pending = await getPendingMessages();
      return jsonEncode(pending);
    } catch (e) {
      print('✗ Error exporting pending SMS: $e');
      return '[]';
    }
  }

  static Future<String> exportAsCSV() async {
    try {
      final messages = await getStoredINDBNKMessages();

      StringBuffer csv =
          StringBuffer('ID,Sender,Body,Timestamp,SavedAt,Status\n');

      for (var msg in messages) {
        final id = msg['id']?.toString() ?? '';
        final sender = _escapeCsvField(msg['sender']?.toString() ?? '');
        final body = _escapeCsvField(msg['body']?.toString() ?? '');
        final timestamp = msg['timestamp']?.toString() ?? '';
        final savedAt = msg['saved_at']?.toString() ?? '';
        final status = msg['status']?.toString() ?? 'pending';

        csv.writeln('$id,$sender,$body,$timestamp,$savedAt,$status');
      }

      print('✓ Exported ${messages.length} messages as CSV');
      return csv.toString();
    } catch (e) {
      print('✗ Error exporting SMS as CSV: $e');
      return '';
    }
  }

  static Future<Map<String, dynamic>?> getMessageById(String id) async {
    try {
      final messages = await getStoredINDBNKMessages();
      return messages.firstWhere(
        (msg) => msg['id'] == id,
        orElse: () => {},
      );
    } catch (e) {
      print('✗ Error getting message by ID: $e');
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>> searchBySender(
      String sender) async {
    try {
      final messages = await getStoredINDBNKMessages();
      return messages
          .where((msg) =>
              msg['sender']?.toString().contains(sender) ?? false)
          .toList();
    } catch (e) {
      print('✗ Error searching by sender: $e');
      return [];
    }
  }

  static Future<void> debugPrintStoredMessages() async {
    try {
      final messages = await getStoredINDBNKMessages();
      final filePath = await getStoragePath();

      print('\n========== STORED SMS MESSAGES (JSON FILE) ==========');
      print('📁 FULL FILE PATH: $filePath');
      print('Total messages: ${messages.length}\n');

      if (messages.isEmpty) {
        print('(No messages stored)');
      } else {
        for (var i = 0; i < messages.length; i++) {
          print('[$i]');
          print('  ID: ${messages[i]['id']}');
          print('  Sender: ${messages[i]['sender']}');
          print('  Body: ${messages[i]['body']}');
          print('  Timestamp: ${messages[i]['timestamp']}');
          print('  Saved At: ${messages[i]['saved_at']}');
          print('  Status: ${messages[i]['status']}');
          print('');
        }
      }

      print('====================================================\n');
    } catch (e) {
      print('✗ Error printing debug info: $e');
    }
  }

  static String _generateMessageID(Map<String, dynamic> message) {
    final sender = message['sender']?.toString() ?? '';
    final body = message['body']?.toString() ?? '';
    final timestamp = message['timestamp']?.toString() ?? '';
    return '$sender-$body-$timestamp'.hashCode.abs().toString();
  }

  static String _escapeCsvField(String field) {
    if (field.contains(',') || field.contains('"') || field.contains('\n')) {
      return '"${field.replaceAll('"', '""')}"';
    }
    return field;
  }
}
