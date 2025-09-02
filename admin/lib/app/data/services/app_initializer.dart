import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../firebase_options.dart';
import 'auth_service.dart';
import 'loan_service.dart';
import 'user_service.dart';
import 'sync_service.dart';
import 'firestore_service.dart';
import 'cross_app_service.dart';

class AppInitializer {
  bool isFirebaseInitialized = false;
  FirebaseApp? userFirebaseApp;
  bool useDemoMode = false;

  // Define the Firebase configuration for the user app - TO BE CONFIGURED BY CLIENT
  final userFirebaseOptions = const FirebaseOptions(
    apiKey: "YOUR_USER_APP_API_KEY",
    appId: "YOUR_USER_APP_APP_ID",
    messagingSenderId: "YOUR_USER_APP_MESSAGING_SENDER_ID",
    projectId: "YOUR_USER_APP_PROJECT_ID",
    storageBucket: "YOUR_USER_APP_PROJECT_ID.appspot.com",
  );

  Future<void> initialize() async {
    try {
      debugPrint("==== STARTING APP INITIALIZATION ====");
      
      // Initialize Firebase for admin app
      debugPrint("Initializing admin Firebase...");
      try {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
        isFirebaseInitialized = true;
        debugPrint("Admin Firebase initialized successfully");
      } catch (e) {
        debugPrint("Error initializing admin Firebase: $e");
        // Set demo mode flag
        useDemoMode = true;
      }
      
      // Test connection to admin Firebase
      try {
        final snapshot = await FirebaseFirestore.instance.collection('users').limit(1).get();
        debugPrint("Admin Firebase connection test: ${snapshot.size} documents found");
      } catch (e) {
        debugPrint("Admin Firebase connection test failed: $e");
        // Set demo mode flag
        useDemoMode = true;
      }
      
      // Initialize services first (in case they need to know about user app state)
      // Register the demo mode flag for services to use
      Get.put(useDemoMode, tag: 'useDemoMode', permanent: true);
      
      // Initialize services in sequence to prevent dependency issues
      await _initializeServices();
      
      debugPrint('==== APP INITIALIZATION COMPLETE ====');
      debugPrint('Demo mode: $useDemoMode');
    } catch (e, stackTrace) {
      debugPrint('==== ERROR DURING APP INITIALIZATION ====');
      debugPrint('Error: $e');
      debugPrint('Stack trace: $stackTrace');
      
      // Ensure demo mode is set if there was an error
      useDemoMode = true;
      try {
        Get.put(useDemoMode, tag: 'useDemoMode', permanent: true);
      } catch (e) {
        debugPrint('Error registering demo mode: $e');
      }
    }
  }

  Future<void> _initializeServices() async {
    try {
      debugPrint('---- INITIALIZING SERVICES ----');
      
      // Initialize FirestoreService first
      debugPrint('Initializing FirestoreService...');
      final firestoreService = FirestoreService();
      Get.put(firestoreService, permanent: true);
      debugPrint('FirestoreService registered');
      
      // Initialize AuthService
      debugPrint('Initializing AuthService...');
      final authService = AuthService();
      await authService.init();
      Get.put(authService, permanent: true);
      debugPrint('AuthService registered');
      
      // Initialize CrossAppService next (since other services depend on it)
      try {
        debugPrint('Initializing CrossAppService...');
        final crossAppService = await CrossAppService().init();
        Get.put(crossAppService, permanent: true);
        debugPrint('CrossAppService initialized successfully');
      } catch (e) {
        debugPrint('Error initializing CrossAppService: $e');
        // Create a minimal version to prevent dependency failures
        Get.put(CrossAppService(), permanent: true);
      }
      
      // Initialize remaining services
      await _initializeRemainingServices();
      
      debugPrint('---- SERVICES INITIALIZATION COMPLETE ----');
    } catch (e) {
      debugPrint('Error initializing services: $e');
      // Continue despite errors
    }
  }
  
  Future<void> _initializeRemainingServices() async {
    try {
      // Initialize services with error handling
      try {
        debugPrint('Initializing SyncService...');
        final syncService = await SyncService().init();
        Get.put(syncService, permanent: true);
        debugPrint('SyncService initialized successfully');
      } catch (e) {
        debugPrint('Error initializing SyncService: $e');
        Get.put(SyncService(), permanent: true);
      }
      
      try {
        debugPrint('Initializing UserService...');
        final userService = await UserService().init();
        Get.put(userService, permanent: true);
        debugPrint('UserService initialized successfully');
      } catch (e) {
        debugPrint('Error initializing UserService: $e');
        Get.put(UserService(), permanent: true);
      }
      
      try {
        debugPrint('Initializing LoanService...');
        final loanService = await LoanService().init();
        Get.put(loanService, permanent: true);
        debugPrint('LoanService initialized successfully');
      } catch (e) {
        debugPrint('Error initializing LoanService: $e');
        Get.put(LoanService(), permanent: true);
      }
    } catch (e) {
      debugPrint('Error initializing remaining services: $e');
    }
  }
} 