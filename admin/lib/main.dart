import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'app/routes/app_pages.dart';
import 'app/data/services/app_initializer.dart';
import 'app/data/services/auth_service.dart';
import 'app/data/services/firestore_service.dart';
import 'app/data/services/user_service.dart';
import 'app/data/services/loan_service.dart';
import 'app/data/services/sync_service.dart';
import 'app/data/services/cross_app_service.dart';
import 'firebase_options.dart';

// Global flag to track Firebase availability
bool isFirebaseAvailable = false;

void _setupFirebaseErrorHandler() {
  FirebaseFirestore.instance.snapshotsInSync().handleError((error) {
    if (error is FirebaseException && error.code == 'permission-denied') {
      debugPrint('Handling Firebase permission error: ${error.message}');
      // Show error message to admin, only once
      Get.snackbar(
        'Access Issue',
        'Some features may be limited. Please check admin privileges.',
        snackPosition: SnackPosition.BOTTOM,
        duration: Duration(seconds: 5),
      );
      return true; // Error handled
    }
    return false; // Error not handled
  });
}

void main() async {
  try {
    WidgetsFlutterBinding.ensureInitialized();
    
    debugPrint('==== STARTING APP INITIALIZATION ====');
    
    // Initialize Firebase
    try {
      debugPrint('Initializing admin Firebase...');
      
      // Check if Firebase is already initialized
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      } else {
        Firebase.app(); // if already initialized, use existing app
      }
      
      isFirebaseAvailable = true;
      
      // Setup error handler for Firestore permission issues
      _setupFirebaseErrorHandler();
      
      // Test Firebase connection
      try {
        final snapshot = await FirebaseFirestore.instance.collection('users').limit(1).get();
        debugPrint('Admin Firebase connection test: ${snapshot.docs.length} documents found');
      } catch (e) {
        debugPrint('Error initializing admin Firebase: $e');
      }
    } catch (e) {
      debugPrint('Error initializing admin Firebase: $e');
      isFirebaseAvailable = false;
    }
    
    debugPrint('---- INITIALIZING SERVICES ----');
    
    // Initialize services
    await initServices();
    
    debugPrint('---- SERVICES INITIALIZATION COMPLETE ----');
    debugPrint('==== APP INITIALIZATION COMPLETE ====');
    
    // Run the app
    runApp(const AdminApp());
  } catch (e) {
    debugPrint('Fatal error during app initialization: $e');
    // Show error UI
    runApp(MaterialApp(
      home: Scaffold(
        body: Center(
          child: Text('Error initializing app: $e'),
        ),
      ),
    ));
  }
}

/// Initialize services before the app starts
Future<void> initServices() async {
  try {
    // Register FirestoreService first as other services depend on it
    debugPrint('Initializing FirestoreService...');
    final firestoreService = await FirestoreService().init();
    Get.put(firestoreService);
    debugPrint('FirestoreService registered');
    
    // Initialize AuthService next as it's required for user context
    debugPrint('Initializing AuthService...');
    final authService = await AuthService().init();
    Get.put(authService);
    debugPrint('AuthService registered');
    
    // Initialize CrossAppService for user app communication
    debugPrint('Initializing CrossAppService...');
    final crossAppService = await CrossAppService().init();
    Get.put(crossAppService);
    debugPrint('CrossAppService registered');
    
    // Initialize SyncService for data synchronization
    debugPrint('Initializing SyncService...');
    final syncService = await SyncService().init();
    Get.put(syncService);
    debugPrint('SyncService registered');
    
    // Initialize UserService for user management
    debugPrint('Initializing UserService...');
    final userService = await UserService().init();
    Get.put(userService);
    debugPrint('UserService registered');
    
    // Initialize LoanService for loan management
    debugPrint('Initializing LoanService...');
    final loanService = await LoanService().init();
    Get.put(loanService);
    debugPrint('LoanService registered');
  } catch (e) {
    debugPrint('Error initializing services: $e');
    // Continue with app initialization even if some services fail
    // Individual services will handle their own error states
  }
}

class AdminApp extends StatelessWidget {
  const AdminApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Modern color palette
    const primaryColor = Color(0xFF3366FF);
    const accentColor = Color(0xFF00CCBB);
    final backgroundColor = const Color(0xFFF5F7FA);
    
    // Set preferred orientation
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    
    // Set system overlay style
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: backgroundColor,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );
    
    return GetMaterialApp(
      title: 'Admin',
      debugShowCheckedModeBanner: false,
      defaultTransition: Transition.fadeIn,
      initialRoute: AppPages.INITIAL,
      getPages: AppPages.routes,
      theme: ThemeData(
        // Base colors
        primaryColor: primaryColor,
        colorScheme: ColorScheme.light(
          primary: primaryColor,
          secondary: accentColor,
          background: backgroundColor,
          surface: Colors.white,
          error: const Color(0xFFFF3B30),
        ),
        
        // Scaffold and background
        scaffoldBackgroundColor: backgroundColor,
        
        // App bar theme
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black87,
          elevation: 0,
          centerTitle: true,
          iconTheme: const IconThemeData(color: Colors.black87),
          titleTextStyle: const TextStyle(
            color: Colors.black87,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
          systemOverlayStyle: SystemUiOverlayStyle.dark,
        ),
        
        // Card theme
        cardTheme: CardTheme(
          elevation: 0,
          color: Colors.white,
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.grey.shade200),
          ),
        ),
        
        // Text theme
        textTheme: const TextTheme(
          headlineMedium: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
          headlineSmall: TextStyle(
            fontSize: 18, 
            fontWeight: FontWeight.bold, 
            color: Colors.black87,
          ),
          titleLarge: TextStyle(
            fontSize: 16, 
            fontWeight: FontWeight.w600, 
            color: Colors.black87,
          ),
          titleMedium: TextStyle(
            fontSize: 14, 
            fontWeight: FontWeight.w500, 
            color: Colors.black87,
          ),
          bodyLarge: TextStyle(
            fontSize: 16, 
            color: Colors.black87,
          ),
          bodyMedium: TextStyle(
            fontSize: 14, 
            color: Colors.black87,
          ),
          bodySmall: TextStyle(
            fontSize: 12, 
            color: Colors.black54,
          ),
        ),
        
        // Button theme
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: primaryColor,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            side: BorderSide(color: primaryColor),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: primaryColor,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        
        // Input decoration theme
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: primaryColor),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.red),
          ),
          hintStyle: TextStyle(color: Colors.grey.shade500),
        ),
        
        // Chip theme
        chipTheme: ChipThemeData(
          backgroundColor: Colors.grey.shade100,
          disabledColor: Colors.grey.shade200,
          selectedColor: primaryColor.withOpacity(0.2),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
          labelStyle: TextStyle(fontSize: 12, color: Colors.grey.shade800),
        ),
        
        // List tile theme
        listTileTheme: const ListTileThemeData(
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          minLeadingWidth: 24,
          minVerticalPadding: 16,
        ),
        
        // Tab bar theme
        tabBarTheme: TabBarTheme(
          labelColor: primaryColor,
          unselectedLabelColor: Colors.grey.shade600,
          indicatorColor: primaryColor,
          labelStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
} 