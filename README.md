# SpendWise - Expense Tracker Application

A comprehensive Flutter expense tracking application that automatically parses SMS messages to capture spending transactions, stores them in a local SQLite database, and provides detailed analytics.

## Table of Contents
1. [Project Setup & Getting Started](#project-setup--getting-started)
2. [Architecture Overview](#architecture-overview)
3. [SMS Fetching Logic](#sms-fetching-logic)
4. [Backend API Logic](#backend-api-logic)
5. [Frontend Data Reception & Parsing](#frontend-data-reception--parsing)
6. [Data Display & Frontend Integration](#data-display--frontend-integration)
7. [Analytics System](#analytics-system)
8. [Project Structure](#project-structure)
9. [Technology Stack](#technology-stack)

---

## Project Setup & Getting Started

### Prerequisites
- Flutter 3.24.3 or higher
- Android SDK (for Android development)
- Xcode (for iOS development)
- Python 3.8+ (for backend)
- FastAPI & Uvicorn (for backend server)

### Installation & Running

#### 1. **Setup Backend (Python FastAPI)**
```bash
cd backend
pip install -r requirements.txt
uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```
Backend will run on: `http://192.168.2.108:8000`

#### 2. **Setup Flutter Frontend**
```bash
flutter clean
flutter pub get
flutter run
```

#### 3. **Important Configurations**
- Update backend IP address in `lib/screens/expense_tracker_home.dart` if your network IP changes
- Ensure the app has SMS read permissions granted
- Android device must have SMS messages for parsing

---

## Architecture Overview

SpendWise follows a **three-layer architecture**:

```
┌─────────────────────────────────────────────────────────────┐
│                    FLUTTER FRONTEND (UI Layer)              │
│  - SMS Permission Handling                                  │
│  - Transaction Display & Editing                            │
│  - Analytics Dashboard                                      │
│  - Manual Entry Forms                                       │
└─────────────────────────────────────────────────────────────┘
                              ↕
┌─────────────────────────────────────────────────────────────┐
│                   HTTP/REST API (FastAPI)                   │
│  - SMS Message Parsing (Regex-based extraction)             │
│  - Amount & Transaction Type Detection                      │
│  - Metadata Extraction (Party, Date, Time)                  │
└─────────────────────────────────────────────────────────────┘
                              ↕
┌─────────────────────────────────────────────────────────────┐
│                   DATA PERSISTENCE (SQLite)                 │
│  - Transaction Storage (11 columns)                         │
│  - Category Management                                      │
│  - Type Classification (Debit/Credit)                       │
│  - Duplicate Prevention (SMS ID tracking)                   │
└─────────────────────────────────────────────────────────────┘
```

---

## SMS Fetching Logic

### 1. **SMS Permission Request** (`lib/data/TransactionFromMessage.dart`)

The app uses Android's native `MethodChannel` to read SMS messages with proper permission checking:

```dart
// Step 1: Request SMS Permission (First app launch)
static Future<bool> requestSMSPermission() async {
  final status = await Permission.sms.request();
  // Returns true if user grants permission
  // Calls openAppSettings() if permanently denied
}

// Step 2: Check if permission already granted
static Future<bool> hasSMSPermission() async {
  final status = await Permission.sms.status;
  return status.isGranted;
}
```

**Permission Status Handling:**
- `isGranted` → SMS reading enabled
- `isDenied` → User rejected, ask again
- `isPermanentlyDenied` → Open app settings for manual approval

### 2. **SMS Retrieval from Device**

Uses **Android MethodChannel** to access device SMS database:

```dart
static Future<List<Map<String, dynamic>>> retrieveAllSMS() async {
  // Check permission first
  final hasPermission = await hasSMSPermission();
  
  // Call native Android code (platform channel)
  final List<dynamic> result = await platform.invokeMethod('getSMS');
  
  // Convert to standardized format:
  // { 'sender': String, 'body': String, 'timestamp': int }
}
```

**Native Android Code** (Kotlin/Java):
- Accesses `android.provider.Telephony.Sms.INBOX`
- Reads message body, sender, and timestamp
- Returns all SMS messages on device

### 3. **Installation Time Tracking**

The app only processes SMS received **after it was installed**:

```dart
// Initialize on first launch
static Future<void> initializeFromStorage() async {
  final prefs = await SharedPreferences.getInstance();
  final stored = prefs.getInt('app_installation_ms');
  
  if (stored == null) {
    // First time: save current timestamp
    _appInstallationTime = DateTime.now();
    await prefs.setInt('app_installation_ms', timestamp);
  } else {
    // Restore saved installation time
    _appInstallationTime = DateTime.fromMillisecondsSinceEpoch(stored);
  }
}
```

### 4. **SMS Filtering**

Two-stage filtering process:

**Stage 1: By Installation Time**
```dart
static List<Map<String, dynamic>> filterMessagesFromInstallation(
  List<Map<String, dynamic>> messages,
) {
  // Only return SMS received AFTER app installation
  return messages.where((msg) => 
    messageTime.isAfter(_appInstallationTime!)
  ).toList();
}
```

**Stage 2: By Bank Name**
```dart
static List<Map<String, dynamic>> filterINDBNKMessages(
  List<Map<String, dynamic>> messages,
) {
  // Filter SMS from INDBNK (Indian Bank)
  return messages.where((msg) => 
    msg['sender'].contains('INDBNK')
  ).toList();
}
```

### 5. **Sending SMS to Backend for Parsing**

Once filtered SMS are identified, they're sent to the FastAPI backend:

```dart
// In lib/screens/expense_tracker_home.dart
Future<void> _processSMSFromAllTime() async {
  // Get all SMS from device
  final messages = await MessageScraper.retrieveAllSMS();
  
  // Filter by installation time and bank name
  final filtered = MessageScraper.filterMessagesFromInstallation(messages);
  final bankMessages = MessageScraper.filterINDBNKMessages(filtered);
  
  // Send each message to backend for parsing
  for (var msg in bankMessages) {
    final response = await http.post(
      Uri.parse('http://192.168.2.108:8000/parse_sms'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'body': msg['body'],
        'timestamp': int.parse(msg['timestamp']),
      }),
    );
  }
}
```

---

## Backend API Logic

### **FastAPI Endpoint: `/parse_sms` (POST)**

**Input Format:**
```json
{
  "body": "Debit of Rs. 500 at Starbucks. Balance: ₹5000",
  "timestamp": 1711737600000
}
```

### **Parsing Process** (`backend/main.py`)

#### **Step 1: Amount Extraction**
```python
# Regex pattern: Rs. followed by number (with optional cents)
amount_match = re.search(r'Rs\.?\s*(\d+(?:\.\d+)?)', message)
amount = float(amount_match.group(1)) if amount_match else 0
# Extracts: 500, 1200.50, etc.
```

#### **Step 2: Transaction Type Detection**
```python
if "debited" in message.lower():
    txn_type = "debit"    # Money going out
elif "credited" in message.lower():
    txn_type = "credit"   # Money coming in
else:
    txn_type = "unknown"
```

#### **Step 3: Party/Merchant Extraction**

**For Credit Transactions (Incoming Money):**
```python
# Try to extract UPI VPA (Virtual Payment Address)
vpa_match = re.search(r'vpa\s+([a-zA-Z0-9@._-]+)', msg)
# Example: "from UPI VPA user@bank"

# Fallback: Extract from "by <name>" pattern
by_match = re.search(r'by\s+([a-zA-Z0-9\s@._-]+)', msg)
```

**For Debit Transactions (Outgoing Money):**
```python
# Extract from "to <name>" pattern
to_match = re.search(r'to\s+([a-zA-Z\s]+)', message)
# Example: "Debit of Rs. 500 to Starbucks"
```

#### **Step 4: Date/Time Extraction**
```python
# Convert Unix timestamp (milliseconds) to readable format
timestamp = data.get("timestamp")  # Milliseconds
dt = datetime.fromtimestamp(int(timestamp) / 1000)

date = dt.strftime("%Y-%m-%d")       # 2026-03-29
time = dt.strftime("%H:%M:%S")       # 14:16:14
```

### **API Response Format:**
```json
{
  "amount": 500.00,
  "type": "debit",
  "party": "Starbucks",
  "date": "2026-03-29",
  "time": "14:16:14"
}
```

### **Example Parsed SMS:**

| SMS Message | Parsed Output |
|---|---|
| "Debit of Rs. 500 at Starbucks. Balance: ₹5000" | `{"amount": 500, "type": "debit", "party": "Starbucks", ...}` |
| "Credited Rs. 2000 by UPI VPA john@bank. Balance: ₹7000" | `{"amount": 2000, "type": "credit", "party": "john@bank", ...}` |
| "Debit of Rs. 1500 to Amazon. Balance: ₹3500" | `{"amount": 1500, "type": "debit", "party": "Amazon", ...}` |

---

## Frontend Data Reception & Parsing

### **Step 1: API Request from Frontend**

```dart
// In lib/screens/expense_tracker_home.dart
Future<Map<String, dynamic>?> _parseSMSWithBackend(String body, int timestamp) async {
  try {
    final response = await http.post(
      Uri.parse('http://192.168.2.108:8000/parse_sms'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'body': body,
        'timestamp': timestamp,
      }),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);  // Returns parsed JSON
    }
  } catch (e) {
    print('❌ Error calling backend: $e');
  }
  return null;
}
```

### **Step 2: Response Handling & Database Storage**

```dart
final parsed = await _parseSMSWithBackend(msg['body'], timestamp);

if (parsed != null) {
  // Create transaction object from parsed data
  final transaction = {
    'type': parsed['type'],        // 'debit' or 'credit'
    'amount': parsed['amount'],    // numerical value
    'party': parsed['party'],      // merchant/sender name
    'date': parsed['date'],        // YYYY-MM-DD
    'time': parsed['time'],        // HH:MM:SS
    'category': _categorizeTransaction(parsed['party']),  // auto-categorize
    'source': 'sms',               // mark as SMS-sourced
    'timestamp': timestamp,        // original SMS timestamp
    'sms_id': _generateSmsId(msg), // prevent duplicates
  };

  // Save to SQLite database
  await DatabaseService.insertTransaction(transaction);
}
```

### **Step 3: Duplicate Prevention**

```dart
// Check if SMS was already parsed
static Future<bool> isDuplicate(
  String smsId,
  int timestamp,
) async {
  final result = await _database.query(
    _tableName,
    where: 'sms_id = ? OR (timestamp = ? AND source = ?)',
    whereArgs: [smsId, timestamp, 'sms'],
  );
  return result.isNotEmpty;
}
```

---

## Data Display & Frontend Integration

### **Transaction Display Flow**

```
Database Query → Filter by Period → Format Data → Display in ListView
```

### **1. Fetching Transactions from Database**

```dart
// Get last 2 days of transactions (for home screen)
static Future<List<Map<String, dynamic>>> getTransactionsFromLastDays(int days) async {
  final cutoff = DateTime.now().subtract(Duration(days: days));
  final isoDate = cutoff.toIso8601String().split('T')[0];

  return await _database.query(
    _tableName,
    where: 'date >= ?',
    whereArgs: [isoDate],
    orderBy: 'timestamp DESC',  // Newest first
  );
}
```

### **2. Transaction Card Display**

```dart
// lib/screens/expense_tracker_home.dart
ListTile(
  title: Text(txn['party'] ?? 'Unknown'),
  subtitle: Text('${txn['date']} • ${txn['time']}'),
  trailing: Text(
    '${txn['type'] == 'debit' ? '- ' : '+ '}₹${txn['amount']}',
    style: TextStyle(
      color: txn['type'] == 'debit' ? Colors.red : Colors.green,
      fontWeight: FontWeight.bold,
    ),
  ),
  onTap: () => _showEditDialog(txn),  // Click to edit
)
```

### **3. Summary Cards (Today & This Week)**

```dart
// Calculate totals from database
final todayTransactions = await DatabaseService.getTotalSpentToday();
final weekTransactions = await DatabaseService.getTotalSpentThisWeek();

// Display in cards
Card(
  child: Text('Today: ₹${todayTransactions.toStringAsFixed(2)}'),
)
```

### **4. Edit/Update Dialog**

```dart
void _showEditDialog(Map<String, dynamic> transaction) {
  showDialog(
    context: context,
    builder: (_) => AddExpenseDialog(
      isEditing: true,
      initialTransaction: transaction,
      onSave: (amount, category, description, merchant, type) {
        // Update database
        DatabaseService.updateTransaction(
          transaction['id'],
          {
            'amount': amount,
            'category': category,
            'description': description,
            'party': merchant,
            'type': type,  // Can now change type
          },
        );
        // Refresh UI
        setState(() => _loadTransactions());
      },
    ),
  );
}
```

### **5. Manual Entry Process**

```dart
// User clicks "Add Expense" card
void _showAddExpenseDialog() {
  showDialog(
    context: context,
    builder: (_) => AddExpenseDialog(
      isEditing: false,
      onSave: (amount, category, description, merchant, type) {
        DatabaseService.insertTransaction({
          'type': type,          // User selects expense/income
          'amount': amount,
          'party': merchant,
          'category': category,
          'description': description,
          'date': DateTime.now().toIso8601String().split('T')[0],
          'time': TimeOfDay.now().format(context),
          'source': 'manual',    // Mark as manual entry
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        });
      },
    ),
  );
}
```

---

## Analytics System

### **1. Data Aggregation by Period**

```dart
// lib/services/database_service.dart
static Future<Map<String, double>> getSpendingByCategory({
  required String period,
}) async {
  late DateTime startDate;

  if (period == 'today') {
    final now = DateTime.now();
    startDate = DateTime(now.year, now.month, now.day);
  } else if (period == 'week') {
    startDate = DateTime.now().subtract(Duration(days: 7));
  } else if (period == 'month') {
    startDate = DateTime.now().subtract(Duration(days: 30));
  }

  // Query database for transactions in period
  final result = await _database.query(
    _tableName,
    where: 'date >= ? AND type = ?',
    whereArgs: [startDate.toIso8601String().split('T')[0], 'debit'],
  );

  // Group by category and sum amounts
  final spending = <String, double>{};
  for (var txn in result) {
    final category = txn['category'] ?? 'Other';
    spending[category] = (spending[category] ?? 0) + (txn['amount'] as double);
  }

  return spending;
}
```

### **2. Bar Chart Visualization**

```dart
// lib/screens/analytics_screen.dart
Widget _buildBarChart(List<MapEntry<String, double>> categories) {
  // Dynamically size chart based on number of categories
  final chartWidth = (categories.length * 80).clamp(300.0, double.infinity);

  return SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: SizedBox(
      width: chartWidth,
      height: 250,
      child: BarChart(
        BarChartData(
          barGroups: categories.asMap().entries.map((entry) {
            final category = entry.value.key;
            final amount = entry.value.value;
            
            return BarChartGroupData(
              x: entry.key,
              barRods: [
                BarChartRodData(
                  toY: amount,
                  color: colorPalette[entry.key % colorPalette.length],
                  width: 60,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    ),
  );
}

// 12-color palette for category distinction
final colorPalette = [
  Colors.red.shade400,
  Colors.blue.shade400,
  Colors.green.shade400,
  Colors.orange.shade400,
  Colors.purple.shade400,
  Colors.pink.shade400,
  Colors.teal.shade400,
  Colors.indigo.shade400,
  Colors.amber.shade600,
  Colors.cyan.shade400,
  Colors.lime.shade600,
  Colors.deepOrange.shade400,
];
```

### **3. Category Breakdown Table**

```dart
Widget _buildCategoryBreakdown(
  List<MapEntry<String, double>> categories,
  double totalSpent,
) {
  return Column(
    children: categories.map((entry) {
      final percentage = (entry.value / totalSpent * 100).toStringAsFixed(1);
      return ListTile(
        title: Text(entry.key),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('₹${entry.value.toStringAsFixed(2)}'),
            Text(
              '$percentage%',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      );
    }).toList(),
  );
}
```

### **4. Three-Period Dashboard View**

The analytics screen displays three independent sections:

| Period | Time Range | Use Case |
|--------|-----------|----------|
| **Today** | Current day (00:00 - 23:59) | Daily expense review |
| **This Week** | Last 7 days | Weekly spending patterns |
| **This Month** | Last 30 days | Monthly budget tracking |

Each section shows:
- Total amount spent
- Bar chart by category
- Percentage breakdown
- Empty state handling

---

## Project Structure

```
expense_tracker/
├── lib/
│   ├── main.dart                              # App entry point, theme config
│   ├── data/
│   │   └── TransactionFromMessage.dart        # SMS fetching & filtering
│   ├── models/
│   │   └── transaction.dart                   # Transaction data model
│   ├── screens/
│   │   ├── expense_tracker_home.dart          # Main home screen, SMS processing
│   │   └── analytics_screen.dart              # Analytics dashboard
│   ├── services/
│   │   ├── database_service.dart              # SQLite CRUD operations
│   │   └── sms_storage_service.dart           # Local storage utilities
│   └── widgets/
│       └── add_expense_dialog.dart            # Add/edit transaction dialog
├── backend/
│   ├── main.py                                # FastAPI /parse_sms endpoint
│   └── requirements.txt                       # Python dependencies
├── android/
│   ├── app/
│   │   ├── build.gradle                       # Gradle configuration
│   │   └── src/
│   │       └── main/
│   │           ├── AndroidManifest.xml        # SMS permission grant
│   │           └── kotlin/MainActivity.kt     # Native SMS channel
│   └── gradle/
├── ios/
│   ├── Runner/
│   │   ├── Info.plist                         # iOS configuration
│   │   └── Runner.xcodeproj                   # Xcode project
├── assets/
│   ├── icon1.png                              # App launcher icon
│   └── icon2_splash.png                       # Splash screen icon
├── pubspec.yaml                               # Flutter dependencies & config
├── pubspec.lock                               # Locked dependency versions
└── README.md                                  # This documentation
```

---

## Technology Stack

| Layer | Technology | Purpose |
|-------|-----------|---------|
| **Frontend** | Flutter 3.24.3 | Cross-platform mobile UI |
| **UI Components** | Material Design 3 | Modern UI design system |
| **Charts** | fl_chart ^0.69.0 | Analytics visualization |
| **Database** | SQLite (sqflite) | Local transaction storage |
| **HTTP** | http ^0.13.6 | REST API communication |
| **Fonts** | Google Fonts (Dosis) | Typography |
| **Permissions** | permission_handler | SMS read access |
| **Storage** | SharedPreferences | App metadata (installation time) |
| **Backend** | FastAPI (Python) | SMS parsing API |
| **Regex** | Python `re` module | Text pattern matching |
| **Native** | Android MethodChannel | SMS database access |
| **Icons** | flutter_launcher_icons | App icon generation |
| **Splash** | flutter_native_splash | Splash screen creation |

---

## Key Features & Workflow

### **Feature 1: Automatic SMS Transaction Capture**
1. User grants SMS permission on first app launch
2. App reads all SMS from device after installation
3. Frontend sends INDBNK bank SMS to backend
4. Backend parses amount, type, party, date/time
5. Frontend stores parsed data with category auto-classification
6. Duplicates prevented via SMS ID & timestamp tracking

### **Feature 2: Manual Transaction Entry**
1. User clicks "Add Expense" card
2. Dialog opens with type selector (Debit/Credit)
3. User fills details: amount, merchant, description, category
4. Data saved to SQLite with `source: 'manual'`
5. Marked as editable (SMS transactions have locked type)

### **Feature 3: Transaction Management**
1. Home screen shows last 2 days of transactions
2. Click transaction card to open edit dialog
3. Edit any field (including type for manual entries)
4. Database updated, UI auto-refreshes
5. Delete functionality available

### **Feature 4: Analytics Dashboard**
1. Three period tabs: Today, This Week, This Month
2. Each shows spending breakdown by category
3. Bar chart displays visual representation
4. Percentage distribution calculated
5. Empty state handling for periods with no transactions

---

## Important Notes

- **Installation Time Tracking**: App only processes SMS received after installation, preventing duplicate processing
- **Backend IP**: Update `192.168.2.108` in code when deploying to different network
- **Category Auto-Classification**: Currently basic; can be extended with ML/regex patterns
- **Permission Flow**: App gracefully handles all permission states (granted, denied, permanently denied)
- **Dark Mode Support**: Splash screen supports both light and dark themes
- **Performance**: Background SMS initialization prevents UI blocking

---

## Development Guidelines

### Adding New Analytics Period
1. Add new `if` case in `getSpendingByCategory()`
2. Create new calculation logic for date range
3. Add UI section in analytics screen

### Adding New SMS Bank Parser
1. Add new filter in `MessageScraper.filterINDBNKMessages()`
2. Add new sender name (e.g., 'HDFCBNK')
3. Backend regex patterns work for all bank formats

### Adding Custom Categories
1. Update `_categorizeTransaction()` in `expense_tracker_home.dart`
2. Add merchant name to category mapping
3. May require ML for intelligent auto-categorization

---

## Troubleshooting

| Issue | Solution |
|-------|----------|
| Backend not reachable | Check IP address, ensure backend running on correct port |
| SMS not appearing | Grant SMS permission, ensure INDBNK messages exist on device |
| Categories not showing in analytics | Check database has transactions with categories |
| Icons not updating | Run `dart run flutter_launcher_icons` and `flutter run` again |
| Slow splash screen | Already optimized - background initialization in place |

---

**Last Updated**: March 30, 2026
**Version**: 1.0.0
