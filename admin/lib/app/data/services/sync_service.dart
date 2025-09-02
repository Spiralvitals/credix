import 'dart:async';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/loan_model.dart';
import '../models/user_model.dart';
import 'auth_service.dart';
import '../../utils/user_firebase_helper.dart';
import 'cross_app_service.dart';

class SyncService extends GetxService {
  final FirebaseFirestore _adminFirestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  // Get the auth service to check if we're in dev mode
  final AuthService _authService = Get.find<AuthService>();
  
  // Observable lists for real-time updates
  final RxList<LoanModel> loans = <LoanModel>[].obs;
  final RxList<UserModel> users = <UserModel>[].obs;
  
  // Streams for listening to changes
  StreamSubscription<QuerySnapshot>? _loansStream;
  StreamSubscription<QuerySnapshot>? _usersStream;
  
  // For storing admin actions
  final RxList<Map<String, dynamic>> adminActions = <Map<String, dynamic>>[].obs;

  // User Firebase instance
  FirebaseFirestore? _userFirestore;
  
  // Subscription cancellation functions
  StreamSubscription<QuerySnapshot>? _userSubscription;
  StreamSubscription<QuerySnapshot>? _loanSubscription;
  
  // Initialize service
  Future<SyncService> init() async {
    print('SyncService initialization started');
    
    try {
      // Get user Firestore instance from CrossAppService
      final crossAppService = Get.find<CrossAppService>();
      if (crossAppService.isUserAppAuthenticated.value) {
        try {
          final userApp = Get.find<FirebaseApp>(tag: 'userApp');
          _userFirestore = FirebaseFirestore.instanceFor(app: userApp);
          print('User Firestore instance retrieved: ${userApp.name}');
          
          // Set up real-time listeners
          _setupUserListener();
          _setupLoanListener();
        } catch (e) {
          print('Error getting user Firestore instance: $e');
        }
      }
    } catch (e) {
      print('Error in SyncService initialization: $e');
    }
    
    return this;
  }
  
  @override
  void onInit() {
    super.onInit();
    _initializeService();
  }
  
  Future<void> _initializeService() async {
    print('SyncService initialization started');
    
    try {
      // Get user Firestore instance from CrossAppService
      final crossAppService = Get.find<CrossAppService>();
      if (crossAppService.isUserAppAuthenticated.value) {
        try {
          final userApp = Get.find<FirebaseApp>(tag: 'userApp');
          _userFirestore = FirebaseFirestore.instanceFor(app: userApp);
          print('User Firestore instance retrieved: ${userApp.name}');
          
          // Set up real-time listeners
          _setupUserListener();
          _setupLoanListener();
        } catch (e) {
          print('Error getting user Firestore instance: $e');
        }
      }
    } catch (e) {
      print('Error in SyncService initialization: $e');
    }
  }
  
  void _setupUserListener() {
    try {
      // Listen to user app users collection
      if (_userFirestore != null) {
        _userSubscription = _userFirestore!
            .collection('users')
            .snapshots()
            .listen((snapshot) async {
          for (var change in snapshot.docChanges) {
            final userData = change.doc.data() as Map<String, dynamic>;
            
            // Skip admin users
            if (userData['isAdmin'] == true) continue;
            
            final user = UserModel.fromMap({
              'id': change.doc.id,
              ...userData,
            });
            
            // Sync to admin Firestore
            await _adminFirestore
                .collection('users')
                .doc(change.doc.id)
                .set(userData, SetOptions(merge: true));
            
            // Update local list
            if (change.type == DocumentChangeType.added) {
              if (!users.any((u) => u.id == user.id)) {
                users.add(user);
              }
            } else if (change.type == DocumentChangeType.modified) {
              final index = users.indexWhere((u) => u.id == user.id);
              if (index != -1) {
                users[index] = user;
              } else {
                users.add(user);
              }
            } else if (change.type == DocumentChangeType.removed) {
              users.removeWhere((u) => u.id == user.id);
            }
          }
          
          print('Users updated: ${users.length} users from Firestore');
        });
        
        print('User sync listener set up successfully');
      }
    } catch (e) {
      print('Error setting up user listener: $e');
    }
  }
  
  void _setupLoanListener() {
    try {
      // Listen to user app loans collection
      if (_userFirestore != null) {
        _loanSubscription = _userFirestore!
            .collection('loans')
            .snapshots()
            .listen((snapshot) async {
          for (var change in snapshot.docChanges) {
            final loanData = change.doc.data() as Map<String, dynamic>;
            final loan = LoanModel.fromMap({
              'id': change.doc.id,
              ...loanData,
            });
            
            // Sync to admin Firestore
            await _adminFirestore
                .collection('loans')
                .doc(change.doc.id)
                .set(loanData, SetOptions(merge: true));
            
            // Update local list
            if (change.type == DocumentChangeType.added) {
              if (!loans.any((l) => l.id == loan.id)) {
                loans.add(loan);
              }
            } else if (change.type == DocumentChangeType.modified) {
              final index = loans.indexWhere((l) => l.id == loan.id);
              if (index != -1) {
                loans[index] = loan;
              } else {
                loans.add(loan);
              }
            } else if (change.type == DocumentChangeType.removed) {
              loans.removeWhere((l) => l.id == loan.id);
            }
          }
          
          print('Loans updated: ${loans.length} loans from main Firestore collection');
        });
      }
    } catch (e) {
      print('Error setting up loan listener: $e');
    }
  }
  
  @override
  void onClose() {
    _userSubscription?.cancel();
    _loanSubscription?.cancel();
    super.onClose();
  }
  
  // Helper method to get user name by ID
  String getUserNameById(String userId) {
    final userIndex = users.indexWhere((user) => user.id == userId);
    if (userIndex >= 0) {
      return users[userIndex].fullName;
    }
    return '';
  }
  
  // Record admin actions for auditing
  Future<void> _recordAdminAction(String actionType, String description) async {
    try {
      final adminUser = _auth.currentUser;
      if (adminUser == null) return;
      
      final action = {
        'actionType': actionType,
        'description': description,
        'adminId': adminUser.uid,
        'adminEmail': adminUser.email,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      };
      
      // Add to local list
      adminActions.add(action);
      
      // Save to Firestore using the underscore naming convention
      await _adminFirestore.collection('admin_actions').add(action);
    } catch (e) {
      print('Error recording admin action: $e');
    }
  }
  
  // Update loan status (approve/reject)
  Future<bool> updateLoanStatus(String loanId, String status, {String? rejectionReason}) async {
    try {
      final data = {
        'status': status,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      };
      
      if (status == 'approved') {
        data['approvalDate'] = DateTime.now().millisecondsSinceEpoch;
      }
      
      if (status == 'rejected' && rejectionReason != null) {
        data['rejectionReason'] = rejectionReason;
      }
      
      // Find the loan in our current list to get the user ID
      final loan = loans.firstWhereOrNull((loan) => loan.id == loanId);
      final userId = loan?.userId;
      
      bool updated = false;
      
      // Try to update in the admin's main collection first
      try {
        await _adminFirestore.collection('loans').doc(loanId).update(data);
        print('Updated loan $loanId in admin main collection');
        updated = true;
      } catch (e) {
        print('Error updating admin main collection: $e');
      }
      
      // If that failed, try the admin's user-specific subcollection
      if (!updated && userId != null) {
        try {
          await _adminFirestore
              .collection('loans')
              .doc(userId)
              .collection('loans')
              .doc(loanId)
              .update(data);
          print('Updated loan $loanId in admin user-specific subcollection');
          updated = true;
        } catch (e) {
          print('Error updating admin subcollection: $e');
        }
      }
      
      // Also try to update in the user app's main collection
      if (_userFirestore != null) {
        // Authenticate with the user app first
        final isAuthenticated = await UserFirebaseHelper.authenticateAsAdmin();
        if (!isAuthenticated) {
          print('Failed to authenticate with user Firebase, skipping user app update');
        } else {
          try {
            await _userFirestore!.collection('loans').doc(loanId).update(data);
            print('Updated loan $loanId in user app main collection');
            updated = true;
          } catch (e) {
            print('Error updating user app main collection: $e');
          }
          
          // If that fails and we have a userId, try the user-specific subcollection in user app
          if (userId != null) {
            try {
              await _userFirestore!
                  .collection('loans')
                  .doc(userId)
                  .collection('loans')
                  .doc(loanId)
                  .update(data);
              print('Updated loan $loanId in user app user-specific subcollection');
              updated = true;
            } catch (e) {
              print('Error updating user app subcollection: $e');
            }
          }
        }
      }
      
      if (!updated) {
        return false;
      }
      
      // Record action
      await _recordAdminAction(
        'loan_${status}', 
        'Loan $loanId ${status == 'approved' ? 'approved' : 'rejected'}${rejectionReason != null ? ' - Reason: $rejectionReason' : ''}'
      );
      
      return true;
    } catch (e) {
      print('Error updating loan status: $e');
      return false;
    }
  }
  
  // Update user verification status
  Future<bool> updateUserVerificationStatus(String userId, String status) async {
    try {
      await _adminFirestore.collection('users').doc(userId).update({
        'kycStatus': status,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      });
      
      // Record action
      await _recordAdminAction(
        'user_verification', 
        'User $userId verification status updated to $status'
      );
      
      return true;
    } catch (e) {
      print('Error updating user verification status: $e');
      return false;
    }
  }
  
  // Get loan statistics for dashboard
  Map<String, dynamic> getLoanStatistics() {
    int pendingLoans = 0;
    int activeLoans = 0;
    int rejectedLoans = 0;
    int completedLoans = 0;
    double totalAmountLent = 0.0;
    double totalAmountRepaid = 0.0;
    
    for (final loan in loans) {
      switch (loan.status) {
        case 'pending':
          pendingLoans++;
          break;
        case 'approved':
          activeLoans++;
          totalAmountLent += loan.amount;
          totalAmountRepaid += loan.amountPaid;
          break;
        case 'rejected':
          rejectedLoans++;
          break;
        case 'closed':
          completedLoans++;
          totalAmountLent += loan.amount;
          totalAmountRepaid += loan.amountPaid;
          break;
      }
    }
    
    return {
      'pendingLoans': pendingLoans,
      'activeLoans': activeLoans,
      'rejectedLoans': rejectedLoans,
      'completedLoans': completedLoans,
      'totalAmountLent': totalAmountLent,
      'totalAmountRepaid': totalAmountRepaid,
      'totalLoans': loans.length,
    };
  }
} 