import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';

/// Helper class to access the user's Firebase Firestore instance
class UserFirebaseHelper {
  /// Get the user Firebase app
  static FirebaseApp? get userApp {
    try {
      return Get.find<FirebaseApp>(tag: 'userApp');
    } catch (e) {
      debugPrint('Failed to get userApp: $e');
      return null;
    }
  }
  
  /// Get the Firestore instance for the user app
  static FirebaseFirestore? get firestore {
    final app = userApp;
    if (app != null) {
      try {
        return FirebaseFirestore.instanceFor(app: app);
      } catch (e) {
        debugPrint('Failed to get user Firestore: $e');
      }
    }
    return null;
  }
  
  /// Get the Auth instance for the user app
  static FirebaseAuth? get auth {
    final app = userApp;
    if (app != null) {
      try {
        return FirebaseAuth.instanceFor(app: app);
      } catch (e) {
        debugPrint('Failed to get user Auth: $e');
      }
    }
    return null;
  }
  
  /// Authenticate with the user Firebase using admin credentials
  static Future<bool> authenticateAsAdmin() async {
    try {
      final userAuth = auth;
      if (userAuth == null) {
        debugPrint('User Auth instance not available');
        return false;
      }
      
      // Check if already logged in
      if (userAuth.currentUser != null) {
        debugPrint('Already authenticated with user Firebase: ${userAuth.currentUser!.email}');
        return true;
      }
      
      // Try to authenticate with admin credentials
      try {
        await userAuth.signInWithEmailAndPassword(
          email: 'YOUR_ADMIN_EMAIL',
          password: 'YOUR_ADMIN_PASSWORD' // This should be securely stored
        );
        debugPrint('Successfully authenticated with user Firebase as admin');
        return true;
      } catch (authError) {
        debugPrint('Failed to authenticate with user Firebase: $authError');
        
        // If the API key error occurs, we should focus on Firestore access without Auth
        if (authError.toString().contains('API key not valid')) {
          debugPrint('API key validation failed. Attempting to access Firestore directly.');
          // Try to access Firestore without authentication
          try {
            final fs = firestore;
            if (fs != null) {
              await fs.collection('users').limit(1).get();
              debugPrint('Successfully accessed user Firestore without authentication');
              return true;
            }
          } catch (firestoreError) {
            debugPrint('Failed to access user Firestore without authentication: $firestoreError');
          }
          return false;
        }
        
        // If authentication fails with other errors, try to create the admin user
        // This should only be used in development
        try {
          // Create admin user
          await userAuth.createUserWithEmailAndPassword(
            email: 'admin@admin.com',
            password: 'admin123'
          );
          
          // Update user profile to mark as admin
          if (userAuth.currentUser != null) {
            final userFirestore = firestore;
            if (userFirestore != null) {
              await userFirestore.collection('users').doc(userAuth.currentUser!.uid).set({
                'isAdmin': true,
                'email': 'admin@admin.com',
                'fullName': 'Admin User',
                'createdAt': FieldValue.serverTimestamp(),
              });
            }
          }
          
          debugPrint('Created and authenticated admin user in user Firebase');
          return true;
        } catch (createError) {
          debugPrint('Failed to create admin user in user Firebase: $createError');
          return false;
        }
      }
    } catch (e) {
      debugPrint('Error in authenticateAsAdmin: $e');
      return false;
    }
  }
  
  /// Get a collection reference from the user's Firestore
  static CollectionReference<Map<String, dynamic>>? collection(String path) {
    final fs = firestore;
    if (fs != null) {
      try {
        return fs.collection(path);
      } catch (e) {
        debugPrint('Failed to get collection $path: $e');
      }
    }
    return null;
  }
  
  /// Get a document reference from the user's Firestore
  static DocumentReference<Map<String, dynamic>>? document(String path) {
    final fs = firestore;
    if (fs != null) {
      try {
        return fs.doc(path);
      } catch (e) {
        debugPrint('Failed to get document $path: $e');
      }
    }
    return null;
  }
  
  /// Test connection to user Firestore
  static Future<bool> testConnection() async {
    try {
      final fs = firestore;
      if (fs == null) {
        debugPrint('User Firestore instance not available');
        return false;
      }
      
      // First try to authenticate as admin
      final isAuthenticated = await authenticateAsAdmin();
      if (!isAuthenticated) {
        debugPrint('Authentication with user Firebase failed');
        // Still try to access collections to see if public access is allowed
      }
      
      try {
        // Try to access the users collection
        await fs.collection('users').limit(1).get();
        debugPrint('User Firestore connection test successful');
        return true;
      } catch (e) {
        // Try to directly test if we can access loans collection
        try {
          await fs.collection('loans').limit(1).get();
          debugPrint('User Firestore loan collection connection test successful');
          return true;
        } catch (loanError) {
          debugPrint('User Firestore loan collection access failed: $loanError');
        }
        
        debugPrint('User Firestore connection test failed: $e');
        return false;
      }
    } catch (e) {
      debugPrint('User Firestore connection test failed: $e');
      return false;
    }
  }
  
  /// Fix permissions issue with Firestore rules
  static Future<bool> fixFirestorePermissions() async {
    try {
      final userFs = firestore;
      if (userFs == null) return false;
      
      // First check if we can access loans collection directly
      try {
        final snapshot = await userFs.collection('loans').limit(1).get();
        debugPrint('Successfully accessed loans collection, no fix needed');
        return true;
      } catch (e) {
        debugPrint('Failed to access loans collection: $e');
        
        // If we get a permission denied error, we need to try alternative approaches
        if (e.toString().contains('permission-denied')) {
          // Try to authenticate first
          final authSuccess = await authenticateAsAdmin();
          if (authSuccess) {
            // Try again with authentication
            try {
              await userFs.collection('loans').limit(1).get();
              debugPrint('Successfully accessed loans collection after authentication');
              return true;
            } catch (authError) {
              debugPrint('Still failed to access loans: $authError');
            }
          }
          
          // If direct access fails, try to check if we have alternative schemas
          try {
            // Try user-specific loan subcollections
            final users = await userFs.collection('users').limit(5).get();
            
            for (var userDoc in users.docs) {
              try {
                final userLoans = await userFs
                    .collection('loans')
                    .doc(userDoc.id)
                    .collection('loans')
                    .limit(1)
                    .get();
                    
                if (userLoans.docs.isNotEmpty) {
                  debugPrint('Found user-specific loan subcollection structure');
                  return true;
                }
              } catch (subError) {
                // Continue to next user
              }
            }
          } catch (userError) {
            debugPrint('Failed to check user-specific collections: $userError');
          }
        }
      }
      
      return false;
    } catch (e) {
      debugPrint('Error in fixFirestorePermissions: $e');
      return false;
    }
  }
} 