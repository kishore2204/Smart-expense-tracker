# SMS Storage Service - Refactoring Documentation

## Overview
The SMSStorageService has been completely refactored from SharedPreferences to local JSON file storage. This provides better flexibility, larger capacity, and easier backend integration.

---

## Changes Made

### 1. Removed SharedPreferences
- ❌ Removed `import 'package:shared_preferences/shared_preferences.dart'`
- ❌ Removed all SharedPreferences keys (`_INDBNK_SMS_KEY`, `_SMS_LAST_SYNC_KEY`, `_SMS_PROCESSED_IDS_KEY`)
- ❌ Removed all SharedPreferences method calls

### 2. Added File-Based Storage
- ✅ Added `import 'dart:io'` for file handling
- ✅ Added `import 'package:path_provider/path_provider.dart'` for document directory
- ✅ Added `path_provider: ^2.1.1` to `pubspec.yaml`

### 3. Storage Implementation
**File Location:** `{AppDocumentsDirectory}/sms_storage.json`

**File Format:** JSON Array of objects

```json
[
  {
    "id": "string_hash",
    "sender": "INDBNK",
    "body": "Debit of ₹500 at Starbucks",
    "timestamp": 1711755600000,
    "saved_at": 1711755605000,
    "status": "pending"
  },
  {
    "id": "string_hash",
    "sender": "INDBNK",
    "body": "Debit of ₹1200 at Uber",
    "timestamp": 1711752000000,
    "saved_at": 1711752005000,
    "status": "processed"
  }
]
```

---

## Core Methods

### File Operations

#### `_getStorageFile()`
- Returns File object for the storage file
- Automatically determines correct directory for platform

#### `getStoragePath()`
- Returns full file path as string
- Useful for debugging and logging
- **Public method** for user access

#### `_initializeStorageFile()`
- Creates file with empty JSON array if it doesn't exist
- Called before read/write operations

#### `_readMessagesFromFile()`
- Reads JSON file content
- Parses into List<Map<String, dynamic>>
- Returns empty list if file not found

#### `_writeMessagesToFile()`
- Converts message list to JSON
- Writes to file
- Creates file if needed

---

## Message Management Methods

### `saveINDBNKMessages(messages)`
Saves filtered INDBNK SMS to storage.

**Features:**
- Avoids duplicates (checks sender + body + timestamp)
- Adds metadata: `id`, `saved_at`, `status`
- Inserts new messages at top of list
- Appends to existing messages

**Returns:** `Future<bool>`

---

### `getStoredINDBNKMessages()`
Retrieves all stored messages.

**Returns:** `Future<List<Map<String, dynamic>>>`

---

### `getPendingMessages()`
Gets only unprocessed messages (status = "pending").

**Returns:** `Future<List<Map<String, dynamic>>>`

---

### `markAsProcessed(messageId)`
Updates a single message's status to "processed".

**Returns:** `Future<bool>`

---

### `markMultipleAsProcessed(messageIds)`
Updates multiple messages' status to "processed".

**Returns:** `Future<bool>`

---

### `removeProcessedMessages()`
Deletes all messages with status = "processed".

**Returns:** `Future<bool>`

---

### `clearStoredMessages()`
Deletes all messages from storage.

**Returns:** `Future<bool>`

---

## Query Methods

### `getStoredMessageCount()`
Returns total number of stored messages.

**Returns:** `Future<int>`

---

### `getPendingMessageCount()`
Returns count of pending (unprocessed) messages.

**Returns:** `Future<int>`

---

### `getProcessedMessageCount()`
Returns count of processed messages.

**Returns:** `Future<int>`

---

### `getMessageById(id)`
Retrieves a specific message by ID.

**Returns:** `Future<Map<String, dynamic>?>`

---

### `searchBySender(sender)`
Finds messages from a specific sender.

**Returns:** `Future<List<Map<String, dynamic>>>`

---

## Export Methods

### `exportAsJSON()`
Exports all messages as JSON string.

**Returns:** `Future<String>` (JSON)

```json
[
  {"id":"...", "sender":"INDBNK", "body":"...", ...},
  ...
]
```

---

### `exportPendingAsJSON()`
Exports only pending messages as JSON.

**Returns:** `Future<String>` (JSON)

---

### `exportAsCSV()`
Exports all messages as CSV string.

**Returns:** `Future<String>` (CSV format)

```csv
ID,Sender,Body,Timestamp,SavedAt,Status
12345,INDBNK,"Debit of ₹500",1711755600000,1711755605000,pending
...
```

---

## Debug Methods

### `debugPrintStoredMessages()`
Prints all stored messages to console with file path.

**Output:**
```
========== STORED SMS MESSAGES (JSON FILE) ==========
📁 File path: /data/data/com.kishore.expense_tracker/documents/sms_storage.json
Total messages: 5

[0]
  ID: 1234567890
  Sender: INDBNK
  Body: Debit of ₹500 at Starbucks...
  Timestamp: 1711755600000
  Saved At: 1711755605000
  Status: pending

...
====================================================
```

---

## Message Object Structure

Each stored message contains:

| Field | Type | Description |
|-------|------|-------------|
| `id` | String | Unique hash generated from sender+body+timestamp |
| `sender` | String | SMS sender ID (e.g., "INDBNK") |
| `body` | String | Full message text |
| `timestamp` | int | When SMS was received (epoch milliseconds) |
| `saved_at` | int | When message was saved to storage (epoch ms) |
| `status` | String | "pending" or "processed" |

---

## File Path by Platform

### Android
```
/data/data/com.kishore.expense_tracker/app_flutter/sms_storage.json
```

Or via `getStoragePath()` method.

### iOS
```
~/Documents/sms_storage.json
```

### Windows
```
C:\Users\{User}\AppData\Local\expense_tracker\documents\sms_storage.json
```

### Linux
```
~/.local/share/expense_tracker/documents/sms_storage.json
```

### macOS
```
~/Library/Application Support/expense_tracker/documents/sms_storage.json
```

---

## Error Handling

All methods include try-catch blocks:
- File not found → Creates new file
- Invalid JSON → Returns empty list
- File permission issues → Prints error, returns false
- IO errors → Wrapped and handled gracefully

---

## Updated Dependencies

Added to `pubspec.yaml`:
```yaml
dependencies:
  path_provider: ^2.1.1
```

---

## Usage Examples

### Save SMS Messages
```dart
final messages = [
  {'sender': 'INDBNK', 'body': 'Debit of ₹500...', 'timestamp': 1711755600000}
];
await SMSStorageService.saveINDBNKMessages(messages);
```

### Retrieve All Messages
```dart
final allMessages = await SMSStorageService.getStoredINDBNKMessages();
for (var msg in allMessages) {
  print('${msg['sender']}: ${msg['body']}');
}
```

### Get Pending Messages
```dart
final pending = await SMSStorageService.getPendingMessages();
print('Pending: ${pending.length}');
```

### Mark as Processed
```dart
await SMSStorageService.markAsProcessed('message_id_123');
```

### Export for Backend
```dart
final jsonData = await SMSStorageService.exportAsJSON();
// Send to backend API
```

### Debug Print
```dart
await SMSStorageService.debugPrintStoredMessages();
```

---

## Testing

### Check File Existence
```dart
final path = await SMSStorageService.getStoragePath();
print('Storage at: $path');
```

### Check File Contents
```dart
await SMSStorageService.debugPrintStoredMessages();
```

### Verify JSON Format
```dart
final json = await SMSStorageService.exportAsJSON();
print(json);
```

---

## Advantages Over SharedPreferences

| Feature | SharedPreferences | JSON File |
|---------|-------------------|-----------|
| **Capacity** | Limited (5-10 MB) | Unlimited |
| **Structure** | Flat key-value | Nested objects |
| **Querying** | Limited | Full JSON support |
| **Backend Integration** | Needs conversion | Direct JSON export |
| **Debugging** | Hidden in XML | Readable JSON file |
| **Performance** | In-memory | File-based (slightly slower) |
| **Real-time Sync** | Limited | Easier with events |

---

## Migration Notes

If you had data in SharedPreferences before:
1. Old data in `indbnk_sms_messages` is no longer accessible
2. New SMS will be saved to JSON file
3. Use `exportAsJSON()` to migrate old data if needed

---

## Future Enhancements

Possible additions:
- Database support (SQLite, Hive)
- Cloud backup integration
- Message encryption
- Batch operations
- Performance optimization for large datasets

---

## Conclusion

The new JSON file-based storage provides:
- ✅ Larger storage capacity
- ✅ Better backend integration
- ✅ Easier debugging
- ✅ Flexible message status tracking
- ✅ Clean, readable JSON format
- ✅ Cross-platform compatibility
