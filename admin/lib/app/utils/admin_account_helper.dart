import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

/// Helper class to ensure that admin account exists
class AdminAccountHelper {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  /// Default admin credentials - TO BE CONFIGURED BY CLIENT
  static const String defaultAdminEmail = 'YOUR_ADMIN_EMAIL';
  static const String defaultAdminPassword = 'YOUR_ADMIN_PASSWORD';
  
  /// Check if provided credentials match default admin credentials
  static bool isDefaultAdminCredentials(String email, String password) {
    return email.toLowerCase() == defaultAdminEmail && 
           password == defaultAdminPassword;
  }
  
  /// Helper method to ensure the admin account exists
  static Future<void> ensureAdminAccountExists() async {
    try {
      debugPrint('Checking if admin account exists');
      
      // First try to find the admin user by email
      final adminUserQuery = await _firestore.collection('users')
          .where('email', isEqualTo: defaultAdminEmail)
          .where('isAdmin', isEqualTo: true)
          .limit(1)
          .get();
      
      // If admin exists in Firestore, no need to create
      if (adminUserQuery.docs.isNotEmpty) {
        debugPrint('Admin account exists in Firestore');
        return;
      }
      
      // Admin is not in Firestore, check if it exists in Auth
      try {
        // Try to create the admin account
        debugPrint('Creating admin account in Firebase Auth');
        final adminUser = await _auth.createUserWithEmailAndPassword(
          email: defaultAdminEmail,
          password: defaultAdminPassword,
        );
        
        // If successful, create admin document in Firestore
        if (adminUser.user != null) {
          debugPrint('Admin account created in Auth, creating in Firestore');
          await _firestore.collection('users').doc(adminUser.user!.uid).set({
            'email': defaultAdminEmail,
            'fullName': 'Admin',
            'isAdmin': true,
            'role': 'admin',
            'kycStatus': 'verified',
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
          
          debugPrint('Admin account successfully created');
        }
      } on FirebaseAuthException catch (e) {
        // Handle case when the account already exists in Auth but not in Firestore
        if (e.code == 'email-already-in-use') {
          debugPrint('Admin user exists in Auth but not in Firestore');
          try {
            // Try to sign in
            final signInResult = await _auth.signInWithEmailAndPassword(
              email: defaultAdminEmail,
              password: defaultAdminPassword,
            );
            
            // Create the Firestore document
            if (signInResult.user != null) {
              debugPrint('Creating admin user document in Firestore');
              await _firestore.collection('users').doc(signInResult.user!.uid).set({
                'email': defaultAdminEmail,
                'fullName': 'Admin',
                'isAdmin': true,
                'role': 'admin',
                'kycStatus': 'verified',
                'createdAt': FieldValue.serverTimestamp(),
                'updatedAt': FieldValue.serverTimestamp(),
              });
              
              // Sign out after we're done
              await _auth.signOut();
              debugPrint('Admin account document created');
            }
          } catch (signInError) {
            debugPrint('Error signing in as admin: $signInError');
          }
        } else {
          debugPrint('Error creating admin account: ${e.message}');
        }
      }
    } catch (e) {
      debugPrint('Error ensuring admin account exists: $e');
    }
  }
} 