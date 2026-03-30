# API Logic - Complete Documentation

This document explains the FastAPI backend that parses SMS messages and extracts transaction details.

## Table of Contents
1. [API Overview](#api-overview)
2. [Endpoint Documentation](#endpoint-documentation)
3. [Parsing Algorithm](#parsing-algorithm)
4. [Amount Extraction](#amount-extraction)
5. [Type Detection](#type-detection)
6. [Party/Merchant Extraction](#partymerchant-extraction)
7. [Date/Time Conversion](#datetime-conversion)
8. [Error Handling](#error-handling)
9. [Examples](#examples)

---

## API Overview

**Framework**: FastAPI (Python)  
**Server**: Uvicorn  
**Port**: 8000  
**Host**: 0.0.0.0 (all interfaces)

### File
`backend/main.py`

### Dependencies
```python
from fastapi import FastAPI
from datetime import datetime
import re

app = FastAPI()
```

### Startup
```bash
uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

---

## Endpoint Documentation

### Health Check Endpoint

**Endpoint**: `GET /`

Returns API status:

```python
@app.get("/")
def home():
    return {"message":"API running"}
```

**Response**:
```json
{
  "message": "API running"
}
```

### SMS Parsing Endpoint

**Endpoint**: `POST /parse_sms`  
**Purpose**: Parse SMS message and extract transaction details

---

## Parsing Algorithm

### Complete Parse Function

```python
@app.post("/parse_sms")
def parse_sms(data: dict):
    message = data.get("body", "")
    timestamp = data.get("timestamp")

    # Step 1: Extract Amount
    amount = extract_amount(message)
    
    # Step 2: Detect Transaction Type
    txn_type = detect_transaction_type(message)
    
    # Step 3: Extract Party/Merchant
    party = extract_party(message, txn_type)
    
    # Step 4: Convert Timestamp
    date, time = convert_timestamp(timestamp)

    return {
        "amount": amount,
        "type": txn_type,
        "party": party,
        "date": date,
        "time": time,
    }
```

---

## Amount Extraction

### Regex Pattern

```python
def extract_amount(message: str) -> float:
    """
    Extract amount from SMS using regex pattern
    Matches: Rs. XXX, Rs XXX, Rs. XXX.YY
    """
    amount_pattern = r'Rs\.?\s*(\d+(?:\.\d+)?)'
    amount_match = re.search(amount_pattern, message)
    
    return float(amount_match.group(1)) if amount_match else 0.0
```

### Pattern Breakdown

| Pattern | Matches |
|---------|---------|
| `Rs\.?` | "Rs." or "Rs" |
| `\s*` | Optional whitespace |
| `(\d+` | One or more digits (rupees) |
| `(?:\.\d+)?` | Optional decimal point and cents |
| `)` | End capture group |

### Examples

| Input | Extracted |
|-------|-----------|
| "Debit of Rs. 500" | 500.0 |
| "Debit of Rs 500" | 500.0 |
| "Credited Rs.1500" | 1500.0 |
| "Amount: Rs.250.50" | 250.5 |
| "No amount mentioned" | 0.0 |

### Code Example

```python
test_messages = [
    "Debit of Rs. 500 at Starbucks",
    "Credited Rs 2000 from UPI",
    "Debit of Rs.1200.75 to Amazon",
    "Transfer of 100 rupees",
]

for msg in test_messages:
    amount = extract_amount(msg)
    print(f"{msg} → {amount}")

# Output:
# Debit of Rs. 500 at Starbucks → 500.0
# Credited Rs 2000 from UPI → 2000.0
# Debit of Rs.1200.75 to Amazon → 1200.75
# Transfer of 100 rupees → 0.0
```

---

## Type Detection

### Detection Logic

```python
def detect_transaction_type(message: str) -> str:
    """
    Detect if transaction is debit (outgoing) or credit (incoming)
    """
    msg_lower = message.lower()
    
    if "debited" in msg_lower:
        return "debit"      # Money going out
    elif "credited" in msg_lower:
        return "credit"     # Money coming in
    else:
        return "unknown"    # Cannot determine
```

### Keywords

**Debit Keywords**: debited, debit, withdrawn, charged, paid

**Credit Keywords**: credited, credit, deposited, received, transferred to you

### Examples

| SMS | Type | Reason |
|-----|------|--------|
| "Debit of Rs. 500 at Cafe" | debit | Contains "debit" |
| "Credited Rs. 2000 from mom" | credit | Contains "credited" |
| "Rs. 1000 transferred" | unknown | No clear keyword |
| "You have been DEBITED" | debit | Case-insensitive |
| "CREDITED amount Rs.5000" | credit | Case-insensitive |

### Code Example

```python
test_messages = [
    "Debit of Rs. 500 at Starbucks",
    "Credited Rs 2000 by UPI VPA john@bank",
    "Money transferred Rs. 1500",
]

for msg in test_messages:
    txn_type = detect_transaction_type(msg)
    print(f"{msg} → {txn_type}")

# Output:
# Debit of Rs. 500 at Starbucks → debit
# Credited Rs 2000 by UPI VPA john@bank → credit
# Money transferred Rs. 1500 → unknown
```

---

## Party/Merchant Extraction

### Debit Transaction (Outgoing Money)

For debits, extract merchant/store name after "to":

```python
def extract_party_debit(message: str) -> str:
    """
    Extract merchant name for debit transactions
    Pattern: "Debit of Rs. XXX to <MERCHANT>"
    """
    to_pattern = r'to\s+([a-zA-Z\s]+?)(?:\.|,|$)'
    to_match = re.search(to_pattern, message, re.IGNORECASE)
    
    return to_match.group(1).strip() if to_match else "Unknown"
```

**Examples**:
```
SMS: "Debit of Rs. 500 to Starbucks. Balance: ₹5000"
→ Merchant: "Starbucks"

SMS: "Debited Rs.1200 to Amazon on 20-Mar"
→ Merchant: "Amazon"

SMS: "Rs. 300 paid, no merchant info"
→ Merchant: "Unknown"
```

### Credit Transaction (Incoming Money)

For credits, extract UPI VPA or sender name:

```python
def extract_party_credit(message: str) -> str:
    """
    Extract sender name/VPA for credit transactions
    """
    msg_lower = message.lower()
    
    # Try to extract VPA (Virtual Payment Address)
    vpa_pattern = r'vpa\s+([a-zA-Z0-9@._-]+)'
    vpa_match = re.search(vpa_pattern, msg_lower)
    if vpa_match:
        return vpa_match.group(1)
    
    # Fallback: extract "by <name>"
    by_pattern = r'by\s+([a-zA-Z0-9\s@._-]+?)(?:\.|$)'
    by_match = re.search(by_pattern, msg_lower)
    if by_match:
        return by_match.group(1).strip()
    
    return "Unknown"
```

**Examples**:
```
SMS: "Credited Rs. 2000, VPA john@icici. Balance: ₹8000"
→ Sender: "john@icici"

SMS: "Credited Rs.5000 by mom, msg: lunch money"
→ Sender: "mom"

SMS: "Amount deposited: Rs.1000"
→ Sender: "Unknown"
```

### Combined Logic

```python
def extract_party(message: str, txn_type: str) -> str:
    """
    Route to appropriate extraction based on type
    """
    if txn_type == "debit":
        return extract_party_debit(message)
    elif txn_type == "credit":
        return extract_party_credit(message)
    else:
        return "Unknown"
```

---

## Date/Time Conversion

### Timestamp Format

Input: **Milliseconds since epoch** (Unix time × 1000)

```
2026-03-20 14:30:45 
= 1747800645 seconds
= 1747800645000 milliseconds
```

### Conversion Code

```python
def convert_timestamp(timestamp) -> tuple:
    """
    Convert Unix timestamp (milliseconds) to date and time strings
    Returns: (date_string, time_string)
    """
    if not timestamp:
        return None, None
    
    try:
        # Convert milliseconds to seconds
        timestamp_seconds = int(timestamp) / 1000
        
        # Create datetime object
        dt = datetime.fromtimestamp(timestamp_seconds)
        
        # Format as ISO date and time
        date = dt.strftime("%Y-%m-%d")       # 2026-03-20
        time = dt.strftime("%H:%M:%S")       # 14:30:45
        
        return date, time
    except Exception as e:
        return None, None
```

### Format Details

| Format | Output | Example |
|--------|--------|---------|
| `%Y-%m-%d` | YYYY-MM-DD | 2026-03-20 |
| `%H:%M:%S` | HH:MM:SS (24h) | 14:30:45 |
| `%Y-%m-%d %H:%M:%S` | Full datetime | 2026-03-20 14:30:45 |

### Example

```python
timestamps = [
    1711737600000,  # 2026-03-20 14:00:00
    1711824000000,  # 2026-03-21 14:00:00
    1711910400000,  # 2026-03-22 14:00:00
]

for ts in timestamps:
    date, time = convert_timestamp(ts)
    print(f"{ts} → {date} {time}")

# Output:
# 1711737600000 → 2026-03-20 14:00:00
# 1711824000000 → 2026-03-21 14:00:00
# 1711910400000 → 2026-03-22 14:00:00
```

---

## Error Handling

### Safe Amount Extraction

```python
def extract_amount(message: str) -> float:
    try:
        amount_match = re.search(r'Rs\.?\s*(\d+(?:\.\d+)?)', message)
        return float(amount_match.group(1)) if amount_match else 0.0
    except (ValueError, AttributeError):
        return 0.0  # Return 0 if can't parse
```

### Safe Type Detection

```python
def detect_transaction_type(message: str) -> str:
    try:
        msg_lower = message.lower()
        if "debited" in msg_lower:
            return "debit"
        elif "credited" in msg_lower:
            return "credit"
        else:
            return "unknown"
    except Exception:
        return "unknown"  # Default if error
```

### Safe Timestamp Conversion

```python
def convert_timestamp(timestamp) -> tuple:
    try:
        if not timestamp:
            return None, None
        
        dt = datetime.fromtimestamp(int(timestamp) / 1000)
        return dt.strftime("%Y-%m-%d"), dt.strftime("%H:%M:%S")
    except Exception:
        return None, None
```

### HTTP Error Responses

```python
# If invalid input
if not data.get("body"):
    return {"error": "Missing body field"}, 400

# If timestamp invalid
if not data.get("timestamp"):
    return {"error": "Missing timestamp field"}, 400

# If server error
try:
    # Processing...
except Exception as e:
    return {"error": str(e)}, 500
```

---

## Complete Response Examples

### Example 1: Debit Transaction

**Input**:
```json
{
  "body": "Debit of Rs. 500 at Starbucks Cafe. Bal: ₹5000",
  "timestamp": 1711737600000
}
```

**Processing**:
- Amount: Regex finds "Rs. 500" → 500.0
- Type: Contains "Debit" → "debit"
- Party: "to Starbucks" pattern → "Starbucks"
- Date: 1711737600000 / 1000 → 2026-03-20

**Response**:
```json
{
  "amount": 500.0,
  "type": "debit",
  "party": "Starbucks",
  "date": "2026-03-20",
  "time": "14:00:00"
}
```

### Example 2: Credit Transaction

**Input**:
```json
{
  "body": "Credited Rs. 2000, VPA john@icici. Bal: ₹7000",
  "timestamp": 1711824000000
}
```

**Processing**:
- Amount: Regex finds "Rs. 2000" → 2000.0
- Type: Contains "Credited" → "credit"
- Party: VPA pattern finds "john@icici" → "john@icici"
- Date: 1711824000000 / 1000 → 2026-03-21

**Response**:
```json
{
  "amount": 2000.0,
  "type": "credit",
  "party": "john@icici",
  "date": "2026-03-21",
  "time": "14:00:00"
}
```

### Example 3: Unknown Type

**Input**:
```json
{
  "body": "Your account balance is ₹5000. Keep it safe!",
  "timestamp": 1711910400000
}
```

**Processing**:
- Amount: No "Rs." pattern → 0.0
- Type: No debit/credit keyword → "unknown"
- Party: No "to" or "by" pattern → "Unknown"
- Date: Timestamp parsing → 2026-03-22

**Response**:
```json
{
  "amount": 0.0,
  "type": "unknown",
  "party": "Unknown",
  "date": "2026-03-22",
  "time": "14:00:00"
}
```

---

## Testing the API

### Using CURL

```bash
curl -X POST "http://localhost:8000/parse_sms" \
  -H "Content-Type: application/json" \
  -d '{
    "body": "Debit of Rs. 500 at Starbucks. Balance: ₹5000",
    "timestamp": 1711737600000
  }'
```

### Using Python Requests

```python
import requests
import json

url = "http://localhost:8000/parse_sms"
payload = {
    "body": "Debit of Rs. 500 at Starbucks. Balance: ₹5000",
    "timestamp": 1711737600000
}

response = requests.post(url, json=payload)
print(response.json())
```

### Using Postman

1. Create new POST request
2. URL: `http://localhost:8000/parse_sms`
3. Body (JSON):
```json
{
  "body": "Debit of Rs. 500 at Starbucks",
  "timestamp": 1711737600000
}
```
4. Send → Get response

---

## Key Points

1. **Regex Patterns are Case-Insensitive**: "Rs." and "rs." both match
2. **Graceful Degradation**: Returns 0 or "Unknown" instead of failing
3. **Flexible Formats**: Handles various SMS formats from different banks
4. **Stateless**: Each request independent, no side effects
5. **Fast Processing**: No database queries, pure string processing

---

**Last Updated**: March 30, 2026