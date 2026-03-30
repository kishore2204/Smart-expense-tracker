import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'screens/expense_tracker_home.dart';
import 'data/TransactionFromMessage.dart';
import 'services/database_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Keep splash visible during initialization
  FlutterNativeSplash.preserve(widgetsBinding: WidgetsBinding.instance);

  // Step 1: Initialize SQLite database (critical, must be done first)
  await DatabaseService.initDatabase();

  // Show app immediately - don't wait for SMS operations
  FlutterNativeSplash.remove();

  // Continue SMS operations in the background
  _initializeSMSInBackground();

  runApp(const MyApp());
}

Future<void> _initializeSMSInBackground() async {
  // Step 2: Request SMS permission on first app start
  final hasPermission = await MessageScraper.requestSMSPermission();

  if (hasPermission) {
    print('✓ SMS permission granted - Initializing app');
    // Step 3: Initialize app installation time ONCE after permission granted
    await MessageScraper.initializeFromStorage();
  } else {
    print('⚠ SMS permission not granted - App will not track SMS');
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SpendWise',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        textTheme: GoogleFonts.dosisTextTheme(),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF8B7BB8),
          foregroundColor: Colors.white,
        ),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF9B88D4),
          brightness: Brightness.light,
        ),
      ),
      home: const ExpenseTrackerHome(),
    );
  }
}

