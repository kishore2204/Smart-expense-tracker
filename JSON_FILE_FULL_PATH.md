# 📍 COMPLETE JSON FILE PATH

## Full Path Where JSON is Saved

### **Android Device Path:**
```
/sdcard/Android/data/com.kishore.expense_tracker/files/sms_data/sms_storage.json
```

### **Alternative Path (same location):**
```
/data/media/0/Android/data/com.kishore.expense_tracker/files/sms_data/sms_storage.json
```

---

## How to Access the File

### **Method 1: Via USB File Transfer (from your computer)**
1. Connect your Android phone to your computer via USB
2. Open File Explorer on your computer
3. Navigate to: `This PC → [Your Phone] → Internal Storage → Android → data → com.kishore.expense_tracker → files → sms_data`
4. Find: `sms_storage.json`

### **Method 2: Via File Manager App on Phone**
1. Open Files/File Manager app on your phone
2. Navigate to: `Android → data → com.kishore.expense_tracker → files → sms_data`
3. Open: `sms_storage.json`

### **Method 3: Via ADB Command (from your computer)**
```bash
adb shell ls /sdcard/Android/data/com.kishore.expense_tracker/files/sms_data/
```

Output:
```
sms_storage.json
```

### **Method 4: In the App (Debug)**
```dart
// Call this method to print the exact file path
await SMSStorageService.debugPrintStoredMessages();
```

Console output will show:
```
📁 FULL FILE PATH: /sdcard/Android/data/com.kishore.expense_tracker/files/sms_data/sms_storage.json
```

---

## File Details

| Property | Value |
|----------|-------|
| **Filename** | `sms_storage.json` |
| **Folder** | `sms_data` |
| **Full Path** | `/sdcard/Android/data/com.kishore.expense_tracker/files/sms_data/sms_storage.json` |
| **Storage Type** | External Files Directory (writable by app) |
| **Accessible via USB** | ✅ Yes |
| **Visible in File Manager** | ✅ Yes (if "Show hidden files" enabled) |
| **File Format** | JSON |

---

## JSON File Content Example

```json
[
  {
    "id": "1234567890",
    "sender": "INDBNK",
    "body": "A/c *8625 debited Rs. 30.00 on 29-03-26 to BHAHAVATH M.",
    "timestamp": 1711755600000,
    "saved_at": 1711755605000,
    "status": "pending"
  },
  {
    "id": "0987654321",
    "sender": "INDBNK",
    "body": "A/c *8625 credited Rs. 5000.00",
    "timestamp": 1711752000000,
    "saved_at": 1711752005000,
    "status": "pending"
  }
]
```

---

## Steps to Find & View the File

### **On Android Phone:**
1. Open Files app → Look for `Android` folder
2. Navigate: `Android → data → com.kishore.expense_tracker → files → sms_data`
3. Open `sms_storage.json` with a text editor

### **On Windows Computer (via USB):**
1. Connect phone with USB cable
2. Open Windows Explorer
3. Go to: `This PC → Phone → Internal Storage → Android → data → com.kishore.expense_tracker → files → sms_data`
4. Right-click `sms_storage.json` → Open with Notepad

### **On Mac (via USB):**
1. Connect phone with USB cable
2. Use Android File Transfer app
3. Navigate to the path and open `sms_storage.json`

---

## Quick Reference

**To check the path in code:**
```dart
final path = await SMSStorageService.getStoragePath();
print('File location: $path');
```

**Output:** 
```
File location: /sdcard/Android/data/com.kishore.expense_tracker/files/sms_data/sms_storage.json
```

---

**This is the COMPLETE path where your JSON file is being saved!** ✅
