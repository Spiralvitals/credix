import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async'; // For StreamSubscription
import 'dart:convert'; // For jsonEncode and jsonDecode
import '../models/loan_model.dart';
import '../models/user_model.dart';
import 'auth_service.dart';

class SyncService extends GetxService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  // Observable data for current user
  final RxList<LoanModel> userLoans = <LoanModel>[].obs;
  final Rx<UserModel?> currentUserData = Rx<UserModel?>(null);
  
  // Notification handlers
  final RxBool hasNewNotifications = false.obs;
  final RxList<Map<String, dynamic>> notifications = <Map<String, dynamic>>[].obs;
  
  // Stream subscriptions
  StreamSubscription? _userLoansSubscription;
  StreamSubscription? _userDataSubscription;
  StreamSubscription? _adminActionsSubscription;
  StreamSubscription? _loansSubscription;
  
  // SharedPreferences instance
  SharedPreferences? _prefs;
  
  // Initialize service
  Future<SyncService> init() async {
    try {
      // Initialize SharedPreferences
      _prefs = await SharedPreferences.getInstance();
      Get.put<SharedPreferences>(_prefs!);
      
      // Setup listeners
      _setupUserDataListener();
      _setupAdminActionListener();
      _setupLoansListener();
      
      // Load stored notifications if any
      _loadNotifications();
      
      // Start loan status polling to ensure we get quick updates on loan statuses
      startLoanStatusPolling();
      
      print('User app SyncService initialized');
      print('SyncService initialized with Firebase');
      return this;
    } catch (e) {
      // Handle any initialization errors to prevent app from getting stuck
      print('Error initializing SyncService: $e');
      return this;
    }
  }
  
  // Dispose of resources
  void dispose() {
    _userDataSubscription?.cancel();
    _adminActionsSubscription?.cancel();
    _loansSubscription?.cancel();
  }
  
  // Clear all data when a new user signs in or when signing out
  void clearAllData() {
    try {
      // Cancel all existing subscriptions
      _userLoansSubscription?.cancel();
      _userDataSubscription?.cancel();
      _loansSubscription?.cancel();
      
      // Clear all stored data
      userLoans.clear();
      currentUserData.value = null;
      notifications.clear();
      hasNewNotifications.value = false;
      
      // Clear stored data in SharedPreferences
      if (_prefs != null) {
        _prefs!.remove('loan_status_map');
        _prefs!.remove('notifications');
      }
      
      print('All sync data cleared successfully');
    } catch (e) {
      print('Error clearing sync data: $e');
    }
  }
  
  // Start listening to user-specific data when logged in
  void startUserSpecificListeners(String userId) {
    // First clear all existing data
    clearAllData();
    
    // Store userId for listeners
    final user = _auth.currentUser;
    if (user != null) {
      // Call listeners without parameters - they'll get userId from _auth.currentUser
      _setupUserLoansListener();
      _setupUserDataListener();
      
      // Record user activity
      _recordUserAction('sync_started', 'User app started listening to changes');
    }
  }
  
  // Stop listeners when user logs out
  void stopListeners() {
    _userLoansSubscription?.cancel();
    _userDataSubscription?.cancel();
    userLoans.clear();
    currentUserData.value = null;
    
    // Keep admin actions listener active to receive global notifications
  }
  
  // Listen to user's loans
  void _setupUserLoansListener() {
    try {
      // Cancel existing subscription if any
      _userLoansSubscription?.cancel();
      
      final user = _auth.currentUser;
      if (user == null) return;
      
      // Create new subscription
      _userLoansSubscription = _firestore
          .collection('loans')
          .where('userId', isEqualTo: user.uid)
          .snapshots()
          .listen((snapshot) {
        final List<LoanModel> updatedLoans = [];
        
        for (var doc in snapshot.docs) {
          try {
            final loanData = doc.data();
            final loan = LoanModel.fromMap({
              'id': doc.id,
              ...loanData,
            });
            updatedLoans.add(loan);
          } catch (e) {
            print('Error parsing loan document: $e');
          }
        }
        
        userLoans.value = updatedLoans;
        print('User loans updated from Firebase: ${userLoans.length} loans');
        
        // Check for status changes and create notifications
        _checkForLoanStatusChanges(updatedLoans);
        
      }, onError: (error) {
        print('Error listening to user loans: $error');
      });
    } catch (e) {
      print('Error setting up user loans listener: $e');
    }
  }
  
  // Listen to user's profile data
  void _setupUserDataListener() {
    try {
      final user = _auth.currentUser;
      if (user == null) return;
      
      _userDataSubscription = _firestore
          .collection('users')
          .doc(user.uid)
          .snapshots()
          .listen((snapshot) {
            if (snapshot.exists) {
              final userData = snapshot.data() as Map<String, dynamic>;
              final userModel = UserModel.fromMap({
                'id': snapshot.id,
                ...userData
              });
              
              // Update the observable
              currentUserData.value = userModel;
              
              // Check for KYC status changes
              _checkForKycStatusChanges(userModel);
            }
          }, onError: (error) {
            print('Error listening to user data: $error');
          });
    } catch (e) {
      print('Could not setup user data listener: $e');
    }
  }
  
  // Listen to admin actions that might affect the user
  void _setupAdminActionListener() {
    try {
      // Try the new collection name format first
      _adminActionsSubscription = _firestore
          .collection('admin_actions')
          .orderBy('timestamp', descending: true)
          .limit(20)
          .snapshots()
          .listen((snapshot) {
        _processAdminActions(snapshot);
      }, onError: (error) {
        print('Error listening to admin_actions: $error');
        // If there's an error, try the old collection name format
        _tryOldAdminActionsCollection();
      });
    } catch (e) {
      print('Could not setup admin_actions listener: $e');
      // Try the old collection name as fallback
      _tryOldAdminActionsCollection();
    }
  }
  
  // Fallback to try the old collection name format
  void _tryOldAdminActionsCollection() {
    try {
      _adminActionsSubscription = _firestore
          .collection('adminActions')
          .orderBy('timestamp', descending: true)
          .limit(20)
          .snapshots()
          .listen((snapshot) {
        _processAdminActions(snapshot);
      }, onError: (error) {
        print('Error listening to adminActions (fallback): $error');
        // Don't let this error block the app's functionality
        // Just log it and continue
      });
    } catch (e) {
      // Handle any setup errors - don't let them block the app
      print('Could not setup any admin actions listener: $e');
    }
  }
  
  // Process admin actions from either collection
  void _processAdminActions(QuerySnapshot snapshot) {
    // Process admin actions that might affect all users
    // For example, system-wide announcements or maintenance
    for (var doc in snapshot.docs) {
      try {
        final actionData = doc.data() as Map<String, dynamic>;
        final actionType = actionData['actionType'] as String? ?? '';
        
        // If this is an action that should notify all users
        if (actionType.startsWith('global_')) {
          _addNotification(
            'System Update',
            actionData['description']?.toString() ?? 'A system update has occurred',
            'system',
            DateTime.fromMillisecondsSinceEpoch(actionData['timestamp'] as int? ?? 0),
          );
        }
      } catch (e) {
        print('Error processing admin action: $e');
      }
    }
  }
  
  // Check for loan status changes and create notifications
  void _checkForLoanStatusChanges(List<LoanModel> updatedLoans) {
    try {
      // Get the previously stored loans
      if (_prefs == null) {
        print('SharedPreferences not initialized yet');
        _prefs = Get.find<SharedPreferences>();
        if (_prefs == null) return; // Still null, exit
      }
      
      final loanStatusMap = _prefs!.getString('loan_status_map') ?? '{}';
      
      // Parse the stored statuses
      final Map<String, String> previousStatuses = 
        Map<String, String>.from(Map<String, dynamic>.from(jsonDecode(loanStatusMap)));
      
      // Current statuses
      final Map<String, String> currentStatuses = {};
      
      // Check each loan for status changes
      for (var loan in updatedLoans) {
        currentStatuses[loan.id] = loan.status;
        
        // If this is a new loan or status has changed
        if (!previousStatuses.containsKey(loan.id) || 
            previousStatuses[loan.id] != loan.status) {
          
          print('Loan status change detected for loan ${loan.id}: ${previousStatuses[loan.id] ?? "new"} -> ${loan.status}');
          
          // Create appropriate notification
          if (loan.status == 'approved') {
            _addNotification(
              'Loan Approved',
              'Your loan application for ₹${loan.amount.toStringAsFixed(0)} has been approved! You can view the details and repayment schedule in the app.',
              'loan_approved',
              DateTime.now(),
              loanId: loan.id,
            );
            
            // Trigger loan details refresh in the background
            _refreshLoanDetails(loan.id);
          } else if (loan.status == 'rejected') {
            _addNotification(
              'Loan Application Update',
              'Your loan application for ₹${loan.amount.toStringAsFixed(0)} was not approved at this time. Please check the app for more details.',
              'loan_rejected',
              DateTime.now(),
              loanId: loan.id,
            );
          } else if (loan.status == 'closed') {
            _addNotification(
              'Loan Closed',
              'Congratulations! Your loan for ₹${loan.amount.toStringAsFixed(0)} has been fully repaid and is now closed.',
              'loan_closed',
              DateTime.now(),
              loanId: loan.id,
            );
          }
        }
      }
      
      // Save current statuses for future comparison
      _prefs!.setString('loan_status_map', jsonEncode(currentStatuses));
    } catch (e) {
      print('Error checking loan status changes: $e');
    }
  }
  
  // Refresh loan details in the background
  Future<void> _refreshLoanDetails(String loanId) async {
    try {
      // Fetch the most recent data for this loan from Firestore
      final loanDoc = await _firestore.collection('loans').doc(loanId).get();
      
      if (loanDoc.exists) {
        final data = loanDoc.data();
        if (data != null) {
          print('Refreshed loan details for $loanId');
          
          // Update the specific loan in the local loans list
          final index = userLoans.indexWhere((loan) => loan.id == loanId);
          if (index >= 0) {
            final updatedLoan = LoanModel.fromMap({
              'id': loanId,
              ...data,
            });
            userLoans[index] = updatedLoan;
            userLoans.refresh();
          }
        }
      }
    } catch (e) {
      print('Error refreshing loan details: $e');
    }
  }
  
  // Start a polling mechanism to check for loan status updates more frequently
  Timer? _loanStatusCheckTimer;
  
  void startLoanStatusPolling() {
    // Cancel any existing timer
    _loanStatusCheckTimer?.cancel();
    
    // Check every 30 seconds for loan status changes
    _loanStatusCheckTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _pollForLoanStatusChanges();
    });
    
    print('Started loan status polling (every 30 seconds)');
  }
  
  void stopLoanStatusPolling() {
    _loanStatusCheckTimer?.cancel();
    _loanStatusCheckTimer = null;
    print('Stopped loan status polling');
  }
  
  Future<void> _pollForLoanStatusChanges() async {
    print('Polling for loan status changes...');
    
    try {
      // Get current user ID
      final currentUser = _auth.currentUser;
      if (currentUser == null) return;
      
      final userId = currentUser.uid;
      
      // Fetch loans directly from Firestore for this user
      QuerySnapshot? snapshot;
      
      // Try main collection first with a where clause
      try {
        snapshot = await _firestore.collection('loans')
            .where('userId', isEqualTo: userId)
            .get();
      } catch (e) {
        print('Error fetching from main collection: $e');
      }
      
      // If no results, try user-specific subcollection
      if (snapshot == null || snapshot.docs.isEmpty) {
        try {
          snapshot = await _firestore
              .collection('loans')
              .doc(userId)
              .collection('loans')
              .get();
        } catch (e) {
          print('Error fetching from subcollection: $e');
        }
      }
      
      // Process the results
      if (snapshot != null && snapshot.docs.isNotEmpty) {
        final List<LoanModel> fetchedLoans = [];
        
        for (var doc in snapshot.docs) {
          try {
            fetchedLoans.add(LoanModel.fromMap({
              'id': doc.id,
              ...doc.data() as Map<String, dynamic>,
            }));
          } catch (e) {
            print('Error parsing loan ${doc.id}: $e');
          }
        }
        
        // Check for status changes
        if (fetchedLoans.isNotEmpty) {
          _checkForLoanStatusChanges(fetchedLoans);
          
          // Update the loans list if needed
          if (userLoans.isEmpty) {
            userLoans.assignAll(fetchedLoans);
          } else {
            // Merge the updates
            for (var fetchedLoan in fetchedLoans) {
              final index = userLoans.indexWhere((loan) => loan.id == fetchedLoan.id);
              if (index >= 0) {
                // Only update if something changed
                if (userLoans[index].status != fetchedLoan.status) {
                  userLoans[index] = fetchedLoan;
                }
              } else {
                // Add new loan
                userLoans.add(fetchedLoan);
              }
            }
            userLoans.refresh();
          }
        }
      }
    } catch (e) {
      print('Error in loan status polling: $e');
    }
  }
  
  // Check for KYC status changes and create notifications
  void _checkForKycStatusChanges(UserModel user) {
    try {
      // Get the previously stored KYC status
      if (_prefs == null) {
        print('SharedPreferences not initialized yet');
        return;
      }
      
      final previousStatus = _prefs!.getString('user_kyc_status');
      
      // If status has changed
      if (previousStatus != null && previousStatus != user.kycStatus) {
        // Create appropriate notification
        if (user.kycStatus == 'verified') {
          _addNotification(
            'KYC Verification Complete',
            'Your identity verification is complete. You can now apply for loans.',
            'kyc_verified',
            DateTime.now(),
          );
        } else if (user.kycStatus == 'rejected') {
          _addNotification(
            'KYC Verification Update',
            'Your identity verification needs attention. Please check your profile.',
            'kyc_rejected',
            DateTime.now(),
          );
        }
      }
      
      // Save current status for future comparison
      _prefs!.setString('user_kyc_status', user.kycStatus);
    } catch (e) {
      print('Error in _checkForKycStatusChanges: $e');
    }
  }
  
  // Add a notification to the list
  void _addNotification(String title, String message, String type, DateTime timestamp, {String? loanId}) {
    final notification = {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'title': title,
      'message': message,
      'type': type,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'read': false,
      'loanId': loanId,
    };
    
    // Add to the list
    notifications.insert(0, notification);
    
    // Set notification flag
    hasNewNotifications.value = true;
    
    // Store in preferences
    _saveNotifications();
    
    // Show in-app notification
    Get.snackbar(
      title,
      message,
      duration: const Duration(seconds: 5),
    );
  }
  
  // Save notifications to preferences
  void _saveNotifications() {
    try {
      if (_prefs == null) {
        print('SharedPreferences not initialized yet for saving notifications');
        _prefs = Get.find<SharedPreferences>();
        if (_prefs == null) return; // Still null, exit
      }
      
      // Limit to last 50 notifications
      final List<Map<String, dynamic>> limitedList = 
        notifications.length > 50 
            ? notifications.sublist(0, 50)
            : notifications;
      
      _prefs!.setString('notifications', jsonEncode(limitedList));
    } catch (e) {
      print('Error saving notifications: $e');
    }
  }
  
  // Mark all notifications as read
  void markAllNotificationsAsRead() {
    for (var i = 0; i < notifications.length; i++) {
      notifications[i] = {...notifications[i], 'read': true};
    }
    
    hasNewNotifications.value = false;
    _saveNotifications();
  }
  
  // Record user actions to Firebase for activity tracking
  Future<void> _recordUserAction(String actionType, String description) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;
      
      final actionData = {
        'actionType': actionType,
        'description': description,
        'userId': user.uid,
        'userEmail': user.email ?? 'unknown',
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'platform': 'user_app',
      };
      
      await _firestore.collection('user_actions').add(actionData);
      
    } catch (e) {
      print('Error recording user action: $e');
    }
  }
  
  // Apply for a loan - this will be visible to admins immediately
  Future<bool> applyForLoan(LoanModel loan) async {
    try {
      // Create loan document
      final docRef = await _firestore.collection('loans').add(loan.toMap());
      
      // Record user action
      await _recordUserAction(
        'loan_application', 
        'User applied for a ${loan.loanType} loan of ₹${loan.amount.toStringAsFixed(0)}'
      );
      
      // Add successful application notification
      _addNotification(
        'Loan Application Submitted',
        'Your loan application for ₹${loan.amount.toStringAsFixed(0)} has been submitted for review.',
        'loan_application',
        DateTime.now(),
        loanId: docRef.id,
      );
      
      return true;
    } catch (e) {
      print('Error applying for loan: $e');
      return false;
    }
  }
  
  // Make a loan payment - will be reflected in admin dashboard
  Future<bool> makePayment(String loanId, double amount, String paymentMethod) async {
    try {
      // Get current loan
      final loanDoc = await _firestore.collection('loans').doc(loanId).get();
      if (!loanDoc.exists) return false;
      
      final loanData = loanDoc.data()!;
      final currentPaid = (loanData['amountPaid'] ?? 0.0) as double;
      final currentInstallments = (loanData['paidInstallments'] ?? 0) as int;
      final totalAmount = (loanData['amount'] ?? 0.0) as double;
      
      // Update loan with payment
      final newPaid = currentPaid + amount;
      final newInstallments = currentInstallments + 1;
      final remainingAmount = totalAmount - newPaid;
      
      // Create repayment record
      final repayment = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'amount': amount,
        'date': DateTime.now().toIso8601String(),
        'status': 'paid',
        'paymentMethod': paymentMethod,
      };
      
      // Update loan document
      await _firestore.collection('loans').doc(loanId).update({
        'amountPaid': newPaid,
        'paidInstallments': newInstallments,
        'remainingAmount': remainingAmount,
        'repayments': FieldValue.arrayUnion([repayment]),
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      });
      
      // Record user action
      await _recordUserAction(
        'loan_payment', 
        'User made a payment of ₹${amount.toStringAsFixed(0)} for loan $loanId'
      );
      
      // Add payment success notification
      _addNotification(
        'Payment Successful',
        'Your payment of ₹${amount.toStringAsFixed(0)} has been received.',
        'payment_success',
        DateTime.now(),
        loanId: loanId,
      );
      
      return true;
    } catch (e) {
      print('Error making payment: $e');
      return false;
    }
  }
  
  // Update user profile - will be reflected in admin dashboard
  Future<bool> updateUserProfile(UserModel updatedUser) async {
    try {
      // Extract the fields that can be updated by the user
      final updateData = {
        'fullName': updatedUser.fullName,
        'phoneNumber': updatedUser.phoneNumber,
        'address': updatedUser.address,
        'city': updatedUser.city,
        'state': updatedUser.state,
        'zipCode': updatedUser.zipCode,
        'country': updatedUser.country,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      };
      
      // Update user document
      await _firestore.collection('users').doc(updatedUser.id).update(updateData);
      
      // Record user action
      await _recordUserAction(
        'profile_update', 
        'User updated their profile information'
      );
      
      return true;
    } catch (e) {
      print('Error updating user profile: $e');
      return false;
    }
  }
  
  // Submit KYC documents - will be visible to admins for verification
  Future<bool> submitKycDocuments(String userId, String documentType, String documentUrl) async {
    try {
      // Update user document
      await _firestore.collection('users').doc(userId).update({
        'documentType': documentType,
        'kycDocumentUrl': documentUrl,
        'kycStatus': 'pending', // Reset to pending for admin review
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      });
      
      // Record user action
      await _recordUserAction(
        'kyc_submission', 
        'User submitted KYC documents for verification'
      );
      
      // Add KYC submission notification
      _addNotification(
        'KYC Documents Submitted',
        'Your identity verification documents have been submitted for review.',
        'kyc_submission',
        DateTime.now(),
      );
      
      return true;
    } catch (e) {
      print('Error submitting KYC documents: $e');
      return false;
    }
  }
  
  // Set up subscription for loans
  void _setupLoansListener() {
    try {
      final user = _auth.currentUser;
      if (user == null) return;
      
      // Handle both collection structures - first try the main collection filtered by userId
      _loansSubscription = _firestore
          .collection('loans')
          .where('userId', isEqualTo: user.uid)
          .snapshots()
          .listen((snapshot) {
            _processLoans(snapshot);
          }, onError: (error) {
            print('Error listening to main loans collection: $error');
            // If there's an error, try the user-specific subcollection
            _tryUserSpecificLoansCollection(user.uid);
          });
    } catch (e) {
      print('Could not setup loans listener: $e');
    }
  }
  
  // Try using the user-specific loans subcollection structure
  void _tryUserSpecificLoansCollection(String userId) {
    try {
      _loansSubscription?.cancel();
      
      // Try the user-specific subcollection format
      _loansSubscription = _firestore
          .collection('loans')
          .doc(userId)
          .collection('loans')
          .orderBy('applicationDate', descending: true)
          .snapshots()
          .listen((snapshot) {
            _processLoans(snapshot);
          }, onError: (error) {
            print('Error listening to user-specific loans collection: $error');
          });
    } catch (e) {
      print('Could not setup user-specific loans listener: $e');
    }
  }
  
  // Process loans from either collection structure
  void _processLoans(QuerySnapshot snapshot) {
    final List<LoanModel> loadedLoans = [];
    
    for (var doc in snapshot.docs) {
      try {
        loadedLoans.add(LoanModel.fromMap({
          'id': doc.id,
          ...doc.data() as Map<String, dynamic>,
        }));
      } catch (e) {
        print('Error parsing loan: $e');
      }
    }
    
    // Update the observable list
    userLoans.value = loadedLoans;
    
    // Check for status changes that might require notifications
    _checkForLoanStatusChanges(loadedLoans);
  }
  
  // Load saved notifications from SharedPreferences
  void _loadNotifications() {
    try {
      if (_prefs == null) {
        print('SharedPreferences not initialized yet for loading notifications');
        return;
      }
      
      final savedNotifications = _prefs!.getString('notifications');
      
      if (savedNotifications != null) {
        final List<dynamic> decoded = jsonDecode(savedNotifications);
        notifications.clear();
        notifications.addAll(decoded.cast<Map<String, dynamic>>());
        
        // Check if there are any unread notifications
        hasNewNotifications.value = notifications.any((notification) => 
          notification['read'] == false
        );
      }
    } catch (e) {
      print('Error loading notifications: $e');
    }
  }
} 