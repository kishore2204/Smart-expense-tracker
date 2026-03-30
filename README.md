# SpendWise - Expense Tracker

A Flutter expense tracking application that automatically parses SMS banking messages to capture spending transactions, stores them locally, and provides detailed analytics.

## Features

- **Automatic SMS Parsing**: Automatically extracts transaction details (amount, type, party, date/time) from bank SMS
- **Manual Entry**: Add custom expenses with 12+ categories (Food & Dining, Entertainment, Transport, Shopping, Bills & Utilities, Rent/Housing, Healthcare, Education, Income, Cashback, etc) and description
- **Transaction Management**: Edit, delete, and categorize all transactions
- **SQLite Database**: Persistent local storage with no cloud dependency
- **Analytics Dashboard**: View spending by category for Today, This Week, and This Month
- **Visual Charts**: Horizontal bar charts with category breakdown and percentages
- **Smart Filtering**: Only processes SMS received after app installation

## Quick Start

### Prerequisites
- Flutter 3.24.3+
- Android SDK or Xcode (for iOS)
- Python 3.8+ (for backend)

### Installation

1. **Clone and setup Flutter**
```bash
cd expense_tracker
flutter pub get
```

2. **Start backend API**
```bash
cd backend
pip install -r requirements.txt
uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

3. **Run the app**
```bash
flutter run
```

**Important**: Update the backend IP address in `lib/screens/expense_tracker_home.dart` if deploying to a different network.

## How It Works

### SMS Processing Flow
1. User grants SMS read permission on first launch
2. App reads SMS messages from device
3. SMS from Indian Bank (INDBNK) are filtered
4. Messages sent to backend for parsing
5. Extracted data (amount, type, party, date) returned
6. Stored in SQLite database with auto-categorization
7. Duplicate prevention using SMS ID tracking

### Data Flow
```
Device SMS → Backend Parser (FastAPI) → SQLite Database → UI Display
```

## Project Structure

```
lib/
├── main.dart                          # App entry, theme, splash screen
├── screens/
│   ├── expense_tracker_home.dart      # Main screen, SMS processing
│   └── analytics_screen.dart          # Analytics dashboard
├── services/
│   ├── database_service.dart          # SQLite operations
│   └── sms_storage_service.dart       # Local storage helpers
├── widgets/
│   └── add_expense_dialog.dart        # Add/edit transaction dialog
└── data/
    └── TransactionFromMessage.dart    # SMS fetching & filtering

backend/
└── main.py                            # FastAPI /parse_sms endpoint

android/ & ios/                        # Platform-specific code
assets/                                # App icons (icon1.png, icon2_splash.png)
```

## Technology Stack

| Component | Technology |
|-----------|-----------|
| Frontend | Flutter 3.24.3 + Material Design 3 |
| Database | SQLite (sqflite) |
| HTTP | http package |
| Charts | fl_chart |
| Backend | FastAPI (Python) |
| Fonts | Google Fonts (Dosis) |
| Icons | flutter_launcher_icons, flutter_native_splash |

## Key Dependencies

```yaml
dependencies:
  http: ^0.13.6                    # API calls
  sqflite: ^2.3.0                  # SQLite database
  fl_chart: ^0.69.0                # Analytics charts
  google_fonts: ^4.0.4             # Typography
  permission_handler: ^11.4.0       # SMS permissions
  shared_preferences: ^2.2.2        # App metadata
  path_provider: ^2.1.1             # File paths
```

## SMS Parsing Details

The backend API accepts SMS messages and extracts:
- **Amount**: Regex pattern matching `Rs. XXX`
- **Type**: Detects "debited" (expense) or "credited" (income)
- **Party**: Merchant/sender name using pattern matching
- **Date & Time**: Converted from SMS timestamp

Parsed SMS are automatically categorized (Food & Dining, Transport, Shopping, Bills & Utilities, Healthcare, Education, Entertainment, Income, Cashback, etc.) and stored in database.

## Database Schema

Transactions table (v2 schema):
- id, type, amount, party, date, time
- category, description, source (sms/manual)
- timestamp, created_at, sms_id (duplicate prevention)

## Analytics

Three period-based views:
- **Today**: Current day spending by category
- **This Week**: Last 7 days aggregated
- **This Month**: Last 30 days aggregated

Each shows:
- Total amount spent
- Bar chart visualization (horizontally scrollable for many categories)
- Percentage breakdown per category

## Configuration

### Update Backend IP
Edit `lib/screens/expense_tracker_home.dart`:
```dart
Uri.parse('http://192.168.2.108:8000/parse_sms')
```
Change IP to match your backend server.

### Customize SMS Bank Filter
Edit `lib/data/TransactionFromMessage.dart`:
- Modify `filterINDBNKMessages()` to add other bank names
- Update backend regex patterns for different SMS formats

### Add Custom Categories
Edit `lib/screens/expense_tracker_home.dart`:
- Update `_categorizeTransaction()` merchant-to-category mapping

## Troubleshooting

| Issue | Solution |
|-------|----------|
| Backend unreachable | Verify IP, ensure backend running on port 8000 |
| SMS not appearing | Check SMS permission granted, verify INDBNK messages exist |
| Empty analytics | Ensure transactions in database with categories |
| Splash icon stretched | Already optimized with icon2_splash.png |

## Development Notes

- **Duplicate Prevention**: SMS ID + timestamp prevent processing same SMS twice
- **Installation Time**: Only SMS after app install are processed
- **Background Initialization**: SMS permission check runs in background to avoid UI blocking
- **Type Immutability**: SMS transactions have locked type; manual entries are editable
- **Auto-Categorization**: Simple but extensible, can be upgraded with ML

## Screenshots & UI

- **Home Screen**: Last 2 days transactions, today/week totals
- **Add/Edit Dialog**: Type selector, category, merchant, amount, description
- **Analytics Screen**: Three tabs with bar charts and category breakdown
- **Splash Screen**: Custom icon with black background, fast dismissal

## License

This project is open source and available for personal and commercial use.

## Version & Status

**Version**: 1.0.0  
**Status**: Production Ready  
**Last Updated**: March 30, 2026

---

**Note**: This is a personal expense tracker designed for individual use. Bank credentials are never stored; only parsed transaction data is kept locally.
