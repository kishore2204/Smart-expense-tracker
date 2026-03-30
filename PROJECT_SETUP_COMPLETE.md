# Expense Tracker - Project Setup Complete ✓

## Overview
This is a Flutter-based **Smart Expense Tracker** application that automatically tracks expenses from SMS messages (INDBNK bank messages) and allows manual expense entries.

## Environment Status
- ✅ Flutter 3.24.3 installed
- ✅ Android SDK 35.0.0 configured
- ✅ All dependencies installed
- ✅ Build verified (APK built successfully)
- ✅ Android device detected and ready

## Key Technologies
- **Framework**: Flutter 3.5.3 Dart SDK
- **Platform**: Android (API 13+)
- **Storage**: JSON file storage + SharedPreferences
- **Permissions**: SMS Read permission

## Project Structure
```
expense_tracker/
├── lib/
│   ├── main.dart                          # App entry point
│   ├── screens/
│   │   └── expense_tracker_home.dart     # Main UI screen
│   ├── models/
│   │   └── transaction.dart              # Transaction data model
│   ├── widgets/
│   │   └── add_expense_dialog.dart       # Manual expense dialog
│   ├── services/
│   │   └── sms_storage_service.dart      # SMS JSON storage management
│   └── data/
│       └── TransactionFromMessage.dart   # SMS reading & filtering (MessageScraper class)
├── android/
│   └── app/
│       └── src/main/
│           ├── kotlin/.../MainActivity.kt # Android native SMS platform channel
│           └── AndroidManifest.xml        # SMS permission declaration
├── pubspec.yaml                           # Dependencies configuration
└── analysis_options.yaml                  # Lint rules

```

## Features Implemented

### 1. **SMS-Based Expense Tracking**
- Reads INDBNK SMS messages from device
- Filters messages received after app installation
- Automatically extracts transaction amount and merchant
- Falls back to mock data for testing when platform channel unavailable

### 2. **Manual Expense Entry**
- Add custom expenses with:
  - Amount
  - Merchant/Store name
  - Category (Food, Travel, Shopping, Others)
  - Optional description
- Real-time expense list display

### 3. **Expense Summary Dashboard**
- Today's total spending (₹)
- This week's total spending (₹)
- Transaction history with filtering by type (Debit/Credit)
- Date-time formatting (MMM dd, hh:mm a)

### 4. **Data Persistence**
- SMS storage in JSON file: `/sdcard/Android/data/com.kishore.expense_tracker/files/sms_data/sms_storage.json`
- Shared preferences for app metadata
- Duplicate message detection
- Status tracking (pending/processed)

### 5. **Permissions Management**
- SMS read permission request (Android 6+)
- Permission status checking
- Fallback to app settings if permanently denied

## Dependencies
```
intl: ^0.20.0                    # Date formatting
shared_preferences: ^2.2.2       # Local storage
permission_handler: ^11.4.0      # Permission management
path_provider: ^2.1.1            # File system paths
cupertino_icons: ^1.0.8          # iOS-style icons
flutter_lints: ^4.0.0            # Code analysis
```

## How to Run

### On Connected Android Device
```bash
# Install and run app on connected device
flutter run -v

# Or build debug APK first, then install
flutter build apk --debug
flutter install

# Run with logging
flutter run --verbose
```

### On Android Emulator
```bash
# List available emulators
flutter emulators

# Run on specific emulator
flutter run -d <emulator_id>
```

### Release Build
```bash
# Build release APK
flutter build apk --release

# Output: build/app/outputs/flutter-apk/app-release.apk
```

## Development Features

### Debug Mode
- Print statements for SMS retrieval and filtering
- Mock SMS data available for testing
- Installation time tracking
- Message ID generation for deduplication

### Storage Paths
**On Device:**
- SMS Storage: `/sdcard/Android/data/com.kishore.expense_tracker/files/sms_data/sms_storage.json`
- Shared Preferences: Internal app storage (managed by SharedPreferences)

**Access from PC:**
1. USB File Transfer: Connect phone → Navigate to `Android/data/com.kishore.expense_tracker/files/sms_data/`
2. Android Studio: Device Explorer view
3. ADB command: `adb pull /sdcard/Android/data/com.kishore.expense_tracker/files/sms_data/sms_storage.json`

## Android Configuration

### Platform Channel
- **Channel Name**: `com.kishore.expense_tracker/sms`
- **Method**: `getSMS()` - Returns List<Map> of SMS messages

### AndroidManifest.xml Permissions
- `android.permission.READ_SMS` - Read device SMS messages
- `android.hardware.telephony` - Optional telephony feature

### Gradle Configuration
- **minSdk**: Flutter's default (usually 21)
- **targetSdk**: Flutter's default (usually 34)
- **compileSdk**: 35
- **Namespace**: `com.kishore.expense_tracker`

## Lint Warnings (Non-Critical)
The following lint warnings exist but don't prevent execution:
- File naming convention: `TransactionFromMessage.dart` → should be `transaction_from_message.dart`
- Production print statements (informational, can be removed)
- Unnecessary `late` modifier in one location

These can be fixed without breaking functionality.

## Common Commands

```bash
# Clean project
flutter clean

# Get latest dependencies
flutter pub get

# Run code analysis
flutter analyze

# Run tests
flutter test

# Generate coverage report
flutter test --coverage

# Profile app performance
flutter run --profile
```

## Performance Notes
- SMS filtering happens on main isolate (consider moving to separate isolate for large datasets)
- JSON file I/O operations are async (non-blocking)
- UI rebuilds use setState() (consider Provider/Riverpod for complex state management)

## Security Notes
- SMS permission includes read access to all SMS messages
- JSON storage is in app-specific directory (not world-readable by default)
- SharedPreferences data is encrypted (depends on OS)
- No sensitive data hardcoding (API keys, tokens)

## Next Steps for Enhancement
1. Parse INDBNK SMS text to extract amount and merchant
2. Connect to Python backend (`backend/main.py`) for advanced analysis
3. Implement sync with cloud storage
4. Add data export (CSV/Excel)
5. Add expense categories with custom icons
6. Implement recurring expense tracking
7. Add budget limits and alerts

## Troubleshooting

### SMS Permission Not Granted
```
Solution: Manually grant SMS permission in:
Settings → Apps → Expense Tracker → Permissions → SMS → Allow
```

### Platform Channel Error
```
Error: com.kishore.expense_tracker/sms not found
Solution: Update MainActivity.kt channel name or use mock SMS
```

### Build Failure
```bash
# Clear Flutter cache
flutter clean

# Rebuild dependencies
flutter pub get

# Verify Android SDK
flutter doctor

# Check Gradle
cd android && ./gradlew clean
```

### Device Not Detected
```bash
# List connected devices
flutter devices

# Enable USB debugging on phone
# Reconnect USB cable
# Authorize connection on phone
```

## Build Artifacts
- **Debug APK**: `build/app/outputs/flutter-apk/app-debug.apk`
- **Release APK**: `build/app/outputs/flutter-apk/app-release.apk`
- **AAB Bundle**: `build/app/outputs/bundle/release/app-release.aab` (for Play Store)

## Version Info
- Flutter: 3.24.3 (stable)
- Dart: 3.5.3
- Android Target: API 33+
- Minimum Android: Depends on Flutter (usually API 21+)

---
**Setup Date**: March 29, 2026
**Status**: ✅ Ready to Run
**Next Action**: Connect Android device and run `flutter run`
