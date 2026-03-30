# Complete SMSStorageService Implementation

## Updated Code

The complete refactored `SMSStorageService` is located at:
```
lib/services/sms_storage_service.dart
```

## Key Implementation Details

### Imports
```dart
import 'dart:io';                              // File handling
import 'dart:convert';                         // JSON encoding/decoding
import 'package:path_provider/path_provider'; // Document directory access
```

### Storage Configuration
```dart
static const String _SMS_FILE_NAME = 'sms_storage.json';
```

### File Operations

#### Get Storage File
```dart
static Future<File> _getStorageFile() async {
  final directory = await getApplicationDocumentsDirectory();
  return File('${directory.path}/$_SMS_FILE_NAME');
}
```

#### Get Storage Path (Public)
```dart
static Future<String> getStoragePath() async {
  final directory = await getApplicationDocumentsDirectory();
  return '${directory.path}/$_SMS_FILE_NAME';
}
```

#### Initialize File
```dart
static Future<bool> _initializeStorageFile() async {
  final file = await _getStorageFile();
  if (!file.existsSync()) {
    await file.writeAsString('[]');
    return true;
  }
  return true;
}
```

#### Read Messages
```dart
static Future<List<Map<String, dynamic>>> _readMessagesFromFile() async {
  final file = await _getStorageFile();
  if (!file.existsSync()) {
    await _initializeStorageFile();
    return [];
  }
  
  final content = await file.readAsString();
  if (content.isEmpty || content == '[]') return [];
  
  final decoded = jsonDecode(content) as List<dynamic>;
  return decoded
      .map((msg) => Map<String, dynamic>.from(msg as Map))
      .toList();
}
```

#### Write Messages
```dart
static Future<bool> _writeMessagesToFile(
    List<Map<String, dynamic>> messages) async {
  final file = await _getStorageFile();
  if (!file.existsSync()) {
    await file.create(recursive: true);
  }
  
  final jsonString = jsonEncode(messages);
  await file.writeAsString(jsonString);
  return true;
}
```

### Core Methods

#### Save Messages
```dart
static Future<bool> saveINDBNKMessages(
  List<Map<String, dynamic>> messages,
) async {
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
  }
  return true;
}
```

#### Get All Messages
```dart
static Future<List<Map<String, dynamic>>> getStoredINDBNKMessages() async {
  await _initializeStorageFile();
  return await _readMessagesFromFile();
}
```

#### Get Pending Messages
```dart
static Future<List<Map<String, dynamic>>> getPendingMessages() async {
  final allMessages = await getStoredINDBNKMessages();
  return allMessages
      .where((msg) => msg['status'] == 'pending')
      .toList();
}
```

#### Mark Message as Processed
```dart
static Future<bool> markAsProcessed(String messageId) async {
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
    return true;
  }
  return false;
}
```

#### Remove Processed Messages
```dart
static Future<bool> removeProcessedMessages() async {
  final messages = await _readMessagesFromFile();
  final beforeCount = messages.length;
  
  messages.removeWhere((msg) => msg['status'] == 'processed');
  
  final removedCount = beforeCount - messages.length;
  if (removedCount > 0) {
    await _writeMessagesToFile(messages);
  }
  return true;
}
```

### Export Methods

#### Export as JSON
```dart
static Future<String> exportAsJSON() async {
  final messages = await getStoredINDBNKMessages();
  return jsonEncode(messages);
}
```

#### Export as CSV
```dart
static Future<String> exportAsCSV() async {
  final messages = await getStoredINDBNKMessages();
  
  StringBuffer csv = StringBuffer(
    'ID,Sender,Body,Timestamp,SavedAt,Status\n'
  );
  
  for (var msg in messages) {
    final id = msg['id']?.toString() ?? '';
    final sender = _escapeCsvField(msg['sender']?.toString() ?? '');
    final body = _escapeCsvField(msg['body']?.toString() ?? '');
    final timestamp = msg['timestamp']?.toString() ?? '';
    final savedAt = msg['saved_at']?.toString() ?? '';
    final status = msg['status']?.toString() ?? 'pending';
    
    csv.writeln('$id,$sender,$body,$timestamp,$savedAt,$status');
  }
  
  return csv.toString();
}
```

### Query Methods

#### Get Message by ID
```dart
static Future<Map<String, dynamic>?> getMessageById(String id) async {
  final messages = await getStoredINDBNKMessages();
  return messages.firstWhere(
    (msg) => msg['id'] == id,
    orElse: () => {},
  );
}
```

#### Search by Sender
```dart
static Future<List<Map<String, dynamic>>> searchBySender(
    String sender) async {
  final messages = await getStoredINDBNKMessages();
  return messages
      .where((msg) =>
          msg['sender']?.toString().contains(sender) ?? false)
      .toList();
}
```

### Count Methods

```dart
static Future<int> getStoredMessageCount() async {
  final messages = await getStoredINDBNKMessages();
  return messages.length;
}

static Future<int> getPendingMessageCount() async {
  final pending = await getPendingMessages();
  return pending.length;
}

static Future<int> getProcessedMessageCount() async {
  final messages = await getStoredINDBNKMessages();
  return messages
      .where((msg) => msg['status'] == 'processed')
      .length;
}
```

### Debug Methods

```dart
static Future<void> debugPrintStoredMessages() async {
  final messages = await getStoredINDBNKMessages();
  final filePath = await getStoragePath();
  
  print('\n========== STORED SMS MESSAGES (JSON FILE) ==========');
  print('📁 File path: $filePath');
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
}
```

### Helper Methods

```dart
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
```

---

## Complete Method List

| Method | Returns | Purpose |
|--------|---------|---------|
| `getStoragePath()` | String | Get file path |
| `saveINDBNKMessages()` | bool | Save messages |
| `getStoredINDBNKMessages()` | List | Get all messages |
| `getPendingMessages()` | List | Get unprocessed |
| `markAsProcessed()` | bool | Mark one message |
| `markMultipleAsProcessed()` | bool | Mark multiple |
| `removeProcessedMessages()` | bool | Delete processed |
| `clearStoredMessages()` | bool | Delete all |
| `getStoredMessageCount()` | int | Total count |
| `getPendingMessageCount()` | int | Pending count |
| `getProcessedMessageCount()` | int | Processed count |
| `exportAsJSON()` | String | Export JSON |
| `exportPendingAsJSON()` | String | Export pending |
| `exportAsCSV()` | String | Export CSV |
| `getMessageById()` | Map? | Get by ID |
| `searchBySender()` | List | Search sender |
| `debugPrintStoredMessages()` | void | Debug print |

---

## Usage Examples

```dart
// Save messages
await SMSStorageService.saveINDBNKMessages(messages);

// Get all messages
final all = await SMSStorageService.getStoredINDBNKMessages();

// Get pending only
final pending = await SMSStorageService.getPendingMessages();

// Mark as processed
await SMSStorageService.markAsProcessed('message_id_123');

// Export for backend
final json = await SMSStorageService.exportAsJSON();

// Debug
await SMSStorageService.debugPrintStoredMessages();
```

---

## That's the Complete Implementation! ✅
