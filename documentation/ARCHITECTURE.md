# Architecture - System Design Overview

High-level architecture of the Expense Tracker application explaining components, layers, and how they interact.

## Table of Contents
1. [System Overview](#system-overview)
2. [Architecture Diagram](#architecture-diagram)
3. [Component Breakdown](#component-breakdown)
4. [Data Layer](#data-layer)
5. [Business Logic Layer](#business-logic-layer)
6. [Presentation Layer](#presentation-layer)
7. [Communication Layer](#communication-layer)
8. [Design Patterns](#design-patterns)
9. [Technology Stack](#technology-stack)

---

## System Overview

The Expense Tracker follows a **Three-Tier Client-Server Architecture** with clear separation of concerns:

```
┌──────────────────┐              ┌──────────────────┐
│  Frontend        │ ◄────────────► │  Backend         │
│  (Flutter)       │   HTTP REST    │  (Python/Flask)  │
│                  │     JSON       │                  │
└──────────────────┘              └──────────────────┘
        │                                 │
        │                                 │
        ▼                          ┌──────▼──────┐
┌──────────────────┐               │  SMS Parser  │
│  Local Database  │               │  (Regex)     │
│  (SQLite)        │               └──────────────┘
│  expense.db      │
└──────────────────┘
```

### Key Principles

1. **Separation of Concerns**
   - Frontend handles UI and UX
   - Backend handles data parsing and business logic
   - Database handles persistence

2. **Loose Coupling**
   - Frontend communicates via REST API (HTTP)
   - Backend doesn't know about UI
   - Either can be updated independently

3. **Single Responsibility**
   - Each class/function has one purpose
   - Easy to test and maintain

---

## Architecture Diagram

### Data Flow

```
SMS Inbox
  │
  ├─ INDBNK Messages
  │  (filtered by sender)
  │
  ▼
[App Installation Time Check]
  │
  ├─ SMS after app installation
  │  (50 of 100 messages)
  │
  ▼
[For Each SMS]
  │
  ├─ Extract: body, timestamp
  │
  ▼
[HTTP POST to Backend]
  │
  ├─ 192.168.2.108:8000/parse_sms
  │
  ▼
[Flask Backend]
  │
  ├─ Regex parsing
  ├─ Extract: amount, type, party, date, time
  │
  ▼
[JSON Response to Frontend]
  │
  ├─ Success (200) → Process
  ├─ Failure (400) → Skip
  ├─ Error (500) → Retry
  ├─ Timeout → Skip & log
  │
  ▼
[Frontend Processing]
  │
  ├─ Duplicate check
  ├─ Auto-categorize
  ├─ Build transaction object
  │
  ▼
[SQLite Database]
  │
  ├─ INSERT into transactions table
  │
  ▼
[UI Update]
  │
  ├─ Refresh home screen
  ├─ Update summary numbers
  ├─ Display transaction list
  │
  ▼
[User Views Updated Data]
```

---

## Component Breakdown

### 1. Frontend (Flutter)

**Location**: `lib/`

**Purpose**: User interface and client-side logic

**Key Components**:

```
lib/
├── main.dart
│   └─ App entry point
│   └─ Theme, routing setup
│
├── screens/
│   └─ expense_tracker_home.dart
│      └─ Main screen
│      └─ SMS processing logic
│      └─ API calls to backend
│      └─ UI state management
│
├── models/
│   └─ transaction.dart
│      └─ Data model for transaction object
│      └─ Serialization logic
│
├── widgets/
│   └─ add_expense_dialog.dart
│      └─ Manual transaction entry
│      └─ Edit existing transactions
│      └─ Category picker
│
├── services/
│   ├─ database_service.dart
│   │  └─ SQLite operations
│   │  └─ CRUD for transactions
│   │  └─ Query builders
│   │
│   └─ sms_storage_service.dart
│      └─ SMS reading permissions
│      └─ SMS filtering
│      └─ SMS-to-backend integration
│
└── utils/ (optional, for future expansion)
   ├─ date_utils.dart
   │  └─ Date parsing and formatting
   │
   └─ validators.dart
      └─ Input validation
```

### 2. Backend (Flask)

**Location**: `backend/`

**Purpose**: Parse SMS and extract financial data

**Key Files**:

```
backend/
├── main.py
│   ├─ Flask app initialization
│   ├─ CORS configuration
│   ├─ /parse_sms endpoint
│   ├─ Regex patterns for parsing
│   └─ Error handling
│
└── requirements.txt
    ├─ Flask==2.x.x
    ├─ Flask-CORS==4.x.x
    └─ Other dependencies
```

### 3. Database (SQLite)

**Location**: Device storage (managed by `path_provider`)

**File**: `expense_tracker.db`

**Purpose**: Local persistence of transactions

**Schema**:

```sql
CREATE TABLE transactions (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    type TEXT NOT NULL,              -- 'debit' or 'credit'
    amount REAL NOT NULL,            -- 500.0
    party TEXT NOT NULL,             -- Merchant/counterparty
    description TEXT,                -- Full context
    date TEXT NOT NULL,              -- YYYY-MM-DD
    time TEXT NOT NULL,              -- HH:MM:SS
    category TEXT,                   -- 'Food & Dining', 'Entertainment', 'Transport', etc.
    source TEXT NOT NULL,            -- 'sms' or 'manual'
    timestamp INTEGER NOT NULL,      -- Unix ms timestamp
    sms_id TEXT,                     -- For duplicate detection
    created_at INTEGER,              -- When saved locally
    updated_at INTEGER               -- Last edit time
);

CREATE INDEX idx_timestamp ON transactions(timestamp);
CREATE INDEX idx_sms_id ON transactions(sms_id);
CREATE INDEX idx_source ON transactions(source);
```

---

## Data Layer

### Database Service

**File**: `lib/services/database_service.dart`

**Responsibilities**:
- Initialize SQLite database
- Execute CRUD operations
- Manage transactions
- Generate reports (sum by category, daily, weekly)

**Key Methods**:

```dart
// Initialization
static Future<Database> initializeDatabase();

// Create
static Future<int> insertTransaction(Map<String, dynamic>);

// Read
static Future<List<Map>> getTransactionsFromLastDays(int days);
static Future<List<Map>> getTransactionsByCategory(String category);
static Future<double> getTotalSpentToday();
static Future<double> getTotalSpentThisWeek();

// Update
static Future<int> updateTransaction(int id, Map<String, dynamic>);

// Delete
static Future<int> deleteTransaction(int id);

// Utilities
static Future<bool> isDuplicate(String smsId, int timestamp);
static Future<void> clearDatabase();
```

### SMS Service

**File**: `lib/services/sms_storage_service.dart`

**Responsibilities**:
- Request READ_SMS permission
- Filter SMS by sender (INDBNK)
- Filter by installation time
- Extract timestamp

**Key Methods**:

```dart
static Future<bool> requestSMSPermission();
static Future<List<Map<String, dynamic>>> getFilteredSMS();
static DateTime getAppInstallationTime();
static int getCurrentTimestamp();
```

---

## Business Logic Layer

### SMS Parsing (Backend)

**File**: `backend/main.py`

**Regex Patterns**:

```python
# Amount extraction
amount_pattern = r'Rs\.?\s*([\d,]+\.?\d*)'

# Transaction type (debit/credit)
type_pattern = r'(Debit|Credit)'

# Merchant/Party
party_pattern = r'@\s*([A-Za-z\s]+?)\s+on'

# Date extraction
date_pattern = r'(\d{1,2})-([A-Za-z]{3})-(\d{2,4})'

# Time extraction
time_pattern = r'(\d{1,2}):(\d{2})(?::(\d{2}))?'
```

**Parsing Flow**:

```python
def parse_sms(body: str, timestamp: int) -> dict:
    try:
        # 1. Extract amount
        amount = extract_amount(body)
        if not amount:
            return {"error": "No amount found"}
        
        # 2. Determine type
        type_ = 'debit' if 'Debit' in body else 'credit'
        
        # 3. Extract party
        party = extract_party(body)
        
        # 4. Extract date
        date = extract_date(body)
        
        # 5. Extract time
        time = extract_time(body)
        
        # 6. Return structured data
        return {
            "amount": amount,
            "type": type_,
            "party": party,
            "date": date,
            "time": time
        }
    except Exception as e:
        return {"error": str(e)}
```

### Transaction Processing (Frontend)

**File**: `lib/screens/expense_tracker_home.dart`

**Processing Flow**:

```dart
Future<void> _processAllSMS() async {
  // 1. Get SMS
  final messages = await _getSMSData();
  
  // 2. For each SMS
  for (var msg in messages) {
    try {
      // 3. Send to backend
      final parsed = await _parseSMSWithBackend(msg['body'], msg['timestamp']);
      if (parsed == null) continue;
      
      // 4. Check for duplicates
      if (await isDuplicate(msg['sms_id'])) continue;
      
      // 5. Auto-categorize
      final category = _categorizeTransaction(parsed['party']);
      
      // 6. Save to database
      await _saveTransactionToDatabase({
        ...parsed,
        'category': category,
        'source': 'sms',
        'sms_id': msg['sms_id'],
      });
      
    } catch (e) {
      // 7. Log error, continue
      print('Error: $e');
    }
  }
  
  // 8. Refresh UI
  _refreshUI();
}
```

---

## Presentation Layer

### Home Screen

**File**: `lib/screens/expense_tracker_home.dart`

**Responsibilities**:
- Display summary (today's spending, week's spending)
- Show transaction list
- Handle user interactions
- Trigger SMS processing

**Widget Tree**:

```
Scaffold
├── AppBar("Expense Tracker")
├── FloatingActionButton (Add expense)
└── Body
    ├── RefreshIndicator
    │   └── Column
    │       ├── _buildSummaryCards()
    │       │   ├── Card (Today's total)
    │       │   └── Card (Week's total)
    │       │
    │       ├── Text ("Recent Transactions")
    │       │
    │       └── _buildTransactionsList()
    │           └── ListView
    │               └── ListTile (per transaction)
    │                   ├── Title: Merchant
    │                   ├── Subtitle: Date/Time
    │                   ├── Trailing: Amount ±
    │                   └── GestureDetector (edit/delete)
    │
    └── BottomNavigationBar (Future expansion)
```

### Add/Edit Dialog

**File**: `lib/widgets/add_expense_dialog.dart`

**Features**:
- Amount input (numeric)
- Type selector (debit/credit)
- Category picker (dropdown)
- Merchant input
- Description input
- Save button

---

## Communication Layer

### HTTP REST API

**Protocol**: HTTP (not HTTPS for local development)

**Format**: JSON

**Endpoints**:

```
POST /parse_sms
├─ Request:  {body: string, timestamp: int}
├─ Response: {amount: float, type: string, party: string, date: string, time: string}
└─ Error:    {error: string, message: string}
```

### Error Handling Strategy

```
Response Code        Meaning           Frontend Action
──────────────────────────────────────────────────────
200 OK               Success           Use data
400 Bad Request      Parse failed      Skip SMS, log
500 Server Error     Backend crash     Retry once
503 Unavailable      Backend offline   Skip, continue
Timeout (10s)        Network slow      Skip, continue
SocketException      No network        Skip, continue
```

---

## Design Patterns

### 1. Model-View-Controller (MVC)

- **Model**: `transaction.dart` - Data representation
- **View**: `expense_tracker_home.dart` - UI widgets
- **Controller**: Screen state management - Business logic

### 2. Repository Pattern

```dart
// DatabaseService acts as repository
class DatabaseService {
  // Single point of data access
  static Future<List<Map>> getTransactions();
  static Future<int> insertTransaction();
}
```

### 3. Singleton Pattern

```dart
// DatabaseService is singleton
class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  
  factory DatabaseService() {
    return _instance;
  }
  
  DatabaseService._internal();
}
```

### 4. Factory Pattern

```dart
// Transaction model factory (for future JSON serialization)
class Transaction {
  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      amount: json['amount'],
      type: json['type'],
      // ...
    );
  }
}
```

### 5. Service Locator Pattern (Optional Future Enhancement)

```dart
// For dependency injection
GetIt getIt = GetIt.instance;

void setupServiceLocator() {
  getIt.registerSingleton<DatabaseService>(DatabaseService());
  getIt.registerSingleton<SMSService>(SMSService());
}

// Usage: getIt<DatabaseService>().getTransactions();
```

---

## Technology Stack

### Frontend
| Technology | Version | Purpose |
|-----------|---------|---------|
| Flutter | 3.10+ | UI framework |
| Dart | 2.19+ | Language |
| sqflite | 2.x | Local database |
| path_provider | 2.x | File storage |
| permission_handler | 11.x | SMS permissions |
| http | 1.1+ | Network requests |
| intl | 0.x | Date/time formatting |

### Backend
| Technology | Version | Purpose |
|-----------|---------|---------|
| Python | 3.8+ | Language |
| Flask | 2.x | Web framework |
| Flask-CORS | 4.x | Cross-origin requests |
| Regex | Built-in | SMS parsing |

### Infrastructure
| Component | Why |
|-----------|-----|
| SQLite | Lightweight, no server needed |
| HTTP REST | Simple, stateless, easy to scale |
| JSON | Universal format, lightweight |

---

## Future Architecture Improvements

### 1. Add Caching Layer

```
Frontend
   ↓ (with cache)
Memory Cache (fast)
   ↓ (miss)
SQLite (medium)
   ↓ (miss)
Backend API (slow)
```

### 2. Add Message Queue

```
Frontend → Message Queue → Backend
(decouples processing, allows batching)
```

### 3. Add Analytics Service

```
Frontend → Analytics Service → Data Warehouse
(track user behavior, analyze spending patterns)
```

### 4. Add Authentication

```
Frontend → Auth Service → Database
(user accounts, data isolation, cloud sync)
```

### 5. Add Notifications

```
Backend → Notification Service → Firebase
(push alerts for large transactions)
```

---

## Performance Considerations

### Frontend Optimization

- **Lazy Loading**: Load transactions as user scrolls
- **Indexing**: Database indexes on timestamp, sms_id
- **Caching**: Keep summary data in memory
- **Widget Const**: Use const for static widgets

### Backend Optimization

- **Regex Compilation**: Compile patterns once
- **Caching**: Store parsed results
- **Connection Pooling**: Reuse database connections
- **Async Processing**: Queue SMS parsing in background

### Database Optimization

```sql
-- Add indexes for common queries
CREATE INDEX idx_timestamp ON transactions(timestamp);
CREATE INDEX idx_source_type ON transactions(source, type);
CREATE INDEX idx_date ON transactions(date);

-- Query optimization
SELECT * FROM transactions WHERE timestamp >= ?
ORDER BY timestamp DESC
LIMIT 50;  -- Pagination
```

---

## Security Considerations

### Frontend

- **SMS Permissions**: Request only what's needed
- **Data Validation**: Validate all inputs
- **Error Messages**: Don't expose sensitive data

### Backend

- **Input Sanitization**: Clean regex patterns
- **Rate Limiting**: Limit requests per IP
- **CORS**: Restrict to trusted origins
- **Error Handling**: Generic error messages

### Database

- **SQL Injection**: Use parameterized queries ✓ (already done)
- **Data Encryption**: Consider SQLCipher for future
- **Backup**: Regular backups of data

---

**Last Updated**: March 30, 2026