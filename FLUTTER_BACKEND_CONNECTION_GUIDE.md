# Frontend-Backend Connection Guide

## Architecture Overview

```
┌─────────────────────────────────────┐
│  Flutter App (iOS/Android)          │
│  ├─ UI Component                    │
│  ├─ HTTP Service (http package)     │
│  └─ Data Model                      │
└──────────────────┬──────────────────┘
                   │ HTTP Request
                   │ (JSON over HTTP)
                   ↓
┌─────────────────────────────────────┐
│  Python Flask Backend                │
│  ├─ API Endpoints                   │
│  ├─ SMS Processing Logic            │
│  └─ JSON File Storage               │
└─────────────────────────────────────┘
                   ↑
                   │ HTTP Response
                   │ (Processed Data)
                   │
                Returns SMS + parsed
                amounts & merchants
```

## Step 1: Backend Setup ✓ DONE

Your Python backend is running on:
```
http://localhost:5000
```

Available endpoints:
- `GET /api/status` - Health check
- `GET /api/messages` - All SMS with parsed data
- `GET /api/messages/pending` - Pending SMS only
- `GET /api/stats` - Transaction statistics

## Step 2: Add HTTP Package to Flutter

In your `pubspec.yaml`, add the `http` package:

```yaml
dependencies:
  flutter:
    sdk: flutter
  http: ^1.1.0    # ← Add this line
  intl: ^0.20.0
  shared_preferences: ^2.2.2
  permission_handler: ^11.4.0
  path_provider: ^2.1.1
  cupertino_icons: ^1.0.8
```

Then run:
```bash
flutter pub get
```

## Step 3: Create HTTP Service in Flutter

Create a new file: `lib/services/api_service.dart`

```dart
import 'package:http/http.dart' as http;
import 'dart:convert';

class APIService {
  // IMPORTANT: Change this URL based on where your backend is running
  // Local PC:         http://192.168.1.X:5000  (use your PC's IP)
  // Android emulator: http://10.0.2.2:5000    (special alias for PC)
  // Physical device:  http://<your-pc-ip>:5000 (same network as PC)
  
  static const String baseURL = 'http://10.0.2.2:5000'; // for emulator
  // Change to: static const String baseURL = 'http://192.168.1.5:5000'; // for physical device

  /// Get all SMS messages from backend
  static Future<List<Map<String, dynamic>>> getAllMessages() async {
    try {
      final response = await http.get(
        Uri.parse('$baseURL/api/messages'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return List<Map<String, dynamic>>.from(data['messages'] ?? []);
      } else {
        print('❌ Error: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      print('❌ Connection error: $e');
      return [];
    }
  }

  /// Get only pending messages
  static Future<List<Map<String, dynamic>>> getPendingMessages() async {
    try {
      final response = await http.get(
        Uri.parse('$baseURL/api/messages/pending'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return List<Map<String, dynamic>>.from(data['messages'] ?? []);
      }
      return [];
    } catch (e) {
      print('❌ Error: $e');
      return [];
    }
  }

  /// Get statistics
  static Future<Map<String, dynamic>> getStats() async {
    try {
      final response = await http.get(
        Uri.parse('$baseURL/api/stats'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data;
      }
      return {};
    } catch (e) {
      print('❌ Error: $e');
      return {};
    }
  }

  /// Test connection to backend
  static Future<bool> testConnection() async {
    try {
      print('Testing connection to: $baseURL');
      final response = await http.get(
        Uri.parse('$baseURL/api/status'),
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        print('✓ Connected to backend');
        return true;
      } else {
        print('⚠️ Backend not responding: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      print('❌ Cannot connect to backend: $e');
      print('Make sure:');
      print('  1. Backend is running: python backend/main.py');
      print('  2. Device/emulator is on same network');
      print('  3. Firewall allows port 5000');
      return false;
    }
  }
}
```

## Step 4: Use API in Your Screen

Update `lib/screens/expense_tracker_home.dart` to use the API:

```dart
import 'package:expense_tracker/services/api_service.dart';

class _ExpenseTrackerHomeState extends State<ExpenseTrackerHome> {
  List<Map<String, dynamic>> backendMessages = [];
  bool isLoading = false;
  String? connectionStatus;

  @override
  void initState() {
    super.initState();
    _checkBackendConnection();
  }

  /// Test connection on startup
  void _checkBackendConnection() async {
    final connected = await APIService.testConnection();
    setState(() {
      connectionStatus = connected ? '✓ Connected' : '✗ Disconnected';
    });
  }

  /// Load messages from backend
  void _loadFromBackend() async {
    setState(() => isLoading = true);

    try {
      final messages = await APIService.getAllMessages();
      setState(() {
        backendMessages = messages;
        isLoading = false;
      });

      print('✓ Loaded ${messages.length} messages from backend');

      // Show messages
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Backend Messages'),
          content: backendMessages.isEmpty
              ? const Text('No messages from backend')
              : SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: backendMessages.map((msg) {
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Sender: ${msg['sender']}'),
                              Text(
                                'Amount: ₹${msg['parsed']['amount'] ?? 'N/A'}',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              Text('Type: ${msg['parsed']['type']}'),
                              Text('Status: ${msg['status']}'),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (e) {
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Expense Tracker'),
        subtitle: Text(connectionStatus ?? 'Checking...'),
        actions: [
          IconButton(
            icon: const Icon(Icons.cloud),
            tooltip: 'Load from Backend',
            onPressed: isLoading ? null : _loadFromBackend,
          ),
          // ... rest of actions
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : // ... rest of body
    );
  }
}
```

## Step 5: Find Your PC IP Address

**For Physical Device:**

```powershell
# Windows - Find your PC's IP
ipconfig

# Look for IPv4 Address (usually 192.168.x.x)
# Example: 192.168.1.5
```

Then update `APIService`:
```dart
static const String baseURL = 'http://192.168.1.5:5000';
```

**For Android Emulator:**
```dart
// Already configured for emulator
static const String baseURL = 'http://10.0.2.2:5000';
```

## Step 6: Run Everything

### Terminal 1: Start Backend
```bash
cd e:\flutter\expense_tracker
python backend/main.py
```

### Terminal 2: Run Flutter App
```bash
cd e:\flutter\expense_tracker
flutter run
```

## Testing the Connection

### Test Backend Directly

```bash
# Test in PowerShell
python -c "import requests; print(requests.get('http://localhost:5000/api/status').json())"

# Or test all endpoints
python -c "import requests; print(requests.get('http://localhost:5000/api/messages').json())"
```

### Test from Flutter App

The app will display:
- ✓ Connected / ✗ Disconnected status
- Load button to fetch from backend
- Display parsed SMS data (amount, type, merchant)

## Common Issues & Solutions

### Issue 1: "Connection refused" or timeout

**Causes:**
- Backend not running
- Wrong IP address
- Firewall blocking port 5000

**Solutions:**
```bash
# 1. Make sure backend is running
python backend/main.py

# 2. Test backend on your PC
python -c "import requests; print(requests.get('http://localhost:5000/api/status').json())"

# 3. Check Windows Firewall
# Windows Defender Firewall → Allow app through firewall
# Add: python.exe for port 5000
```

### Issue 2: Using localhost doesn't work on device

**Wrong:**
```dart
static const String baseURL = 'http://localhost:5000'; // Won't work on device!
```

**Correct options:**
```dart
// For Android emulator
static const String baseURL = 'http://10.0.2.2:5000';

// For physical device
static const String baseURL = 'http://192.168.1.5:5000'; // Replace with your IP
```

### Issue 3: "CORS error" or "blocked by policy"

**Solution:** The backend needs CORS headers. Update `main.py`:

```python
from flask_cors import CORS

app = Flask(__name__)
CORS(app)  # Enable CORS for all routes
```

Install cors package:
```bash
pip install flask-cors
```

## Data Flow Example

```
1. User taps "Load from Backend" button
   ↓
2. Flutter app calls: APIService.getAllMessages()
   ↓
3. HTTP GET request sent to backend:
   GET http://10.0.2.2:5000/api/messages
   ↓
4. Backend reads SMS JSON file
   ↓
5. Backend parses each SMS (extract amount, type, merchant)
   ↓
6. Backend returns JSON response:
   {
     "success": true,
     "count": 2,
     "messages": [
       {
         "id": "589125659",
         "sender": "BV-INDBNK-S",
         "body": "...",
         "parsed": {
           "amount": 1.0,
           "type": "credit",
           "merchant": "VPA",
           ...
         }
       },
       ...
     ]
   }
   ↓
7. Flutter decodes JSON response
   ↓
8. Flutter displays parsed data to user
```

## Next Steps

1. ✓ Run backend: `python backend/main.py`
2. Add `http` package to Flutter
3. Create `api_service.dart` file
4. Update home screen to use API
5. Test connection
6. View parsed SMS data from backend!

## Complete Example

The complete code for connecting Flutter + Backend + SMS processing is shown above. The key concept:

**Flutter** (client) ↔ **HTTP** ↔ **Python Backend** (server)

The backend does all the heavy processing (SMS parsing), and Flutter just displays the results!

---

**Advanced Topics:**
- Real-time updates using WebSockets
- Database storage instead of JSON
- Expense categorization with ML
- Data persistence and caching
- Offline mode with local sync

