# ✅ SMS STORAGE - SIMPLIFIED ANSWER

## 📍 Where is your SMS stored?

```
/data/data/com.kishore.expense_tracker/shared_prefs/com.kishore.expense_tracker_preferences.xml
```

**Storage Key:** `indbnk_sms_raw`

---

## 📝 What format is it stored in?

**Raw String** with sender, timestamp, and message body:

```
[INDBNK | 1711755600000] Debit of ₹500 at Starbucks Cafe. Balance: ₹5000
---SMS_SEPARATOR---
[INDBNK | 1711752000000] Debit of ₹1200 at Uber. Balance: ₹4500
---SMS_SEPARATOR---
[INDBNK | 1711748400000] Credit of ₹5000. Balance: ₹6500
```

---

## 🔍 How to check it?

### **Using ADB (Recommended)**
```bash
adb shell
cd /data/data/com.kishore.expense_tracker/shared_prefs/
cat com.kishore.expense_tracker_preferences.xml
```

### **Using Android Studio**
- Device File Explorer → `/data/data/com.kishore.expense_tracker/shared_prefs/`
- Open `com.kishore.expense_tracker_preferences.xml`
- Look for `indbnk_sms_raw` key

### **In App**
- Tap 💾 Storage Icon in AppBar
- Tap "Debug Print" button
- Check console output

---

## ✅ What's included?

✅ INDBNK SMS sender only  
✅ Full message body  
✅ Timestamp when received  
✅ No parsing or segregation  
✅ Just raw string storage  

---

## 🎯 FINAL IMPLEMENTATION SUMMARY

### ✅ What Was Done

1. **Created SMS Storage Service** (`lib/services/sms_storage_service.dart`)
   - Stores SMS as **whole raw strings** in SharedPreferences
   - Key: `indbnk_sms_raw`
   - No JSON parsing or segregation
   - Simple string concatenation with `---SMS_SEPARATOR---`

2. **Updated Message Scraper** (`lib/data/TransactionFromMessage.dart`)
   - Filters SMS by **INDBNK sender only**
   - Automatically saves to storage after filtering
   - Saves real-time incoming SMS
   - Prints storage path to console

3. **Simplified Storage Format**
   - **No segregation** - entire SMS body stored
   - **Raw strings only** - no JSON encoding
   - **Format:** `[SENDER | TIMESTAMP] BODY`
   - **Separator:** `---SMS_SEPARATOR---`

---

## 📍 Storage Path (Where to Check)

```
/data/data/com.kishore.expense_tracker/shared_prefs/com.kishore.expense_tracker_preferences.xml
```

**Storage Key in XML:** `indbnk_sms_raw`

---

## 📝 Storage Format (What Gets Stored)

```
[INDBNK | 1711755600000] Debit of ₹500 at Starbucks Cafe. Balance: ₹5000
---SMS_SEPARATOR---
[INDBNK | 1711752000000] Debit of ₹1200 at Uber. Balance: ₹4500
---SMS_SEPARATOR---
[INDBNK | 1711748400000] Credit of ₹5000. Balance: ₹6500
```

---

## ✅ Key Features

✅ Filters by **INDBNK sender only**  
✅ Stores as **whole raw string**  
✅ **No segregation** into fields  
✅ **No JSON encoding**  
✅ Simple concatenation  
✅ Messages separated by `---SMS_SEPARATOR---`  
✅ Includes sender and timestamp in format  
✅ Persists across app restart  
✅ Can be exported as-is to backend  

---

## 🔍 How to Check Stored SMS

### **Command Line (ADB)**
```bash
adb shell
cd /data/data/com.kishore.expense_tracker/shared_prefs/
cat com.kishore.expense_tracker_preferences.xml
```

### **In Android Studio**
- Device File Explorer → Navigate to path above
- Open `com.kishore.expense_tracker_preferences.xml`
- Search for `indbnk_sms_raw` key

### **Via App**
- Tap 💾 Storage Icon in AppBar
- Tap "Debug Print"
- Check console output

### **In Code**
```dart
final rawSMS = await SMSStorageService.getStoredRawSMS();
print(rawSMS);
```

---

## 📊 Quick Reference

| Item | Value |
|---------|--------|
| **Full Path** | `/data/data/com.kishore.expense_tracker/shared_prefs/com.kishore.expense_tracker_preferences.xml` |
| **Storage Key** | `indbnk_sms_raw` |
| **Filter** | Only INDBNK sender |
| **Format** | Raw string |
| **Structure** | `[SENDER \| TIMESTAMP] BODY` |
| **Separator** | `---SMS_SEPARATOR---` |
| **Segregation** | None (whole string) |
| **Encoding** | Plain text |
| **Persistence** | ✓ Survives restart |

---

## 🚀 What Gets Filtered & Stored

✅ **Only INDBNK sender** messages  
✅ **Complete message body** (no parsing)  
✅ **Timestamp** when SMS received  
❌ **Nothing else** (no segregation)  
❌ **No parsing** (whole string only)  
❌ **No JSON** (plain concatenation)  

---

## 💾 Example XML Storage

```xml
<?xml version="1.0" encoding="utf-8"?>
<map>
  <string name="indbnk_sms_raw">[INDBNK | 1711755600000] Debit of ₹500...
---SMS_SEPARATOR---
[INDBNK | 1711752000000] Debit of ₹1200...</string>
  <int name="sms_last_sync_time" value="1711755605000"/>
  <int name="app_installation_ms" value="1711752000000"/>
</map>
```

---

## 🎯 EXACTLY WHERE TO LOOK IN THE XML FILE

When you open the XML file at:
```
/data/data/com.kishore.expense_tracker/shared_prefs/com.kishore.expense_tracker_preferences.xml
```

**FIND THIS LINE:**
```xml
<string name="indbnk_sms_raw">
```

**EVERYTHING BETWEEN `<string name="indbnk_sms_raw">` AND `</string>` IS YOUR SMS DATA:**

```xml
<string name="indbnk_sms_raw">[INDBNK | 1711755600000] Debit of ₹500 at Starbucks Cafe. Balance: ₹5000
---SMS_SEPARATOR---
[INDBNK | 1711752000000] Debit of ₹1200 at Uber. Balance: ₹4500
---SMS_SEPARATOR---
[INDBNK | 1711748400000] Credit of ₹5000. Balance: ₹6500</string>
```

---

## 📋 Complete XML File Structure

```xml
<?xml version="1.0" encoding="utf-8"?>
<map>
  <!-- ⬇️ THIS IS WHERE YOUR SMS ARE STORED ⬇️ -->
  <string name="indbnk_sms_raw">
[INDBNK | 1711755600000] Debit of ₹500 at Starbucks Cafe. Balance: ₹5000
---SMS_SEPARATOR---
[INDBNK | 1711752000000] Debit of ₹1200 at Uber. Balance: ₹4500
---SMS_SEPARATOR---
[INDBNK | 1711748400000] Credit of ₹5000. Balance: ₹6500
  </string>
  
  <!-- These are other app data (not SMS) -->
  <int name="app_installation_ms" value="1711752000000"/>
  <int name="sms_last_sync_time" value="1711755605000"/>
</map>
```

---

## 🎯 COPY-PASTE COMMAND TO CHECK

**Open terminal and run:**
```bash
adb shell cat /data/data/com.kishore.expense_tracker/shared_prefs/com.kishore.expense_tracker_preferences.xml | grep -A 20 "indbnk_sms_raw"
```

**This will show you:**
```
<string name="indbnk_sms_raw">[INDBNK | 1711755600000] Debit of ₹500...
[INDBNK | 1711752000000] Debit of ₹1200...
[INDBNK | 1711748400000] Credit of ₹5000...</string>
```

---

## 📱 CHECK FROM APP UI

**Inside the app:**
1. Tap **💾 Storage Icon** in top-right corner
2. Dialog opens showing stored messages
3. Tap **"Debug Print"** button
4. Look at **Android Logcat console** (in Android Studio)
5. You'll see the raw SMS printed

---

## ✅ YOU'LL SEE EXACTLY

When you check the file, you'll see your **INDBNK SMS messages** stored as:

```
[INDBNK | <timestamp>] <full message body>
---SMS_SEPARATOR---
[INDBNK | <timestamp>] <full message body>
---SMS_SEPARATOR---
...
```

**THAT'S IT!**
- No JSON
- No fields
- No parsing
- Just **whole raw strings** 
- Filtered by **INDBNK sender only**

---


