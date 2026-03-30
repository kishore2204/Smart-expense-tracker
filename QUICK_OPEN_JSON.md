# 🔥 QUICK REFERENCE - Open JSON File

## The File
```
Name: sms_storage.json
Location: /sdcard/Android/data/com.kishore.expense_tracker/files/sms_data/
Full Path: /sdcard/Android/data/com.kishore.expense_tracker/files/sms_data/sms_storage.json
```

---

## 5 Ways to Open It

### **1️⃣ USB File Transfer (EASIEST)**
```
1. Connect phone with USB cable
2. File Explorer → Your Phone → Internal Storage
3. Navigate: Android → data → com.kishore.expense_tracker → files → sms_data
4. Double-click sms_storage.json
5. View in text editor
```

### **2️⃣ Phone File Manager**
```
1. Open Files app on phone
2. Tap: Android → data → com.kishore.expense_tracker → files → sms_data
3. Tap: sms_storage.json
4. Select text editor to open
```

### **3️⃣ ADB Command (Copy to Computer)**
```bash
adb pull /sdcard/Android/data/com.kishore.expense_tracker/files/sms_data/sms_storage.json
```
Then open the file with any text editor.

### **4️⃣ ADB Command (View Directly)**
```bash
adb shell cat /sdcard/Android/data/com.kishore.expense_tracker/files/sms_data/sms_storage.json
```
Content displays in terminal.

### **5️⃣ In Your App (Dart Code)**
```dart
await SMSStorageService.debugPrintStoredMessages();
```
Prints to console with file path and all messages.

---

## File Content

```json
[
  {
    "id": "1234567890",
    "sender": "INDBNK",
    "body": "A/c *8625 debited Rs. 30.00...",
    "timestamp": 1711755600000,
    "saved_at": 1711755605000,
    "status": "pending"
  }
]
```

---

## ✅ Recommended (EASIEST)

**USB File Transfer Method:**
1. Connect phone to PC via USB
2. Open File Explorer
3. Go to: `Phone → Internal Storage → Android → data → com.kishore.expense_tracker → files → sms_data`
4. Double-click `sms_storage.json`
5. View! ✅

---

**Need help? Check detailed guides:**
- `HOW_TO_OPEN_JSON_FILE.md` - Full guide with all methods
- `VISUAL_GUIDE_OPEN_JSON.md` - Step-by-step with visuals
