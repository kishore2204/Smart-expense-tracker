# 📂 How to Open & View Your JSON File

## The JSON File Location

```
/sdcard/Android/data/com.kishore.expense_tracker/files/sms_data/sms_storage.json
```

---

## ✅ Method 1: Via USB File Transfer (EASIEST - From Your Computer)

### **Steps:**

1. **Connect your Android phone to your computer via USB cable**
   - Use a data cable (not just charging cable)
   - On your phone, tap "Allow" when USB file transfer permission appears

2. **Open File Explorer on your computer**
   - Windows: Press `Windows Key + E` or open "This PC"
   - Mac: Open "Finder"

3. **Navigate to your phone storage**
   - Windows: Look for your phone under "This PC" 
   - Mac: Look under "Locations" in Finder
   - Click on your phone name

4. **Navigate to the folder:**
   ```
   Internal Storage 
   → Android 
   → data 
   → com.kishore.expense_tracker 
   → files 
   → sms_data
   ```

5. **Find and open the file:**
   - Look for: `sms_storage.json`
   - Double-click or right-click → Open with → Notepad / Text Editor

6. **View the JSON content:**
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

## ✅ Method 2: Via Android File Manager App (On Your Phone)

### **Steps:**

1. **Open the Files app on your phone**
   - Look for "Files", "File Manager", "My Files", or similar

2. **Look for the "Android" folder**
   - Scroll down to find it
   - Tap to open

3. **Navigate through folders:**
   ```
   Android 
   → data 
   → com.kishore.expense_tracker 
   → files 
   → sms_data
   ```

4. **Find sms_storage.json**
   - Tap the file to open it
   - It will open with a text editor or app chooser
   - Select any text editor to view

5. **View the content**
   - You'll see all your INDBNK SMS messages in JSON format

---

## ✅ Method 3: Via Terminal/ADB (For Developers)

### **On Windows:**

1. **Open Command Prompt or PowerShell**

2. **Run this command to copy file to your computer:**
   ```bash
   adb pull /sdcard/Android/data/com.kishore.expense_tracker/files/sms_data/sms_storage.json
   ```

3. **Open the file on your computer:**
   - The file will be in your current folder
   - Open with Notepad or any text editor

### **View the file directly (without copying):**
```bash
adb shell cat /sdcard/Android/data/com.kishore.expense_tracker/files/sms_data/sms_storage.json
```

Output:
```json
[
  {
    "id": "1234567890",
    "sender": "INDBNK",
    "body": "Your SMS message here",
    ...
  }
]
```

---

## ✅ Method 4: Via VS Code or Text Editor

### **Steps:**

1. **Install an Android file browser plugin in VS Code**
   - Extension: "Remote SSH" or "Android Tools"

2. **Connect to your Android device via ADB**

3. **Browse to the file path:**
   ```
   /sdcard/Android/data/com.kishore.expense_tracker/files/sms_data/sms_storage.json
   ```

4. **Open and view the JSON content**

---

## ✅ Method 5: In Your Flutter App (Code)

### **Add this code to print the file path and content:**

```dart
// In your app code
import 'package:expense_tracker/services/sms_storage_service.dart';

void showStorageInfo() async {
  // Get file path
  final path = await SMSStorageService.getStoragePath();
  print('File Path: $path');
  
  // Get and print messages
  final messages = await SMSStorageService.getStoredINDBNKMessages();
  print('Total Messages: ${messages.length}');
  
  // Print all messages
  await SMSStorageService.debugPrintStoredMessages();
}
```

**Output in console:**
```
📁 FULL FILE PATH: /sdcard/Android/data/com.kishore.expense_tracker/files/sms_data/sms_storage.json
Total messages: 2

[0]
  ID: 1234567890
  Sender: INDBNK
  Body: A/c *8625 debited Rs. 30.00...
  Timestamp: 1711755600000
  Saved At: 1711755605000
  Status: pending
```

---

## 📊 What You'll See Inside the JSON File

### **File Structure:**
```json
[
  {
    "id": "unique_hash_id",
    "sender": "INDBNK",
    "body": "Full SMS message text here",
    "timestamp": 1711755600000,
    "saved_at": 1711755605000,
    "status": "pending"
  },
  {
    "id": "another_hash_id",
    "sender": "INDBNK",
    "body": "Another SMS message here",
    "timestamp": 1711752000000,
    "saved_at": 1711752005000,
    "status": "pending"
  }
]
```

---

## 🎯 Quick Summary

| Method | Ease | How |
|--------|------|-----|
| **USB File Transfer** | ⭐⭐⭐⭐⭐ | Connect phone → File Explorer → Navigate → Open |
| **Phone File Manager** | ⭐⭐⭐⭐ | Open Files app → Navigate → Open |
| **ADB Command** | ⭐⭐⭐ | Terminal → `adb shell cat /sdcard/...` |
| **VS Code** | ⭐⭐ | Install extension → Connect → Browse |
| **In App Code** | ⭐⭐⭐⭐ | Call `debugPrintStoredMessages()` |

---

## ⚠️ Troubleshooting

### **"I can't find the Android folder"**
- Make sure you have "Show hidden files" enabled
- On Windows: View → Options → Show hidden files, folders, and drives
- On Mac: Cmd + Shift + .

### **"Permission denied"**
- Make sure you accepted USB file transfer permission on your phone
- Try reconnecting the USB cable

### **"File doesn't exist yet"**
- The file is created only after the app saves SMS messages
- Tap the message icon in the app to load SMS first
- Then the file will be created

### **"Can't open with Notepad"**
- Try opening with: Wordpad, VSCode, Sublime Text, or any text editor
- JSON files are plain text, any text editor works

---

## ✅ Recommended Way

**EASIEST METHOD:** Use USB File Transfer
1. Connect phone with USB cable
2. Open File Explorer on computer
3. Navigate: `Phone → Internal Storage → Android → data → com.kishore.expense_tracker → files → sms_data`
4. Double-click `sms_storage.json`
5. View the content!

---

**Choose the method that works best for you!** 📱
