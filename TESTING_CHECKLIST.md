# 🧪 Complete Testing Checklist

**Use this to verify EVERYTHING is working!**

---

## PHASE 1: Backend Server (Python)

### ✅ Start Backend
```powershell
cd e:\flutter\expense_tracker
python backend/main.py
```

**Expected Output:**
```
============================================================
Expense Tracker Backend API
============================================================

✓ Starting Flask server on 0.0.0.0:5000
...
Method:POST, Method: GET | /api/stats
Press Ctrl+C to stop
```

**Checklist:**
- [ ] No error messages
- [ ] Shows "0.0.0.0:5000"
- [ ] Shows Flask is running
- [ ] Ready to accept requests

---

## PHASE 2: Test Backend Endpoints

Open **PowerShell / Terminal** and test each endpoint:

### Test 1: Status Endpoint
```powershell
python -c "import requests; print(requests.get('http://localhost:5000/api/status').json())"
```

**Expected Response:**
```json
{
  'status': 'running',
  'message': 'Expense Tracker Backend API',
  'version': '1.0',
  'endpoints': {...}
}
```

**Result:** ☐ PASS  ☐ FAIL

---

### Test 2: Messages Endpoint
```powershell
python -c "import requests; r = requests.get('http://localhost:5000/api/messages'); import json; print(json.dumps(r.json(), indent=2))"
```

**Expected Response:**
```json
{
  "success": true,
  "count": 2,
  "messages": [
    {
      "id": "...",
      "sender": "BV-INDBNK-S",
      "body": "Rs.1.00 credited...",
      "parsed": {
        "amount": 1.0,
        "type": "credit"
      }
    },
    {
      "id": "...",
      "sender": "AD-INDBNK-S",
      "body": "A/c *8625 debited Rs. 30.00",
      "parsed": {
        "amount": 30.0,
        "type": "debit"
      }
    }
  ]
}
```

**Checklist:**
- [ ] success: true
- [ ] count: 2
- [ ] Both messages present
- [ ] Amounts are correct (1.0 and 30.0)
- [ ] Types correct (credit, debit)

**Result:** ☐ PASS  ☐ FAIL

---

### Test 3: Pending Messages Endpoint
```powershell
python -c "import requests; r = requests.get('http://localhost:5000/api/messages/pending'); import json; print(json.dumps(r.json(), indent=2))"
```

**Expected Response:**
```json
{
  "success": true,
  "pending_count": 2,
  "messages": [...]  // Same 2 messages (both pending)
}
```

**Checklist:**
- [ ] success: true
- [ ] pending_count: 2
- [ ] Returns messages array
- [ ] Both messages have "status": "pending"

**Result:** ☐ PASS  ☐ FAIL

---

### Test 4: Statistics Endpoint ⭐ MOST IMPORTANT
```powershell
python -c "import requests, json; r = requests.get('http://localhost:5000/api/stats'); print(json.dumps(r.json(), indent=2))"
```

**Expected Response:**
```json
{
  "success": true,
  "total_messages": 2,
  "pending_count": 2,
  "processed_count": 0,
  "transactions": {
    "debit_count": 1,
    "credit_count": 1,
    "total_debits": 30.0,
    "total_credits": 1.0,
    "net_balance": -29.0
  }
}
```

**Checklist:**
- [ ] success: true
- [ ] total_messages: 2
- [ ] debit_count: 1
- [ ] credit_count: 1
- [ ] total_debits: 30.0
- [ ] total_credits: 1.0
- [ ] net_balance: -29.0

**Result:** ☐ PASS  ☐ FAIL

---

## PHASE 3: Flutter App

### Setup
```bash
cd e:\flutter\expense_tracker
flutter pub get
flutter analyze
```

**Checklist:**
- [ ] No pub errors
- [ ] No analyze errors
- [ ] http package installed

---

### Run Flutter App

#### Option A: Emulator
```bash
flutter run
```

#### Option B: Physical Device
1. Connect device via USB
2. Enable developer mode
3. Run same command
4. **Grant SMS permission** when prompted

**Expected:**
- App starts
- "Loading..." screen appears
- SMS data loads
- Permission dialog asks for SMS access

**Checklist:**
- [ ] App launches without errors
- [ ] No crash on startup
- [ ] UI renders properly

**Result:** ☐ PASS  ☐ FAIL

---

## PHASE 4: Frontend ↔ Backend Connection

### Integration: Add Demo Screen to App

Edit [lib/main.dart](lib/main.dart), replace:
```dart
home: MyApp(),
```

With:
```dart
home: APIDemoScreen(),
```

And add import:
```dart
import 'screens/api_demo_screen.dart';
```

Then:
```bash
flutter run
```

---

### Test API Connection Button

When app loads, you'll see a card that says:
- ✅ "Backend Connected" in green (if working)
- ❌ "Backend Disconnected" in red (if not)

**Test:** Tap this area → **Expected:** No crash, shows status

**Result:** ☐ PASS  ☐ FAIL

---

### Test Load All Messages

**Button:** "Load All Messages"

**Expected:**
- Shows loading spinner
- Displays 2 cards:
  1. **₹1.00 Credit** from BV-INDBNK-S
  2. **₹30.00 Debit** from AD-INDBNK-S
- Shows parsed details (amount, type, date)

**Checklist:**
- [ ] No errors in console
- [ ] Cards display
- [ ] Amounts visible
- [ ] Types correct
- [ ] Tapping card shows details

**Result:** ☐ PASS  ☐ FAIL

---

### Test Load Pending Only

**Button:** "Load Pending Only"

**Expected:**
- Same 2 messages (both marked as pending)
- Count shows "2 pending"

**Checklist:**
- [ ] Shows both messages
- [ ] Says "pending" status

**Result:** ☐ PASS  ☐ FAIL

---

### Test Load Statistics

**Button:** "Show Statistics"

**Expected:** Dialog shows:
```
Transaction Statistics
━━━━━━━━━━━━━━━━━━━━━
Total Messages: 2
Total Debits: ₹30.00
Total Credits: ₹1.00
Net Balance: -₹29.00
━━━━━━━━━━━━━━━━━━━━━
```

**Checklist:**
- [ ] Dialog opens
- [ ] Numbers are correct
- [ ] No crashes

**Result:** ☐ PASS  ☐ FAIL

---

## PHASE 5: Data Verification

### Check SMS Storage File

File location: `backend/sms_storage.json`

```bash
# View contents
type backend\sms_storage.json
```

**Expected:**
```json
[
  {
    "id": "...",
    "sender": "BV-INDBNK-S",
    "body": "Rs.1.00 credited to a/c *8625...",
    "status": "pending",
    "timestamp": "1774771439999"
  },
  {
    "id": "...",
    "sender": "AD-INDBNK-S",
    "body": "A/c *8625 debited Rs. 30.00",
    "status": "pending",
    "timestamp": "1774773974685"
  }
]
```

**Checklist:**
- [ ] File exists and readable
- [ ] Contains 2 messages
- [ ] Has all required fields
- [ ] Valid JSON format

**Result:** ☐ PASS  ☐ FAIL

---

## PHASE 6: Verify Data Flow

### End-to-End Test

1. **Backend Running:** `python backend/main.py` ✅
2. **Backend Responding:** Test endpoints ✅
3. **Flutter Running:** `flutter run` ✅
4. **Connected to Backend:** API Demo shows "Connected" ✅
5. **Load Data:** Tap buttons, see responses ✅
6. **Verify Data:** Amounts and types match ✅

**Overall Result:** ☐ ALL PASS  ☐ SOME FAILURES

---

## PHASE 7: Troubleshooting

### Problem: "Connection refused"
```
❌ Error: [Errno 10061] No connection could be made
```

**Fix:**
1. Is backend running? `python backend/main.py`
2. Is it on port 5000?
3. Try: `python -c "import requests; requests.get('http://localhost:5000/api/status')"`

---

### Problem: "Connection timeout"
```
❌ Error: URLTimeoutException
```

**Fix:**
1. Check flutter IP config in api_service.dart
   - Emulator: Use `10.0.2.2:5000`
   - Device: Use `192.168.1.X:5000` (get your PC IP)
2. Restart backend
3. Restart flutter app

---

### Problem: "API endpoint not found"
```
❌ 404: POST /api/messages
```

**Fix:**
1. Check endpoint spelling in api_service.dart
2. Verify main.py has `@app.route('/api/messages')`
3. Restart backend

---

### Problem: "JSON decode error"
```
❌ FormatException: Invalid JSON
```

**Fix:**
1. Check backend is returning valid JSON
2. Test with: `python -c "import requests, json; print(json.dumps(requests.get('http://localhost:5000/api/status').json()))"`
3. Look for HTML error responses (Flask error page)

---

### Problem: Flutter app crashes
```
❌ MissingPluginException
```

**Fix:**
```bash
flutter clean
flutter pub get
flutter run
```

---

## PHASE 8: Performance Check

### Test Response Times

```powershell
# Time the /api/stats endpoint
$start = Get-Date
python -c "import requests; requests.get('http://localhost:5000/api/stats').json()"
$end = Get-Date
echo "Response time: $($end - $start)"
```

**Expected:** < 100ms

**Checklist:**
- [ ] Response time under 100ms
- [ ] No timeouts
- [ ] Consistent speed

**Result:** ☐ PASS  ☐ FAIL

---

## PHASE 9: Stress Test (Optional)

### Load Test Backend

```powershell
# Make 10 rapid requests
for ($i=1; $i -le 10; $i++) {
    python -c "import requests; print(f'Request {$i}:', requests.get('http://localhost:5000/api/messages').json()['count'])"
}
```

**Expected:** All return 2 messages

**Checklist:**
- [ ] No rate limiting
- [ ] No crashes
- [ ] Consistent results

**Result:** ☐ PASS  ☐ FAIL

---

## FINAL VALIDATION CHECKLIST

```
BACKEND:
☐ Starts without errors
☐ Responds to status request
☐ Returns all 4 endpoints
☐ Statistics calculation correct
☐ JSON format valid

FRONTEND:
☐ App launches
☐ No crash on startup
☐ SMS permission granted
☐ UI renders properly

CONNECTION:
☐ "Backend Connected" shows
☐ Load buttons work
☐ Data displays correctly
☐ Statistics show correct numbers

DATA:
☐ 2 messages loaded
☐ Amounts correct (₹1 and ₹30)
☐ Types correct (credit/debit)
☐ Net balance correct (-₹29)

PERFORMANCE:
☐ Responses < 100ms
☐ No timeouts
☐ No crashes under load
```

---

## Overall Status: ___________________

**Date:** ___________________

**Tester Name:** ___________________

**Result:** 
- ☐ ALL TESTS PASSED ✅
- ☐ SOME TESTS FAILED ⚠️
- ☐ CRITICAL FAILURES ❌

**Notes:**
```
_________________________________
_________________________________
_________________________________
```

---

**You're all set! Run through this checklist and you'll know exactly what's working.** 🎯
