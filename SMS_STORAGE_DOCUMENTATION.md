# SMS Storage Documentation

## Overview
This document explains where the filtered INDBNK SMS messages are stored and in what format.

---

## 1. Storage Location

### **Primary Storage: SharedPreferences (Local Device Storage)**

The filtered SMS messages are stored in **SharedPreferences**, which is a key-value pair storage system provided by Flutter.

**SharedPreferences Path:**
```
Android: /data/data/com.kishore.expense_tracker/shared_prefs/com.kishore.expense_tracker_preferences.xml
iOS: ~/Library/Preferences/com.kishore.expense_tracker.plist
```

**SharedPreferences Key:** `indbnk_sms_messages`

**Access Method:**
```dart
import 'package:shared_preferences/shared_preferences.dart';

final prefs = await SharedPreferences.getInstance();
final jsonString = prefs.getString('indbnk_sms_messages');
```

---

## 2. Data Format

### **2.1 Storage Format: JSON Array**

SMS messages are stored as a **JSON array** of objects in SharedPreferences.

**Example JSON stored in SharedPreferences:**

```json
[
  {
    "sender": "INDBNK",
    "body": "Debit of ₹500 at Starbucks Cafe. Balance: ₹5000",
    "timestamp": "1711755600000",
    "saved_at": 1711755605000,
    "id": "1234567890"
  },
  {
    "sender": "INDBNK",
    "body": "Debit of ₹1200 at Uber. Balance: ₹4500",
    "timestamp": "1711752000000",
    "saved_at": 1711752005000,
    "id": "0987654321"
  }
]
```

### **2.2 Message Object Structure**

Each SMS message object contains:

| Field | Type | Description | Example |
|-------|------|-------------|---------|
| `sender` | String | Sender ID/Phone Number | `"INDBNK"` |
| `body` | String | Full SMS text content | `"Debit of ₹500 at Starbucks Cafe. Balance: ₹5000"` |
| `timestamp` | String | Message received time (milliseconds since epoch) | `"1711755600000"` |
| `saved_at` | Integer | When message was saved to storage (ms since epoch) | `1711755605000` |
| `id` | String | Unique message identifier (hash) | `"1234567890"` |

---

## 3. Access Methods

### **3.1 Retrieve All Stored Messages (Dart)**

```dart
import 'package:expense_tracker/services/sms_storage_service.dart';

// Get all stored messages
List<Map<String, dynamic>> messages = 
    await SMSStorageService.getStoredINDBNKMessages();

// Get count
int count = await SMSStorageService.getStoredMessageCount();

// Print for debugging
await SMSStorageService.debugPrintStoredMessages();
```

### **3.2 Export as JSON (for Python Backend)**

```dart
// Export as JSON string
String jsonData = await SMSStorageService.exportAsJSON();

// Send to backend:
// POST /api/parse-transactions
// Body: { "messages": jsonData }
```

**Exported JSON format:**
```json
[
  {
    "sender": "INDBNK",
    "body": "Debit of ₹500 at Starbucks",
    "timestamp": "1711755600000",
    "saved_at": 1711755605000,
    "id": "1234567890"
  }
]
```

### **3.3 Export as CSV (for Excel/Analysis)**

```dart
// Export as CSV
String csvData = await SMSStorageService.exportAsCSV();

// Save or send to backend
```

**CSV format:**
```csv
Sender,Body,Timestamp,SavedAt
INDBNK,"Debit of ₹500 at Starbucks",1711755600000,1711755605000
INDBNK,"Debit of ₹1200 at Uber",1711752000000,1711752005000
```

---

## 4. Storage Metadata

### **4.1 Additional Keys Stored in SharedPreferences**

| Key | Type | Purpose |
|-----|------|---------|
| `indbnk_sms_messages` | String (JSON) | All filtered INDBNK messages |
| `sms_last_sync_time` | Integer | Timestamp of last sync with device |
| `sms_processed_ids` | List<String> | IDs of messages sent to backend |
| `app_installation_ms` | Integer | When app was installed (used for filtering) |

---

## 5. Data Flow

```
┌─────────────────────────────────────────────────────────────────┐
│ STEP 1: SMS RETRIEVAL (Android OS SMS Database)                │
│ ├─ App reads SMS from Android SMS content provider             │
│ ├─ SMS URI: content://sms/inbox                                │
│ ├─ Fields: sender, body, timestamp                             │
│ └─ Method: MainActivity.kt (Native Android)                    │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│ STEP 2: FILTERING (Dart - TransactionFromMessage.dart)         │
│ ├─ Filter by sender (must contain "INDBNK")                    │
│ ├─ Filter by timestamp (must be after app installation)        │
│ └─ Result: List<Map<String, dynamic>>                          │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│ STEP 3: LOCAL STORAGE (Dart - SMSStorageService.dart)          │
│ ├─ Convert to JSON                                              │
│ ├─ Add metadata (saved_at, id)                                 │
│ ├─ Store in SharedPreferences                                  │
│ └─ Key: "indbnk_sms_messages"                                  │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│ STEP 4: EXPORT & TRANSMISSION (Optional)                       │
│ ├─ Export as JSON/CSV                                          │
│ ├─ Send to Python backend for parsing                          │
│ └─ Mark messages as processed                                  │
└─────────────────────────────────────────────────────────────────┘
```

---

## 6. Location on Different Platforms

### **Android**
```
Device Storage:
/data/data/com.kishore.expense_tracker/shared_prefs/com.kishore.expense_tracker_preferences.xml

XML Format:
<?xml version="1.0" encoding="utf-8"?>
<map>
  <string name="indbnk_sms_messages">
    [{"sender":"INDBNK", "body":"...", ...}]
  </string>
  <int name="sms_last_sync_time" value="1711755605000"/>
</map>
```

### **iOS**
```
Device Storage:
~/Library/Preferences/com.kishore.expense_tracker.plist

Property List (Plist) Format:
<dict>
  <key>indbnk_sms_messages</key>
  <string>[{"sender":"INDBNK", ...}]</string>
</dict>
```

### **Desktop (Windows/Mac/Linux)**
```
Windows: 
%APPDATA%\com.kishore.expense_tracker\

Linux:
~/.local/share/com.kishore.expense_tracker/

Mac:
~/Library/Application Support/com.kishore.expense_tracker/
```

---

## 7. Accessing Raw Storage

### **Android (Via ADB)**
```bash
# Connect Android device with ADB
adb shell

# Navigate to SharedPreferences
cd /data/data/com.kishore.expense_tracker/shared_prefs/

# View stored messages
cat com.kishore.expense_tracker_preferences.xml | grep indbnk_sms_messages
```

### **Programmatic Access (Dart)**
```dart
// Read raw JSON from SharedPreferences
final prefs = await SharedPreferences.getInstance();
final rawJson = prefs.getString('indbnk_sms_messages') ?? '[]';
print('Raw JSON: $rawJson');

// Parse JSON
import 'dart:convert';
final messages = jsonDecode(rawJson) as List;
print('Parsed messages: $messages');
```

---

## 8. Python Backend Integration

### **Retrieve Messages for Processing**

**Python endpoint to get messages from Flutter app:**

```python
from flask import Flask
import requests
import json

app = Flask(__name__)

@app.route('/api/sync-sms', methods=['GET'])
def sync_sms():
    # Get messages from Flutter app (via HTTP request)
    # Flutter sends JSON data
    messages = request.get_json()
    
    # Parse and process each message
    for msg in messages:
        sender = msg['sender']
        body = msg['body']
        timestamp = msg['timestamp']
        
        # Extract transaction details
        # e.g., "Debit of ₹500 at Starbucks" → amount=500, merchant="Starbucks"
        
        # Save to database
        # ...
    
    return {'status': 'success', 'processed': len(messages)}
```

---

## 9. Storage Limits & Cleanup

### **Storage Capacity**
- SharedPreferences: Typically **5-10 MB** per app on most devices
- Estimated SMS capacity: **1000+ messages** (depends on message length)

### **Cleanup Procedure**
```dart
// Clear all stored messages
await SMSStorageService.clearStoredMessages();

// Clear processed message IDs
final prefs = await SharedPreferences.getInstance();
await prefs.remove('sms_processed_ids');

// Clear sync time
await prefs.remove('sms_last_sync_time');
```

---

## 10. Implementation Files

| File | Purpose |
|------|---------|
| `lib/services/sms_storage_service.dart` | SMS storage & export service |
| `lib/data/TransactionFromMessage.dart` | SMS retrieval & filtering |
| `android/app/src/main/kotlin/MainActivity.kt` | Native SMS reading |
| `lib/screens/expense_tracker_home.dart` | UI for loading SMS |

---

## 11. Usage Summary

### **Quick Reference**

```dart
// Load and save new SMS
final messages = await MessageScraper.loadAndFilterINDBNKMessages();

// Retrieve saved messages
final stored = await SMSStorageService.getStoredINDBNKMessages();

// Export for backend
final json = await SMSStorageService.exportAsJSON();

// Clear storage
await SMSStorageService.clearStoredMessages();

// Debug
await SMSStorageService.debugPrintStoredMessages();
```

---

## Summary

| Aspect | Details |
|--------|---------|
| **Storage Type** | SharedPreferences (key-value) |
| **Data Format** | JSON array of message objects |
| **Storage Location** | `/data/data/com.kishore.expense_tracker/shared_prefs/` (Android) |
| **Primary Key** | `indbnk_sms_messages` |
| **Message Fields** | sender, body, timestamp, saved_at, id |
| **Capacity** | 1000+ messages (5-10 MB) |
| **Access Methods** | Dart service, JSON export, CSV export |
| **Persistence** | Survives app restart ✓ |
| **Encryption** | Not encrypted (standard SharedPreferences) |

