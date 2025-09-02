import 'package:get/get.dart';
import '../models/user_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../utils/admin_account_helper.dart';

class AuthService extends GetxService {
  // Firebase instances
  final firebase_auth.FirebaseAuth _auth = firebase_auth.FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Current user data
  final Rx<firebase_auth.User?> firebaseUser = Rx<firebase_auth.User?>(null);
  final Rx<UserModel?> _currentUser = Rx<UserModel?>(null);

  bool get isLoggedIn => firebaseUser.value != null;
  Rx<UserModel?> get currentUser => _currentUser;

  // Initialize service
  Future<AuthService> init() async {
    debugPrint('Admin AuthService initialized');
    
    // Ensure the admin account exists
    await AdminAccountHelper.ensureAdminAccountExists();
    
    // Listen to auth state changes in production mode
    _auth.authStateChanges().listen((firebase_auth.User? user) {
      firebaseUser.value = user;
      if (user != null) {
        _loadUserData(user.uid);
      } else {
        _currentUser.value = null;
      }
    });
    
    // Check for saved preferences
    await _checkSavedCredentials();
    
    return this;
  }
  
  @override
  void onInit() {
    super.onInit();
  }

  // Load user data from Firestore
  Future<void> _loadUserData(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        final userData = doc.data()!;
        
        // Only allow access if user is an admin
        if (userData['isAdmin'] == true) {
          _currentUser.value = UserModel(
            id: uid,
            email: userData['email'] ?? '',
            fullName: userData['fullName'] ?? 'Admin',
            isAdmin: userData['isAdmin'] ?? true,
            kycStatus: userData['kycStatus'] ?? 'verified',
            createdAt: userData['createdAt'] != null 
                ? (userData['createdAt'] is Timestamp 
                  ? (userData['createdAt'] as Timestamp).toDate() 
                  : DateTime.now())
                : DateTime.now(),
            updatedAt: userData['updatedAt'] != null 
                ? (userData['updatedAt'] is Timestamp 
                  ? (userData['updatedAt'] as Timestamp).toDate() 
                  : DateTime.now())
                : DateTime.now(),
          );
        } else {
          // If not admin, sign out
          await signOut();
          throw 'Access denied: Admin privileges required';
        }
      } else {
        // If it's the default admin credentials, create the user document
        if (firebaseUser.value?.email?.toLowerCase() == AdminAccountHelper.defaultAdminEmail) {
          final userData = {
            'email': AdminAccountHelper.defaultAdminEmail,
            'fullName': 'Admin',
            'isAdmin': true,
            'role': 'admin',
            'kycStatus': 'verified',
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          };
          
          await _firestore.collection('users').doc(uid).set(userData);
          
          _currentUser.value = UserModel(
            id: uid,
            email: AdminAccountHelper.defaultAdminEmail,
            fullName: 'Admin',
            isAdmin: true,
            kycStatus: 'verified',
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          );
        }
      }
    } catch (e) {
      debugPrint('Error loading user data: $e');
    }
  }

  // Check for saved login credentials
  Future<void> _checkSavedCredentials() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isLoggedIn = prefs.getBool('isAdminLoggedIn') ?? false;

      if (isLoggedIn) {
        final userId = prefs.getString('adminUserId');
        final userEmail = prefs.getString('adminUserEmail');
        final userName = prefs.getString('adminUserName');

        if (userId != null && userEmail != null && userName != null) {
          // Create a user from saved credentials
          final savedUser = UserModel(
            id: userId,
            email: userEmail,
            fullName: userName,
            isAdmin: true,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          );

          // Only set if current user is null
          if (_currentUser.value == null) {
            _currentUser.value = savedUser;
            debugPrint('Admin user restored from preferences: $userId');
          }
        }
      }
    } catch (e) {
      debugPrint('Error checking saved credentials: $e');
    }
  }

  // Admin sign in
  Future<UserModel?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      print('Attempting login with email: $email');
      
      // Check if using default admin credentials
      bool isDefaultAdmin = email.toLowerCase() == 'YOUR_ADMIN_EMAIL';
      if (isDefaultAdmin) {
        print('Using default admin credentials');
        
        // Ensure admin account exists
        await AdminAccountHelper.ensureAdminAccountExists();
        
        try {
          // Try to sign in
          final credential = await _auth.signInWithEmailAndPassword(
            email: email,
            password: password,
          );
          
          if (credential.user != null) {
            // Check or create admin document in Firestore 
            final doc = await _firestore.collection('users').doc(credential.user!.uid).get();
            
            UserModel adminUser;
            if (doc.exists && doc.data() != null) {
              // Admin document exists
              final userData = doc.data()!;
              adminUser = UserModel(
                id: credential.user!.uid,
                email: userData['email'] ?? email,
                fullName: userData['fullName'] ?? 'Admin',
                isAdmin: userData['isAdmin'] ?? true,
                kycStatus: userData['kycStatus'] ?? 'verified',
                createdAt: userData['createdAt'] != null 
                  ? (userData['createdAt'] is Timestamp 
                    ? (userData['createdAt'] as Timestamp).toDate() 
                    : DateTime.now())
                  : DateTime.now(),
                updatedAt: userData['updatedAt'] != null 
                  ? (userData['updatedAt'] is Timestamp 
                    ? (userData['updatedAt'] as Timestamp).toDate() 
                    : DateTime.now())
                  : DateTime.now(),
              );
            } else {
              // Create admin document if it doesn't exist
              final adminData = {
                'email': email,
                'fullName': 'Admin',
                'isAdmin': true,
                'role': 'admin',
                'kycStatus': 'verified',
                'createdAt': FieldValue.serverTimestamp(),
                'updatedAt': FieldValue.serverTimestamp(),
              };
              
              await _firestore.collection('users').doc(credential.user!.uid).set(adminData);
              
              adminUser = UserModel(
                id: credential.user!.uid,
                email: email,
                fullName: 'Admin',
                isAdmin: true,
                kycStatus: 'verified',
                createdAt: DateTime.now(),
                updatedAt: DateTime.now(),
              );
            }
            
            _currentUser.value = adminUser;
            
            // Save to preferences
            final prefs = await SharedPreferences.getInstance();
            prefs.setBool('isAdminLoggedIn', true);
            prefs.setString('adminUserId', adminUser.id);
            prefs.setString('adminUserEmail', adminUser.email);
            prefs.setString('adminUserName', adminUser.fullName);
            
            return adminUser;
          }
        } catch (e) {
          print('Sign in error: $e');
          throw 'Failed to authenticate admin: $e';
        }
      } else {
        // Regular user authentication - check if they have admin privileges
        final credential = await _auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
        
        if (credential.user != null) {
          // Check if user is an admin in Firestore
          final uid = credential.user!.uid;
          final doc = await _firestore.collection('users').doc(uid).get();
          
          if (doc.exists && doc.data() != null) {
            final userData = doc.data()!;
            
            if (userData['isAdmin'] == true) {
              final user = UserModel(
                id: uid,
                email: userData['email'] ?? email,
                fullName: userData['fullName'] ?? 'Admin',
                isAdmin: userData['isAdmin'] ?? true,
                kycStatus: userData['kycStatus'] ?? 'verified',
                createdAt: userData['createdAt'] != null 
                  ? (userData['createdAt'] is Timestamp 
                    ? (userData['createdAt'] as Timestamp).toDate() 
                    : DateTime.now())
                  : DateTime.now(),
                updatedAt: userData['updatedAt'] != null 
                  ? (userData['updatedAt'] is Timestamp 
                    ? (userData['updatedAt'] as Timestamp).toDate() 
                    : DateTime.now())
                  : DateTime.now(),
              );
              
              _currentUser.value = user;
              
              // Save to preferences
              final prefs = await SharedPreferences.getInstance();
              prefs.setBool('isAdminLoggedIn', true);
              prefs.setString('adminUserId', user.id);
              prefs.setString('adminUserEmail', user.email);
              prefs.setString('adminUserName', user.fullName);
              
              return user;
            } else {
              await _auth.signOut();
              throw 'Access denied: Admin privileges required';
            }
          } else {
            await _auth.signOut();
            throw 'User record not found';
          }
        }
      }
      
      return null;
    } catch (e) {
      print('Login error: $e');
      rethrow;
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await _auth.signOut();
      
      _currentUser.value = null;
      
      // Clear preferences
      final prefs = await SharedPreferences.getInstance();
      prefs.setBool('isAdminLoggedIn', false);
      
      return;
    } catch (e) {
      debugPrint('Sign out error: $e');
      rethrow;
    }
  }
} 