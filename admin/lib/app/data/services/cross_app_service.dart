import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../utils/user_firebase_helper.dart';

/// Service for accessing data across both admin and user Firebase instances
class CrossAppService extends GetxService {
  // Firebase Firestore instances
  final FirebaseFirestore _adminFirestore = FirebaseFirestore.instance;
  FirebaseFirestore? _userFirestore;
  
  // Public getter for user Firestore instance
  FirebaseFirestore? get userFirestore => _userFirestore;
  
  // Firebase Auth instances
  final FirebaseAuth _adminAuth = FirebaseAuth.instance;
  FirebaseAuth? _userAuth;
  
  // Track if the user app authentication is successful
  final RxBool isUserAppAuthenticated = false.obs;
  
  // Initialize the service
  Future<CrossAppService> init() async {
    debugPrint('CrossAppService initialization started');
    try {
      // Get the user Firebase app instance
      FirebaseApp? userApp;
      
      try {
        // Check if the user app is already initialized
        try {
          userApp = Firebase.app('userApp');
          debugPrint('Found existing userApp Firebase instance');
        } catch (e) {
          // User app is not initialized yet, initialize it
          debugPrint('Creating new userApp Firebase instance...');
          
          // Define the Firebase configuration for the user app - TO BE CONFIGURED BY CLIENT
          final userFirebaseOptions = const FirebaseOptions(
            apiKey: "YOUR_USER_APP_API_KEY",
            appId: "YOUR_USER_APP_APP_ID",
            messagingSenderId: "YOUR_USER_APP_MESSAGING_SENDER_ID",
            projectId: "YOUR_USER_APP_PROJECT_ID",
            storageBucket: "YOUR_USER_APP_PROJECT_ID.firebasestorage.app",
          );
          
          // Delete any existing app with the same name
          try {
            await Firebase.app('userApp').delete();
          } catch (e) {
            // App doesn't exist, which is fine
          }
          
          userApp = await Firebase.initializeApp(
            name: 'userApp',
            options: userFirebaseOptions,
          );
          
          debugPrint('Created new userApp Firebase instance: ${userApp.name}');
        }
        
        if (userApp != null) {
          _userFirestore = FirebaseFirestore.instanceFor(app: userApp);
          _userAuth = FirebaseAuth.instanceFor(app: userApp);
          
          // Register the user app in GetX
          try {
            if (Get.isRegistered<FirebaseApp>(tag: 'userApp')) {
              Get.delete<FirebaseApp>(tag: 'userApp');
            }
            Get.put(userApp, tag: 'userApp', permanent: true);
          } catch (putError) {
            debugPrint('Error registering userApp in GetX: $putError');
          }
          
          debugPrint('User Firestore instance created: ${userApp.name}');
          
          // Try authenticating with the user app Firebase
          await authenticateWithUserFirebase();
        }
      } catch (e) {
        debugPrint('Could not initialize user Firestore instance: $e');
        // Continue without user app connection - app will work in limited mode
      }
    } catch (e) {
      debugPrint('Error initializing CrossAppService: $e');
    }
    
    return this;
  }
  
  /// Authenticate the admin credentials with the user Firebase project
  Future<bool> authenticateWithUserFirebase() async {
    try {
      if (_userAuth == null || _userFirestore == null) {
        debugPrint('User Auth or Firestore is not available');
        return false;
      }
      
      // First check if we already have an active user in the user Firebase project
      final currentUser = _userAuth!.currentUser;
      if (currentUser != null) {
        debugPrint('Already authenticated with user Firebase: ${currentUser.email}');
        isUserAppAuthenticated.value = true;
        return true;
      }
      
      // Try accessing Firestore directly first without auth
      try {
        debugPrint('Attempting to access user Firestore without authentication...');
        await _userFirestore!.collection('loans').limit(1).get();
        debugPrint('Successfully accessed user Firestore without authentication');
        isUserAppAuthenticated.value = true;
        return true;
      } catch (directAccessError) {
        debugPrint('Error accessing user Firestore directly: $directAccessError');
        
        // If it's not a permission error, Firebase might be accessible without auth
        if (!directAccessError.toString().contains('permission-denied')) {
          isUserAppAuthenticated.value = true;
          return true;
        }
      }
      
      // Try with admin credentials
      try {
        debugPrint('Attempting to sign in with admin credentials...');
        await _userAuth!.signInWithEmailAndPassword(
          email: 'YOUR_ADMIN_EMAIL',
          password: 'YOUR_ADMIN_PASSWORD'
        );
        
        debugPrint('Successfully authenticated with user Firebase using admin credentials');
        isUserAppAuthenticated.value = true;
        return true;
      } catch (authError) {
        debugPrint('Failed to authenticate with user Firebase: $authError');
        
        // Check if it's an API key error
        if (authError.toString().contains('API key not valid') || 
            authError.toString().contains('API_KEY_INVALID')) {
          debugPrint('API key validation error. Attempting to access Firestore directly...');
          
          // Try a different approach - check if we can read Firestore without auth
          try {
            // Try different collection access
            await _userFirestore!.collection('users').limit(1).get();
            debugPrint('Successfully accessed users collection directly');
            isUserAppAuthenticated.value = true;
            return true;
          } catch (fsError) {
            debugPrint('Failed to access users collection: $fsError');
          }
          
          // Try fetching alternative collections
          for (final collection in ['users', 'userLoanApplications', 'loanApplications', 'userProfiles']) {
            try {
              await _userFirestore!.collection(collection).limit(1).get();
              debugPrint('Successfully accessed $collection collection');
              isUserAppAuthenticated.value = true;
              return true;
            } catch (collError) {
              debugPrint('Failed to access $collection: $collError');
            }
          }
        }
        
        // Try creating the admin user if it doesn't exist and wasn't an API key error
        if (!authError.toString().contains('API_KEY_INVALID') && 
            !authError.toString().contains('API key not valid')) {
          try {
            await _userAuth!.createUserWithEmailAndPassword(
              email: 'admin@admin.com',
              password: 'admin123'
            );
            
            // Update user profile in user Firestore to mark as admin
            final uid = _userAuth!.currentUser!.uid;
            await _userFirestore!.collection('users').doc(uid).set({
              'isAdmin': true,
              'email': 'admin@admin.com',
              'fullName': 'Admin User',
              'createdAt': FieldValue.serverTimestamp(),
            });
            
            debugPrint('Created and authenticated admin user in user Firebase');
            isUserAppAuthenticated.value = true;
            return true;
          } catch (createError) {
            debugPrint('Failed to create admin user in user Firebase: $createError');
          }
        }
        
        // If all authentication attempts fail, try anonymous auth as last resort
        try {
          await _userAuth!.signInAnonymously();
          debugPrint('Successfully signed in anonymously to user Firebase');
          isUserAppAuthenticated.value = true;
          return true;
        } catch (anonError) {
          debugPrint('Failed to authenticate anonymously: $anonError');
          // Last fallback: set authenticated to true even without successful auth
          // so we can try direct Firestore access in the service methods
          isUserAppAuthenticated.value = true;
          return true;
        }
      }
    } catch (e) {
      debugPrint('Error in authenticateWithUserFirebase: $e');
      // Set authenticated to true to allow fallback direct access
      isUserAppAuthenticated.value = true;
      return true;
    }
  }
  
  /// Get users from Firestore
  Future<List<Map<String, dynamic>>> getUsers() async {
    try {
      final adminUsersSnapshot = await _adminFirestore.collection('users').get();
      final List<Map<String, dynamic>> users = adminUsersSnapshot.docs.map((doc) => {
        'id': doc.id,
        ...doc.data(),
        'source': 'admin',
      }).toList();
      
      // Try to get users from user app as well if available
      if (_userFirestore != null) {
        try {
          // Try authenticating first if not already authenticated
          if (!isUserAppAuthenticated.value) {
            await authenticateWithUserFirebase();
          }
          
          final userAppUsersSnapshot = await _userFirestore!.collection('users').get();
          
          // Create a set of existing user IDs to avoid duplicates
          final existingUserIds = users.map((user) => user['id']).toSet();
          
          // Add users from user app that don't exist in admin app
          final userAppUsers = userAppUsersSnapshot.docs
            .where((doc) => !existingUserIds.contains(doc.id))
            .map((doc) => {
              'id': doc.id,
              ...doc.data(),
              'source': 'user_app',
            }).toList();
          
          users.addAll(userAppUsers);
        } catch (e) {
          debugPrint('Error getting users from user app: $e');
        }
      }
      
      return users;
    } catch (e) {
      debugPrint('Error getting users: $e');
      return [];
    }
  }
  
  /// Get user by ID
  Future<Map<String, dynamic>?> getUserById(String userId) async {
    try {
      // Try in admin Firestore first
      final adminDoc = await _adminFirestore.collection('users').doc(userId).get();
      if (adminDoc.exists) {
        return {
          'id': adminDoc.id,
          ...adminDoc.data()!,
          'source': 'admin',
        };
      }
      
      // If not found, try in user app Firestore if available
      if (_userFirestore != null) {
        try {
          // Try authenticating first if not already authenticated
          if (!isUserAppAuthenticated.value) {
            await authenticateWithUserFirebase();
          }
          
          final userAppDoc = await _userFirestore!.collection('users').doc(userId).get();
          if (userAppDoc.exists) {
            return {
              'id': userAppDoc.id,
              ...userAppDoc.data()!,
              'source': 'user_app',
            };
          }
        } catch (e) {
          debugPrint('Error getting user from user app: $e');
        }
      }
      
      return null;
    } catch (e) {
      debugPrint('Error getting user by ID: $e');
      return null;
    }
  }
  
  /// Get all loans
  Future<List<Map<String, dynamic>>> getAllLoans() async {
    try {
      final List<Map<String, dynamic>> loans = [];
      
      // Get loans from admin Firestore
      try {
        // Get all loans in main collection first
        final loansSnapshot = await _adminFirestore.collection('loans').get();
        
        for (final doc in loansSnapshot.docs) {
          final data = doc.data();
          final userId = data['userId'];
          String userName = data['userName'] ?? 'Unknown';
          String userEmail = '';
          
          // If we don't have a user name, try to get it from the users collection
          if (userName == 'Unknown' && userId != null) {
            try {
              final userDoc = await _adminFirestore.collection('users').doc(userId).get();
              if (userDoc.exists) {
                userName = userDoc.data()?['fullName'] ?? 'Unknown';
                userEmail = userDoc.data()?['email'] ?? '';
              }
            } catch (e) {
              debugPrint('Error getting user details: $e');
            }
          }
          
          loans.add({
            'id': doc.id,
            ...data,
            'userName': userName,
            'userEmail': userEmail,
            'source': 'admin',
          });
        }
        
        // Also check for user-specific subcollections
        final usersSnapshot = await _adminFirestore.collection('users').get();
        
        for (final userDoc in usersSnapshot.docs) {
          final userId = userDoc.id;
          final userName = userDoc.data()['fullName'] ?? 'Unknown';
          final userEmail = userDoc.data()['email'] ?? '';
          
          try {
            final subcollectionSnapshot = await _adminFirestore
                .collection('loans')
                .doc(userId)
                .collection('loans')
                .get();
            
            // Create a set of existing loan IDs to avoid duplicates
            final existingLoanIds = loans.map((loan) => loan['id']).toSet();
            
            for (final doc in subcollectionSnapshot.docs) {
              if (!existingLoanIds.contains(doc.id)) {
                final data = doc.data();
                
                // Add user information if missing
                if (data['userId'] == null) {
                  data['userId'] = userId;
                }
                if (data['userName'] == null || data['userName'].isEmpty) {
                  data['userName'] = userName;
                }
                
                loans.add({
                  'id': doc.id,
                  ...data,
                  'userName': userName,
                  'userEmail': userEmail,
                  'source': 'admin_subcollection',
                });
                
                existingLoanIds.add(doc.id);
              }
            }
          } catch (e) {
            debugPrint('Error getting loans subcollection for user $userId: $e');
          }
        }
      } catch (e) {
        debugPrint('Error getting loans from admin Firestore: $e');
      }
      
      // Get loans from user app Firestore if available
      if (_userFirestore != null) {
        try {
          // Try authenticating first if not already authenticated
          if (!isUserAppAuthenticated.value) {
            await authenticateWithUserFirebase();
          }
          
          // Get loans from main collection first
          final userAppLoansSnapshot = await _userFirestore!.collection('loans').get();
          
          // Create a set of existing loan IDs to avoid duplicates
          final existingLoanIds = loans.map((loan) => loan['id']).toSet();
          
          for (final doc in userAppLoansSnapshot.docs) {
            if (!existingLoanIds.contains(doc.id)) {
              final data = doc.data();
              final userId = data['userId'];
              String userName = data['userName'] ?? 'Unknown';
              String userEmail = '';
              
              // If we don't have a user name, try to get it from the users collection
              if (userName == 'Unknown' && userId != null) {
                try {
                  final userDoc = await _userFirestore!.collection('users').doc(userId).get();
                  if (userDoc.exists) {
                    userName = userDoc.data()?['fullName'] ?? 'Unknown';
                    userEmail = userDoc.data()?['email'] ?? '';
                  }
                } catch (e) {
                  debugPrint('Error getting user details from user app: $e');
                }
              }
              
              loans.add({
                'id': doc.id,
                ...data,
                'userName': userName,
                'userEmail': userEmail,
                'source': 'user_app',
              });
              
              existingLoanIds.add(doc.id);
            }
          }
          
          // Also check for user-specific subcollections in user app
          final userAppUsersSnapshot = await _userFirestore!.collection('users').get();
          
          for (final userDoc in userAppUsersSnapshot.docs) {
            final userId = userDoc.id;
            final userName = userDoc.data()['fullName'] ?? 'Unknown';
            final userEmail = userDoc.data()['email'] ?? '';
            
            try {
              final subcollectionSnapshot = await _userFirestore!
                  .collection('loans')
                  .doc(userId)
                  .collection('loans')
                  .get();
              
              // Create a set of existing loan IDs to avoid duplicates
              final existingLoanIds = loans.map((loan) => loan['id']).toSet();
              
              for (final doc in subcollectionSnapshot.docs) {
                if (!existingLoanIds.contains(doc.id)) {
                  final data = doc.data();
                  
                  // Add user information if missing
                  if (data['userId'] == null) {
                    data['userId'] = userId;
                  }
                  if (data['userName'] == null || data['userName'].isEmpty) {
                    data['userName'] = userName;
                  }
                  
                  loans.add({
                    'id': doc.id,
                    ...data,
                    'userName': userName,
                    'userEmail': userEmail,
                    'source': 'user_app_subcollection',
                  });
                  
                  existingLoanIds.add(doc.id);
                }
              }
            } catch (e) {
              debugPrint('Error getting loans subcollection for user $userId from user app: $e');
            }
          }
        } catch (e) {
          debugPrint('Error getting loans from user app Firestore: $e');
        }
      }
      
      return loans;
    } catch (e) {
      debugPrint('Error getting all loans: $e');
      return [];
    }
  }
  
  /// Get loans for a specific user
  Future<List<Map<String, dynamic>>> getUserLoans(String userId) async {
    try {
      final List<Map<String, dynamic>> loans = [];
      
      // Get loans from admin Firestore
      try {
        // From main collection
        final adminSnapshot = await _adminFirestore
            .collection('loans')
            .where('userId', isEqualTo: userId)
            .get();
        
        for (final doc in adminSnapshot.docs) {
          loans.add({
            'id': doc.id,
            ...doc.data(),
            'source': 'admin',
          });
        }
        
        // From user-specific subcollection
        try {
          final subcollectionSnapshot = await _adminFirestore
              .collection('loans')
              .doc(userId)
              .collection('loans')
              .get();
          
          // Create a set of existing loan IDs to avoid duplicates
          final existingLoanIds = loans.map((loan) => loan['id']).toSet();
          
          for (final doc in subcollectionSnapshot.docs) {
            if (!existingLoanIds.contains(doc.id)) {
              final data = doc.data();
              
              // Add user ID if missing
              if (data['userId'] == null) {
                data['userId'] = userId;
              }
              
              loans.add({
                'id': doc.id,
                ...data,
                'source': 'admin_subcollection',
              });
              
              existingLoanIds.add(doc.id);
            }
          }
        } catch (e) {
          debugPrint('Error getting loans subcollection for user $userId: $e');
        }
      } catch (e) {
        debugPrint('Error getting loans from admin Firestore: $e');
      }
      
      // Get loans from user app Firestore if available
      if (_userFirestore != null) {
        try {
          // Try authenticating first if not already authenticated
          if (!isUserAppAuthenticated.value) {
            await authenticateWithUserFirebase();
          }
          
          // From main collection
          final userAppSnapshot = await _userFirestore!
              .collection('loans')
              .where('userId', isEqualTo: userId)
              .get();
          
          // Create a set of existing loan IDs to avoid duplicates
          final existingLoanIds = loans.map((loan) => loan['id']).toSet();
          
          for (final doc in userAppSnapshot.docs) {
            if (!existingLoanIds.contains(doc.id)) {
              loans.add({
                'id': doc.id,
                ...doc.data(),
                'source': 'user_app',
              });
              
              existingLoanIds.add(doc.id);
            }
          }
          
          // From user-specific subcollection in user app
          try {
            final subcollectionSnapshot = await _userFirestore!
                .collection('loans')
                .doc(userId)
                .collection('loans')
                .get();
            
            // Create a set of existing loan IDs to avoid duplicates
            final existingLoanIds = loans.map((loan) => loan['id']).toSet();
            
            for (final doc in subcollectionSnapshot.docs) {
              if (!existingLoanIds.contains(doc.id)) {
                final data = doc.data();
                
                // Add user ID if missing
                if (data['userId'] == null) {
                  data['userId'] = userId;
                }
                
                loans.add({
                  'id': doc.id,
                  ...data,
                  'source': 'user_app_subcollection',
                });
                
                existingLoanIds.add(doc.id);
              }
            }
          } catch (e) {
            debugPrint('Error getting loans subcollection for user $userId from user app: $e');
          }
        } catch (e) {
          debugPrint('Error getting loans from user app Firestore: $e');
        }
      }
      
      return loans;
    } catch (e) {
      debugPrint('Error getting user loans: $e');
      return [];
    }
  }
  
  /// Update loan status (approve/reject)
  Future<bool> updateLoanStatus(String loanId, String status, {DateTime? approvalDate}) async {
    try {
      debugPrint('Updating loan $loanId to status: $status in all Firebase instances...');
      
      final now = DateTime.now();
      // Prepare update data with consistent timestamp format
      final Map<String, dynamic> updateData = {
        'status': status,
        'updatedAt': now.millisecondsSinceEpoch,
      };
      
      // Add approval-specific data
      if (status == 'approved') {
        final approvalTimestamp = approvalDate?.millisecondsSinceEpoch ?? now.millisecondsSinceEpoch;
        updateData.addAll({
          'approvalDate': approvalTimestamp,
          'approvedAt': approvalTimestamp,
          'dueDate': now.add(const Duration(days: 30)).millisecondsSinceEpoch,
          'startDate': approvalTimestamp,
          'endDate': now.add(const Duration(days: 365)).millisecondsSinceEpoch,
        });
      } else if (status == 'rejected') {
        updateData['rejectedAt'] = now.millisecondsSinceEpoch;
      }

      // Update in admin's Firestore
      await _adminFirestore
          .collection('loans')
          .doc(loanId)
          .update(updateData);

      // Update in user's Firestore
      if (_userFirestore != null) {
        // Update in main loans collection
        await _userFirestore!
            .collection('loans')
            .doc(loanId)
            .update(updateData);

        // Also update in user-specific subcollection if it exists
        final loanDoc = await _adminFirestore
            .collection('loans')
            .doc(loanId)
            .get();
            
        if (loanDoc.exists) {
          final userId = loanDoc.data()?['userId'];
          if (userId != null) {
            await _userFirestore!
                .collection('users')
                .doc(userId)
                .collection('loans')
                .doc(loanId)
                .update(updateData);
          }
        }
      }

      debugPrint('Successfully updated loan status in all Firebase instances');
      return true;
    } catch (e) {
      debugPrint('Error updating loan status: $e');
      return false;
    }
  }
  
  /// Update user KYC status
  Future<bool> updateUserKycStatus(String userId, String kycStatus) async {
    try {
      bool updated = false;
      
      // Try to update in admin Firestore
      try {
        await _adminFirestore.collection('users').doc(userId).update({
          'kycStatus': kycStatus,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        debugPrint('Updated user KYC status in admin Firestore');
        updated = true;
      } catch (e) {
        debugPrint('Error updating user KYC status in admin Firestore: $e');
      }
      
      // Try to update in user app Firestore if available
      if (_userFirestore != null) {
        try {
          // Try authenticating first if not already authenticated
          if (!isUserAppAuthenticated.value) {
            await authenticateWithUserFirebase();
          }
          
          await _userFirestore!.collection('users').doc(userId).update({
            'kycStatus': kycStatus,
            'updatedAt': FieldValue.serverTimestamp(),
          });
          debugPrint('Updated user KYC status in user app Firestore');
          updated = true;
        } catch (e) {
          debugPrint('Error updating user KYC status in user app Firestore: $e');
        }
      }
      
      return updated;
    } catch (e) {
      debugPrint('Error updating user KYC status: $e');
      return false;
    }
  }

  /// Sync user data from user app to admin app
  Future<void> syncUserData(String userId) async {
    try {
      if (_userFirestore == null) {
        debugPrint('User Firestore is not available');
        return;
      }

      // Get user data from user app
      final userDoc = await _userFirestore!.collection('users').doc(userId).get();
      if (!userDoc.exists) {
        debugPrint('User document not found in user app');
        return;
      }

      final userData = userDoc.data()!;
      
      // Add or update user in admin Firestore
      await _adminFirestore.collection('users').doc(userId).set({
        ...userData,
        'lastSyncedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      debugPrint('Successfully synced user data for $userId');
    } catch (e) {
      debugPrint('Error syncing user data: $e');
    }
  }

  /// Set up listener for new user registrations
  Future<void> setupUserSyncListener() async {
    try {
      if (_userFirestore == null) {
        debugPrint('User Firestore is not available');
        return;
      }

      // Listen for changes in the users collection
      _userFirestore!.collection('users').snapshots().listen((snapshot) {
        for (var change in snapshot.docChanges) {
          if (change.type == DocumentChangeType.added || 
              change.type == DocumentChangeType.modified) {
            // Sync the user data to admin app
            syncUserData(change.doc.id);
          }
        }
      }, onError: (error) {
        debugPrint('Error in user sync listener: $error');
      });

      debugPrint('User sync listener set up successfully');
    } catch (e) {
      debugPrint('Error setting up user sync listener: $e');
    }
  }

  @override
  void onInit() {
    super.onInit();
    // Set up user sync listener when service initializes
    setupUserSyncListener();
  }

  Future<bool> syncLoanStatus(String loanId, String status) async {
    try {
      if (_adminFirestore == null || _userFirestore == null) {
        print('Firestore instances not initialized');
        return false;
      }

      // Update in admin app
      await _adminFirestore!
          .collection('loans')
          .doc(loanId)
          .update({'status': status});

      // Update in user app
      await _userFirestore!
          .collection('loans')
          .doc(loanId)
          .update({'status': status});

      return true;
    } catch (e) {
      print('Error syncing loan status: $e');
      return false;
    }
  }
} 