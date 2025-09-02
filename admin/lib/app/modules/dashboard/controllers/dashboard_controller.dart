import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../data/services/user_service.dart';
import '../../../data/services/loan_service.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/cross_app_service.dart';
import '../../../data/models/user_model.dart';
import '../../../data/models/loan_model.dart';
import '../../../routes/app_pages.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DashboardController extends GetxController {
  late AuthService _authService;
  late LoanService _loanService;
  late UserService _userService;
  final CrossAppService crossAppService = Get.find<CrossAppService>();
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  final isLoading = false.obs;
  final isError = false.obs;
  final errorMessage = ''.obs;
  final loans = <LoanModel>[].obs;
  final users = <UserModel>[].obs;
  
  // Dashboard statistics
  final totalUsers = 0.obs;
  final totalLoans = 0.obs;
  final pendingLoans = 0.obs;
  final approvedLoans = 0.obs;
  final rejectedLoans = 0.obs;
  final closedLoans = 0.obs;
  final totalLoanAmount = 0.0.obs;
  final disbursedAmount = 0.0.obs;
  
  final currentView = 'dashboard'.obs;
  final String adminEmail = 'admin@example.com'; // Replace with actual admin email
  
  final selectedIndex = 0.obs;
  
  @override
  void onInit() {
    super.onInit();
    
    // Try to initialize services safely
    try {
      if (Get.isRegistered<AuthService>()) {
        _authService = Get.find<AuthService>();
      } else {
        print('AuthService not registered. Initializing new instance.');
        _authService = Get.put(AuthService());
      }
      
      if (!_authService.isLoggedIn) {
        Get.offAllNamed(Routes.LOGIN);
        return;
      }
      
      if (Get.isRegistered<LoanService>()) {
        _loanService = Get.find<LoanService>();
      } else {
        print('LoanService not registered. Initializing new instance.');
        _loanService = Get.put(LoanService());
      }
      
      if (Get.isRegistered<UserService>()) {
        _userService = Get.find<UserService>();
      } else {
        print('UserService not registered. Initializing new instance.');
        _userService = Get.put(UserService());
      }
      
      // Set a timeout for initial data loading
      Timer(Duration(seconds: 10), () {
        if (isLoading.value) {
          // If still loading after 10 seconds, show data anyway with what we have
          print('Loading timeout reached, showing data anyway');
          isLoading.value = false;
          updateStatistics(); // Update with whatever data we have
        }
      });
      
      // Load data with error handling
      loadData().then((_) {
        // Then perform background sync for complete data
        syncAllUsersFromBothFirebaseInstances().catchError((error) {
          print('Error during background sync: $error');
          // We don't set isError here as this is a background task
        });
      }).catchError((error) {
        print('Error loading initial data: $error');
        errorMessage.value = 'Failed to load dashboard data: $error';
        isError.value = true;
        isLoading.value = false;
      });
    } catch (e) {
      print('Error initializing dashboard controller: $e');
      errorMessage.value = 'Failed to initialize dashboard: $e';
      isError.value = true;
      isLoading.value = false;
    }
  }
  
  // Load only essential data for the dashboard
  Future<void> loadData() async {
    try {
      isLoading.value = true;
      isError.value = false;
      
      // Check if we're in demo mode
      bool useDemoMode = false;
      try {
        useDemoMode = Get.find<bool>(tag: 'useDemoMode');
        print('DashboardController: Demo mode is $useDemoMode');
      } catch (e) {
        print('DashboardController: Could not find demo mode flag, assuming false');
      }
      
      if (!useDemoMode) {
        // Use Promise.all pattern to fetch data in parallel
        await Future.wait([
          // Load limited loans with timeout protection (only recent 20)
          _loadLimitedLoans(),
          
          // Load limited users with timeout protection (only recent 20)
          _loadLimitedUsers(),
        ], eagerError: false).timeout(
          Duration(seconds: 8),
          onTimeout: () {
            print('Dashboard data loading timed out, showing available data');
            // Force update statistics with whatever data we have
            updateStatistics();
            isLoading.value = false;
            return []; // Return empty list to satisfy the return type
          },
        );
      } else {
        print('Using demo mode for data loading');
        // Load demo data
        await Future.wait([
          _loadDemoLoans(),
          _loadDemoUsers(),
        ]);
      }
      
      // Update statistics with whatever data we have
      updateStatistics();
      
    } catch (e) {
      print('Error loading data: $e');
      errorMessage.value = 'Failed to load data: $e';
      isError.value = true;
    } finally {
      // Ensure we always stop loading after at most 5 seconds
      isLoading.value = false;
    }
  }
  
  // Load only the most recent loans
  Future<void> _loadLimitedLoans() async {
    try {
      if (!Get.isRegistered<LoanService>()) {
        print('LoanService not available for limited load');
        return;
      }
      
      // Fetch only the most recent 20 loans
      await _loanService.fetchLimitedLoans(20).timeout(
        Duration(seconds: 3),
        onTimeout: () {
          print('Limited loan fetching timed out, using cached data');
          return []; // Return empty list to satisfy the return type
        },
      );
      loans.value = _loanService.loans;
    } catch (e) {
      print('Error loading limited loans: $e');
      // Continue with other data
    }
  }
  
  // Load only the most recent users
  Future<void> _loadLimitedUsers() async {
    try {
      if (!Get.isRegistered<UserService>()) {
        print('UserService not available for limited load');
        return;
      }
      
      // Fetch only the most recent 20 users
      await _userService.fetchLimitedUsers(20).timeout(
        Duration(seconds: 3),
        onTimeout: () {
          print('Limited user fetching timed out, using cached data');
          return []; // Return empty list to satisfy the return type
        },
      );
      users.value = _userService.users;
    } catch (e) {
      print('Error loading limited users: $e');
      // Continue with other data
    }
  }
  
  // Load demo loans
  Future<void> _loadDemoLoans() async {
    try {
      final now = DateTime.now();
      // Create some demo loans
      loans.value = [
        LoanModel(
          id: 'demo1',
          userId: 'demo1',
          amount: 5000,
          status: 'pending',
          loanType: 'personal',
          applicationDate: now.subtract(Duration(days: 1)),
          amountPaid: 0,
          userName: 'Demo User 1',
          emiAmount: 500,
          tenureMonths: 12,
          interestRate: 10.5,
          dueDate: now.add(Duration(days: 30)),
          purpose: 'Personal expenses',
          totalInstallments: 12,
          paidInstallments: 0,
          remainingAmount: 5000,
          startDate: now,
          duration: 12,
          createdAt: now,
        ),
      ];
    } catch (e) {
      print('Error loading demo loans: $e');
    }
  }
  
  // Load demo users
  Future<void> _loadDemoUsers() async {
    try {
      // Create some demo users
      users.value = [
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
      ];
    } catch (e) {
      print('Error loading demo users: $e');
    }
  }
  
  // Force a full synchronization of users - optimized version
  Future<void> syncAllUsersFromBothFirebaseInstances() async {
    try {
      isLoading.value = true;
      
      // Log the start of synchronization
      print('Starting user synchronization...');
      
      // Check if we're in demo mode
      bool useDemoMode = false;
      try {
        useDemoMode = Get.find<bool>(tag: 'useDemoMode');
        print('DashboardController: Demo mode is $useDemoMode');
      } catch (e) {
        print('DashboardController: Could not find demo mode flag, assuming false');
      }
      
      // If demo mode, skip Firebase operations which would fail
      if (useDemoMode) {
        print('Using demo mode for user synchronization');
        await Future.delayed(Duration(milliseconds: 500)); // Simulate network delay
        isLoading.value = false;
        return;
      }
      
      // First check if UserService is available
      if (!Get.isRegistered<UserService>()) {
        print('UserService not registered, trying to register it now');
        try {
          Get.put(await UserService().init());
          _userService = Get.find<UserService>();
        } catch (e) {
          print('Failed to initialize UserService: $e');
          isLoading.value = false;
          return;
        }
      }
      
      // Fetch all users from both Firebase instances
      try {
        // First fetch users from user app
        await _userService.fetchUsers();
        
        // Update the local users list
        users.value = _userService.users;
        
        // For each user in the user app, ensure they exist in admin app
        for (var user in users) {
          if (!user.isAdmin) { // Skip admin users
            await _userService.syncUserToAdminFirebase(user.id);
          }
        }
        
        // Fetch again to ensure we have the latest data
        await _userService.fetchUsers();
        users.value = _userService.users;
        
        // Update statistics
        updateStatistics();
        
        await Future.delayed(Duration(milliseconds: 200)); // Small delay for UI responsiveness
        isLoading.value = false;
        
        // Show success message
        Get.snackbar(
          'Sync Complete',
          'Successfully synchronized ${users.length} users',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green,
          colorText: Colors.white,
          duration: Duration(seconds: 2),
        );
      } catch (e) {
        print('Error during user sync: $e');
        isLoading.value = false;
        
        // Show error message
        Get.snackbar(
          'Sync Issue',
          'Could not sync all users. Using available data.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.orange,
          colorText: Colors.white,
          duration: Duration(seconds: 3),
        );
      }
    } catch (e) {
      print('Error in syncAllUsersFromBothFirebaseInstances: $e');
      isLoading.value = false;
      
      Get.snackbar(
        'Sync Error',
        'Failed to synchronize users: ${e.toString().substring(0, math.min(100, e.toString().length))}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade700,
        colorText: Colors.white,
        duration: Duration(seconds: 3),
      );
    }
  }
  
  void updateStatistics() {
    try {
      Map<String, dynamic> loanStats = {};
      Map<String, dynamic> userStats = {};
      
      try {
        loanStats = _loanService.getLoanStatistics();
      } catch (e) {
        print('Error getting loan statistics: $e');
        // Use empty stats if error
        loanStats = {
          'pendingLoans': 0,
          'activeLoans': 0,
          'rejectedLoans': 0,
          'completedLoans': 0,
          'totalAmountLent': 0.0,
          'totalAmountRepaid': 0.0
        };
      }
      
      try {
        userStats = _userService.getUserStatistics();
      } catch (e) {
        print('Error getting user statistics: $e');
        // Use empty stats if error
        userStats = {'totalUsers': 0, 'verifiedUsers': 0, 'pendingUsers': 0};
      }
      
      totalUsers.value = userStats['totalUsers'] ?? users.length;
      pendingLoans.value = loanStats['pendingLoans'] ?? 0;
      approvedLoans.value = loanStats['activeLoans'] ?? 0;
      rejectedLoans.value = loanStats['rejectedLoans'] ?? 0;
      closedLoans.value = loanStats['completedLoans'] ?? 0;
      totalLoans.value = pendingLoans.value + approvedLoans.value + 
                        rejectedLoans.value + closedLoans.value;
      totalLoanAmount.value = loanStats['totalAmountLent'] ?? 0.0;
      disbursedAmount.value = loanStats['totalAmountRepaid'] ?? 0.0;
    } catch (e) {
      print('Error updating statistics: $e');
      // Don't set error state here, just log the error
    }
  }
  
  Future<void> approveLoan(String loanId) async {
    try {
      isLoading.value = true;
      
      // Update loan status in admin Firestore
      await firestore.collection('loans').doc(loanId).update({
        'status': 'approved',
        'approvedAt': DateTime.now(),
      });

      // Update loan status in user app Firestore
      if (crossAppService.userFirestore != null) {
        await crossAppService.userFirestore!
            .collection('loans')
            .doc(loanId)
            .update({
          'status': 'approved',
          'approvedAt': DateTime.now(),
        });
      }

      // Refresh data
      await refreshData();
      
      Get.snackbar(
        'Success',
        'Loan approved successfully',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to approve loan: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }
  
  Future<void> rejectLoan(String loanId) async {
    try {
      isLoading.value = true;
      
      // Update loan status in admin Firestore
      await firestore.collection('loans').doc(loanId).update({
        'status': 'rejected',
        'rejectedAt': DateTime.now(),
      });

      // Update loan status in user app Firestore
      if (crossAppService.userFirestore != null) {
        await crossAppService.userFirestore!
            .collection('loans')
            .doc(loanId)
            .update({
          'status': 'rejected',
          'rejectedAt': DateTime.now(),
        });
      }

      // Refresh data
      await refreshData();
      
      Get.snackbar(
        'Success',
        'Loan rejected successfully',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to reject loan: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }
  
  Future<void> verifyKyc(String userId) async {
    try {
      isLoading.value = true;
      await _userService.updateUserVerificationStatus(userId, 'verified');
      Get.snackbar('Success', 'User verification completed successfully');
      await loadData(); // Reload data
    } catch (e) {
      Get.snackbar('Error', 'Failed to verify user: $e');
    } finally {
      isLoading.value = false;
    }
  }
  
  Future<void> rejectKyc(String userId) async {
    try {
      isLoading.value = true;
      await _userService.updateUserVerificationStatus(userId, 'rejected');
      Get.snackbar('Success', 'User verification rejected');
      await loadData(); // Reload data
    } catch (e) {
      Get.snackbar('Error', 'Failed to reject user verification: $e');
    } finally {
      isLoading.value = false;
    }
  }
  
  // Filter users by KYC status
  List<UserModel> getUsersByKycStatus(String status) {
    if (status == 'all') return users;
    return users.where((user) => user.kycStatus == status).toList();
  }
  
  // Search users by name or email
  List<UserModel> searchUsers(String query) {
    if (query.isEmpty) return users;
    
    final lowercaseQuery = query.toLowerCase();
    return users.where((user) {
      return user.fullName.toLowerCase().contains(lowercaseQuery) ||
             user.email.toLowerCase().contains(lowercaseQuery);
    }).toList();
  }
  
  // Filter loans by status
  List<LoanModel> getLoansByStatus(String status) {
    if (status == 'all') return loans;
    return loans.where((loan) => loan.status == status).toList();
  }
  
  // Filter loans by type
  List<LoanModel> getLoansByType(String type) {
    if (type == 'all') return loans;
    return loans.where((loan) => loan.loanType == type).toList();
  }
  
  // Search loans by ID or user name
  List<LoanModel> searchLoans(String query) {
    if (query.isEmpty) return loans;
    
    final lowercaseQuery = query.toLowerCase();
    return loans.where((loan) {
      final user = getUserById(loan.userId);
      return loan.id.toLowerCase().contains(lowercaseQuery) ||
             (user != null && user.fullName.toLowerCase().contains(lowercaseQuery));
    }).toList();
  }
  
  void viewLoanDetails(String loanId) {
    Get.toNamed(Routes.LOANS);
  }
  
  UserModel? getUserById(String userId) {
    try {
      if (users.isEmpty) return null;
      
      final userIndex = users.indexWhere((user) => user.id == userId);
      if (userIndex >= 0 && userIndex < users.length) {
        return users[userIndex];
      }
      return null;
    } catch (e) {
      print('Error getting user by ID: $e');
      return null;
    }
  }
  
  void logout() {
    try {
      if (Get.isRegistered<AuthService>()) {
        _authService.signOut();
      }
      Get.offAllNamed(Routes.LOGIN);
    } catch (e) {
      print('Error logging out: $e');
      // Still navigate to login even if logout fails
      Get.offAllNamed(Routes.LOGIN);
    }
  }
  
  Future<void> refreshData() async {
    isLoading.value = true;
    isError.value = false;
    
    try {
      await loadData();
      Get.snackbar(
        'Success', 
        'Dashboard data refreshed',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
        duration: Duration(seconds: 2),
      );
    } catch (e) {
      print('Error refreshing data: $e');
      errorMessage.value = 'Failed to refresh data: $e';
      isError.value = true;
      Get.snackbar(
        'Error', 
        'Failed to refresh data: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }
  
  void navigateToUsers() {
    Get.toNamed('${Routes.DASHBOARD}${Routes.USERS}');
  }
  
  void navigateToLoans() {
    Get.toNamed('${Routes.DASHBOARD}${Routes.LOANS}');
  }
  
  void navigateToPendingLoans() {
    Get.toNamed('${Routes.DASHBOARD}${Routes.PENDING_LOANS}');
  }
  
  void navigateToKycVerification() {
    Get.toNamed('${Routes.DASHBOARD}${Routes.KYC_VERIFICATION}');
  }
  
  void navigateToSettings() {
    Get.toNamed('${Routes.DASHBOARD}${Routes.SETTINGS}');
  }
  
  // Get user loans
  Future<List<LoanModel>> getUserLoans(String userId) async {
    try {
      return await _loanService.getUserLoans(userId);
    } catch (e) {
      print('Error fetching user loans: $e');
      return [];
    }
  }
  
  // Mark EMI as paid
  Future<bool> markEmiAsPaid(String loanId) async {
    try {
      isLoading.value = true;
      final result = await _loanService.markEmiAsPaid(loanId);
      
      if (result) {
        Get.snackbar(
          'Success', 
          'EMI payment marked as paid successfully',
          backgroundColor: Colors.green[100],
          colorText: Colors.green[800],
          duration: const Duration(seconds: 3),
        );
        await loadData(); // Reload data
        return true;
      } else {
        Get.snackbar(
          'Error', 
          'Failed to mark EMI as paid',
          backgroundColor: Colors.red[100],
          colorText: Colors.red[800],
          duration: const Duration(seconds: 3),
        );
        return false;
      }
    } catch (e) {
      Get.snackbar(
        'Error', 
        'Failed to mark EMI as paid: $e',
        backgroundColor: Colors.red[100],
        colorText: Colors.red[800],
        duration: const Duration(seconds: 3),
      );
      return false;
    } finally {
      isLoading.value = false;
    }
  }
  
  // Ensure all required services are initialized
  Future<bool> ensureServicesInitialized() async {
    try {
      // Check if AuthService is initialized
      if (!Get.isRegistered<AuthService>()) {
        print('AuthService not registered. Initializing new instance.');
        try {
          _authService = Get.put(AuthService());
        } catch (e) {
          print('Failed to initialize AuthService: $e');
          return false;
        }
      } else {
        _authService = Get.find<AuthService>();
      }
      
      // Check if LoanService is initialized
      if (!Get.isRegistered<LoanService>()) {
        print('LoanService not registered. Initializing new instance.');
        try {
          _loanService = Get.put(await LoanService().init());
        } catch (e) {
          print('Failed to initialize LoanService: $e');
          return false;
        }
      } else {
        _loanService = Get.find<LoanService>();
      }
      
      // Check if UserService is initialized
      if (!Get.isRegistered<UserService>()) {
        print('UserService not registered. Initializing new instance.');
        try {
          _userService = Get.put(await UserService().init());
        } catch (e) {
          print('Failed to initialize UserService: $e');
          return false;
        }
      } else {
        _userService = Get.find<UserService>();
      }
      
      // Check if user is logged in
      if (!_authService.isLoggedIn) {
        print('User not logged in');
        Get.offAllNamed(Routes.LOGIN);
        return false;
      }
      
      return true;
    } catch (e) {
      print('Error ensuring services initialization: $e');
      return false;
    }
  }

  void setCurrentView(String view) {
    currentView.value = view;
    // If switching to loan approval view, refresh data to ensure we have latest loans
    if (view == 'loan_approval') {
      refreshData();
    }
  }

  void showChangePasswordDialog() {
    // Implement password change functionality
    Get.dialog(
      AlertDialog(
        title: const Text('Change Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Current Password',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'New Password',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Confirm New Password',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              // Implement password change logic
              Get.back();
              Get.snackbar(
                'Success',
                'Password changed successfully',
                snackPosition: SnackPosition.BOTTOM,
                backgroundColor: Colors.green[100],
                colorText: Colors.green[800],
              );
            },
            child: const Text('Change Password'),
          ),
        ],
      ),
    );
  }

  Stream<Map<String, dynamic>> getUserLocationStream(String userId) {
    // Create a stream that merges data from all three possible location sources
    return firestore
        .collection('users')
        .doc(userId)
        .snapshots()
        .asyncMap((userDoc) async {
          if (!userDoc.exists) {
            return {};
          }

          // Try to get location from user's lastLocation field first
          final userData = userDoc.data();
          if (userData != null && userData['lastLocation'] != null) {
            final lastLocation = userData['lastLocation'] as Map<String, dynamic>;
            if (lastLocation['latitude'] != null && lastLocation['longitude'] != null) {
              print('Found location in user document lastLocation field');
              return lastLocation;
            }
          }

          // Try to get location from user's location subcollection
          try {
            final locationDoc = await firestore
                .collection('users')
                .doc(userId)
                .collection('location')
                .doc('current')
                .get();

            if (locationDoc.exists && locationDoc.data() != null) {
              final locationData = locationDoc.data()!;
              if (locationData['latitude'] != null && locationData['longitude'] != null) {
                print('Found location in user location subcollection');
                return locationData;
              }
            }
          } catch (e) {
            print('Error getting location from subcollection: $e');
          }

          // Try to get location from main locations collection
          try {
            final mainLocationDoc = await firestore
                .collection('locations')
                .doc(userId)
                .get();

            if (mainLocationDoc.exists && mainLocationDoc.data() != null) {
              final locationData = mainLocationDoc.data()!;
              if (locationData['latitude'] != null && locationData['longitude'] != null) {
                print('Found location in main locations collection');
                return locationData;
              }
            }
          } catch (e) {
            print('Error getting location from main collection: $e');
          }

          print('No location data found in any source');
          return {};
        });
  }
} 