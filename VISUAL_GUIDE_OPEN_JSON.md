# 📸 Visual Step-by-Step Guide to Open JSON File

## 🏆 EASIEST WAY: USB File Transfer

### **Step 1: Connect Your Phone**
```
USB Cable
   ↓
Android Phone ←→ Computer
   ↓
When prompted on phone: Tap "Allow" for USB file transfer
```

---

### **Step 2: Open File Explorer on Computer**

**Windows:**
- Press: `Windows Key + E`
- Or: Click "This PC" on desktop

**Mac:**
- Press: `Cmd + Space` → Type "Finder" → Open

---

### **Step 3: Find Your Phone**

**Windows File Explorer:**
```
This PC
├── C: (Drive)
├── D: (Drive)
└── SM A515F (Your Phone) ← Click here
    └── Internal Storage
```

**Mac Finder:**
```
Finder
├── Locations
└── SM A515F (Your Phone) ← Click here
    └── Internal Storage
```

---

### **Step 4: Navigate to the Folder**

**Click through these folders in order:**

```
Your Phone
└── Internal Storage
    └── Android
        └── data
            └── com.kishore.expense_tracker
                └── files
                    └── sms_data
```

**Visual representation:**
```
📱 Internal Storage
 ├── Android
 │   └── data
 │       └── com.kishore.expense_tracker
 │           └── files
 │               └── sms_data
 │                   └── sms_storage.json ← HERE!
 ├── Download
 ├── Documents
 └── ...
```

---

### **Step 5: Open the JSON File**

**You should see:**
```
📁 sms_data
├── sms_storage.json ← Double-click this!
```

**Double-click the file or:**
- Right-click → "Open with" → Select a text editor
  - Notepad
  - Wordpad
  - VSCode
  - Any text editor

---

### **Step 6: View the Content**

The file will open showing:

```json
[
  {
    "id": "1234567890",
    "sender": "INDBNK",
    "body": "A/c *8625 debited Rs. 30.00 on 29-03-26",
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

✅ **Done! You can now see all your INDBNK SMS messages!**

---

## 📱 From Your Android Phone

### **Step 1: Open Files App**
```
Home Screen
└── Files (or File Manager / My Files)
```

### **Step 2: Navigate to Android Folder**
```
Files App
├── Internal Storage
│   └── Android ← Tap here
```

### **Step 3: Go Through Folders**
```
Android
├── data ← Tap
│   ├── com.kishore.expense_tracker ← Tap
│   │   ├── files ← Tap
│   │   │   └── sms_data ← Tap
│   │   │       └── sms_storage.json ← Tap to open!
```

### **Step 4: View**
```
Tap on sms_storage.json
↓
Choose to open with Text Editor / Notes app
↓
See your SMS data in JSON format
```

---

## 🖥️ From Your Computer (Alternative)

### **Method A: Via Command Line**

**Windows Command Prompt:**
```
1. Open: Start → cmd
2. Type: adb pull /sdcard/Android/data/com.kishore.expense_tracker/files/sms_data/sms_storage.json
3. File downloaded to current folder
4. Open with any text editor
```

**Mac/Linux Terminal:**
```
1. Open: Terminal
2. Type: adb pull /sdcard/Android/data/com.kishore.expense_tracker/files/sms_data/sms_storage.json
3. File downloaded
4. Open with any text editor
```

### **Method B: View Without Downloading**

```
Command: adb shell cat /sdcard/Android/data/com.kishore.expense_tracker/files/sms_data/sms_storage.json

Output: [Your JSON data here...]
```

---

## 🎯 Complete Path Reference

```
/sdcard/Android/data/com.kishore.expense_tracker/files/sms_data/sms_storage.json
```

**Breakdown:**
```
/ = Root
sdcard = Phone storage
Android/data = App data folder
com.kishore.expense_tracker = Your app
files = Files folder
sms_data = Storage folder
sms_storage.json = Your JSON file
```

---

## ✅ What You Should See

### **File Content Example:**

**If 2 messages stored:**
```json
[
  {
    "id": "123456",
    "sender": "INDBNK",
    "body": "SMS text 1",
    "timestamp": 1711755600000,
    "saved_at": 1711755605000,
    "status": "pending"
  },
  {
    "id": "654321",
    "sender": "INDBNK",
    "body": "SMS text 2",
    "timestamp": 1711752000000,
    "saved_at": 1711752005000,
    "status": "pending"
  }
]
```

**If no messages:**
```json
[]
```

---

## 🚨 If You Can't Find It

### **Problem: "I don't see the Android folder"**
**Solution:**
- Enable "Show hidden files"
- Windows: View → Show hidden files
- Mac: Cmd + Shift + .
- Then navigate again

### **Problem: "File doesn't exist"**
**Solution:**
- Open your Flutter app
- Tap the message icon to load SMS
- App will create the file
- Then try again

### **Problem: "Permission denied"**
**Solution:**
- Disconnect USB cable
- Reconnect it
- On phone: Tap "Allow" USB file transfer
- Try again

---

## 🎊 You're Done!

Once you open the file, you'll see:
- All your INDBNK SMS messages
- In JSON format
- Organized with IDs, sender, body, timestamp, and status
- Ready to use or export!

---

**Choose the easiest method for you and open the file!** 📂
