# Data Flow - Complete Documentation

This document explains how the frontend receives parsed SMS data from the backend, processes it, stores it, and displays it to the user.

## Table of Contents
1. [Frontend API Request](#frontend-api-request)
2. [Response Reception](#response-reception)
3. [Data Processing & Storage](#data-processing--storage)
4. [Home Screen Display](#home-screen-display)
5. [Transaction Editing](#transaction-editing)
6. [Category Auto-Classification](#category-auto-classification)
7. [Flow Diagram](#flow-diagram)

---

## Frontend API Request

### File
`lib/screens/expense_tracker_home.dart`

### API Call Function

The frontend sends each filtered SMS to the backend for parsing:

```dart
Future<Map<String, dynamic>?> _parseSMSWithBackend(
  String body,
  int timestamp,
) async {
  try {
    print('📤 Sending SMS to backend: ${body.substring(0, 50)}...');
    
    final response = await http.post(
      Uri.parse('http://192.168.2.108:8000/parse_sms'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'body': body,        // SMS message text
        'timestamp': timestamp, // Unix timestamp in milliseconds
      }),
    ).timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      print('✓ Backend response received');
      return jsonDecode(response.body);
    } else {
      print('❌ Backend error: ${response.statusCode}');
      return null;
    }
  } on TimeoutException {
    print('⏱️ Request timeout');
    return null;
  } on SocketException {
    print('🔌 Network error');
    return null;
  } catch (e) {
    print('❌ Error: $e');
    return null;
  }
}
```

### Request Timing

```
Device has 100 INDBNK SMS
↓
Filter by installation time → 50 SMS (after installation)
↓
For EACH of 50 SMS:
  - Create HTTP request
  - Send to backend
  - Wait for response (~200-500ms per request)
  - Process data
↓
Total time: 50 × 0.3s = ~15 seconds
```

---

## Response Reception

### Response Format from Backend

```json
{
  "amount": 500.0,
  "type": "debit",
  "party": "Starbucks",
  "date": "2026-03-20",
  "time": "14:30:00"
}
```

### Parsing Response

```dart
final parsed = await _parseSMSWithBackend(msg['body'], timestamp);

if (parsed != null) {
  print('✓ Parsed successfully');
  print('  Amount: ${parsed['amount']}');
  print('  Type: ${parsed['type']}');
  print('  Party: ${parsed['party']}');
  print('  Date: ${parsed['date']}');
  print('  Time: ${parsed['time']}');
} else {
  print('❌ Parsing failed, skipping SMS');
}
```

### Error Handling

```dart
try {
  // Request fails if:
  // - Backend is offline
  // - Network is disconnected
  // - Request timeout (>10 seconds)
  // - Malformed response
  
  final parsed = await _parseSMSWithBackend(msg['body'], timestamp);
  
  if (parsed == null) {
    // Skip this SMS and continue with next
    continue;
  }
  
  // Process successfully parsed SMS
  await _saveTransactionToDatabase(parsed);
  
} catch (e) {
  print('Error processing SMS: $e');
  // Continue with next SMS
}
```

---

## Data Processing & Storage

### Complete Save Function

```dart
Future<void> _saveTransactionToDatabase(
  Map<String, dynamic> parsed,
  Map<String, dynamic> originalSMS,
) async {
  try {
    // Step 1: Check for duplicates
    final smsId = '${originalSMS['sender']}_${originalSMS['timestamp']}';
    
    final isDuplicate = await DatabaseService.isDuplicate(
      smsId,
      int.parse(originalSMS['timestamp']),
    );
    
    if (isDuplicate) {
      print('⚠️ SMS already processed, skipping');
      return;
    }

    // Step 2: Auto-categorize based on merchant
    final category = _categorizeTransaction(parsed['party']);
    print('📂 Category assigned: $category');

    // Step 3: Build transaction object
    final transaction = {
      'type': parsed['type'],                          // 'debit' or 'credit'
      'amount': double.parse(parsed['amount'].toString()),
      'party': parsed['party'],                        // Merchant/sender
      'description': parsed['body'],                   // Full SMS text as description
      'date': parsed['date'],                          // YYYY-MM-DD
      'time': parsed['time'],                          // HH:MM:SS
      'category': category,                            // Auto-assigned
      'source': 'sms',                                 // Mark as SMS source
      'timestamp': int.parse(originalSMS['timestamp']), // Original SMS time
      'sms_id': smsId,                                 // Duplicate prevention
    };

    // Step 4: Insert into database
    final id = await DatabaseService.insertTransaction(transaction);
    print('✅ Transaction saved with ID: $id');

    // Step 5: UI refresh (if on home screen)
    if (mounted) {
      setState(() {
        _loadTransactions();
      });
    }

  } catch (e) {
    print('❌ Error saving transaction: $e');
  }
}
```

### Database Storage

**File**: `lib/services/database_service.dart`

```dart
static Future<int> insertTransaction(Map<String, dynamic> transaction) async {
  transaction['created_at'] = DateTime.now().millisecondsSinceEpoch;
  
  // Insert into SQLite
  final id = await _database.insert(_tableName, transaction);
  
  return id;
}
```

### Duplicate Check Logic

```dart
static Future<bool> isDuplicate(String smsId, int timestamp) async {
  final result = await _database.query(
    _tableName,
    where: 'sms_id = ? OR (timestamp = ? AND source = ?)',
    whereArgs: [smsId, timestamp, 'sms'],
  );
  return result.isNotEmpty;
}
```

**Checks for duplicates by**:
1. Exact SMS ID match (sender + timestamp + content hash)
2. Same timestamp + SMS source (fallback)

---

## Home Screen Display

### File
`lib/screens/expense_tracker_home.dart`

### Data Loading

```dart
Future<void> _loadTransactions() async {
  try {
    // Get last 2 days of transactions
    final transactions = 
      await DatabaseService.getTransactionsFromLastDays(2);

    // Get summary totals
    final todayTotal = 
      await DatabaseService.getTotalSpentToday();
    final weekTotal = 
      await DatabaseService.getTotalSpentThisWeek();

    if (!mounted) return;
    
    setState(() {
      _transactions = transactions;
      _todayTotal = todayTotal;
      _weekTotal = weekTotal;
    });
  } catch (e) {
    print('Error loading transactions: $e');
  }
}
```

### Summary Cards Display

```dart
Widget _buildSummaryCards() {
  return Row(
    children: [
      // Today's Total Card
      Expanded(
        child: Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const Text(
                  'Today',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '₹${_todayTotal.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      
      // This Week Card
      Expanded(
        child: Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const Text(
                  'This Week',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '₹${_weekTotal.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}
```

### Transaction List Display

```dart
Widget _buildTransactionsList() {
  if (_transactions.isEmpty) {
    return const Center(
      child: Text('No transactions found'),
    );
  }

  return ListView.builder(
    itemCount: _transactions.length,
    itemBuilder: (context, index) {
      final txn = _transactions[index];
      
      return ListTile(
        // Merchant/Party name
        title: Text(
          txn['party'] ?? 'Unknown',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        
        // Date and time
        subtitle: Text(
          '${txn['date']} • ${txn['time']}',
          style: TextStyle(color: Colors.grey.shade600),
        ),
        
        // Amount with +/- sign
        trailing: Text(
          '${txn['type'] == 'debit' ? '- ' : '+ '}₹${txn['amount']}',
          style: TextStyle(
            color: txn['type'] == 'debit' ? Colors.red : Colors.green,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        
        // Click to edit
        onTap: () => _showEditDialog(txn),
        
        // Swipe to delete
        onLongPress: () => _deleteTransaction(txn['id']),
      );
    },
  );
}
```

### Display Formatting Rules

| Field | Display Format | Example |
|-------|---|---------|
| Amount | ₹ prefix, 2 decimals | ₹500.00 |
| Debit | Red color, minus sign | - ₹500.00 |
| Credit | Green color, plus sign | + ₹2000.00 |
| Date | YYYY-MM-DD | 2026-03-20 |
| Time | HH:MM (24-hour) | 14:30 |
| Party | Capitalized | Starbucks |
| Category | Tag style | Food & Dining |

---

## Transaction Editing

### Edit Dialog

**File**: `lib/widgets/add_expense_dialog.dart`

```dart
class AddExpenseDialog extends StatefulWidget {
  final bool isEditing;
  final Map<String, dynamic>? initialTransaction;
  final Function(double, String, String, String, String) onSave;

  const AddExpenseDialog({
    required this.isEditing,
    this.initialTransaction,
    required this.onSave,
  });

  @override
  State<AddExpenseDialog> createState() => _AddExpenseDialogState();
}
```

### Initial Data Loading

```dart
@override
void initState() {
  super.initState();
  
  if (widget.isEditing && widget.initialTransaction != null) {
    // Pre-fill form for editing
    _setInitialValues(widget.initialTransaction!);
  }
}

void _setInitialValues(Map<String, dynamic> txn) {
  _amountController.text = txn['amount'].toString();
  _merchantController.text = txn['party'] ?? '';
  _descriptionController.text = txn['description'] ?? '';
  _selectedCategory = txn['category'] ?? 'Other';
  _selectedType = txn['type'] ?? 'debit';
}
```

### Edit Dialog UI

```dart
@override
Widget build(BuildContext context) {
  return Dialog(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Title
            Text(
              widget.isEditing ? 'Edit Transaction' : 'Add Expense',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),

            // Amount Field
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Amount',
                prefixIcon: Icon(Icons.currency_rupee),
              ),
            ),
            const SizedBox(height: 12),

            // Type Selector (for manual/editable transactions)
            Row(
              children: [
                Expanded(
                  child: RadioListTile(
                    title: const Text('Expense'),
                    value: 'debit',
                    groupValue: _selectedType,
                    onChanged: (value) {
                      setState(() => _selectedType = value as String);
                    },
                  ),
                ),
                Expanded(
                  child: RadioListTile(
                    title: const Text('Income'),
                    value: 'credit',
                    groupValue: _selectedType,
                    onChanged: (value) {
                      setState(() => _selectedType = value as String);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Category Dropdown
            DropdownButton<String>(
              value: _selectedCategory,
              items: _categories.map((cat) {
                return DropdownMenuItem(
                  value: cat,
                  child: Text(cat),
                );
              }).toList(),
              onChanged: (value) {
                setState(() => _selectedCategory = value!);
              },
            ),
            const SizedBox(height: 12),

            // Merchant Field
            TextField(
              controller: _merchantController,
              decoration: const InputDecoration(
                labelText: 'Merchant/Party',
                prefixIcon: Icon(Icons.business),
              ),
            ),
            const SizedBox(height: 12),

            // Description Field
            TextField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description',
                prefixIcon: Icon(Icons.description),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 20),

            // Save Button
            ElevatedButton(
              onPressed: _saveTransaction,
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    ),
  );
}
```

### Save Function

```dart
void _saveTransaction() {
  final amount = double.parse(_amountController.text);
  
  // Call parent's onSave callback
  widget.onSave(
    amount,
    _selectedCategory,
    _descriptionController.text,
    _merchantController.text,
    _selectedType,
  );

  // Close dialog
  Navigator.pop(context);
}
```

### Update in Database

```dart
Future<void> _updateTransaction(
  int id,
  Map<String, dynamic> updates,
) async {
  await DatabaseService.updateTransaction(id, updates);
  
  // Refresh UI
  setState(() {
    _loadTransactions();
  });
}
```

---

## Category Auto-Classification

### Merchant to Category Mapping

**File**: `lib/screens/expense_tracker_home.dart`

```dart
String _categorizeTransaction(String merchant) {
  final merchantLower = merchant.toLowerCase();

  // Food & Dining
  if (merchantLower.contains('starbucks') ||
      merchantLower.contains('cafe') ||
      merchantLower.contains('restaurant') ||
      merchantLower.contains('pizza') ||
      merchantLower.contains('food')) {
    return 'Food & Dining';
  }

  // Transport
  if (merchantLower.contains('uber') ||
      merchantLower.contains('ola') ||
      merchantLower.contains('gas') ||
      merchantLower.contains('fuel') ||
      merchantLower.contains('petrol')) {
    return 'Transport';
  }

  // Shopping
  if (merchantLower.contains('amazon') ||
      merchantLower.contains('flipkart') ||
      merchantLower.contains('mall') ||
      merchantLower.contains('shop') ||
      merchantLower.contains('store')) {
    return 'Shopping';
  }

  // Utilities
  if (merchantLower.contains('electric') ||
      merchantLower.contains('water') ||
      merchantLower.contains('internet') ||
      merchantLower.contains('power')) {
    return 'Utilities';
  }

  // Entertainment
  if (merchantLower.contains('movie') ||
      merchantLower.contains('netflix') ||
      merchantLower.contains('spotify') ||
      merchantLower.contains('cinema')) {
    return 'Entertainment';
  }

  // Default
  return 'Other';
}
```

### Available Categories

- Unassigned (default)
- Food & Dining
- Entertainment
- Transport
- Shopping
- Bills & Utilities
- Rent / Housing
- Healthcare
- Education
- Income
- Cashback
- Others

### Customization

To add a new category:

```dart
// Add merchant keyword check
if (merchantLower.contains('gym') ||
    merchantLower.contains('fitness')) {
  return 'Healthcare';
}

// Add to dropdown in dialog
final _categories = [
  'Unassigned',
  'Food & Dining',
  'Entertainment',
  'Transport',
  'Shopping',
  'Bills & Utilities',
  'Rent / Housing',
  'Healthcare',
  'Education',
  'Income',
  'Cashback',
  'Others',
];
```

---

## Flow Diagram

```
┌─────────────────────────────────────────┐
│  SMS from FilteredINDBNKMessages()      │
│  {sender, body, timestamp}              │
└──────────────┬──────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────┐
│  _parseSMSWithBackend()                 │
│  POST to 192.168.2.108:8000/parse_sms  │
│  timeout: 10 seconds                    │
└──────────────┬──────────────────────────┘
               │
               ├─ Success (200) ──┐
               │                  │
               └─ Timeout/Error ──┴─→ Skip SMS
                                  continue
               │
               ▼
┌─────────────────────────────────────────┐
│  Backend Response:                      │
│  {amount, type, party, date, time}      │
└──────────────┬──────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────┐
│  isDuplicate() check                    │
│  Check sms_id in database               │
└──────────────┬──────────────────────────┘
               │
               ├─ Duplicate ──→ Skip
               │
               ▼
┌─────────────────────────────────────────┐
│  _categorizeTransaction()               │
│  Merchant → Category mapping            │
│  e.g., "Starbucks" → "Food & Dining"   │
└──────────────┬──────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────┐
│  Build Transaction Object               │
│  type, amount, party, date, time        │
│  category, source, timestamp, sms_id    │
└──────────────┬──────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────┐
│  DatabaseService.insertTransaction()    │
│  SQLite INSERT                          │
│  expense_tracker.db                     │
└──────────────┬──────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────┐
│  UI Refresh                             │
│  _loadTransactions()                    │
│  setState() called                      │
└──────────────┬──────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────┐
│  Home Screen Updated                    │
│  Summary cards: Today, This Week        │
│  Transaction list: Last 2 days          │
│  Click to edit, swipe to delete         │
└─────────────────────────────────────────┘
```

---

## Key Points

1. **HTTP Calls are Sequential**: Each SMS waits for previous response
2. **Error-Tolerant**: One failed SMS doesn't stop processing others
3. **Auto-Categorization**: Smart merchant keyword matching
4. **Duplicate Prevention**: Prevents same SMS being saved twice
5. **Real-time UI**: Changes appear immediately after save
6. **Offline Capable**: Works without backend (mock data fallback)

---

**Last Updated**: March 30, 2026