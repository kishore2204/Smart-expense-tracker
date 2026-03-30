# Deployment Guide - Run App & Backend Locally

Complete step-by-step guide to get the Expense Tracker app running on your machine.

## Table of Contents
1. [Quick Start](#quick-start)
2. [System Requirements](#system-requirements)
3. [Backend Setup](#backend-setup)
4. [Frontend Setup](#frontend-setup)
5. [Running the App](#running-the-app)
6. [Network Configuration](#network-configuration)
7. [Troubleshooting](#troubleshooting)
8. [Production Deployment](#production-deployment)

---

## Quick Start

### 30-Second Setup (If already installed)

```bash
# Terminal 1: Start Backend
cd e:/flutter/expense_tracker/backend
python main.py

# Terminal 2: Start Frontend
cd e:/flutter/expense_tracker
flutter run -d windows
```

**Expected Output**:
```
Backend: 
  * Running on http://192.168.2.108:8000

Frontend:
  ✓ App running on Windows
  ✓ Database initialized
  ✓ SMS permissions granted
```

---

## System Requirements

### Backend

- **Python**: 3.8 or higher
  ```bash
  python --version  # Verify installation
  ```

- **pip**: comes with Python
  ```bash
  pip --version
  ```

- **Required Libraries** (auto-installed):
  - Flask
  - Flask-CORS

### Frontend

- **Flutter SDK**: 3.10 or higher
  ```bash
  flutter --version
  ```

- **Android SDK** (for Android releases):
  - Android 24 or higher

- **Visual Studio 2019+** (for Windows app)

- **Dependencies** (auto-installed):
  - sqflite (SQLite database)
  - path_provider (file system access)
  - permission_handler (SMS permissions)
  - http (network requests)
  - intl (date/time formatting)

### Development Machine

- **OS**: Windows 10/11 (can also run on Linux/Mac)
- **RAM**: 4GB minimum (8GB recommended)
- **Disk Space**: 2GB for Flutter SDK + 500MB for project

---

## Backend Setup

### Step 1: Verify Python Installation

```bash
python --version
# Expected: Python 3.8.x or higher
```

If not installed, download from [python.org](https://www.python.org/)

### Step 2: Navigate to Backend Directory

```bash
cd e:/flutter/expense_tracker/backend
dir  # List files - should see main.py and requirements.txt
```

### Step 3: Install Dependencies

```bash
pip install -r requirements.txt

# Output should show:
# Successfully installed Flask-3.x.x Flask-CORS-4.x.x ...
```

**What gets installed**:
- **Flask** - Web framework
- **Flask-CORS** - Cross-Origin Resource Sharing
- **Werkzeug** - WSGI utility library

### Step 4: Start Backend Server

```bash
python main.py

# Expected output:
# * Serving Flask app 'main'
# * Debug mode: on
# * Running on http://0.0.0.0:8000
# * WARNING in use a production WSGI server instead
#
# [Device IP address will be shown]
# ✓ Backend running on http://192.168.2.108:8000
```

**Keep this terminal open** - Backend needs to stay running

### Verify Backend is Working

In a **second terminal/command prompt**:

```bash
# Test the /parse_sms endpoint
curl -X POST http://192.168.2.108:8000/parse_sms ^
  -H "Content-Type: application/json" ^
  -d "{\"body\":\"INDBNK: Debit Rs. 500.00 @ STARBUCKS on 20-Mar-26 14:30:00. Avl Bal: Rs. 25000.00\",\"timestamp\":1711000000000}"

# Expected response:
# {"amount":500.0,"type":"debit","party":"STARBUCKS","date":"2026-03-20","time":"14:30:00"}
```

If you see the JSON response, backend is working! ✓

---

## Frontend Setup

### Step 1: Verify Flutter Installation

```bash
flutter --version
# Expected: Flutter 3.10.0 or higher

flutter doctor -v
# Should show: ✓ Android toolchain / ✓ Visual Studio (for Windows)
```

If not installed, get Flutter from [flutter.dev](https://flutter.dev/docs/get-started/install)

### Step 2: Navigate to Frontend Directory

```bash
cd e:/flutter/expense_tracker
dir  # Should see lib/, android/, pubspec.yaml, etc.
```

### Step 3: Get Dependencies

```bash
flutter pub get

# Output should show:
# Running "flutter pub get" in expense_tracker...
# + http 1.1.0
# + sqflite 2.x.x
# + permission_handler 11.x.x
# [other dependencies...]
# Resolving dependencies... (1.5s)
# Got dependencies in 15.3s.
```

### Step 4: Configure Network IP

**IMPORTANT**: The app needs to connect to backend at `192.168.2.108:8000`

Check if this is your machine's IP:

```bash
ipconfig
# Look for IPv4 Address under your network connection
# Example: 192.168.2.108
```

**If IP is different**:

1. Edit [lib/screens/expense_tracker_home.dart](lib/screens/expense_tracker_home.dart#L1)
2. Find line with: `http://192.168.2.108:8000/parse_sms`
3. Replace IP with yours, for example:
   ```dart
   Uri.parse('http://192.168.1.100:8000/parse_sms'),
   ```

### Step 5: Check Device Connection

For **Windows App**:
```bash
flutter devices
# Should show: windows (desktop) • windows • windows-x64 • Windows 10/11
```

For **Android Phone** (optional):
1. Connect phone via USB
2. Enable USB Debugging in Settings
3. Run:
   ```bash
   flutter devices
   # Should show your device
   ```

---

## Running the App

### Option 1: Windows Desktop App

```bash
cd e:/flutter/expense_tracker

# Run with hot reload
flutter run -d windows

# Or specific target
flutter run --target=lib/main.dart -d windows
```

**Expected Output**:
```
Launching lib/main.dart on Windows in debug mode...
Initializing the Flutter engine took 234ms.
✓ Built build\windows\Runner.sln (14.2s)
✓ Built Windows application in build\windows\x64\runner (2.1s)

[App window opens]
```

**App Startup**:
1. Splash screen shows
2. Home screen loads
3. SMS detection starts automatically
4. Check "Processing..." status
5. Transactions appear in list

### Option 2: Android Phone

```bash
cd e:/flutter/expense_tracker

# Connect phone and run
flutter run

# Or force specific device
flutter run -d YOUR_DEVICE_ID
```

### Option 3: Release Build

For production/sharing:

```bash
# Windows release
flutter build windows --release

# Output: build\windows\runner\Release\expense_tracker.exe

# Android APK
flutter build apk --release

# Output: build/app/outputs/flutter-apk/app-release.apk
```

---

## Network Configuration

### Local Network Setup

```
┌─────────────────────────────────────────┐
│  Desktop/Laptop (192.168.2.108)        │
│  ┌─────────────────────────────────┐   │
│  │  Backend (Flask)                │   │
│  │  http://localhost:8000          │   │
│  └─────────────────────────────────┘   │
│                                         │
│  ┌─────────────────────────────────┐   │
│  │  Frontend (Flutter)             │   │
│  │  http://localhost:***           │   │
│  │  Connects to Backend on :8000   │   │
│  └─────────────────────────────────┘   │
└─────────────────────────────────────────┘
        ↑
        │ Local WiFi Network
        │
┌───────────────────────────────────────────┐
│  Android Phone (optional)                 │
│  ┌─────────────────────────────────────┐ │
│  │  Frontend (Flutter)                 │ │
│  │  Connects to Backend on              │ │
│  │  http://192.168.2.108:8000          │ │
│  └─────────────────────────────────────┘ │
└───────────────────────────────────────────┘
```

### Firewall Configuration

**Windows Firewall**:
1. Open Settings → Privacy & Security → Windows Defender Firewall
2. Click "Allow an app through firewall"
3. Find "Python" and enable for both Private/Public
4. Find "Flutter Runtime" and enable

**Or via PowerShell (Admin)**:
```powershell
netsh advfirewall firewall add rule name="Flask Backend" dir=in action=allow protocol=tcp localport=8000

netsh advfirewall firewall add rule name="Flutter App" dir=in action=allow protocol=tcp localport=all
```

### Network Connectivity Test

```bash
# Check if backend is reachable
ping 192.168.2.108
# Should get responses

# Check port 8000
netstat -an | findstr 8000
# Should show LISTENING

# Curl test
curl http://192.168.2.108:8000/parse_sms -v
# Should connect (even if 404, connection works)
```

---

## Troubleshooting

### Issue 1: Backend Won't Start

**Error**: `Address already in use`
```
OSError: [Errno 10048] Only one usage of each socket address 
(protocol/IP address/port) is normally permitted
```

**Solution**:
```bash
# Find process using port 8000
netstat -ano | findstr 8000

# Kill process (replace PID with actual number)
taskkill /PID 12345 /F

# Or use alternative port
export FLASK_ENV=development
python main.py  # Port 8001
```

### Issue 2: Frontend Can't Connect to Backend

**Error**: `SocketException: Failed host lookup for '192.168.2.108'`

**Solutions**:
1. **Check IP address**:
   ```bash
   ipconfig
   # Verify IP is 192.168.2.108
   ```

2. **Check network connectivity**:
   ```bash
   ping 192.168.2.108
   # Should get responses
   ```

3. **Check firewall**:
   ```bash
   netstat -an | findstr LISTENING
   # Python should be listening on 0.0.0.0:8000
   ```

4. **Update IP in code**:
   - Edit [lib/screens/expense_tracker_home.dart](lib/screens/expense_tracker_home.dart)
   - Change `192.168.2.108` to your actual IP

### Issue 3: SMS Permission Denied

**Error**: `PermissionHandler: READ_SMS permission denied`

**Solution** (Android):
1. Open app → Settings → Permissions → SMS
2. Enable "Allow" for Expense Tracker
3. Restart app

**Solution** (Windows):
- Not applicable - Windows doesn't have SMS permissions

### Issue 4: Database Lock Error

**Error**: `sqlite3.OperationalError: database is locked`

**Solution**:
```dart
// Restart app or run:
DatabaseService().initialize();
// This refreshes the database connection
```

Or delete corrupted database:
```bash
# Windows location:
%APPDATA%\com.example.expense_tracker\expense_tracker.db

# Delete and restart app - recreates database
```

### Issue 5: Slow SMS Processing

**Symptom**: Takes >1 minute to process 50 SMS

**Reasons**:
- Slow network (each SMS = ~300-500ms)
- 50 SMS × 400ms = ~20 seconds normal

**Solutions**:
1. Check network speed:
   ```bash
   ping -n 10 192.168.2.108
   # Average < 10ms is good
   ```

2. Restart backend and try again

3. Check CPU/Memory usage (Task Manager)

### Issue 6: Flutter Build Fails

**Error**: `Exception: Could not find the Flutter engine for Windows`

**Solution**:
```bash
flutter clean
flutter pub get
flutter run -d windows

# Or upgrade
flutter upgrade
```

### Issue 7: Dependencies Not Installing

**Error in Flutter Pub Get**:
```
ERROR: pub get failed (server unavailable)
```

**Solution**:
```bash
# Check internet connection
# Then retry:
flutter pub get --verbose

# Or clear cache:
flutter clean
flutter pub cache repair
flutter pub get
```

**Error in Python pip install**:
```
ERROR: Could not find a version that satisfies the requirement
```

**Solution**:
```bash
# Upgrade pip
python -m pip install --upgrade pip

# Retry
pip install -r requirements.txt --verbose
```

---

## Production Deployment

### Cloud Deployment Option 1: Heroku

```bash
# Note: Heroku free tier discontinued as of Nov 2022

# Alternative: Railway.app, Render.com
```

### Cloud Deployment Option 2: Azure

```bash
# Deploy Flask backend to Azure App Service
az webapp up --name expense-tracker-api --runtime "Python:3.11"

# Update Flutter app to new URL
# In lib/screens/expense_tracker_home.dart:
# Change: http://192.168.2.108:8000/parse_sms
# To: https://expense-tracker-api.azurewebsites.net/parse_sms
```

### Cloud Deployment Option 3: Docker

```dockerfile
# Dockerfile for backend
FROM python:3.11-slim

WORKDIR /app
COPY requirements.txt .
RUN pip install -r requirements.txt

COPY . .

CMD ["python", "main.py"]
```

Build and run:
```bash
docker build -t expense-tracker-backend .
docker run -p 8000:8000 expense-tracker-backend
```

### Mobile App Distribution

**Android**:
```bash
flutter build apk --release
# Share build/app/outputs/flutter-apk/app-release.apk
```

**Windows**:
```bash
flutter build windows --release
# Share build\windows\runner\Release\expense_tracker.exe
# Bundle with installer using MSIX
```

**iOS** (if using Mac):
```bash
flutter build ipa --release
# Upload to Apple App Store
```

### Environment Variables

For production, use environment variables:

```bash
# Create .env file
FLASK_ENV=production
FLASK_IP=0.0.0.0
FLASK_PORT=8000
CORS_ORIGINS=https://yourdomain.com

# Or export
export FLASK_ENV=production
export FLASK_PORT=8000
```

---

## Monitoring & Logs

### Backend Logs

```bash
# With verbose output (already enabled)
python main.py

# Log to file
python main.py > backend.log 2>&1

# View log file
type backend.log  # Windows
tail -f backend.log  # Linux/Mac
```

### Frontend Logs

```bash
# With verbose output
flutter run -v

# Specific log filter
flutter run -v 2>&1 | findstr "SMS\|Database\|API"

# Save to file
flutter run -v > app.log 2>&1
```

### Crash Reporting

For production, add Sentry:

```yaml
# pubspec.yaml
dependencies:
  sentry_flutter: ^7.0.0
```

```dart
// lib/main.dart
import 'package:sentry_flutter/sentry_flutter.dart';

void main() async {
  await SentryFlutter.init(
    (options) {
      options.dsn = 'https://YOUR_SENTRY_KEY@sentry.io/PROJECT_ID';
    },
    appRunner: () => runApp(const MyApp()),
  );
}
```

---

## Performance Optimization

### Backend

```python
# Use production WSGI server instead of Flask dev server
pip install gunicorn
gunicorn -w 4 -b 0.0.0.0:8000 main:app

# Enable caching
from flask_caching import Cache
cache = Cache(app, config={'CACHE_TYPE': 'simple'})

# Connection pooling
# Use better regex compilation
```

### Frontend

```dart
// Lazy load images
Image.asset('asset', cacheWidth: 100, cacheHeight: 100);

// Limit transaction list (pagination)
const pageSize = 50;

// Use const for widgets
const Text('Static text');  // Instead of Text('Static text')

// Debounce search
_searchDebounce = Debounce(Duration(milliseconds: 500), _search);
```

---

## Support & Resources

- **Flutter Docs**: https://flutter.dev/docs
- **Flask Docs**: https://flask.palletsprojects.com/
- **SQLFlite Docs**: https://github.com/tekartik/sqflite
- **Stack Overflow**: Tag [flutter], [flask]

---

**Last Updated**: March 30, 2026