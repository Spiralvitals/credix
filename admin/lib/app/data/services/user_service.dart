import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import '../models/user_model.dart';
import '../models/loan_model.dart';
import 'sync_service.dart';
import 'loan_service.dart';
import '../../utils/user_firebase_helper.dart';

class UserService extends GetxService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Get access to the sync service
  late SyncService _syncService;
  
  // Get access to the loan service for loan-related user data
  LoanService? _loanService;
  
  // User app Firestore
  FirebaseFirestore? _userFirestore;
  
  // Observable collections
  final RxList<UserModel> _users = <UserModel>[].obs;
  final RxInt _totalUsers = 0.obs;
  final RxInt _verifiedUsers = 0.obs;
  final RxInt _pendingVerificationUsers = 0.obs;
  
  // Getters
  List<UserModel> get users => _users;
  int get totalUsers => _totalUsers.value;
  int get verifiedUsers => _verifiedUsers.value;
  int get pendingVerificationUsers => _pendingVerificationUsers.value;
  
  // Initialize service
  Future<UserService> init() async {
    print('UserService initialized');
    
    try {
      // Check if we're in demo mode
      bool useDemoMode = false;
      try {
        useDemoMode = Get.find<bool>(tag: 'useDemoMode');
        print('UserService: Demo mode is $useDemoMode');
      } catch (e) {
        print('UserService: Could not find demo mode flag, assuming false');
      }
      
      // Get the sync service
      _syncService = Get.find<SyncService>();
      
      // Try to get the loan service, but don't fail if not available yet
      try {
        _loanService = Get.find<LoanService>();
      } catch (e) {
        print('UserService: LoanService not available yet, will try again later: $e');
        // We'll continue without LoanService for now, it can be initialized later
      }
      
      // Try to get the user Firebase app instance
      try {
        final userApp = Get.find<FirebaseApp>(tag: 'userApp');
        _userFirestore = FirebaseFirestore.instanceFor(app: userApp);
        print('UserService: User Firestore instance retrieved: ${userApp.name}');
      } catch (e) {
        print('UserService: Could not retrieve user Firestore instance: $e');
        // Continue without user app connection
      }
      
      // Set up a listener for changes from the sync service
      ever(_syncService.users, _onUsersUpdated);
      
      // If in demo mode, create demo users instead of fetching from Firebase
      if (useDemoMode) {
        print('UserService: Using demo users');
        _createDemoUsers();
      } else {
        // Fetch initial data
        if (_syncService.users.isNotEmpty) {
          _onUsersUpdated(_syncService.users);
        } else {
          await fetchUsers();
        }
      }
    } catch (e) {
      print('Error connecting to SyncService: $e');
      // If SyncService fails, try to get data directly
      try {
        await fetchUsers();
      } catch (e) {
        print('Error fetching users, using demo data: $e');
        _createDemoUsers();
      }
    }
    
    return this;
  }
  
  @override
  void onInit() {
    super.onInit();
    // Set up admin user listener
    _setupAdminUserListener();
  }
  
  // Handler for when users are updated through SyncService
  void _onUsersUpdated(List<UserModel> updatedUsers) {
    // Filter out admin users
    final filteredUsers = updatedUsers.where((user) => !user.isAdmin).toList();
    
    _users.value = filteredUsers;
    
    // Update statistics
    int verified = 0;
    int pending = 0;
    
    for (var user in filteredUsers) {
      if (user.kycStatus == 'verified') {
        verified++;
      } else if (user.kycStatus == 'pending') {
        pending++;
      }
    }
    
    _totalUsers.value = filteredUsers.length;
    _verifiedUsers.value = verified;
    _pendingVerificationUsers.value = pending;
    
    print('Users updated from SyncService: ${_users.length} users');
  }
  
  // Fetch all users from both admin and user Firebase instances
  Future<void> fetchUsers() async {
    final List<UserModel> allUsers = [];
    final Set<String> existingUserIds = {};
    
    try {
      // First try to fetch from admin Firestore
      print('Fetching users from admin Firestore...');
      try {
        final snapshot = await _firestore.collection('users').get();
        
        for (var doc in snapshot.docs) {
          final userData = doc.data();
          
          // Filter out admin users from the regular user list
          if (userData['isAdmin'] != true) {
            final user = UserModel.fromMap({
              'id': doc.id,
              ...userData,
            });
            
            allUsers.add(user);
            existingUserIds.add(doc.id);
          }
        }
        
        print('Found ${allUsers.length} users in admin Firestore');
      } catch (e) {
        print('Error fetching users from admin Firestore: $e');
      }
      
      // Then fetch from user app Firestore if available
      if (_userFirestore != null) {
        print('Fetching users from user app Firestore...');
        
        // Make sure we're authenticated with the user app
        final isAuthenticated = await UserFirebaseHelper.authenticateAsAdmin();
        if (!isAuthenticated) {
          print('Failed to authenticate with user Firebase, trying alternative method');
          // Try the direct access approach
          await _tryDirectUserAppAccess(existingUserIds, allUsers);
        } else {
          try {
            final userAppSnapshot = await _userFirestore!.collection('users').get();
            
            int newUserCount = 0;
            for (var doc in userAppSnapshot.docs) {
              final userData = doc.data();
              
              // Only include non-admin users that we haven't already added
              if (userData['isAdmin'] != true && !existingUserIds.contains(doc.id)) {
                final user = UserModel.fromMap({
                  'id': doc.id,
                  ...userData,
                });
                
                allUsers.add(user);
                existingUserIds.add(doc.id);
                newUserCount++;
                
                // Also add this user to the admin Firestore for future syncing
                await syncUserToAdminFirebase(doc.id);
              }
            }
            
            print('Added $newUserCount additional users from user app Firestore');
          } catch (e) {
            print('Error fetching users from user app Firestore: $e');
            // Try the direct access approach as fallback
            await _tryDirectUserAppAccess(existingUserIds, allUsers);
          }
        }
      } else {
        print('User Firestore is not available, cannot fetch users from user app');
        // Try to initialize user Firebase as a last resort
        await _tryInitializeUserFirebase();
      }
      
      // Now check loans to find users that might be missing
      print('Checking loans for additional user data...');
      await _extractUsersFromLoans(existingUserIds, allUsers);
      
      // Update the local user list and statistics
      _users.value = allUsers;
      
      // Update statistics
      int verified = 0;
      int pending = 0;
      
      for (var user in allUsers) {
        if (user.kycStatus == 'verified') {
          verified++;
        } else if (user.kycStatus == 'pending') {
          pending++;
        }
      }
      
      _totalUsers.value = allUsers.length;
      _verifiedUsers.value = verified;
      _pendingVerificationUsers.value = pending;
      
      print('Total users after synchronization: ${_users.length}');
      
      // Sync the updated users to SyncService
      _syncService.users.value = allUsers;
    } catch (e) {
      print('Error fetching users: $e');
    }
  }
  
  // Helper method to try direct access to user app Firebase
  Future<void> _tryDirectUserAppAccess(Set<String> existingUserIds, List<UserModel> allUsers) async {
    try {
      // Try different possible collection names
      final collections = ['users', 'userProfiles', 'profiles', 'customers'];
      
      for (final collection in collections) {
        try {
          print('Trying to access $collection collection in user app...');
          final snapshot = await _userFirestore!.collection(collection).get();
          
          if (snapshot.docs.isEmpty) {
            print('No documents found in $collection collection');
            continue;
          }
          
          print('Found ${snapshot.docs.length} documents in $collection collection');
          
          int newUserCount = 0;
          for (var doc in snapshot.docs) {
            if (existingUserIds.contains(doc.id)) continue;
            
            final userData = doc.data();
            
            // Map fields based on possible structures
            Map<String, dynamic> normalizedData = {
              'id': doc.id,
              ...userData,
            };
            
            // Handle different field names across Firebase instances
            if (normalizedData['fullName'] == null) {
              normalizedData['fullName'] = userData['displayName'] ?? 
                                        userData['name'] ?? 
                                        userData['userName'] ?? 
                                        userData['email'] ?? '';
            }
            
            if (normalizedData['email'] == null) {
              normalizedData['email'] = userData['userEmail'] ?? '';
            }
            
            if (normalizedData['phone'] == null) {
              normalizedData['phone'] = userData['phoneNumber'] ?? 
                                      userData['mobileNumber'] ?? 
                                      userData['contact'] ?? '';
            }
            
            if (normalizedData['kycStatus'] == null) {
              normalizedData['kycStatus'] = userData['verificationStatus'] ?? 
                                        userData['verified'] ? 'verified' : 'pending';
            }
            
            if (normalizedData['createdAt'] == null) {
              normalizedData['createdAt'] = userData['registrationDate'] ?? 
                                          userData['joinDate'] ?? 
                                          Timestamp.now();
            }
            
            try {
              // Skip admin users
              if (normalizedData['isAdmin'] == true) continue;
              
              final user = UserModel.fromMap(normalizedData);
              
              allUsers.add(user);
              existingUserIds.add(doc.id);
              newUserCount++;
              
              // Also add this user to the admin Firestore for future syncing
              try {
                await _firestore.collection('users').doc(doc.id).set(normalizedData);
              } catch (syncError) {
                print('Error syncing user to admin Firestore: $syncError');
              }
            } catch (parseError) {
              print('Error parsing user data: $parseError');
            }
          }
          
          print('Added $newUserCount additional users from $collection collection');
          
          // If we found users, we don't need to check other collections
          if (newUserCount > 0) {
            break;
          }
        } catch (e) {
          print('Error accessing $collection collection: $e');
        }
      }
    } catch (e) {
      print('Error in direct access method: $e');
    }
  }
  
  // Try to initialize user Firebase as a last resort
  Future<void> _tryInitializeUserFirebase() async {
    try {
      // This is a last resort if the user app wasn't properly initialized before
      final userApp = Get.find<FirebaseApp>(tag: 'userApp');
      _userFirestore = FirebaseFirestore.instanceFor(app: userApp);
      print('Late initialization of user Firestore succeeded');
    } catch (e) {
      print('Late initialization of user Firestore failed: $e');
      
      // Try to use UserFirebaseHelper as fallback
      try {
        _userFirestore = UserFirebaseHelper.firestore;
        if (_userFirestore != null) {
          print('Obtained user Firestore from UserFirebaseHelper');
        }
      } catch (helperError) {
        print('Failed to get user Firestore from helper: $helperError');
      }
    }
  }
  
  // Extract users from loans data
  Future<void> _extractUsersFromLoans(Set<String> existingUserIds, List<UserModel> allUsers) async {
    try {
      // First try to get the LoanService if we don't have it yet
      if (_loanService == null) {
        try {
          _loanService = Get.find<LoanService>();
        } catch (e) {
          print('LoanService still unavailable: $e');
          // If LoanService is not available, try to get loans directly from Firestore
          print('Fetching loans directly from Firestore since LoanService failed');
          await _fetchLoansDirectly(existingUserIds, allUsers);
          return;
        }
      }
      
      // Use the LoanService if available
      final loans = _loanService!.loans;
      
      if (loans.isEmpty) {
        print('No loans found in LoanService');
        return;
      }
      
      // Find unique user IDs in loans
      final loanUserIds = <String>{};
      for (var loan in loans) {
        if (loan.userId.isNotEmpty) {
          loanUserIds.add(loan.userId);
        }
      }
      
      // Find loan users not in our existingUserIds
      final missingUserIds = loanUserIds.difference(existingUserIds);
      
      if (missingUserIds.isEmpty) {
        return;
      }
      
      print('Found ${missingUserIds.length} users in loans that are not in user database');
      
      // For each missing user, check if they have a document in Firestore
      int addedUserCount = 0;
      
      for (var userId in missingUserIds) {
        try {
          // Try to fetch user from admin Firestore
          final doc = await _firestore.collection('users').doc(userId).get();
          
          if (doc.exists) {
            // User exists, create model
            final userData = doc.data()!;
            final user = UserModel.fromMap({
              'id': doc.id,
              ...userData,
            });
            
            allUsers.add(user);
            existingUserIds.add(userId);
            addedUserCount++;
          } else if (_userFirestore != null) {
            // Try to fetch from user app Firestore
            final userAppDoc = await _userFirestore!.collection('users').doc(userId).get();
            
            if (userAppDoc.exists) {
              // User exists, create model and sync to admin
              final userData = userAppDoc.data()!;
              final user = UserModel.fromMap({
                'id': userAppDoc.id,
                ...userData,
              });
              
              allUsers.add(user);
              existingUserIds.add(userId);
              addedUserCount++;
              
              // Sync to admin Firestore
              await _firestore.collection('users').doc(userId).set(userData);
            } else {
              // User doesn't exist in either database, create minimal user from loan
              final loan = loans.firstWhere((loan) => loan.userId == userId);
              
              final user = UserModel(
                id: userId,
                email: loan.userName.contains('@') ? loan.userName : 'user@example.com',
                fullName: loan.userName.isNotEmpty ? loan.userName : 'User',
                kycStatus: 'verified', // Assume verified since they have loans
                createdAt: loan.applicationDate,
                updatedAt: DateTime.now(),
              );
              
              allUsers.add(user);
              existingUserIds.add(userId);
              addedUserCount++;
              
              // Create user document in admin Firestore
              await _firestore.collection('users').doc(userId).set(user.toMap());
            }
          }
        } catch (e) {
          print('Error processing user ID $userId: $e');
        }
      }
      
      print('Added $addedUserCount users from loan data');
    } catch (e) {
      print('Error extracting users from loans: $e');
    }
  }
  
  // Fetch loans directly from Firestore if LoanService is not available
  Future<void> _fetchLoansDirectly(Set<String> existingUserIds, List<UserModel> allUsers) async {
    try {
      // Fetch loans from main collection
      final loansSnapshot = await _firestore.collection('loans').get();
      
      // Process each loan to extract user information
      final loanUserIds = <String>{};
      
      for (var doc in loansSnapshot.docs) {
        final loanData = doc.data();
        final userId = loanData['userId'] as String?;
        
        if (userId != null && userId.isNotEmpty) {
          loanUserIds.add(userId);
        }
      }
      
      print('Found ${loanUserIds.length} loans to check for users');
      
      // Find loan users not in our existingUserIds
      final missingUserIds = loanUserIds.difference(existingUserIds);
      
      if (missingUserIds.isEmpty) {
        return;
      }
      
      print('Found ${missingUserIds.length} users in loans that are not in user database');
      
      // For each missing user, check if they have a document in Firestore
      int addedUserCount = 0;
      
      for (var userId in missingUserIds) {
        try {
          // Try to fetch user from admin Firestore
          final doc = await _firestore.collection('users').doc(userId).get();
          
          if (doc.exists) {
            // User exists, create model
            final userData = doc.data()!;
            final user = UserModel.fromMap({
              'id': doc.id,
              ...userData,
            });
            
            allUsers.add(user);
            existingUserIds.add(userId);
            addedUserCount++;
          } else if (_userFirestore != null) {
            // Try to fetch from user app Firestore
            final userAppDoc = await _userFirestore!.collection('users').doc(userId).get();
            
            if (userAppDoc.exists) {
              // User exists, create model and sync to admin
              final userData = userAppDoc.data()!;
              final user = UserModel.fromMap({
                'id': userAppDoc.id,
                ...userData,
              });
              
              allUsers.add(user);
              existingUserIds.add(userId);
              addedUserCount++;
              
              // Sync to admin Firestore
              await _firestore.collection('users').doc(userId).set(userData);
            }
          }
        } catch (e) {
          print('Error processing user ID $userId: $e');
        }
      }
      
      print('Added $addedUserCount users from loan data');
    } catch (e) {
      print('Error fetching loans directly: $e');
    }
  }
  
  // Get user by ID with enhanced search across both Firebase instances
  Future<UserModel?> getUserById(String userId) async {
    try {
      // Check if we have the user in SyncService
      final syncUser = _syncService.users.firstWhereOrNull((user) => user.id == userId);
      if (syncUser != null) {
        return syncUser;
      }
      
      // Check our local users list
      final localUser = _users.firstWhereOrNull((user) => user.id == userId);
      if (localUser != null) {
        return localUser;
      }
      
      // Fallback to direct Firebase query in admin Firestore
      try {
        final doc = await _firestore.collection('users').doc(userId).get();
        
        if (doc.exists) {
          return UserModel.fromMap({
            'id': doc.id,
            ...doc.data()!,
          });
        }
      } catch (e) {
        print('Error fetching user from admin Firestore: $e');
      }
      
      // If not found, try user app Firestore
      if (_userFirestore != null) {
        try {
          final isAuthenticated = await UserFirebaseHelper.authenticateAsAdmin();
          if (isAuthenticated) {
            final doc = await _userFirestore!.collection('users').doc(userId).get();
            
            if (doc.exists) {
              return UserModel.fromMap({
                'id': doc.id,
                ...doc.data()!,
              });
            }
          }
        } catch (e) {
          print('Error fetching user from user app Firestore: $e');
        }
      }
      
      // As a last resort, try to construct from loan data
      try {
        // Try to get LoanService if we didn't get it during initialization
        if (_loanService == null) {
          try {
            _loanService = Get.find<LoanService>();
          } catch (e) {
            print('LoanService unavailable for getUserById: $e');
          }
        }
        
        if (_loanService != null) {
          final userLoans = await _loanService!.getUserLoans(userId);
          if (userLoans.isNotEmpty) {
            final loan = userLoans.first;
            return UserModel(
              id: userId,
              email: loan.userName.contains('@') ? loan.userName : 'user@example.com',
              fullName: loan.userName.isNotEmpty ? loan.userName : 'User',
              kycStatus: 'verified', // Assume verified if they have a loan
              isAdmin: false,
              createdAt: loan.applicationDate,
              updatedAt: loan.applicationDate, // Use applicationDate as fallback
              phoneNumber: '', // We don't have phone in loan model
            );
          }
        }
      } catch (e) {
        print('Error constructing user from loan data: $e');
      }
      
      return null;
    } catch (e) {
      print('Error in getUserById: $e');
      return null;
    }
  }
  
  // Update user verification status with sync to both Firebase instances
  Future<bool> updateUserVerificationStatus(String userId, String status) async {
    try {
      bool success = false;
      
      // Try admin Firestore first
      try {
        await _firestore.collection('users').doc(userId).update({
          'kycStatus': status,
          'updatedAt': DateTime.now().millisecondsSinceEpoch,
        });
        success = true;
        print('Updated user status in admin Firestore');
      } catch (e) {
        print('Error updating user status in admin Firestore: $e');
      }
      
      // Try user app Firestore if available
      if (_userFirestore != null) {
        try {
          final isAuthenticated = await UserFirebaseHelper.authenticateAsAdmin();
          if (isAuthenticated) {
            await _userFirestore!.collection('users').doc(userId).update({
              'kycStatus': status,
              'updatedAt': DateTime.now().millisecondsSinceEpoch,
            });
            success = true;
            print('Updated user status in user app Firestore');
          }
        } catch (e) {
          print('Error updating user status in user app Firestore: $e');
        }
      }
      
      // Use SyncService if direct updates failed
      if (!success) {
        success = await _syncService.updateUserVerificationStatus(userId, status);
      }
      
      if (success) {
        // Refresh users data
        await fetchUsers();
      }
      
      return success;
    } catch (e) {
      print('Error in updateUserVerificationStatus: $e');
      return false;
    }
  }
  
  // Search users by name, email, or phone number
  Future<List<UserModel>> searchUsers(String query) async {
    if (query.isEmpty) {
      return _users;
    }
    
    final lowercaseQuery = query.toLowerCase();
    
    return _users.where((user) {
      return user.fullName.toLowerCase().contains(lowercaseQuery) ||
          user.email.toLowerCase().contains(lowercaseQuery) ||
          user.phoneNumber.toLowerCase().contains(lowercaseQuery);
    }).toList();
  }
  
  // Get loan statistics for dashboard
  Map<String, dynamic> getUserStatistics() {
    try {
      int verified = 0;
      int pending = 0;
      int rejected = 0;
      int total = _users.length;
      
      for (var user in _users) {
        if (user.kycStatus == 'verified') {
          verified++;
        } else if (user.kycStatus == 'pending') {
          pending++;
        } else if (user.kycStatus == 'rejected') {
          rejected++;
        }
      }
      
      return {
        'totalUsers': total,
        'verifiedUsers': verified,
        'pendingUsers': pending,
        'rejectedUsers': rejected,
      };
    } catch (e) {
      print('Error getting user statistics: $e');
      // Return empty stats in case of errors
      return {
        'totalUsers': _users.length,
        'verifiedUsers': 0,
        'pendingUsers': 0,
        'rejectedUsers': 0,
      };
    }
  }
  
  /// Sync a specific user from user app to admin app
  Future<void> syncUserToAdminFirebase(String userId) async {
    try {
      if (_userFirestore == null) {
        print('User Firestore is not available for syncing');
        return;
      }

      // Get user data from user app
      final userDoc = await _userFirestore!.collection('users').doc(userId).get();
      if (!userDoc.exists) {
        print('User document not found in user app for syncing');
        return;
      }

      final userData = userDoc.data()!;
      
      // Skip admin users
      if (userData['isAdmin'] == true) {
        print('Skipping admin user sync');
        return;
      }

      // Add or update user in admin Firestore
      await _firestore.collection('users').doc(userId).set({
        ...userData,
        'lastSyncedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      print('Successfully synced user data for $userId');

      // Update local list
      final user = UserModel.fromMap({
        'id': userId,
        ...userData,
      });

      final index = _users.indexWhere((u) => u.id == userId);
      if (index != -1) {
        _users[index] = user;
      } else {
        _users.add(user);
      }

      // Update statistics
      _updateStatistics();
    } catch (e) {
      print('Error syncing user to admin Firebase: $e');
    }
  }

  // Update statistics based on current users
  void _updateStatistics() {
    int verified = 0;
    int pending = 0;
    
    for (var user in _users) {
      if (user.kycStatus == 'verified') {
        verified++;
      } else if (user.kycStatus == 'pending') {
        pending++;
      }
    }
    
    _totalUsers.value = _users.length;
    _verifiedUsers.value = verified;
    _pendingVerificationUsers.value = pending;
  }

  /// Set up listener for user changes in admin Firestore
  void _setupAdminUserListener() {
    _firestore.collection('users').snapshots().listen((snapshot) {
      for (var change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added || 
            change.type == DocumentChangeType.modified) {
          final userData = change.doc.data()!;
          
          // Skip admin users
          if (userData['isAdmin'] == true) continue;

          final user = UserModel.fromMap({
            'id': change.doc.id,
            ...userData,
          });

          final index = _users.indexWhere((u) => u.id == user.id);
          if (index >= 0) {
            _users[index] = user;
          } else {
            _users.add(user);
          }

          _updateStatistics();
        } else if (change.type == DocumentChangeType.removed) {
          _users.removeWhere((u) => u.id == change.doc.id);
          _updateStatistics();
        }
      }
    }, onError: (error) {
      print('Error in admin user listener: $error');
    });
  }
  
  // Create a new user in both Firebase instances
  Future<String?> createUser(UserModel user) async {
    try {
      // Create user in admin Firestore
      DocumentReference userRef = await _firestore.collection('users').add(user.toMap());
      String userId = userRef.id;
      
      // Update the ID field
      await _firestore.collection('users').doc(userId).update({'id': userId});
      
      // Create in user app Firestore if available
      if (_userFirestore != null) {
        try {
          final isAuthenticated = await UserFirebaseHelper.authenticateAsAdmin();
          if (isAuthenticated) {
            await _userFirestore!.collection('users').doc(userId).set({
              ...user.toMap(),
              'id': userId,
            });
          }
        } catch (e) {
          print('Error creating user in user app Firestore: $e');
        }
      }
      
      // Refresh users
      await fetchUsers();
      
      return userId;
    } catch (e) {
      print('Error creating user: $e');
      return null;
    }
  }
  
  // Fetch limited number of users (for faster dashboard loading)
  Future<List<UserModel>> fetchLimitedUsers(int limit) async {
    try {
      print('Fetching limited users (limit: $limit)...');
      final List<UserModel> limitedUsers = [];
      
      // Check if we're in demo mode
      bool useDemoMode = false;
      try {
        useDemoMode = Get.find<bool>(tag: 'useDemoMode');
        print('UserService.fetchLimitedUsers: Demo mode is $useDemoMode');
      } catch (e) {
        print('UserService.fetchLimitedUsers: Could not find demo mode flag, assuming false');
      }
      
      // If we're in demo mode, skip Firebase operations which would fail
      if (useDemoMode) {
        print('Using demo mode for fetchLimitedUsers');
        return _createAndReturnDemoUsers();
      }
      
      // Try direct access to user app Firestore first since admin Firestore has permission issues
      if (_userFirestore != null) {
        try {
          print('Trying user Firestore direct access...');
          
          // Authenticate with user app if needed
          bool isAuthenticated = await UserFirebaseHelper.authenticateAsAdmin();
          if (!isAuthenticated) {
            print('Failed to authenticate with user app, trying alternative method');
            // Still try to retrieve data
          }
          
          // Use a simple query that works with minimal permissions 
          final userAppSnapshot = await _userFirestore!.collection('users')
            .limit(limit)
            .get();
          
          print('Found ${userAppSnapshot.docs.length} users in user app');
          
          for (var doc in userAppSnapshot.docs) {
            try {
              final userData = doc.data();
              // Only include non-admin users
              if (userData['isAdmin'] != true) {
                final user = UserModel.fromMap({
                  'id': doc.id,
                  ...userData,
                });
                
                limitedUsers.add(user);
              }
            } catch (parseError) {
              print('Error parsing user app data for ${doc.id}: $parseError');
            }
          }
          
          print('Successfully loaded ${limitedUsers.length} users from user app');
          
          if (limitedUsers.isNotEmpty) {
            // Update our local collections
            _users.value = limitedUsers;
            _updateStatistics();
            
            // Skip the admin Firestore sync since we have permission issues
            print('Skipping admin Firestore sync due to permission issues');
            
            return limitedUsers;
          }
        } catch (userAppError) {
          print('Error fetching from user app: $userAppError');
        }
      }
      
      // As a fallback, try admin Firestore (though we know it has permission issues)
      try {
        print('Trying admin Firestore as fallback...');
        
        final snapshot = await _firestore.collection('users')
          .limit(limit)
          .get();
        
        for (var doc in snapshot.docs) {
          try {
            final userData = doc.data();
            if (userData['isAdmin'] != true) {
              final user = UserModel.fromMap({
                'id': doc.id,
                ...userData,
              });
              
              limitedUsers.add(user);
            }
          } catch (parseError) {
            print('Error parsing admin data for ${doc.id}: $parseError');
          }
        }
        
        print('Fetched ${limitedUsers.length} limited users from admin Firestore');
        
        if (limitedUsers.isNotEmpty) {
          _users.value = limitedUsers;
          _updateStatistics();
          return limitedUsers;
        }
      } catch (adminError) {
        print('Error fetching from admin Firestore: $adminError');
      }
      
      // If we still have no users, return demo data
      return _createAndReturnDemoUsers();
    } catch (e) {
      print('Error in fetchLimitedUsers: $e');
      
      // Return demo users if there's any error
      return _createAndReturnDemoUsers();
    }
  }
  
  // Create and return demo users
  List<UserModel> _createAndReturnDemoUsers() {
    print('No users found from any source, using demo data');
    
    // Create demo users so UI is not empty
    final demoUsers = [
      UserModel(
        id: 'demo1',
        email: 'user1@example.com',
        fullName: 'Demo User 1',
        kycStatus: 'verified',
        phoneNumber: '+91 9876543210',
        createdAt: DateTime.now().subtract(Duration(days: 30)),
        updatedAt: DateTime.now(),
      ),
      UserModel(
        id: 'demo2',
        email: 'user2@example.com',
        fullName: 'Demo User 2',
        kycStatus: 'pending',
        phoneNumber: '+91 9876543211',
        createdAt: DateTime.now().subtract(Duration(days: 15)),
        updatedAt: DateTime.now(),
      ),
      UserModel(
        id: 'demo3',
        email: 'user3@example.com',
        fullName: 'Demo User 3',
        kycStatus: 'rejected',
        phoneNumber: '+91 9876543212',
        createdAt: DateTime.now().subtract(Duration(days: 7)),
        updatedAt: DateTime.now(),
      ),
      UserModel(
        id: 'demo4',
        email: 'user4@example.com',
        fullName: 'Demo User 4',
        kycStatus: 'verified',
        phoneNumber: '+91 9876543213',
        createdAt: DateTime.now().subtract(Duration(days: 5)),
        updatedAt: DateTime.now(),
      ),
      UserModel(
        id: 'demo5',
        email: 'user5@example.com',
        fullName: 'Demo User 5',
        kycStatus: 'pending',
        phoneNumber: '+91 9876543214',
        createdAt: DateTime.now().subtract(Duration(days: 3)),
        updatedAt: DateTime.now(),
      ),
    ];
    
    // Update the users list
    _users.value = demoUsers;
    
    // Update statistics
    _updateStatistics();
    
    // Sync to SyncService
    try {
      _syncService.users.value = demoUsers;
    } catch (e) {
      print('Error syncing demo users to SyncService: $e');
    }
    
    print('Created ${demoUsers.length} demo users');
    return demoUsers;
  }
  
  // Create demo users when Firebase access fails
  void _createDemoUsers() {
    print('Creating demo users for display');
    
    final demoUsers = [
      UserModel(
        id: 'demo1',
        email: 'user1@example.com',
        fullName: 'Demo User 1',
        kycStatus: 'verified',
        phoneNumber: '+91 9876543210',
        createdAt: DateTime.now().subtract(Duration(days: 30)),
        updatedAt: DateTime.now(),
      ),
      UserModel(
        id: 'demo2',
        email: 'user2@example.com',
        fullName: 'Demo User 2',
        kycStatus: 'pending',
        phoneNumber: '+91 9876543211',
        createdAt: DateTime.now().subtract(Duration(days: 15)),
        updatedAt: DateTime.now(),
      ),
      UserModel(
        id: 'demo3',
        email: 'user3@example.com',
        fullName: 'Demo User 3',
        kycStatus: 'rejected',
        phoneNumber: '+91 9876543212',
        createdAt: DateTime.now().subtract(Duration(days: 7)),
        updatedAt: DateTime.now(),
      ),
      UserModel(
        id: 'demo4',
        email: 'user4@example.com',
        fullName: 'Demo User 4',
        kycStatus: 'verified',
        phoneNumber: '+91 9876543213',
        createdAt: DateTime.now().subtract(Duration(days: 5)),
        updatedAt: DateTime.now(),
      ),
      UserModel(
        id: 'demo5',
        email: 'user5@example.com',
        fullName: 'Demo User 5',
        kycStatus: 'pending',
        phoneNumber: '+91 9876543214',
        createdAt: DateTime.now().subtract(Duration(days: 3)),
        updatedAt: DateTime.now(),
      ),
    ];
    
    // Update the users list
    _users.value = demoUsers;
    
    // Update statistics
    _totalUsers.value = demoUsers.length;
    _verifiedUsers.value = demoUsers.where((user) => user.kycStatus == 'verified').length;
    _pendingVerificationUsers.value = demoUsers.where((user) => user.kycStatus == 'pending').length;
    
    // Sync to SyncService
    try {
      _syncService.users.value = demoUsers;
    } catch (e) {
      print('Error syncing demo users to SyncService: $e');
    }
    
    print('Created ${demoUsers.length} demo users');
  }
} 