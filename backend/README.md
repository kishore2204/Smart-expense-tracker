# Backend - SMS Data Processing

This folder contains Python scripts to extract and verify SMS data collected by the Flutter app.

## Files

### 1. `fetch_sms_json.py` - Main Verification Script
Reads and analyzes SMS data from the JSON storage file.

**Features:**
- ✓ Load and parse JSON file
- ✓ Verify data structure and required fields
- ✓ Display statistics (total, pending, processed messages)
- ✓ Show unique senders
- ✓ Filter by status or sender
- ✓ Export to CSV format

**Usage:**
```bash
# Basic usage - analyze all messages
python fetch_sms_json.py <path_to_json_file>

# Filter by status
python fetch_sms_json.py backend/sms_storage.json --status pending

# Filter by sender
python fetch_sms_json.py backend/sms_storage.json --sender INDBNK

# Full path example
python fetch_sms_json.py C:\path\to\sms_storage.json
```

**Example Output:**
```
✓ Successfully loaded JSON: backend\sms_storage.json

📋 Verifying JSON Structure...
Total messages: 2
✓ JSON structure is valid!

📊 Statistics
============================================================
Total Messages:      2
Pending:             2
Processed:           0
Unique Senders:      2
  Senders: BV-INDBNK-S, AD-INDBNK-S

Date Range:
  First Message:   2026-03-29 13:33:59
  Last Message:    2026-03-29 14:16:14

📨 Messages (showing 2 of 2)
...
```

### 2. `extract_from_device.py` - Device Extraction Script
Automatically pulls SMS JSON from connected Android device using ADB.

**Prerequisites:**
- ADB (Android Debug Bridge) installed
- Phone connected via USB
- USB Debugging enabled on phone

**Usage:**
```bash
# Automatically detect device and pull JSON
python extract_from_device.py

# This will save to: backend/sms_storage.json
```

**What it does:**
1. Checks if ADB is available
2. Verifies device is connected
3. Pulls JSON file from device using `adb pull`
4. Saves to local `backend/sms_storage.json`

## JSON File Location

**On Android Device:**
```
/data/user/0/com.kishore.expense_tracker/app_flutter/sms_data/sms_storage.json
```

**On Your PC (after extraction):**
```
backend/sms_storage.json
```

## JSON Data Structure

Each message in the JSON file has these fields:

```json
{
  "id": "589125659",                    // Unique message ID
  "sender": "BV-INDBNK-S",              // SMS sender name
  "body": "Rs.1.00 credited to a/c...", // Full SMS text
  "timestamp": "1774771439999",         // Message time (milliseconds)
  "saved_at": 1774783798980,            // When saved by app (ms)
  "status": "pending"                   // Status: "pending" or "processed"
}
```

## How to Get SMS Data

### Option 1: Automatic Extraction (Recommended)
```bash
# Step 1: Make sure phone is connected via USB
# Step 2: Enable USB Debugging on phone
# Step 3: Run extraction script
python extract_from_device.py

# Step 4: Verify and analyze
python fetch_sms_json.py backend/sms_storage.json
```

### Option 2: Manual ADB Pull
```bash
# In command line/terminal
adb shell "run-as com.kishore.expense_tracker cat /data/user/0/com.kishore.expense_tracker/app_flutter/sms_data/sms_storage.json" > backend/sms_storage.json

# Then verify
python fetch_sms_json.py backend/sms_storage.json
```

### Option 3: Using Android Studio
1. Open Android Studio
2. Device Explorer (View → Tool Windows → Device Explorer)
3. Navigate to: data → data → data → com.kishore.expense_tracker → app_flutter → sms_data
4. Right-click `sms_storage.json` → Save As

## Output Files

### CSV Export
When you run the verification script, it automatically creates:
```
sms_export.csv
```

This contains:
- id
- sender
- body
- timestamp
- datetime (human-readable)
- status
- saved_at

**Example:**
```csv
id,sender,body,timestamp,datetime,status,saved_at
589125659,BV-INDBNK-S,Rs.1.00 credited...,1774771439999,2026-03-29 13:33:59,pending,1774783798980
796793976,AD-INDBNK-S,A/c *8625 debited...,1774773974685,2026-03-29 14:16:14,pending,1774783798979
```

You can open this in Excel or Google Sheets for analysis.

## Requirements

**Python 3.6+**

No external dependencies needed - uses only Python standard library:
- `json` - JSON parsing
- `csv` - CSV export
- `subprocess` - ADB commands
- `pathlib` - File handling
- `datetime` - Time conversion
- `typing` - Type hints

## Common Issues

### Issue: "ADB not found"
**Solution:** Install Android SDK Platform Tools
```bash
# On Windows, download from:
https://developer.android.com/studio/releases/platform-tools

# Or if you have Android Studio installed:
# ADB is at: C:\Users\<username>\AppData\Local\Android\Sdk\platform-tools
```

### Issue: "Device not found"
**Solution:**
1. Connect phone via USB cable
2. Enable USB Debugging:
   - Settings → About → Dev Options
   - Enable "USB Debugging"
3. Authorize connection on phone when prompted
4. Check: `adb devices`

### Issue: "Permission denied" for JSON file
**Solution:** The extraction script uses `run-as` which requires:
- App to be installed on device
- App to have run at least once
- Device to be debuggable

### Issue: JSON file not found on device
**Solution:** Either:
1. Run the Flutter app and tap "Load SMS Messages" button
2. This creates the JSON file automatically

## Testing

Test the verification script with sample data:

```bash
# Create test JSON file
echo '[{"id":"1","sender":"TEST","body":"Test message","timestamp":"1774771439999","saved_at":1774783798980,"status":"pending"}]' > test_data.json

# Verify it
python fetch_sms_json.py test_data.json
```

## Next Steps

1. **Extract data:** `python extract_from_device.py`
2. **Verify data:** `python fetch_sms_json.py backend/sms_storage.json`
3. **Analyze CSV:** Open `sms_export.csv` in Excel/Sheets
4. **Process data:** Extend `fetch_sms_json.py` to parse bank messages

## Future Enhancements

- [ ] Parse INDBNK SMS to extract amount and merchant
- [ ] Database integration (SQLite/PostgreSQL)
- [ ] Web API endpoint to serve SMS data
- [ ] Real-time sync with cloud storage
- [ ] Machine learning for expense categorization
- [ ] Advanced filtering and search
- [ ] Data visualization dashboard

---

**Status:** ✓ Ready to use
**Last Updated:** March 29, 2026
