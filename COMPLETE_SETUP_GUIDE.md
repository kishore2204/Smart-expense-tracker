# Complete Flutter + Backend Connection - Step by Step

## Overview

You now have:
- ✅ **Backend:** Flask API running on port 5000
- ✅ **Frontend:** Flutter app with HTTP support
- ✅ **Data:** SMS JSON file with parsed transactions

This guide shows how it all connects.

---

## Step 1: Start the Backend

**Terminal 1:**
```bash
cd e:\flutter\expense_tracker
python backend/main.py
```

You should see:
```
============================================================
Expense Tracker Backend API
============================================================

✓ Starting Flask server on 0.0.0.0:5000
✓ SMS data file: backend\sms_storage.json

API Endpoints:
  GET  http://localhost:5000/api/status
  GET  http://localhost:5000/api/messages
  GET  http://localhost:5000/api/messages/pending
  GET  http://localhost:5000/api/stats

Press Ctrl+C to stop
```

The backend is now **RUNNING** and ready to answer requests.

---

## Step 2: Test Backend Directly (Before Using Flutter)

**Terminal 2:** Test the API to make sure it's working

```bash
# Test 1: Health check
python -c "import requests; print(requests.get('http://localhost:5000/api/status').json())"

# Expected output:
# {'endpoints': {...}, 'message': 'Expense Tracker Backend API', 'status': 'running', 'version': '1.0'}
```

```bash
# Test 2: Get messages
python -c "import requests, json; r = requests.get('http://localhost:5000/api/messages'); print(json.dumps(r.json(), indent=2))"

# Expected output:
# {
#   "count": 2,
#   "messages": [
#     {
#       "body": "...",
#       "id": "589125659",
#       "parsed": {
#         "amount": 1.0,
#         "date": "29/03/2026",
#         "merchant": "VPA",
#         "type": "credit"
#       },
#       "sender": "BV-INDBNK-S",
#       "status": "pending",
#       "timestamp": "1774771439999"
#     },
#     ...
#   ],
#   "success": true
# }
```

✓ Backend is working! All data is being parsed correctly.

---

## Step 3: Find Your PC's IP Address (For Physical Device)

If using an **Android Emulator**, skip this and use `10.0.2.2`.

If using a **Physical Device**, you need your PC's IP:

**On Windows:**
```powershell
ipconfig
```

Look for **IPv4 Address** (usually `192.168.x.x`):
```
Ethernet adapter Ethernet:
   IPv4 Address. . . . . . . . . . : 192.168.1.5
```

**Update Flutter code** with your IP:
```dart
// In lib/services/api_service.dart
static const String baseURL = 'http://192.168.1.5:5000';
```

---

## Step 4: Run Flutter App

**Terminal 3:**
```bash
cd e:\flutter\expense_tracker
flutter run
```

The app will start and:
1. Automatically test backend connection
2. Display status: "✓ Backend Connected" or "✗ Backend Offline"
3. Ready to load data

---

## Step 5: Use the API Demo Screen

You have a new demo screen showing how to use the API. Access it by:

1. In `main.dart`, add navigation to demo screen:

```dart
import 'screens/api_demo_screen.dart';

// In MyApp, update home:
home: const APIDemo(),  // Change from ExpenseTrackerHome
```

Or create a button in the app bar:
```dart
IconButton(
  icon: const Icon(Icons.api),
  onPressed: () => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const APIDemo()),
  ),
),
```

2. Open the screen

3. Tap buttons:
   - **All Messages** - Loads and displays all SMS with parsed data
   - **Pending Only** - Shows unprocessed messages
   - **Statistics** - Shows transaction summary

---

## Data Flow Diagram

```
┌──────────────────────────────────────────────────────────┐
│ Flutter App (iOS/Android)                                │
│                                                           │
│  APIDemo Screen                                           │
│  ├─ [Load All Messages Button] ─┐                        │
│  ├─ [Load Pending Button]         │                       │
│  └─ [Load Stats Button]           │                       │
└─────────────────────────────────┬─────────────────────────┘
                                  │
                        HTTP GET Request
                                  │
                                  ▼
┌──────────────────────────────────────────────────────────┐
│ python backend/main.py (Flask API on port 5000)          │
│                                                           │
│  APIService.getAllMessages()                             │
│  │                                                        │
│  ├─ Read: backend/sms_storage.json                       │
│  │                                                        │
│  ├─ Parse each SMS:                                      │
│  │   - Extract amount (Rs. XX.XX)                        │
│  │   - Extract type (debit/credit)                       │
│  │   - Extract merchant/recipient                        │
│  │   - Extract account number                            │
│  │   - Extract date                                      │
│  │                                                        │
│  ├─ Return JSON response with parsed data                │
└─────────────────────────────────┬──────────────────────────┘
                                  │
                        HTTP JSON Response
                                  │
                                  ▼
┌──────────────────────────────────────────────────────────┐
│ Flutter App (Receives & Displays)                        │
│                                                           │
│  List of parsed messages:                                │
│  ┌─────────────────────────────────────────────────┐    │
│  │ [1] BV-INDBNK-S  [CREDIT]                       │    │
│  │     ₹1.00                                        │    │
│  │     Merchant: VPA                               │    │
│  │     Date: 29/03/2026                            │    │
│  │     Status: pending                             │    │
│  └─────────────────────────────────────────────────┘    │
│  ┌─────────────────────────────────────────────────┐    │
│  │ [2] AD-INDBNK-S  [DEBIT]                        │    │
│  │     ₹30.00                                       │    │
│  │     Merchant: (not parsed yet)                  │    │
│  │     Date: 29-03-26                              │    │
│  │     Status: pending                             │    │
│  └─────────────────────────────────────────────────┘    │
└──────────────────────────────────────────────────────────┘
```

---

## Code Examples

### Example 1: Call Backend from Flutter

```dart
import 'services/api_service.dart';

// Load all messages
final messages = await APIService.getAllMessages();

// Handle response
for (var msg in messages) {
  final parsed = msg['parsed'] as Map<String, dynamic>;
  print('Amount: ₹${parsed['amount']}');
  print('Type: ${parsed['type']}');
  print('Merchant: ${parsed['merchant']}');
}
```

### Example 2: Get Statistics

```dart
final stats = await APIService.getStats();

print('Total messages: ${stats['total_messages']}');
print('Pending: ${stats['pending_count']}');

final txns = stats['transactions'] as Map<String, dynamic>;
print('Total debits: ₹${txns['total_debits']}');
print('Total credits: ₹${txns['total_credits']}');
```

### Example 3: Get Only Pending

```dart
final pending = await APIService.getPendingMessages();
print('Unprocessed messages: ${pending.length}');
```

---

## Troubleshooting

### Issue: "Connection refused" in Flutter

**Cause:** Backend not running or wrong IP address

**Solution:**
1. Check Terminal 1 is running `python backend/main.py`
2. Verify API is accessible: `python -c "import requests; print(requests.get('http://localhost:5000/api/status').json())"`
3. Check your API URL in `api_service.dart`:
   - Emulator: `http://10.0.2.2:5000`
   - Device: `http://192.168.1.5:5000` (use your PC's actual IP)

### Issue: "Firewall blocked"

**Cause:** Windows Firewall preventing connections to port 5000

**Solution:**
1. Open Windows Defender Firewall
2. Click "Allow an app through firewall"
3. Click "Change settings"
4. Click "Allow another app..."
5. Select `python.exe` and allow it

### Issue: Device can't connect to emulator backend

**Cause:** Using wrong IP address

**Solution:** Use `10.0.2.2` for emulator (special alias to PC)
```dart
static const String baseURL = 'http://10.0.2.2:5000';
```

### Issue: Physical device can't reach PC backend

**Cause:** Wrong IP or phone not on same network

**Solution:**
1. Get PC IP: `ipconfig` → IPv4 Address (192.168.x.x)
2. Update dart code with correct IP
3. Ensure phone and PC are on same WiFi network
4. Test from phone: Open browser, go to `http://192.168.x.x:5000/api/status`

---

## What You've Learned

### Architecture
- **Frontend:** Flutter app (client)
- **Communication:** HTTP requests/responses
- **Backend:** Python Flask (server)
- **Data:** JSON storage

### Technologies
- **HTTP Protocol:** How frontend talks to backend
- **REST API:** Backend endpoints
- **JSON:** Data format for communication
- **Async/Await:** Non-blocking API calls in Flutter

### Key Concepts
- Backend processes SMS and extracts transaction details
- Frontend displays processed data to user
- Separation of concerns: Frontend = UI, Backend = Logic
- Scalable architecture: Easy to add more features

---

## Next Steps

1. **Improve SMS Parsing:**
   - Better regex patterns for different bank formats
   - Handle edge cases in SMS text

2. **Add Database:**
   - Replace JSON with SQLite/PostgreSQL
   - Track which messages have been processed

3. **Real-time Updates:**
   - WebSockets for live updates
   - Notifications when new SMS arrives

4. **Expense Categories:**
   - Machine learning to auto-categorize
   - User-defined categories

5. **Cloud Sync:**
   - Sync data to cloud storage
   - Access from web and mobile

6. **Authentication:**
   - Secure API with user login
   - Different users, different data

---

## Running Everything

**Quick Start (3 terminals):**

Terminal 1 - Backend:
```bash
cd e:\flutter\expense_tracker
python backend/main.py
```

Terminal 2 - Flutter:
```bash
cd e:\flutter\expense_tracker
flutter run
```

Terminal 3 - Testing (optional):
```bash
python -c "import requests; print(requests.get('http://localhost:5000/api/messages').json())"
```

---

## Files Created/Modified

```
expense_tracker/
├── backend/
│   ├── main.py                    ✅ Flask backend API
│   ├── requirements.txt            ✅ Python dependencies
│   ├── fetch_sms_json.py          ✅ Data verification
│   ├── extract_from_device.py     ✅ Extract JSON from phone
│   ├── sms_storage.json           ✅ SMS data
│   └── README.md                  ✅ Backend docs
│
├── lib/
│   ├── services/
│   │   ├── api_service.dart       ✅ HTTP client for backend
│   │   └── sms_storage_service.dart (existing)
│   ├── screens/
│   │   ├── api_demo_screen.dart   ✅ Demo of API usage
│   │   └── expense_tracker_home.dart (existing)
│   └── main.dart (existing)
│
├── pubspec.yaml                   ✅ Updated with http package
├── FLUTTER_BACKEND_CONNECTION_GUIDE.md ✅ This guide
└── ...
```

---

**Happy Coding! You now understand full-stack mobile development! 🚀**

