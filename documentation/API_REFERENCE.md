# API Reference - Backend Endpoints

Complete documentation of all backend endpoints used by the Expense Tracker Flutter app.

## Table of Contents
1. [Overview](#overview)
2. [Authentication](#authentication)
3. [POST /parse_sms](#post-parse_sms)
4. [Response Codes](#response-codes)
5. [Error Handling](#error-handling)
6. [Rate Limiting](#rate-limiting)
7. [Testing Endpoints](#testing-endpoints)

---

## Overview

The Expense Tracker app communicates with a Python Flask backend running on:

```
http://192.168.2.108:8000
```

The backend is responsible for:
- Parsing SMS text using regex patterns
- Extracting financial transaction details
- Validating extracted data
- Returning structured JSON

---

## Authentication

**Current Status**: No authentication required

All endpoints accept requests without API keys or authentication tokens.

**Future Enhancement**: Consider adding:
- API Key validation
- JWT tokens
- User identification for multi-user support

---

## POST /parse_sms

Parse an SMS message and extract transaction details.

### Request

**Endpoint**: `POST http://192.168.2.108:8000/parse_sms`

**Headers**:
```
Content-Type: application/json
```

**Body**:
```json
{
  "body": "String SMS text message content",
  "timestamp": 1711000000000
}
```

**Parameters**:

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| body | string | Yes | Complete SMS message text |
| timestamp | integer | Yes | Unix timestamp in milliseconds |

### Example Request

```bash
curl -X POST http://192.168.2.108:8000/parse_sms \
  -H "Content-Type: application/json" \
  -d '{
    "body": "INDBNK: Debit Rs. 500.00 @ STARBUCKS on 20-Mar-26 14:30. Avl Bal: Rs. 25000.00",
    "timestamp": 1711000000000
  }'
```

### Response - Success (200)

**Status**: `200 OK`

**Body**:
```json
{
  "amount": 500.0,
  "type": "debit",
  "party": "STARBUCKS",
  "date": "2026-03-20",
  "time": "14:30:00"
}
```

**Response Fields**:

| Field | Type | Description | Example |
|-------|------|-------------|---------|
| amount | float | Transaction amount | 500.0 |
| type | string | "debit" or "credit" | "debit" |
| party | string | Merchant/Counterparty name | "STARBUCKS" |
| date | string | Date in YYYY-MM-DD | "2026-03-20" |
| time | string | Time in HH:MM:SS (24-hour) | "14:30:00" |

### Example Response

**Bank Debit SMS**:
```
Input:
{
  "body": "INDBNK: Debit Rs. 500.00 @ STARBUCKS on 20-Mar-26 14:30:00. Avl Bal: Rs. 25000.00",
  "timestamp": 1711000000000
}

Output:
{
  "amount": 500.0,
  "type": "debit",
  "party": "STARBUCKS",
  "date": "2026-03-20",
  "time": "14:30:00"
}
```

**Bank Credit SMS**:
```
Input:
{
  "body": "INDBNK: Credit Rs. 50000.00 to Your Account on 15-Mar-26 10:00:00. Avl Bal: Rs. 75000.00",
  "timestamp": 1710500000000
}

Output:
{
  "amount": 50000.0,
  "type": "credit",
  "party": "SALARY",
  "date": "2026-03-15",
  "time": "10:00:00"
}
```

### Response - Parse Failure (400)

**Status**: `400 Bad Request`

**Body**:
```json
{
  "error": "Unable to parse SMS",
  "message": "Could not extract transaction details"
}
```

**Reasons for 400**:
- Invalid SMS format (doesn't contain amount)
- Missing required fields
- Malformed JSON in request
- Invalid timestamp format

### Response - Server Error (500)

**Status**: `500 Internal Server Error`

**Body**:
```json
{
  "error": "Internal server error",
  "message": "An unexpected error occurred"
}
```

---

## Response Codes

| Code | Meaning | Action |
|------|---------|--------|
| 200 | OK - Parsed successfully | Use response data |
| 400 | Bad Request - Parse failed | Skip SMS, log error |
| 500 | Server Error | Retry after 5 seconds |
| 503 | Service Unavailable | Retry, possible offline |
| timeout | Network timeout (10s) | Skip SMS, continue |

---

## Error Handling

### Frontend Implementation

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
        'body': body,
        'timestamp': timestamp,
      }),
    ).timeout(const Duration(seconds: 10));

    // Success
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    // Bad request - skip this SMS
    if (response.statusCode == 400) {
      print('❌ Bad request: ${response.body}');
      return null;
    }

    // Server error - retry
    if (response.statusCode == 500) {
      print('⚠️ Server error, retrying...');
      await Future.delayed(const Duration(seconds: 5));
      return _parseSMSWithBackend(body, timestamp); // Retry once
    }

    // Unknown error
    print('❌ Unexpected status: ${response.statusCode}');
    return null;

  } on TimeoutException {
    print('⏱️ Request timeout - skipping');
    return null;

  } on SocketException {
    print('🔌 Network error - skipping');
    return null;

  } catch (e) {
    print('❌ Error: $e');
    return null;
  }
}
```

### Common Error Scenarios

**1. Backend is Offline**
```
Error: SocketException: Failed host lookup
Action: Skip SMS, continue processing
Result: ⚠️ Warning in logs, SMS not saved
```

**2. Network Timeout**
```
Error: TimeoutException after 10s
Action: Abandon request
Result: ⚠️ Warning in logs, SMS not saved
```

**3. Malformed Response**
```
Error: FormatException (invalid JSON)
Action: Skip SMS
Result: ❌ Error in logs
```

**4. Valid SMS but Backend Can't Parse**
```
Input: "Some random text"
Response: 400 Bad Request
Action: Skip SMS
Result: ✓ Logged as unparseable
```

---

## Rate Limiting

### Current Implementation

- **No rate limiting** - Backend accepts all requests
- **Sequential processing** - One SMS at a time

### Recommended Limits

For production use, consider:

```
- Max 100 requests per 10 seconds (from same IP)
- Max 5 concurrent requests
- Exponential backoff on 500 errors
- Circuit breaker after 5 consecutive failures
```

### Batch Processing Example

```dart
// Instead of sequential (current):
for (var msg in filteredMessages) {
  final parsed = await _parseSMSWithBackend(msg['body'], msg['timestamp']);
  // Wait for response before next
}

// Could do batch (future):
const batchSize = 5;
for (int i = 0; i < filteredMessages.length; i += batchSize) {
  final batch = filteredMessages.sublist(
    i,
    i + batchSize > filteredMessages.length ? filteredMessages.length : i + batchSize,
  );
  
  final futures = batch.map((msg) => _parseSMSWithBackend(msg['body'], msg['timestamp']));
  final results = await Future.wait(futures);
  // Process results together
}
```

---

## Testing Endpoints

### Test SMS Samples

You can use these to test the backend endpoint:

**Test 1: Simple Debit**
```
POST /parse_sms
{
  "body": "INDBNK: Debit Rs. 100.00 @ CVS on 20-Mar-26 15:00:00. Avl Bal: Rs. 5000.00",
  "timestamp": 1711000000000
}

Expected Response:
{
  "amount": 100.0,
  "type": "debit",
  "party": "CVS",
  "date": "2026-03-20",
  "time": "15:00:00"
}
```

**Test 2: Large Credit**
```
POST /parse_sms
{
  "body": "INDBNK: Credit Rs. 100000.00 to Your Account on 01-Mar-26 09:00:00. Avl Bal: Rs. 150000.00",
  "timestamp": 1709200000000
}

Expected Response:
{
  "amount": 100000.0,
  "type": "credit",
  "party": "SALARY",
  "date": "2026-03-01",
  "time": "09:00:00"
}
```

**Test 3: Multiple Decimals**
```
POST /parse_sms
{
  "body": "INDBNK: Debit Rs. 1234.56 @ AMAZON on 18-Mar-26 20:30:00. Avl Bal: Rs. 45678.90",
  "timestamp": 1710770000000
}

Expected Response:
{
  "amount": 1234.56,
  "type": "debit",
  "party": "AMAZON",
  "date": "2026-03-18",
  "time": "20:30:00"
}
```

**Test 4: Invalid SMS (Should fail with 400)**
```
POST /parse_sms
{
  "body": "Random SMS text with no financial information",
  "timestamp": 1711000000000
}

Expected Response:
{
  "error": "Unable to parse SMS",
  "message": "Could not extract transaction details"
}
```

### Manual Testing with cURL

```bash
# Test successful parse
curl -X POST http://192.168.2.108:8000/parse_sms \
  -H "Content-Type: application/json" \
  -d '{"body":"INDBNK: Debit Rs. 500.00 @ COFFEE on 20-Mar-26 14:30:00. Avl Bal: Rs. 25000.00","timestamp":1711000000000}' \
  -w "\nStatus: %{http_code}\n"

# Test parse failure
curl -X POST http://192.168.2.108:8000/parse_sms \
  -H "Content-Type: application/json" \
  -d '{"body":"Random text","timestamp":1711000000000}' \
  -w "\nStatus: %{http_code}\n"

# Test with timeout simulation
curl -X POST http://192.168.2.108:8000/parse_sms \
  --max-time 5 \
  -H "Content-Type: application/json" \
  -d '{"body":"INDBNK: Debit Rs. 500.00 @ TEST on 20-Mar-26 14:30:00. Avl Bal: Rs. 25000.00","timestamp":1711000000000}'
```

### Testing with Postman

1. **Import Collection** (create manually):
   - Request Type: POST
   - URL: `http://192.168.2.108:8000/parse_sms`
   - Headers: `Content-Type: application/json`
   - Body (raw JSON): See test samples above

2. **Run Tests**:
   - Click "Send" for each sample
   - Verify response matches expected
   - Check response time (~200-500ms)

3. **Test Error Scenarios**:
   - Send invalid JSON (watch for parse error)
   - Send incomplete body (no amount)
   - Change IP address (check error handling)

---

## Integration Notes

### From Flutter Code

The endpoint is called in `lib/screens/expense_tracker_home.dart`:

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
        'body': body,
        'timestamp': timestamp,
      }),
    ).timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      print('Error: ${response.statusCode}');
      return null;
    }
  } catch (e) {
    print('Error: $e');
    return null;
  }
}
```

### Network Requirements

- **IP Address**: 192.168.2.108
- **Port**: 8000
- **Protocol**: HTTP (not HTTPS)
- **Timeout**: 10 seconds
- **Retry**: None (skip on failure)

### Dependency

**Package**: `http: ^1.1.0`

In `pubspec.yaml`:
```yaml
dependencies:
  http: ^1.1.0
```

---

## Version History

| Version | Date | Changes |
|---------|------|---------|
| 1.0 | Mar 2026 | Initial API with /parse_sms endpoint |
| Future | - | v2 planned with batch endpoint |
| Future | - | v3 planned with categorization endpoint |

---

**Last Updated**: March 30, 2026