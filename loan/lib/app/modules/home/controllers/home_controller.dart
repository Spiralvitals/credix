import 'package:get/get.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../data/models/loan_model.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/loan_service.dart';
import '../../../data/services/sync_service.dart';
import '../../../routes/app_pages.dart';

class HomeController extends GetxController with WidgetsBindingObserver {
  final LoanService _loanService = Get.find<LoanService>();
  final AuthService _authService = Get.find<AuthService>();
  late final SyncService _syncService;

  final RxBool isLoading = true.obs;
  final RxList<LoanModel> loans = <LoanModel>[].obs;
  final RxString userName = 'User'.obs;
  
  // Timer for periodic refreshes
  Timer? _refreshTimer;

  @override
  void onInit() {
    super.onInit();
    
    // Register the controller as an observer for app lifecycle changes
    WidgetsBinding.instance.addObserver(this);
    
    // Initialize the SyncService
    try {
      _syncService = Get.find<SyncService>();
    } catch (e) {
      print('Error finding SyncService: $e');
    }
    
    // Listen to changes in sync service loan data
    ever(_syncService.userLoans, _onSyncLoansUpdated);
    
    loadUserData();
    loadLoans();
    
    // Start periodic refresh
    _startPeriodicRefresh();
  }
  
  @override
  void onClose() {
    // Remove app lifecycle observer
    WidgetsBinding.instance.removeObserver(this);
    
    // Cancel timer to prevent memory leaks
    _refreshTimer?.cancel();
    
    super.onClose();
  }
  
  // Handle app lifecycle changes
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // App is in the foreground
      print('App resumed, forcing complete loan data refresh...');
      loadLoans(forceRefresh: true);
      
      // Extra check using the sync service
      try {
        // Poll for status changes without exposing private method
        _syncService.startLoanStatusPolling();
      } catch (e) {
        print('Error calling sync service poll: $e');
      }
    } else if (state == AppLifecycleState.paused) {
      // App is partially visible
      print('App paused, cancelling refresh timer...');
      _refreshTimer?.cancel();
    } else if (state == AppLifecycleState.inactive) {
      // App is inactive
      print('App inactive, ensuring refresh timer is active...');
      _startPeriodicRefresh();
    } else if (state == AppLifecycleState.detached) {
      // App is detached
      print('App detached, cleaning up...');
      _refreshTimer?.cancel();
    }
  }
  
  // Start periodic refresh of loan data
  void _startPeriodicRefresh() {
    // Cancel existing timer if any
    _refreshTimer?.cancel();
    
    // Refresh every 30 seconds
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      loadLoans(silent: true);
    });
  }
  
  // Called when SyncService updates loans
  void _onSyncLoansUpdated(List<LoanModel> updatedLoans) {
    if (updatedLoans.isNotEmpty) {
      print('Loans updated from SyncService: ${updatedLoans.length} loans');
      loans.value = updatedLoans;
      
      // Check for newly approved loans that weren't approved before
      for (var loan in updatedLoans) {
        if (loan.status == 'approved') {
          final existed = loans.any((l) => l.id == loan.id && l.status == 'approved');
          if (!existed) {
            // This is a newly approved loan, show notification
            Get.snackbar(
              'Loan Approved!',
              'Your loan application has been approved. Check details for more information.',
              snackPosition: SnackPosition.TOP,
              backgroundColor: Colors.green,
              colorText: Colors.white,
              duration: const Duration(seconds: 5),
              onTap: (_) => navigateToLoanDetails(loan),
            );
          }
        }
      }
    }
  }

  Future<void> loadUserData() async {
    try {
      final user = await _authService.getCurrentUser();
      if (user != null) {
        userName.value = user.fullName;
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to load user data');
    }
  }

  Future<void> loadLoans({bool forceRefresh = false, bool silent = false}) async {
    if (!silent) isLoading.value = true;
    
    try {
      if (forceRefresh) {
        // Force a direct refresh from Firestore instead of memory cache
        print('Forcing loan data refresh from Firestore...');
        try {
          // First refresh from LoanService
          loans.value = await _loanService.refreshLoans();
          
          // Then check with SyncService
          try {
            _syncService.startLoanStatusPolling();
            await Future.delayed(const Duration(seconds: 1)); // Give it time to sync
          } catch (e) {
            print('Error forcing sync service poll: $e');
          }
        } catch (e) {
          print('Error forcing loan data refresh: $e');
        }
      } else {
        // Get loans from the service's memory cache
        loans.value = _loanService.getLoans();
      }
      
      // If we have no loans in LoanService, check the sync service
      if (loans.isEmpty && _syncService.userLoans.isNotEmpty) {
        print('Using loans from SyncService instead');
        loans.value = _syncService.userLoans;
      }
      
      // Schedule notification check after the build completes
      Future.microtask(() {
        _checkForApprovedLoans();
      });
      
      loans.refresh();
    } catch (e) {
      if (!silent) Get.snackbar('Error', 'Failed to load loans');
      print('Error loading loans: $e');
    } finally {
      if (!silent) isLoading.value = false;
    }
  }

  double getTotalOutstandingAmount() {
    return loans
        .where((loan) => loan.status == 'approved')
        .fold(0, (sum, loan) => sum + loan.remainingAmount);
  }

  bool hasActiveLoans() {
    return loans.any((loan) => loan.status == 'approved');
  }

  LoanModel? getNextPaymentLoan() {
    if (!hasActiveLoans()) return null;

    // Get the loan with the closest due date
    return loans
        .where((loan) => loan.status == 'approved')
        .reduce((a, b) => a.dueDate.isBefore(b.dueDate) ? a : b);
  }

  void navigateToLoanApplication() {
    Get.toNamed(Routes.LOAN_APPLICATION);
  }

  void navigateToLoanDetails(LoanModel loan) {
    Get.toNamed(Routes.LOAN_DETAILS, arguments: {'loanId': loan.id});
  }

  void signOut() async {
    try {
      await _authService.signOut();
      Get.offAllNamed(Routes.LOGIN);
    } catch (e) {
      Get.snackbar('Error', 'Failed to sign out');
    }
  }
  
  // Manual refresh function that can be called by pull-to-refresh
  Future<void> refreshData() async {
    return loadLoans(forceRefresh: true);
  }
  
  // Check for newly approved loans to show notifications
  void _checkForApprovedLoans() {
    // Get the stored list of approved loan IDs
    final previouslyApprovedLoanIds = <String>{};
    try {
      final prefs = Get.find<SharedPreferences>();
      final storedList = prefs.getStringList('previously_approved_loans') ?? [];
      previouslyApprovedLoanIds.addAll(storedList);
    } catch (e) {
      print('Error getting previously approved loans: $e');
    }
    
    // Current approved loans
    final currentlyApprovedLoans = loans.where((loan) => loan.status == 'approved').toList();
    final currentlyApprovedLoanIds = currentlyApprovedLoans.map((loan) => loan.id).toSet();
    
    // Find newly approved loans
    final newlyApprovedLoans = currentlyApprovedLoans
        .where((loan) => !previouslyApprovedLoanIds.contains(loan.id))
        .toList();
    
    // Show notifications for newly approved loans
    if (newlyApprovedLoans.isNotEmpty) {
      for (var loan in newlyApprovedLoans) {
        // Show a notification
        Get.snackbar(
          'Loan Approved!',
          'Your loan application for ${loan.amount.toStringAsFixed(0)} has been approved!',
          snackPosition: SnackPosition.TOP,
          backgroundColor: Colors.green,
          colorText: Colors.white,
          duration: const Duration(seconds: 5),
          onTap: (_) => navigateToLoanDetails(loan),
        );
      }
    }
    
    // Store current approved loan IDs for future reference
    try {
      final prefs = Get.find<SharedPreferences>();
      prefs.setStringList('previously_approved_loans', currentlyApprovedLoanIds.toList());
    } catch (e) {
      print('Error storing approved loans: $e');
    }
  }
}
