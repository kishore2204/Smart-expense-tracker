# Testing Guide - Unit & Integration Tests

Comprehensive guide to testing the Expense Tracker application at different levels.

## Table of Contents
1. [Testing Overview](#testing-overview)
2. [Unit Testing (Dart)](#unit-testing-dart)
3. [Integration Testing](#integration-testing)
4. [Backend Testing (Python)](#backend-testing-python)
5. [Manual Testing Checklist](#manual-testing-checklist)
6. [Test Data](#test-data)
7. [Performance Testing](#performance-testing)

---

## Testing Overview

### Test Pyramid

```
        ▲
       /|\
      / | \
     /  |  \ 5-10% End-to-End Tests (manual)
    /   |   \
   ┌────┼────┐
   │    │    │ 20-30% Integration Tests
   │ 60-70%  │ (API, Database)
   │  Unit   │
   │ Tests   │ 60-70% Unit Tests
   │         │ (functions, classes)
   └─────────┘
```

### Testing Strategy

- **Unit Tests**: Test individual functions in isolation
- **Integration Tests**: Test multiple components together
- **End-to-End Tests**: Test entire user workflows
- **Manual Tests**: Human verification of critical flows

---

## Unit Testing (Dart)

### Setup

```bash
# Unit tests already included
flutter test
```

### Test File Location

`test/widget_test.dart`

### Example Unit Tests

#### 1. Test Date Parsing

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:expense_tracker/screens/expense_tracker_home.dart';

void main() {
  group('Date Parsing Tests', () {
    
    test('Parse valid date format', () {
      // Arrange
      String dateToParse = '20-Mar-26';
      
      // Act
      DateTime parsed = _parseDate(dateToParse);
      
      // Assert
      expect(parsed.day, equals(20));
      expect(parsed.month, equals(3));
      expect(parsed.year, equals(2026));
    });

    test('Parse date from SMS body', () {
      String smsBody = 'INDBNK: Debit Rs. 500 @ SHOP on 20-Mar-26 14:30';
      
      final date = _extractDate(smsBody);
      
      expect(date, equals('2026-03-20'));
    });

    test('Handle invalid date format', () {
      String invalidDate = '32-Mar-26';  // Invalid day
      
      expect(
        () => _parseDate(invalidDate),
        throwsFormatException,
      );
    });
  });
}
```

#### 2. Test Amount Extraction

```dart
group('Amount Extraction Tests', () {
  
  test('Extract amount 500.00', () {
    String smsBody = 'INDBNK: Debit Rs. 500.00 @ SHOP';
    
    double amount = _extractAmount(smsBody);
    
    expect(amount, equals(500.00));
  });

  test('Extract amount with comma separator', () {
    String smsBody = 'INDBNK: Credit Rs. 1,00,000.00 to Account';
    
    double amount = _extractAmount(smsBody);
    
    expect(amount, equals(100000.00));
  });

  test('Handle missing amount', () {
    String smsBody = 'Random SMS with no financial data';
    
    double? amount = _extractAmount(smsBody);
    
    expect(amount, isNull);
  });

  test('Extract amount with decimal places', () {
    String smsBody = 'INDBNK: Debit Rs. 123.45';
    
    double amount = _extractAmount(smsBody);
    
    expect(amount, equals(123.45));
  });
});
```

#### 3. Test Category Classification

```dart
group('Category Classification Tests', () {
  
  test('Classify Starbucks as Food & Dining', () {
    String merchant = 'Starbucks';
    
    String category = _categorizeTransaction(merchant);
    
    expect(category, equals('Food & Dining'));
  });

  test('Classify Uber as Transport', () {
    String merchant = 'Uber';
    
    String category = _categorizeTransaction(merchant);
    
    expect(category, equals('Transport'));
  });

  test('Classify Amazon as Shopping', () {
    String merchant = 'Amazon';
    
    String category = _categorizeTransaction(merchant);
    
    expect(category, equals('Shopping'));
  });

  test('Classify Netflix as Entertainment', () {
    String merchant = 'Netflix';
    
    String category = _categorizeTransaction(merchant);
    
    expect(category, equals('Entertainment'));
  });

  test('Classify Electricity as Bills & Utilities', () {
    String merchant = 'Electricity';
    
    String category = _categorizeTransaction(merchant);
    
    expect(category, equals('Bills & Utilities'));
  });

  test('Classify unknown as Others', () {
    String merchant = 'UnknownMerchant123';
    
    String category = _categorizeTransaction(merchant);
    
    expect(category, equals('Others'));
  });

  test('Case-insensitive classification', () {
    String merchant = 'AMAZON';
    
    String category = _categorizeTransaction(merchant);
    
    expect(category, equals('Shopping'));
  });
});
```

#### 4. Test Duplicate Detection

```dart
group('Duplicate Detection Tests', () {
  
  test('Detect duplicate SMS ID', () async {
    String smsId = 'INDBNK_1711000000000';
    int timestamp = 1711000000000;
    
    // First insert
    await DatabaseService.insertTransaction({
      'sms_id': smsId,
      'amount': 500,
      'party': 'Test',
      'type': 'debit',
    });
    
    // Check duplicate
    bool isDuplicate = await DatabaseService.isDuplicate(smsId, timestamp);
    
    expect(isDuplicate, isTrue);
  });

  test('Different SMS ID not duplicate', () async {
    String smsId1 = 'SMS_1_123';
    String smsId2 = 'SMS_2_456';
    
    await DatabaseService.insertTransaction({
      'sms_id': smsId1,
      'amount': 500,
      'party': 'Test',
      'type': 'debit',
    });
    
    bool isDuplicate = await DatabaseService.isDuplicate(smsId2, 1711000000000);
    
    expect(isDuplicate, isFalse);
  });
});
```

### Run Unit Tests

```bash
# Run all tests
flutter test

# Run specific test file
flutter test test/widget_test.dart

# Run with coverage
flutter test --coverage

# Run with verbose output
flutter test -v

# Watch mode (re-run on file changes)
flutter test --watch
```

### Test Coverage

```bash
# Generate coverage report
flutter test --coverage

# View coverage (requires lcov)
genhtml coverage/lcov.info -o coverage/html
open coverage/html/index.html
```

---

## Integration Testing

### Setup

Create file: `test/integration_test.dart`

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:expense_tracker/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  
  group('End-to-end tests', () {
    // Integration tests here
  });
}
```

### Example Integration Tests

#### 1. Test Full SMS Processing Flow

```dart
testWidgets('Process SMS and display in transaction list', 
  (WidgetTester tester) async {
  
  // Launch app
  app.main();
  await tester.pumpAndSettle();
  
  // Verify home screen loaded
  expect(find.text('Expense Tracker'), findsOneWidget);
  
  // Tap "Process SMS" button
  await tester.tap(find.byIcon(Icons.refresh));
  await tester.pumpAndSettle(const Duration(seconds: 5));
  
  // Verify processing message appears
  expect(find.text('Processing SMS...'), findsOneWidget);
  
  // Wait for processing to complete
  await Future.delayed(const Duration(seconds: 10));
  await tester.pumpAndSettle();
  
  // Verify transaction appears
  expect(find.text('STARBUCKS'), findsWidgets);
  expect(find.text('₹500.00'), findsWidgets);
});
```

#### 2. Test Add Expense Dialog

```dart
testWidgets('Add manual expense transaction', 
  (WidgetTester tester) async {
  
  app.main();
  await tester.pumpAndSettle();
  
  // Tap FAB
  await tester.tap(find.byType(FloatingActionButton));
  await tester.pumpAndSettle();
  
  // Verify dialog opened
  expect(find.text('Add Expense'), findsOneWidget);
  
  // Enter amount
  await tester.enterText(
    find.byType(TextField).first,
    '250.00',
  );
  
  // Select category
  await tester.tap(find.byType(DropdownButton).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Shopping').last);
  await tester.pumpAndSettle();
  
  // Enter merchant
  await tester.enterText(
    find.byType(TextField).last,
    'Amazon',
  );
  
  // Save
  await tester.tap(find.text('Save'));
  await tester.pumpAndSettle();
  
  // Verify transaction added
  expect(find.text('Amazon'), findsOneWidget);
  expect(find.text('₹250.00'), findsOneWidget);
});
```

#### 3. Test Edit Transaction

```dart
testWidgets('Edit existing transaction', 
  (WidgetTester tester) async {
  
  app.main();
  await tester.pumpAndSettle();
  
  // Find and tap transaction
  await tester.tap(find.byType(ListTile).first);
  await tester.pumpAndSettle();
  
  // Verify edit dialog opened
  expect(find.text('Edit Transaction'), findsOneWidget);
  
  // Clear and edit amount
  await tester.enterText(
    find.byType(TextField).first,
    '300.00',
  );
  
  // Save
  await tester.tap(find.text('Save'));
  await tester.pumpAndSettle();
  
  // Verify update
  expect(find.text('₹300.00'), findsWidgets);
});
```

#### 4. Test Delete Transaction

```dart
testWidgets('Delete transaction via long press', 
  (WidgetTester tester) async {
  
  app.main();
  await tester.pumpAndSettle();
  
  // Initial count
  int initialCount = find.byType(ListTile).evaluate().length;
  
  // Long press first transaction
  await tester.longPress(find.byType(ListTile).first);
  await tester.pumpAndSettle();
  
  // Confirm delete if dialog appears
  if (find.byText('Delete').evaluate().isNotEmpty) {
    await tester.tap(find.byText('Delete'));
    await tester.pumpAndSettle();
  }
  
  // Verify count decreased
  int finalCount = find.byType(ListTile).evaluate().length;
  expect(finalCount, lessThan(initialCount));
});
```

### Run Integration Tests

```bash
# Run integration tests on device
flutter test integration_test/integration_test.dart

# Run on specific device
flutter test integration_test/ -d windows

# Run on Android
flutter drive --target=integration_test/integration_test.dart

# Generate report
flutter test --coverage integration_test/
```

---

## Backend Testing (Python)

### Setup

```bash
cd backend

# Install test dependencies
pip install pytest pytest-cov requests

# Create test file
touch test_main.py
```

### Example Backend Tests

#### 1. Test Amount Extraction

```python
import pytest
from main import extract_amount

def test_extract_amount_simple():
    """Test extracting simple amount"""
    body = "INDBNK: Debit Rs. 500.00 @ SHOP"
    
    amount = extract_amount(body)
    
    assert amount == 500.00

def test_extract_amount_with_comma():
    """Test extracting amount with comma separator"""
    body = "INDBNK: Credit Rs. 1,00,000.00"
    
    amount = extract_amount(body)
    
    assert amount == 100000.00

def test_extract_amount_no_decimal():
    """Test extracting amount without decimal"""
    body = "INDBNK: Debit Rs. 500 @ SHOP"
    
    amount = extract_amount(body)
    
    assert amount == 500.0

def test_extract_amount_not_found():
    """Test handling missing amount"""
    body = "Random SMS with no financial data"
    
    amount = extract_amount(body)
    
    assert amount is None

@pytest.mark.parametrize("body,expected", [
    ("Rs. 100", 100),
    ("Rs. 100.50", 100.50),
    ("Rs. 1,000", 1000),
    ("Rs. 10,00,000", 1000000),
])
def test_extract_amount_variants(body, expected):
    """Test various amount formats"""
    amount = extract_amount(body)
    assert amount == expected
```

#### 2. Test API Endpoint

```python
import json
import pytest
from main import app

@pytest.fixture
def client():
    """Create test client"""
    app.config['TESTING'] = True
    with app.test_client() as client:
        yield client

def test_parse_sms_success(client):
    """Test successful SMS parsing"""
    response = client.post(
        '/parse_sms',
        json={
            'body': 'INDBNK: Debit Rs. 500.00 @ STARBUCKS on 20-Mar-26 14:30:00. Avl Bal: Rs. 25000.00',
            'timestamp': 1711000000000
        }
    )
    
    assert response.status_code == 200
    data = json.loads(response.data)
    assert data['amount'] == 500.0
    assert data['type'] == 'debit'
    assert data['party'] == 'STARBUCKS'
    assert data['date'] == '2026-03-20'
    assert data['time'] == '14:30:00'

def test_parse_sms_credit(client):
    """Test parsing credit SMS"""
    response = client.post(
        '/parse_sms',
        json={
            'body': 'INDBNK: Credit Rs. 50000.00 to Account on 15-Mar-26 10:00:00',
            'timestamp': 1710500000000
        }
    )
    
    assert response.status_code == 200
    data = json.loads(response.data)
    assert data['type'] == 'credit'
    assert data['amount'] == 50000.0

def test_parse_sms_invalid(client):
    """Test parsing invalid SMS"""
    response = client.post(
        '/parse_sms',
        json={
            'body': 'Random SMS text with no financial information',
            'timestamp': 1711000000000
        }
    )
    
    assert response.status_code == 400
    data = json.loads(response.data)
    assert 'error' in data

def test_parse_sms_missing_body(client):
    """Test missing body parameter"""
    response = client.post(
        '/parse_sms',
        json={'timestamp': 1711000000000}
    )
    
    assert response.status_code == 400

def test_parse_sms_cors_headers(client):
    """Test CORS headers present"""
    response = client.post(
        '/parse_sms',
        json={
            'body': 'INDBNK: Debit Rs. 500 @ TEST',
            'timestamp': 1711000000000
        }
    )
    
    assert 'Access-Control-Allow-Origin' in response.headers
```

#### 3. Test Date/Time Extraction

```python
from main import extract_date, extract_time

def test_extract_date():
    """Test date extraction"""
    body = "INDBNK: Debit on 20-Mar-26 14:30"
    
    date = extract_date(body)
    
    assert date == '2026-03-20'

def test_extract_time():
    """Test time extraction"""
    body = "INDBNK: Debit on 20-Mar-26 14:30:00"
    
    time = extract_time(body)
    
    assert time == '14:30:00'

@pytest.mark.parametrize("date_str,expected", [
    ("20-Mar-26", "2026-03-20"),
    ("01-Jan-26", "2026-01-01"),
    ("31-Dec-26", "2026-12-31"),
])
def test_date_formats(date_str, expected):
    body = f"INDBNK: Debit on {date_str} 14:30"
    
    date = extract_date(body)
    
    assert date == expected
```

### Run Python Tests

```bash
# Run all tests
pytest test_main.py

# Run with verbose output
pytest test_main.py -v

# Run specific test
pytest test_main.py::test_extract_amount_simple

# Run with coverage
pytest test_main.py --cov=main --cov-report=html

# Watch for file changes
pytest test_main.py --watch
```

---

## Manual Testing Checklist

### Pre-Launch Checklist

**Device Setup**:
- [ ] SMS permissions granted
- [ ] Phone has network access
- [ ] Backend is running (`http://192.168.2.108:8000`)
- [ ] Device IP is configured in app (if not 192.168.2.108)

**Database**:
- [ ] Old database deleted or migrated
- [ ] Fresh database initialized
- [ ] Test data cleared

### Functional Testing

**SMS Processing**:
- [ ] App detects INDBNK SMS messages
- [ ] SMS filtering by sender works (shows only INDBNK)
- [ ] Installation date filtering works (only newer SMS)
- [ ] "Processing..." status shows during parsing
- [ ] No duplicate transactions for same SMS
- [ ] Timeout doesn't crash app

**Transaction Display**:
- [ ] Today's total calculated correctly
- [ ] Week's total calculated correctly
- [ ] Transaction list shows recent transactions first
- [ ] Amounts displayed with ₹ symbol
- [ ] Debits shown in red with minus sign
- [ ] Credits shown in green with plus sign
- [ ] Date/time formatted correctly (YYYY-MM-DD HH:MM)

**Manual Transaction Entry**:
- [ ] "Add Expense" button opens dialog
- [ ] Amount field accepts numeric input
- [ ] Type selector (Expense/Income) works
- [ ] Category dropdown shows all 12 categories (Unassigned, Food & Dining, Entertainment, Transport, Shopping, Bills & Utilities, Rent/Housing, Healthcare, Education, Income, Cashback, Others)
- [ ] Save button adds transaction to list
- [ ] Dialog closes after save
- [ ] New transaction appears in list

**Edit Functionality**:
- [ ] Click transaction opens edit dialog
- [ ] Edit dialog pre-fills with current values
- [ ] Amount can be modified
- [ ] Category can be changed
- [ ] Save updates transaction in list
- [ ] Cancel closes dialog without saving

**Delete Functionality**:
- [ ] Long press on transaction shows delete option
- [ ] Delete removes transaction from list
- [ ] Totals recalculate after delete
- [ ] Deleted transaction can't be recovered (as expected)

**UI/UX**:
- [ ] Summary cards are visible and readable
- [ ] Transaction list is scrollable
- [ ] No layout overflow on small screens
- [ ] Buttons are easily tappable (48x48 minimum)
- [ ] Loading states show progress
- [ ] Error messages are clear

### Performance Testing

**SMS Processing Speed**:
- [ ] 50 SMS processed in < 30 seconds
- [ ] App doesn't freeze during processing
- [ ] Progress indicator updates regularly
- [ ] Can interact with UI during processing

**Database Performance**:
- [ ] Loading transactions is instant (< 500ms)
- [ ] Searching transactions is fast
- [ ] Sorting works smoothly
- [ ] No lag when scrolling list

**Network**:
- [ ] Works with average network speed
- [ ] Timeout handled gracefully (skip SMS)
- [ ] Works offline (manual entry only)
- [ ] Recovers after network interruption

### Error Handling

**Backend Offline**:
- [ ] App doesn't crash
- [ ] Error message shown (or silent skip)
- [ ] User can still add manual transactions

**Bad SMS Format**:
- [ ] Invalid SMS skipped without crash
- [ ] No error message if multiple bad SMS
- [ ] Processing continues to next SMS

**Database Error**:
- [ ] Database corrupted handled gracefully
- [ ] User can still use app
- [ ] Data can be recovered

### Integration Testing

**End-to-End Flow**:
- [ ] SMS received
- [ ] Parsed by backend
- [ ] Saved to database
- [ ] Displayed in UI
- [ ] User can edit/delete
- [ ] New totals calculated

**Data Consistency**:
- [ ] Amounts match SMS original
- [ ] Dates/times extracted correctly
- [ ] Categories match merchant
- [ ] No data loss during transfer

---

## Test Data

### SMS Sample Data

**Test Case 1: Simple Debit**
```
SMS Body: "INDBNK: Debit Rs. 500.00 @ STARBUCKS on 20-Mar-26 14:30:00. Avl Bal: Rs. 25000.00"
Expected: amount=500, type=debit, party=STARBUCKS, date=2026-03-20, time=14:30:00
```

**Test Case 2: Large Credit**
```
SMS Body: "INDBNK: Credit Rs. 50000.00 to Your Account on 15-Mar-26 10:00:00. Avl Bal: Rs. 75000.00"
Expected: amount=50000, type=credit, party=SALARY, date=2026-03-15, time=10:00:00
```

**Test Case 3: With Comma in Amount**
```
SMS Body: "INDBNK: Debit Rs. 1,23,456.78 @ AMAZON on 25-Mar-26 15:45:30"
Expected: amount=123456.78, type=debit, party=AMAZON
```

**Test Case 4: Invalid (should fail parsing)**
```
SMS Body: "Random text with no financial information"
Expected: 400 Bad Request error
```

### Test Transaction Objects

```json
{
  "type": "debit",
  "amount": 500.0,
  "party": "Starbucks",
  "description": "INDBNK: Debit Rs. 500.00 @ STARBUCKS...",
  "date": "2026-03-20",
  "time": "14:30:00",
  "category": "Food & Dining",
  "source": "sms",
  "timestamp": 1711000000000,
  "sms_id": "INDBNK_1711000000000"
}
```

---

## Performance Testing

### Frontend Performance

**Test: SMS Processing Speed**

```dart
test('Process 50 SMS in reasonable time', () async {
  Stopwatch stopwatch = Stopwatch()..start();
  
  await processor.processAllSMS();
  
  stopwatch.stop();
  
  expect(
    stopwatch.elapsedMilliseconds,
    lessThan(30000),  // 30 seconds
  );
});
```

**Test: Database Query Speed**

```dart
test('Load 100 transactions in < 500ms', () async {
  Stopwatch stopwatch = Stopwatch()..start();
  
  await DatabaseService.getTransactionsFromLastDays(2);
  
  stopwatch.stop();
  
  expect(
    stopwatch.elapsedMilliseconds,
    lessThan(500),
  );
});
```

### Backend Performance

**Test: Parse SMS Speed**

```python
def test_parse_sms_speed():
    """SMS should parse in < 50ms"""
    import time
    
    start = time.time()
    
    result = parse_sms(
        "INDBNK: Debit Rs. 500.00 @ STARBUCKS on 20-Mar-26 14:30:00"
    )
    
    elapsed = (time.time() - start) * 1000
    
    assert elapsed < 50
    assert result['amount'] == 500.0
```

**Test: Concurrent Requests**

```python
import concurrent.futures
import requests

def test_concurrent_parsing():
    """Handle 10 concurrent requests"""
    url = 'http://localhost:8000/parse_sms'
    
    def make_request(i):
        return requests.post(url, json={
            'body': f'INDBNK: Debit Rs. {i*100} @ TEST',
            'timestamp': 1711000000000 + i
        })
    
    with concurrent.futures.ThreadPoolExecutor(max_workers=10) as executor:
        futures = [make_request(i) for i in range(10)]
        results = [f.result() for f in futures]
    
    assert all(r.status_code == 200 for r in results)
```

---

## Continuous Integration

### GitHub Actions Example

```yaml
# .github/workflows/test.yml
name: Tests

on: [push, pull_request]

jobs:
  test:
    runs-on: ubuntu-latest
    
    steps:
    - uses: actions/checkout@v2
    
    - name: Set up Flutter
      uses: subosito/flutter-action@v2
      with:
        flutter-version: '3.10.0'
    
    - name: Run Flutter tests
      run: |
        flutter pub get
        flutter test --coverage
    
    - name: Set up Python
      uses: actions/setup-python@v2
      with:
        python-version: '3.9'
    
    - name: Run Python tests
      run: |
        cd backend
        pip install -r requirements.txt pytest pytest-cov
        pytest --cov=main
    
    - name: Upload coverage
      uses: codecov/codecov-action@v2
```

---

**Last Updated**: March 30, 2026