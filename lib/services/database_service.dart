import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseService {
  static const String _databaseName = 'expense_tracker.db';
  static const String _tableName = 'transactions';
  static const int _databaseVersion = 2;

  static late Database _database;

  static Future<void> initDatabase() async {
    final databasePath = await getDatabasesPath();
    final dbPath = join(databasePath, _databaseName);

    _database = await openDatabase(
      dbPath,
      version: _databaseVersion,
      onCreate: _createTable,
      onUpgrade: _upgradeDatabase,
    );
    print('✓ Database initialized at: $dbPath');
    
    // Fix any manual transactions that were incorrectly marked as 'credit'
    await fixManualTransactionTypes();
  }

  static Future<void> _createTable(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $_tableName (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        party TEXT NOT NULL,
        date TEXT NOT NULL,
        time TEXT NOT NULL,
        category TEXT,
        description TEXT,
        source TEXT NOT NULL,
        timestamp INTEGER NOT NULL,
        created_at INTEGER NOT NULL,
        sms_id TEXT
      )
    ''');
    print('✓ Table created: $_tableName');
  }

  static Future<void> _upgradeDatabase(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Add description column to existing database
      try {
        await db.execute('ALTER TABLE $_tableName ADD COLUMN description TEXT');
        print('✓ Added description column to existing table');
      } catch (e) {
        print('⚠️ Description column may already exist: $e');
      }
    }
    print('Database upgraded from $oldVersion to $newVersion');
  }

  /// Insert a single transaction
  static Future<int> insertTransaction(Map<String, dynamic> transaction) async {
    transaction['created_at'] = DateTime.now().millisecondsSinceEpoch;
    return await _database.insert(_tableName, transaction);
  }

  /// Insert multiple transactions (batch insert)
  static Future<void> insertMultipleTransactions(List<Map<String, dynamic>> transactions) async {
    final batch = _database.batch();
    for (var txn in transactions) {
      txn['created_at'] = DateTime.now().millisecondsSinceEpoch;
      batch.insert(_tableName, txn);
    }
    await batch.commit();
    print('✓ Inserted ${transactions.length} transactions');
  }

  /// Get all transactions, ordered by timestamp descending (newest first)
  static Future<List<Map<String, dynamic>>> getTransactions() async {
    final result = await _database.query(
      _tableName,
      orderBy: 'timestamp DESC',
    );
    return result;
  }

  /// Get transactions by date range
  static Future<List<Map<String, dynamic>>> getTransactionsByDateRange(
    DateTime startDate,
    DateTime endDate,
  ) async {
    final startStr = startDate.toIso8601String().split('T')[0];
    final endStr = endDate.toIso8601String().split('T')[0];

    final result = await _database.query(
      _tableName,
      where: 'date BETWEEN ? AND ?',
      whereArgs: [startStr, endStr],
      orderBy: 'timestamp DESC',
    );
    return result;
  }

  /// Get transactions by type (debit/credit)
  static Future<List<Map<String, dynamic>>> getTransactionsByType(String type) async {
    final result = await _database.query(
      _tableName,
      where: 'type = ?',
      whereArgs: [type],
      orderBy: 'timestamp DESC',
    );
    return result;
  }

  /// Get total spent for today
  static Future<double> getTotalSpentToday() async {
    final today = DateTime.now();
    final dateStr = today.toIso8601String().split('T')[0];

    final result = await _database.rawQuery(
      'SELECT SUM(amount) as total FROM $_tableName WHERE type = ? AND date = ?',
      ['debit', dateStr],
    );

    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  /// Get total spent for this week
  static Future<double> getTotalSpentThisWeek() async {
    final now = DateTime.now();
    final weekAgo = now.subtract(const Duration(days: 7));

    final result = await _database.rawQuery(
      'SELECT SUM(amount) as total FROM $_tableName WHERE type = ? AND timestamp BETWEEN ? AND ?',
      ['debit', weekAgo.millisecondsSinceEpoch, now.millisecondsSinceEpoch],
    );

    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  /// Get spending by date (for analytics)
  static Future<Map<String, double>> getSpendingByDate() async {
    final result = await _database.rawQuery(
      'SELECT date, SUM(amount) as total FROM $_tableName WHERE type = ? GROUP BY date ORDER BY date DESC',
      ['debit'],
    );

    final Map<String, double> spendingMap = {};
    for (var row in result) {
      spendingMap[row['date'] as String] = (row['total'] as num).toDouble();
    }
    return spendingMap;
  }

  /// Check if transaction is duplicate (same amount, party, date, time)
  static Future<bool> isDuplicate({
    required String party,
    required double amount,
    required String date,
    required String time,
  }) async {
    final result = await _database.query(
      _tableName,
      where: 'party = ? AND amount = ? AND date = ? AND time = ?',
      whereArgs: [party, amount, date, time],
    );
    return result.isNotEmpty;
  }

  /// Check if SMS already parsed (by SMS ID)
  static Future<bool> isSmsAlreadyParsed(String smsId) async {
    final result = await _database.query(
      _tableName,
      where: 'sms_id = ?',
      whereArgs: [smsId],
    );
    return result.isNotEmpty;
  }

  /// Update a transaction by ID
  static Future<void> updateTransaction(int id, Map<String, dynamic> updates) async {
    await _database.update(
      _tableName,
      updates,
      where: 'id = ?',
      whereArgs: [id],
    );
    print('✓ Updated transaction with ID: $id');
  }

  /// Delete a transaction by ID
  static Future<void> deleteTransaction(int id) async {
    await _database.delete(
      _tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
    print('✓ Deleted transaction with ID: $id');
  }

  /// Delete all transactions
  static Future<void> deleteAllTransactions() async {
    await _database.delete(_tableName);
    print('✓ Deleted all transactions');
  }

  /// Get transaction count
  static Future<int> getTransactionCount() async {
    final result = await _database.rawQuery('SELECT COUNT(*) as count FROM $_tableName');
    return result.first['count'] as int;
  }

  /// Get spending by category for today (only debits)
  static Future<Map<String, double>> getSpendingByCategory({
    required String period, // 'today', 'week', 'month'
  }) async {
    final now = DateTime.now();
    String whereCondition = "type = 'debit'";
    
    if (period == 'today') {
      final today = DateTime(now.year, now.month, now.day);
      final dateStr = today.toString().split(' ')[0];
      whereCondition += " AND date = '$dateStr'";
    } else if (period == 'week') {
      final weekAgo = now.subtract(const Duration(days: 7));
      final weekAgoStr = weekAgo.toString().split(' ')[0];
      final todayStr = now.toString().split(' ')[0];
      whereCondition += " AND date >= '$weekAgoStr' AND date <= '$todayStr'";
    } else if (period == 'month') {
      final monthStart = DateTime(now.year, now.month, 1);
      final monthStartStr = monthStart.toString().split(' ')[0];
      final todayStr = now.toString().split(' ')[0];
      whereCondition += " AND date >= '$monthStartStr' AND date <= '$todayStr'";
    }

    final result = await _database.rawQuery(
      'SELECT category, SUM(amount) as total FROM $_tableName WHERE $whereCondition GROUP BY category',
    );

    print('📊 Query for $period: $whereCondition');
    print('📊 Raw results: $result');

    Map<String, double> spending = {};
    for (var row in result) {
      final category = row['category'] as String? ?? 'Unassigned';
      final total = (row['total'] as num?)?.toDouble() ?? 0.0;
      spending[category] = total;
      print('  - Category: $category, Total: $total');
    }

    print('📊 Final spending map: $spending');
    return spending;
  }

  /// Get transactions from last N days
  static Future<List<Map<String, dynamic>>> getTransactionsFromLastDays(int days) async {
    final now = DateTime.now();
    final daysAgo = now.subtract(Duration(days: days));
    final daysAgoStr = daysAgo.toString().split(' ')[0];
    final todayStr = now.toString().split(' ')[0];

    final result = await _database.query(
      _tableName,
      where: "date >= ? AND date <= ?",
      whereArgs: [daysAgoStr, todayStr],
      orderBy: 'timestamp DESC',
    );

    return result;
  }

  /// Debug: Get all transactions with full details
  static Future<void> debugPrintAllTransactions() async {
    final result = await _database.query(_tableName, orderBy: 'timestamp DESC');
    print('\n=== ALL TRANSACTIONS IN DATABASE ===');
    print('Total transactions: ${result.length}');
    for (var txn in result) {
      print('ID: ${txn['id']}, Category: ${txn['category']}, Amount: ${txn['amount']}, Date: ${txn['date']}, Type: ${txn['type']}, Party: ${txn['party']}');
    }
    print('=== END ===\n');
  }

  /// Fix: Convert manual transactions marked as 'credit' to 'debit'
  static Future<void> fixManualTransactionTypes() async {
    try {
      await _database.rawUpdate(
        'UPDATE $_tableName SET type = ? WHERE source = ? AND type = ?',
        ['debit', 'manual', 'credit'],
      );
      print('✓ Fixed manual transaction types');
    } catch (e) {
      print('⚠️ Error fixing transaction types: $e');
    }
  }

  /// Close database
  static Future<void> closeDatabase() async {
    await _database.close();
    print('✓ Database closed');
  }
}
