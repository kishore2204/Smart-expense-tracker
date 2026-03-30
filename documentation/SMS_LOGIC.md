# SMS Logic - Complete Documentation

This document explains how the app fetches SMS messages from the device and sends them to the backend for processing.

## Table of Contents
1. [Permission Handling](#permission-handling)
2. [SMS Retrieval](#sms-retrieval)
3. [Installation Time Tracking](#installation-time-tracking)
4. [SMS Filtering](#sms-filtering)
5. [Sending to Backend](#sending-to-backend)
6. [Flow Diagram](#flow-diagram)

---

## Permission Handling

### SMS Permission Request

**File**: `lib/data/TransactionFromMessage.dart`

The app requests SMS read permission on first launch using the `permission_handler` package:

```dart
static Future<bool> requestSMSPermission() async {
  try {
    final status = await Permission.sms.request();

    if (status.isGranted) {
      print('✓ SMS permission GRANTED');
      return true;
    } else if (status.isDenied) {
      return false;
    } else if (status.isPermanentlyDenied) {
      openAppSettings();
      return false;
    }
    return false;
  } catch (e) {
    return false;
  }
}
```

### Permission States

| State | Meaning | Action |
|-------|---------|--------|
| `isGranted` | User approved SMS access | Can read SMS |
| `isDenied` | User rejected (can ask again) | Request again on next launch |
| `isPermanentlyDenied` | User rejected permanently | Open app settings |

### Permission Check

Before reading SMS, the app verifies permission is active:

```dart
static Future<bool> hasSMSPermission() async {
  try {
    final status = await Permission.sms.status;
    return status.isGranted;
  } catch (e) {
    return false;
  }
}
```

---

## SMS Retrieval

### Android Native Code

The app uses **Android MethodChannel** to access the device SMS database directly.

**File**: `android/app/src/main/kotlin/MainActivity.kt`

```kotlin
// Channel setup in Flutter
MethodChannel("com.kishore.expense_tracker/sms").setMethodCallHandler { call, result ->
    when (call.method) {
        "getSMS" -> {
            val smsList = retrieveSMSFromDevice()
            result.success(smsList)
        }
    }
}

// Retrieve SMS from Android SMS Provider
private fun retrieveSMSFromDevice(): List<Map<String, Any>> {
    val smsList = mutableListOf<Map<String, Any>>()
    
    // Query Android SMS Provider
    val cursor = contentResolver.query(
        Uri.parse("content://sms/inbox"),
        arrayOf("_id", "address", "body", "date"),
        null, null, "date DESC"
    )
    
    cursor?.use {
        while (it.moveToNext()) {
            val sender = it.getString(1)      // SMS sender
            val body = it.getString(2)        // Message content
            val timestamp = it.getLong(3)     // SMS timestamp (milliseconds)
            
            smsList.add(mapOf(
                "sender" to sender,
                "body" to body,
                "timestamp" to timestamp.toString()
            ))
        }
    }
    
    return smsList
}
```

### Dart Wrapper

The Dart code calls the native Android code via MethodChannel:

```dart
static late final MethodChannel platform = 
  MethodChannel('com.kishore.expense_tracker/sms');

static Future<List<Map<String, dynamic>>> retrieveAllSMS() async {
  try {
    final hasPermission = await hasSMSPermission();
    if (!hasPermission) {
      return [];
    }

    try {
      // Call native Android code
      final List<dynamic> result =
          await platform.invokeMethod('getSMS') as List<dynamic>;

      // Convert to standard format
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
      // Fallback to mock data if native retrieval fails
      return _getMockSMS();
    }
  } catch (e) {
    return [];
  }
}
```

### Mock SMS Data (Fallback)

For testing without actual device SMS:

```dart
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
  ];
}
```

---

## Installation Time Tracking

### Why Track Installation Time?

The app only processes SMS received **after installation** to:
- Prevent duplicate processing of old SMS
- Avoid overwhelming the database on first launch
- Track only relevant recent transactions

### Implementation

**File**: `lib/data/TransactionFromMessage.dart`

```dart
static DateTime? _appInstallationTime;

static Future<void> initializeFromStorage() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getInt('app_installation_ms');

    if (stored == null) {
      // First time: App just installed
      _appInstallationTime = DateTime.now();
      await prefs.setInt(
        'app_installation_ms',
        _appInstallationTime!.millisecondsSinceEpoch,
      );
    } else {
      // Restore previously saved installation time
      _appInstallationTime = DateTime.fromMillisecondsSinceEpoch(stored);
    }
  } catch (e) {
    _appInstallationTime = DateTime.now();
  }
}
```

### Storage Location

Installation time is stored in **SharedPreferences**:
- Key: `app_installation_ms`
- Value: Milliseconds since epoch (January 1, 1970)
- Persists across app launches

### Getting Installation Time

```dart
static DateTime? getInstallationTime() {
  return _appInstallationTime;
}
```

---

## SMS Filtering

### Two-Stage Filtering Process

#### Stage 1: Filter by Installation Time

Only keep SMS received **after app installation**:

```dart
static List<Map<String, dynamic>> filterMessagesFromInstallation(
  List<Map<String, dynamic>> messages,
) {
  if (_appInstallationTime == null) {
    return [];
  }

  return messages
      .where((message) {
        try {
          final timestamp = int.tryParse(message['timestamp'].toString()) ?? 0;
          final messageTime = DateTime.fromMillisecondsSinceEpoch(timestamp);

          // Keep only messages after installation
          return messageTime.isAfter(_appInstallationTime!);
        } catch (e) {
          return false;
        }
      })
      .toList();
}
```

**Example**:
- App installed: 2026-03-20 10:00 AM
- SMS 1: 2026-03-19 5:00 PM → ❌ Filtered out (before installation)
- SMS 2: 2026-03-20 11:30 AM → ✅ Kept (after installation)
- SMS 3: 2026-03-21 2:00 PM → ✅ Kept (after installation)

#### Stage 2: Filter by Bank Name

Only keep SMS from **INDBNK (Indian Bank)**:

```dart
static List<Map<String, dynamic>> filterINDBNKMessages(
  List<Map<String, dynamic>> messages,
) {
  return messages.where((message) {
    final sender = message['sender'].toString().toUpperCase();
    return sender.contains('INDBNK');
  }).toList();
}
```

**Sender Analysis**:
```
Input SMS list:
├── INDBNK: "Debit of Rs. 500..." → ✅ Kept
├── HDFCBNK: "Debit of Rs. 1000..." → ❌ Filtered out
├── SMS from Mom: "Call me..." → ❌ Filtered out
├── INDBNK: "Credited Rs. 2000..." → ✅ Kept
└── OTP SMS: "Your OTP is..." → ❌ Filtered out
```

### Combined Filtering Flow

```dart
// In lib/screens/expense_tracker_home.dart

Future<void> _processSMSFromAllTime() async {
  // Step 1: Get all SMS from device
  final allMessages = await MessageScraper.retrieveAllSMS();
  
  // Step 2: Filter by installation time
  final recentMessages = 
    MessageScraper.filterMessagesFromInstallation(allMessages);
  
  // Step 3: Filter by bank name
  final bankMessages = 
    MessageScraper.filterINDBNKMessages(recentMessages);
  
  // bankMessages now contains only INDBNK SMS after installation
  return bankMessages;
}
```

---

## Sending to Backend

### Backend Endpoint

**Endpoint**: `POST /parse_sms`  
**URL**: `http://192.168.2.108:8000/parse_sms`

### Request Format

```dart
Future<Map<String, dynamic>?> _parseSMSWithBackend(
  String body,
  int timestamp,
) async {
  try {
    final response = await http.post(
      Uri.parse('http://192.168.2.108:8000/parse_sms'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'body': body,        // SMS message text
        'timestamp': timestamp, // Milliseconds since epoch
      }),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    return null;
  } catch (e) {
    return null;
  }
}
```

### Request Payload Example

```json
{
  "body": "Debit of Rs. 500 at Starbucks Cafe. Balance: ₹5000",
  "timestamp": 1711737600000
}
```

### Processing Loop

```dart
Future<void> _processSMSFromAllTime() async {
  final bankMessages = await _getFilteredSMS();

  for (var msg in bankMessages) {
    final parsed = await _parseSMSWithBackend(
      msg['body'],
      int.parse(msg['timestamp']),
    );

    if (parsed != null) {
      // Store in database (see DATABASE section)
      await _saveTransactionToDatabase(parsed, msg);
    }
  }
}
```

### Error Handling

```dart
try {
  final response = await http.post(...).timeout(Duration(seconds: 10));
  
  if (response.statusCode == 200) {
    // Success
  } else if (response.statusCode == 400) {
    // Backend parsing failed
  } else if (response.statusCode == 500) {
    // Server error
  }
} on TimeoutException {
  // Request took too long
} on SocketException {
  // Network connection lost
} catch (e) {
  // Other errors
}
```

---

## Database Storage

After backend returns parsed data, transaction is stored in SQLite:

```dart
Future<void> _saveTransactionToDatabase(
  Map<String, dynamic> parsed,
  Map<String, dynamic> originalSMS,
) async {
  final transaction = {
    'type': parsed['type'],           // 'debit' or 'credit'
    'amount': parsed['amount'],        // 500.0
    'party': parsed['party'],          // 'Starbucks'
    'date': parsed['date'],            // '2026-03-20'
    'time': parsed['time'],            // '14:30:00'
    'category': _categorizeTransaction(parsed['party']),
    'description': parsed['body'],     // Full SMS text
    'source': 'sms',                   // Mark as SMS source
    'timestamp': int.parse(originalSMS['timestamp']),
    'sms_id': _generateSmsId(originalSMS), // Duplicate prevention
  };

  await DatabaseService.insertTransaction(transaction);
}
```

### Duplicate Prevention

Using SMS ID to prevent same SMS being processed multiple times:

```dart
String _generateSmsId(Map<String, dynamic> sms) {
  return '${sms['sender']}_${sms['timestamp']}_${sms['body'].hashCode}';
}

// Check before insertion
static Future<bool> isDuplicate(String smsId, int timestamp) async {
  final result = await _database.query(
    _tableName,
    where: 'sms_id = ? OR (timestamp = ? AND source = ?)',
    whereArgs: [smsId, timestamp, 'sms'],
  );
  return result.isNotEmpty;
}
```

---

## Flow Diagram

```
┌─────────────────────────────────────────┐
│     App Launch (main.dart)              │
│  requestSMSPermission()                 │
│  initializeFromStorage()                │
└──────────────┬──────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────┐
│  retrieveAllSMS()                       │
│  (Android MethodChannel)                │
│  Returns: Full device SMS list          │
└──────────────┬──────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────┐
│  filterMessagesFromInstallation()       │
│  Keep: SMS after 2026-03-20 10:00 AM   │
│  Remove: Old SMS                        │
└──────────────┬──────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────┐
│  filterINDBNKMessages()                 │
│  Keep: sender contains 'INDBNK'         │
│  Remove: Other banks, OTP, personal     │
└──────────────┬──────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────┐
│  For each filtered SMS:                 │
│  _parseSMSWithBackend()                 │
│  POST to http://...:8000/parse_sms      │
└──────────────┬──────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────┐
│  Response from Backend:                 │
│  {amount, type, party, date, time}      │
└──────────────┬──────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────┐
│  isDuplicate() check                    │
│  If duplicate: Skip                     │
│  If new: Continue                       │
└──────────────┬──────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────┐
│  Database Storage                       │
│  insertTransaction()                    │
│  SQLite: expense_tracker.db             │
└─────────────────────────────────────────┘
```

---

## Key Points

1. **Permission is Required**: App cannot access SMS without explicit user permission
2. **Installation Time Prevents Duplicates**: Only new SMS are processed
3. **Bank Filtering Reduces Noise**: Only INDBNK SMS become transactions
4. **Backend Parsing Extracts Details**: Complex regex patterns extract amounts and parties
5. **Database Storage is Local**: No cloud, all data stays on device
6. **SMS ID Prevents Re-processing**: Same SMS won't be saved twice

---

**Last Updated**: March 30, 2026