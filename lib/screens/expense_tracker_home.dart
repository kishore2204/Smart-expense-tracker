import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/transaction.dart';
import '../widgets/add_expense_dialog.dart';
import '../data/TransactionFromMessage.dart';
import '../services/sms_storage_service.dart';
import '../services/database_service.dart';
import '../services/parsing_service.dart';
import '../constants/category_constants.dart';
import 'analytics_screen.dart';

class ExpenseTrackerHome extends StatefulWidget {
  const ExpenseTrackerHome({super.key});

  @override
  State<ExpenseTrackerHome> createState() => _ExpenseTrackerHomeState();
}

class _ExpenseTrackerHomeState extends State<ExpenseTrackerHome> {
  final List<Transaction> transactions = Transaction.transactionList;
  late List<Map<String, dynamic>> dbTransactions = [];
  double todayTotal = 0.0;
  double weekTotal = 0.0;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTransactionsFromDatabase();
  }

  /// Load transactions from last 2 days from database on app start
  Future<void> _loadTransactionsFromDatabase() async {
    try {
      final dbTxns = await DatabaseService.getTransactionsFromLastDays(2);
      
      // Normalize all categories to ensure they match dropdown values
      // Create new list to avoid read-only error
      final normalizedTxns = dbTxns.map((txn) {
        final normalized = Map<String, dynamic>.from(txn);
        normalized['category'] = CategoryConstants.normalize(txn['category']);
        return normalized;
      }).toList();
      
      final today = await DatabaseService.getTotalSpentToday();
      final week = await DatabaseService.getTotalSpentThisWeek();
      
      if (!mounted) return;
      setState(() {
        dbTransactions = normalizedTxns;
        todayTotal = today;
        weekTotal = week;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
    }
  }

  double getTotalSpentToday() {
    return todayTotal;
  }

  double getTotalSpentThisWeek() {
    return weekTotal;
  }

  void _showAddExpenseDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AddExpenseDialog(
        onSave: (amount, category, description, merchant, type) async {
          try {
            // Validate amount
            if (amount <= 0) {
              throw Exception('Amount must be greater than 0');
            }
            if (merchant.isEmpty) {
              throw Exception('Merchant name is required');
            }

            final transaction = {
              'type': type,
              'amount': amount,
              'party': merchant,
              'date': DateFormat('yyyy-MM-dd').format(DateTime.now()),
              'time': DateFormat('HH:mm:ss').format(DateTime.now()),
              'category': category,
              'description': description,
              'source': 'manual',
              'timestamp': DateTime.now().millisecondsSinceEpoch,
            };

            // Insert to database
            final id = await DatabaseService.insertTransaction(transaction);

            // Close the dialog using the correct context
            if (mounted && dialogContext.mounted) {
              Navigator.pop(dialogContext);
            }

            // Small delay to allow dialog to close before reloading UI
            await Future.delayed(const Duration(milliseconds: 100));

            // Reload transactions from database
            await _loadTransactionsFromDatabase();
            
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('Transaction added successfully'),
                backgroundColor: Colors.green,
                duration: const Duration(seconds: 2),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            );
          } catch (e) {
            if (!mounted) return;
            
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error: $e'),
                backgroundColor: Colors.red,
                duration: const Duration(seconds: 2),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            );
          }
        },
      ),
    );
  }

  /// Edit existing transaction
  void _showEditTransactionDialog(Map<String, dynamic> txn) {
    showDialog(
      context: context,
      builder: (dialogContext) => AddExpenseDialog(
        isEditing: true,
        transactionData: txn,
        onSave: (amount, category, description, merchant, type) async {
          try {
            // Update transaction in database - now can also change the type
            await DatabaseService.updateTransaction(
              txn['id'],
              {
                'type': type,
                'amount': amount,
                'party': merchant,
                'category': category,
                'description': description,
              },
            );

            // Close dialog using the dialog context
            if (mounted) {
              Navigator.pop(dialogContext);
            }
            
            // Reload transactions from database
            await _loadTransactionsFromDatabase();
            
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('Transaction updated successfully'),
                backgroundColor: Colors.green,
                duration: const Duration(seconds: 2),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            );
          } catch (e) {
            if (!mounted) return;
            Navigator.pop(context);
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error: $e'),
                backgroundColor: Colors.red,
                duration: const Duration(seconds: 2),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            );
          }
        },
      ),
    );
  }

  /// Parse loaded SMS through HYBRID system (API or Local fallback) and add to database
  Future<void> _parseSMSMessages(List<dynamic> smsMessages) async {
    try {
      int parsedCount = 0;
      
      for (var sms in smsMessages) {
        try {
          // Check if SMS already parsed
          if (await DatabaseService.isSmsAlreadyParsed(sms['id'].toString())) {
            continue;
          }
          
          // Use HYBRID parsing service (API or fallback to local)
          final parsed = await ParsingService.parseTransaction(
            body: sms['body'],
            timestamp: sms['timestamp'].toString(),
          );
          
          // Insert to database
          await DatabaseService.insertTransaction({
            'type': parsed['type'],
            'amount': (parsed['amount'] as num).toDouble(),
            'party': parsed['party'],
            'date': parsed['date'],
            'time': parsed['time'],
            // Normalize category to ensure it matches dropdown values
            'category': CategoryConstants.normalize(parsed['category'] ?? 'Others'),
            'source': parsed['source'] ?? 'sms', // Track if API or local
            'timestamp': sms['timestamp'],
            'sms_id': sms['id'].toString(),
          });
          
          parsedCount++;
          
        } catch (e) {
          // Continue with next SMS on parse error
        }
      }
      
      if (!mounted) return;
      
      // Reload transactions from database
      await _loadTransactionsFromDatabase();
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Parsed $parsedCount SMS messages'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    } catch (e) {
    }
  }

  /// Get app installation time from SharedPreferences
  Future<int> _getAppInstallationTime() async {
    final pref = await SharedPreferences.getInstance();
    return pref.getInt('appInstallationTime') ?? DateTime.now().millisecondsSinceEpoch;
  }

  /// Load SMS from device, parse through API, and mark as processed
  void _loadSMSMessages() async {
    try {
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Dialog(
          child: Padding(
            padding: EdgeInsets.all(20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Fetching SMS...'),
              ],
            ),
          ),
        ),
      );

      // Step 1: Load new SMS from device and save to JSON
      await MessageScraper.loadAndFilterINDBNKMessages();
      
      // Step 2: Get stored messages WITH status field
      final storedMessages = await SMSStorageService.getStoredINDBNKMessages();
      
      // Step 3: Filter for unprocessed messages
      final unprocessedMessages = storedMessages
          .where((msg) => msg['status'] != 'processed')
          .toList();

      if (!mounted) return;
      Navigator.pop(context);

      if (unprocessedMessages.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('No new SMS messages to process'),
            backgroundColor: Colors.grey,
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        );
        return;
      }

      // Step 4: Parse unprocessed messages through API
      await _parseSMSMessages(unprocessedMessages);
      
      // Step 5: Update lastReadTime to app installation time
      final pref = await SharedPreferences.getInstance();
      final appInstallTime = pref.getInt('appInstallationTime') ?? DateTime.now().millisecondsSinceEpoch;
      await pref.setInt('lastReadTime', appInstallTime);

      // Step 6: Mark messages as processed
      final msgIds = unprocessedMessages.map((m) => m['id'].toString()).toList();
      await MessageScraper.markAsProcessed(msgIds);

    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text(
            'SpendWise',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          elevation: 2,
          backgroundColor: const Color(0xFF6D5FA8),
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'SpendWise',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        elevation: 2,
        backgroundColor: const Color(0xFF6D5FA8),
        actions: [
          // Load SMS Button
          IconButton(
            icon: const Icon(Icons.messenger, size: 24),
            tooltip: 'Load SMS',
            onPressed: _loadSMSMessages,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Summary Section with Gradient
              Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6D5FA8), Color(0xFF8B7BB8)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color.fromARGB(255, 57, 47, 86).withOpacity(0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Today',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.white70,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '₹${getTotalSpentToday().toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text(
                                'This Week',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.white70,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '₹${getTotalSpentThisWeek().toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
              // Transactions Title with transaction count
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Transactions',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8DFF5),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${dbTransactions.length}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF6D5FA8),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Add Expense Card (First in Stack)
              GestureDetector(
                onTap: _showAddExpenseDialog,
                child: Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  margin: const EdgeInsets.only(bottom: 12),
                  color: const Color(0xFFF3F0F9),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_circle_outline,
                          color: Color(0xFF6D5FA8),
                          size: 24,
                        ),
                        SizedBox(width: 12),
                        Text(
                          'Add Expense',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF6D5FA8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // Transactions List
              dbTransactions.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 60.0),
                        child: Column(
                          children: [
                            const SizedBox(height: 16),
                            Text(
                              'No transactions yet',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey.shade400,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Add or load SMS to get started',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade400,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: dbTransactions.length,
                      itemBuilder: (context, index) {
                        final txn = dbTransactions[index];
                        final isDebit = txn['type'] == 'debit';
                        // SMS if source is NOT 'manual' (could be 'api', 'local', 'fallback', or 'sms')
                        final isSms = txn['source'] != null && txn['source'] != 'manual';
                        
                        return GestureDetector(
                          onTap: () => _showEditTransactionDialog(txn),
                          child: Card(
                            elevation: 2,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: isDebit ? Colors.red.shade200 : Colors.green.shade200,
                                width: isSms ? 2 : 1,
                              ),
                            ),
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      // Party name
                                      Text(
                                        txn['party'] ?? 'Unknown',                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.black87,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      // Date and time
                                      Text(
                                        '${txn['date'] ?? ''} ${txn['time'] ?? ''}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      // Type and Source badges
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isDebit
                                                  ? Colors.red.shade50
                                                  : Colors.green.shade50,
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              isDebit ? 'DEBIT' : 'CREDIT',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: isDebit
                                                    ? Colors.red.shade700
                                                    : Colors.green.shade700,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isSms
                                                  ? Colors.purple.shade50
                                                  : Colors.blue.shade50,
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              isSms ? 'SMS' : 'MANUAL',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: isSms
                                                    ? Colors.purple.shade700
                                                    : Colors.blue.shade700,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.orange.shade50,
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              txn['category']?.toString().toUpperCase() ?? 'UNASSIGNED',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: Colors.orange.shade700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 20),
                                // Amount and Delete Button
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '${isDebit ? '-' : '+'}₹${(txn['amount'] as num).toStringAsFixed(2)}',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: isDebit ? Colors.red.shade700 : Colors.green.shade700,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    // Delete button
                                    GestureDetector(
                                      onTap: () {
                                        showDialog(
                                          context: context,
                                          builder: (ctx) => AlertDialog(
                                            title: const Text('Delete Transaction'),
                                            content: const Text('Are you sure you want to delete this transaction?'),
                                            actions: [
                                              TextButton(
                                                onPressed: () => Navigator.pop(ctx),
                                                child: const Text('Cancel'),
                                              ),
                                              TextButton(
                                                onPressed: () async {
                                                  Navigator.pop(ctx);
                                                  try {
                                                    await DatabaseService.deleteTransaction(txn['id']);
                                                    if (!mounted) return;
                                                    ScaffoldMessenger.of(context).showSnackBar(
                                                      SnackBar(
                                                        content: const Text('Transaction deleted'),
                                                        backgroundColor: Colors.red,
                                                        duration: const Duration(seconds: 2),
                                                        behavior: SnackBarBehavior.floating,
                                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                                      ),
                                                    );
                                                    await _loadTransactionsFromDatabase();
                                                  } catch (e) {
                                                    if (!mounted) return;
                                                    ScaffoldMessenger.of(context).showSnackBar(
                                                      SnackBar(
                                                        content: Text('Error: $e'),
                                                        backgroundColor: Colors.red,
                                                        duration: const Duration(seconds: 2),
                                                        behavior: SnackBarBehavior.floating,
                                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                                      ),
                                                    );
                                                  }
                                                },
                                                child: const Text('Delete', style: TextStyle(color: Colors.red)),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.red.shade50,
                                          border: Border.all(color: Colors.red.shade300),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          'Delete',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.red.shade700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        );
                      },
                    ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AnalyticsScreen()),
          );
        },
        tooltip: 'View Analytics',
        backgroundColor: const Color(0xFF6D5FA8),
        child: const Icon(Icons.bar_chart, size: 28),
      ),
    );
  }
}
