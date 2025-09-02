import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:loan_app/app/data/services/auth_service.dart';
import 'package:loan_app/app/data/services/email_service.dart';
import 'package:loan_app/app/data/services/language_service.dart';
import 'package:loan_app/app/data/services/loan_service.dart';
import 'package:loan_app/app/data/services/sync_service.dart';
import 'package:loan_app/app/routes/app_pages.dart';
import 'package:loan_app/app/utils/pigeon_fix.dart';
import 'package:loan_app/app/utils/ui_fix.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';
import 'dart:async';
import 'screens/loan_application_screen.dart';
import 'screens/apply_loan_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// Global flag to indicate if Firebase is available - set to true by default
bool isFirebaseAvailable = true;

// Global error handler for pigeon-related errors
Future<void> _handlePigeonError(Object error, StackTrace stack) async {
  if (error.toString().contains('PigeonUserDetails')) {
    debugPrint('Caught PigeonUserDetails error, suppressing: $error');
    // Don't report this error as it's expected and handled
  } else {
    // For other errors, use the default handler
    FlutterError.reportError(FlutterErrorDetails(
      exception: error,
      stack: stack,
      library: 'Loan App',
      context: ErrorDescription('during app initialization'),
    ));
  }
}

// Add a function to handle Firestore permission errors
void _setupFirebaseErrorHandler() {
  FirebaseFirestore.instance.snapshotsInSync().handleError((error) {
    if (error is FirebaseException && error.code == 'permission-denied') {
      debugPrint('Handling Firebase permission error: ${error.message}');
      // Show error message to user, only once
      Get.snackbar(
        'Access Issue',
        'Working in offline mode. Some features may be limited.',
        snackPosition: SnackPosition.BOTTOM,
        duration: Duration(seconds: 5),
      );
      return true; // Error handled
    }
    return false; // Error not handled
  });
}

void main() async {
  // Wrap everything in a zone to catch Pigeon errors
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    // Apply Pigeon fix for hot reload
    PigeonFix.apply();
    
    // Apply UI fixes for overflow and mouse tracker errors
    UiFix.apply();

    print('Starting app initialization...');
    
    // Initialize Firebase with new configuration
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      isFirebaseAvailable = true;
      print('Firebase initialized successfully with updated configuration');
      
      // Setup error handler for Firestore permission issues
      _setupFirebaseErrorHandler();
      
    } catch (e) {
      isFirebaseAvailable = false;
      print('Firebase initialization error: $e');
      print('App will continue in mock mode');
    }

    // Initialize SharedPreferences early
    final prefs = await SharedPreferences.getInstance();
    Get.put<SharedPreferences>(prefs);

    // Initialize services
    await initServices();
    
    // Run the app
    runApp(const App());
  }, _handlePigeonError);
}

/// Initialize services before the app starts
Future<void> initServices() async {
  debugPrint('Initializing services...');

  // Initialize LanguageService first
  try {
    final languageService = await Get.putAsync(() async => 
      await LanguageService().init()
    );
  } catch (e) {
    debugPrint('Error initializing LanguageService: $e');
    // Create a basic language service to prevent app crashes
    Get.put(LanguageService());
  }

  // Initialize AuthService with Firebase flag
  try {
    await Get.putAsync(() async {
      // Apply Pigeon fix before auth service initialization
      PigeonFix.apply();
      final authService = AuthService();
      debugPrint('AuthService initialized with Firebase: $isFirebaseAvailable');
      return authService;
    });
  } catch (e) {
    debugPrint('Error initializing AuthService: $e');
    // Create a fallback AuthService
    Get.put(AuthService());
  }

  // Initialize EmailService
  try {
    await Get.putAsync(() async => EmailService());
    debugPrint('EmailService initialized');
  } catch (e) {
    debugPrint('Error initializing EmailService: $e');
    Get.put(EmailService());
  }

  // Initialize LoanService (depends on AuthService and EmailService)
  try {
    await Get.putAsync(() async => LoanService());
    debugPrint('LoanService initialized');
  } catch (e) {
    debugPrint('Error initializing LoanService: $e');
    Get.put(LoanService());
  }

  // Initialize SyncService for real-time data synchronization
  try {
    if (isFirebaseAvailable) {
      try {
        await Get.putAsync(() async => SyncService().init());
        debugPrint('SyncService initialized with Firebase');
      } catch (e) {
        debugPrint('Error initializing SyncService with Firebase: $e');
        // Still create the service, but without initialization
        Get.put(SyncService());
      }
    } else {
      debugPrint('SyncService initialized in mock mode');
      Get.put(SyncService()); // Add empty service for dependency injection
    }
  } catch (e) {
    debugPrint('Error creating SyncService: $e');
    // Create an empty service as a fallback
    try {
      Get.put(SyncService());
    } catch (_) {
      // If even creating fails, just continue without it
      debugPrint('Could not create SyncService, continuing without it');
    }
  }

  // Make sure the Pigeon fix is applied after service initialization
  PigeonFix.apply();

  debugPrint('All services initialized');
}

class App extends StatelessWidget {
  const App({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AppWithPointerFix(
      child: GetMaterialApp(
        title: 'Navdhan',
        debugShowCheckedModeBanner: false,
        // Use system theme
        theme: ThemeData(
          primarySwatch: Colors.indigo,
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.indigo,
            primary: Colors.indigo,
            secondary: Colors.amber,
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.indigo,
            foregroundColor: Colors.white,
            elevation: 2,
          ),
          inputDecorationTheme: InputDecorationTheme(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            filled: true,
            fillColor: Colors.grey.shade50,
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.indigo,
              foregroundColor: Colors.white,
              textStyle: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          cardTheme: CardTheme(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 2,
          ),
        ),
        // Add translations
        translations: AppTranslations(Get.find<LanguageService>()),
        // Localization
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('en', 'US'), // English
          Locale('hi', 'IN'), // Hindi
          Locale('ml', 'IN'), // Malayalam
          Locale('ta', 'IN'), // Tamil
        ],
        // Routes
        initialRoute: Routes.ONBOARDING,
        getPages: AppPages.routes,
        routes: {
          '/loans': (context) => const LoanApplicationScreen(),
          '/apply-loan': (context) => const ApplyLoanScreen(),
        },
      ),
    );
  }
}

