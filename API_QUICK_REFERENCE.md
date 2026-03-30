# Flutter ↔ Backend Connection - Quick Reference

## 🚀 Quick Start (2 Steps)

### Step 1: Start Backend
```bash
cd e:\flutter\expense_tracker
python backend/main.py
```

### Step 2: Run Flutter
```bash
cd e:\flutter\expense_tracker
flutter run
```

---

## 📡 API Endpoints

| Method | Endpoint | Returns |
|--------|----------|---------|
| GET | `/api/status` | Health check |
| GET | `/api/messages` | All SMS + parsed data |
| GET | `/api/messages/pending` | Unprocessed SMS only |
| GET | `/api/stats` | Transaction statistics |

---

## 💻 Using the API in Flutter

### Import
```dart
import 'services/api_service.dart';
```

### Examples

#### Get All Messages
```dart
final messages = await APIService.getAllMessages();
for (var msg in messages) {
  final parsed = msg['parsed'];
  print('${parsed['type']}: ₹${parsed['amount']}');
}
```

#### Get Stats
```dart
final stats = await APIService.getStats();
print('Total: ₹${stats['transactions']['total_debits']}');
```

#### Test Connection
```dart
final connected = await APIService.testConnection();
if (connected) {
  print('✓ Backend online');
}
```

---

## 📊 Response Format

```json
{
  "success": true,
  "count": 2,
  "messages": [
    {
      "id": "589125659",
      "sender": "BV-INDBNK-S",
      "body": "Rs.1.00 credited...",
      "timestamp": "1774771439999",
      "status": "pending",
      "parsed": {
        "type": "credit",
        "amount": 1.0,
        "merchant": "VPA",
        "account": "8625",
        "date": "29/03/2026"
      }
    }
  ]
}
```

---

## 🔧 Configuration

### For Android Emulator
```dart
// lib/services/api_service.dart
static const String baseURL = 'http://10.0.2.2:5000';
```

### For Physical Device
```dart
// Replace X with your PC's IP (get from: ipconfig)
static const String baseURL = 'http://192.168.1.X:5000';
```

---

## 📋 Project Structure

```
expense_tracker/
├── backend/
│   ├── main.py                    ← Flask API Server
│   ├── sms_storage.json          ← SMS Data
│   └── ...
├── lib/
│   ├── services/
│   │   └── api_service.dart      ← HTTP Client
│   ├── screens/
│   │   └── api_demo_screen.dart  ← Demo Screen
│   └── main.dart
└── pubspec.yaml                   ← Dependencies
```

---

## 🧪 Testing

### Test Backend Directly
```bash
python -c "import requests; print(requests.get('http://localhost:5000/api/messages').json())"
```

### Test Flutter Connection
```dart
// In api_demo_screen.dart, tap buttons to test
// Look at console output for connection status
```

---

## ⚠️ Common Issues

| Issue | Cause | Fix |
|-------|-------|-----|
| Connection refused | Backend not running | `python backend/main.py` |
| 10 second timeout | Wrong IP address | Check `api_service.dart` baseURL |
| Firewall blocked | Windows Firewall | Allow python.exe in firewall |
| Phone can't reach PC | Different networks | Use same WiFi network |

---

## 📱 URL Mapping

| Scenario | URL |
|----------|-----|
| Emulator | `http://10.0.2.2:5000` |
| Device (local PC) | `http://192.168.1.5:5000` |
| Direct testing | `http://localhost:5000` |

---

## 🎯 What Gets Sent/Received

### Flutter Sends
```
GET http://10.0.2.2:5000/api/messages
Headers: {
  'Content-Type': 'application/json'
}
```

### Backend Sends Back
```json
{
  "success": true,
  "messages": [
    {
      "id": "...",
      "sender": "...",
      "parsed": {
        "amount": 1.0,
        "type": "credit",
        "merchant": "..."
      }
    }
  ]
}
```

### Flutter Receives
Decoded JSON and displays:
- Transaction amount
- Type (debit/credit)
- Merchant name
- Status
- Date

---

## 📚 Complete Data Flow

```
User taps "Load Messages"
        ↓
Flutter calls APIService.getAllMessages()
        ↓
HTTP GET to http://10.0.2.2:5000/api/messages
        ↓
Backend reads sms_storage.json
        ↓
Backend parses each SMS:
  - Extract amount (regex)
  - Extract merchant (regex)
  - Extract type (debit/credit)
        ↓
Backend returns JSON response
        ↓
Flutter receives JSON
        ↓
Flutter decodes and displays
  - Amount: ₹X.XX
  - Type: [DEBIT/CREDIT]
  - Merchant: Name
  - Status: pending
        ↓
User sees pretty cards with transactions
```

---

## 🔗 Key Files

| File | Purpose |
|------|---------|
| `backend/main.py` | Flask API - processes SMS |
| `lib/services/api_service.dart` | HTTP client - calls backend |
| `lib/screens/api_demo_screen.dart` | Demo UI - shows how to use API |
| `backend/sms_storage.json` | SMS data storage |

---

## ✅ Checklist

- [ ] Backend running: `python backend/main.py`
- [ ] Flutter has http package (added to pubspec.yaml)
- [ ] API service created: `lib/services/api_service.dart`
- [ ] Demo screen created: `lib/screens/api_demo_screen.dart`
- [ ] Correct baseURL in api_service.dart
- [ ] Flutter app running: `flutter run`
- [ ] Backend responds to test: `python -c "import requests; print(requests.get('http://localhost:5000/api/status').json())"`
- [ ] Demo screen shows "✓ Backend Connected"

---

## 🎓 Learning Path

1. ✅ Created Flask backend with multiple endpoints
2. ✅ Learned JSON parsing and SMS processing
3. ✅ Added HTTP package to Flutter
4. ✅ Created API service wrapper
5. ✅ Built demo screen showing API usage
6. ✅ Connected frontend ↔ backend

**Next:** Parse merchant names better, add database, implement caching

---

## 📞 Debugging Commands

```bash
# Test backend is running
python -c "import requests; requests.get('http://localhost:5000/api/status')"

# Get all messages
python -c "import requests, json; print(json.dumps(requests.get('http://localhost:5000/api/messages').json(), indent=2))"

# Get stats
python -c "import requests; print(requests.get('http://localhost:5000/api/stats').json())"

# Check Flask is installed
pip list | grep -i flask

# Check http package in Flutter
flutter pub list
```

---

**Backend URL:** `http://localhost:5000` or `http://10.0.2.2:5000` (emulator)  
**Status:** ✅ Fully connected and working!
