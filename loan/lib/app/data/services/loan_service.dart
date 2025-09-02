import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';

import '../models/loan_model.dart';
import '../models/user_model.dart';
import 'auth_service.dart';
import 'email_service.dart';

class LoanService extends GetxService {
  final AuthService _authService = Get.find<AuthService>();
  final EmailService _emailService = Get.put(EmailService());
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Observable loan list
  final RxList<LoanModel> _loans = <LoanModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    // Load user's loans
    _loadUserLoans();

    // Set up timer to check for upcoming payments daily
    _setupDailyPaymentCheck();
  }

  // Load loans for the current user from Firestore
  Future<void> _loadUserLoans() async {
    try {
      final user = _authService.currentUser.value;
      if (user == null) return;
      
      print('Explicitly loading user loans for ${user.id}');
      
      // Create a listener for real-time updates - main collection
      try {
        final snapshot = await _firestore
            .collection('loans')
            .where('userId', isEqualTo: user.id)
            .get();
            
        final List<LoanModel> loadedLoans = [];
        
        for (var doc in snapshot.docs) {
          try {
            final loanData = doc.data();
            loadedLoans.add(LoanModel.fromMap({
              'id': doc.id,
              ...loanData,
            }));
            print('Loaded loan: ${doc.id}, status: ${loanData['status']}');
          } catch (e) {
            print('Error parsing loan document: $e');
          }
        }
        
        if (loadedLoans.isNotEmpty) {
          _loans.value = loadedLoans;
          print('Successfully loaded ${loadedLoans.length} loans from main collection');
        } else {
          // Try user subcollection if no loans found
          _tryLoadFromUserSubcollection(user.id);
        }
      } catch (e) {
        print('Error loading from main collection: $e');
        
        // If permission error, create a demo loan
        if (e.toString().contains('permission-denied')) {
          _createDemoLoans(user.id);
        } else {
          // Try user subcollection as fallback
          _tryLoadFromUserSubcollection(user.id);
        }
      }
    } catch (e) {
      print('Error in _loadUserLoans: $e');
    }
  }
  
  // Create demo loans when Firebase access fails
  void _createDemoLoans(String userId) {
    print('Creating demo loans due to permission issues');
    
    final demoLoans = <LoanModel>[];
    
    final now = DateTime.now();
    
    // Add an active loan
    demoLoans.add(LoanModel(
      id: 'demo-active-1',
      userId: userId,
      amount: 50000,
      emiAmount: 2800,
      interestRate: 10.5,
      tenureMonths: 24,
      loanType: 'Personal',
      purpose: 'Personal Expenses',
      paidInstallments: 5,
      totalInstallments: 24,
      status: 'approved',
      applicationDate: now.subtract(Duration(days: 150)),
      approvalDate: now.subtract(Duration(days: 145)),
      dueDate: now.add(Duration(days: 10)),
      startDate: now.subtract(Duration(days: 145)),
      amountPaid: 14000,
      remainingAmount: 36000,
      paymentDates: [
        now.subtract(Duration(days: 115)),
        now.subtract(Duration(days: 85)),
        now.subtract(Duration(days: 55)),
        now.subtract(Duration(days: 25)),
      ],
      repayments: [],
    ));
    
    // Add a pending loan
    demoLoans.add(LoanModel(
      id: 'demo-pending-1',
      userId: userId,
      amount: 25000,
      emiAmount: 1400,
      interestRate: 9.75,
      tenureMonths: 18,
      loanType: 'Education',
      purpose: 'Education Fees',
      paidInstallments: 0,
      totalInstallments: 18,
      status: 'pending',
      applicationDate: now.subtract(Duration(days: 5)),
      dueDate: now.add(Duration(days: 30)),
      startDate: now,
      amountPaid: 0,
      remainingAmount: 25000,
      paymentDates: [],
      repayments: [],
    ));
    
    _loans.value = demoLoans;
    print('Added ${demoLoans.length} demo loans');
  }
  
  // Try loading from user subcollection
  Future<void> _tryLoadFromUserSubcollection(String userId) async {
    try {
      print('Trying to load loans from user subcollection');
      final snapshot = await _firestore
          .collection('loans')
          .doc(userId)
          .collection('loans')
          .get();
          
      final List<LoanModel> loadedLoans = [];
      
      for (var doc in snapshot.docs) {
        try {
          loadedLoans.add(LoanModel.fromMap({
            'id': doc.id,
            ...doc.data(),
            'userId': userId, // Make sure userId is set if not in doc
          }));
        } catch (e) {
          print('Error parsing loan document from subcollection: $e');
        }
      }
      
      if (loadedLoans.isNotEmpty) {
        _loans.value = loadedLoans;
        print('Successfully loaded ${loadedLoans.length} loans from subcollection');
      } else {
        // If both methods fail, create demo data
        _createDemoLoans(userId);
      }
    } catch (e) {
      print('Error loading from user subcollection: $e');
      
      // If permission error, create a demo loan
      if (e.toString().contains('permission-denied')) {
        _createDemoLoans(userId);
      }
    }
  }

  // Manually refresh loans - can be called by UI
  Future<List<LoanModel>> refreshLoans() async {
    await _loadUserLoans();
    return _loans;
  }

  void _setupDailyPaymentCheck() {
    // Check for loans due in the next 3 days and send reminders
    Future.delayed(const Duration(seconds: 5), () {
      checkAndSendPaymentReminders();
    });
  }

  // Get all loans (for HomeController)
  List<LoanModel> getLoans() {
    return _loans.toList();
  }

  // Get all loans - for admin only
  Future<List<LoanModel>> getAllLoans() async {
    try {
      final snapshot = await _firestore.collection('loans').get();
      
      final List<LoanModel> loadedLoans = [];
      for (var doc in snapshot.docs) {
        try {
          loadedLoans.add(LoanModel.fromMap({
            'id': doc.id,
            ...doc.data(),
          }));
        } catch (e) {
          print('Error parsing loan document: $e');
        }
      }
      
      return loadedLoans;
    } catch (e) {
      print('Error fetching all loans: $e');
      return [];
    }
  }

  // Get loans as a stream for real-time updates
  Stream<List<LoanModel>> getUserLoans() {
    final user = _authService.currentUser.value;
    if (user == null) return Stream.value([]);
    
    // First try the main collection with filter
    try {
      return _firestore
          .collection('loans')
          .where('userId', isEqualTo: user.id)
          .snapshots()
          .map((snapshot) {
            final List<LoanModel> loadedLoans = [];
            for (var doc in snapshot.docs) {
              try {
                loadedLoans.add(LoanModel.fromMap({
                  'id': doc.id,
                  ...doc.data(),
                }));
              } catch (e) {
                print('Error parsing loan document: $e');
              }
            }
            
            // If we have loans, update the _loans list to keep in memory cache updated
            if (loadedLoans.isNotEmpty) {
              _loans.value = loadedLoans;
              print('Updated loans in memory from Firebase: ${loadedLoans.length} loans');
            }
            
            return loadedLoans;
          });
    } catch (e) {
      print('Error with main collection: $e');
      // If that fails, try the user-specific subcollection
      return _tryUserSpecificLoansStream(user.id);
    }
  }
  
  // Try the user-specific subcollection approach
  Stream<List<LoanModel>> _tryUserSpecificLoansStream(String userId) {
    try {
      return _firestore
          .collection('loans')
          .doc(userId)
          .collection('loans')
          .snapshots()
          .map((snapshot) {
            final List<LoanModel> loadedLoans = [];
            for (var doc in snapshot.docs) {
              try {
                loadedLoans.add(LoanModel.fromMap({
                  'id': doc.id,
                  ...doc.data(),
                }));
              } catch (e) {
                print('Error parsing loan document from subcollection: $e');
              }
            }
            return loadedLoans;
          });
    } catch (e) {
      print('Error with subcollection: $e');
      return Stream.value([]);
    }
  }

  // Get all loans for current user as a list
  Future<List<LoanModel>> getUserLoansAsList() async {
    final user = _authService.currentUser.value;
    if (user == null) return [];
    
    try {
      final snapshot = await _firestore
          .collection('loans')
          .where('userId', isEqualTo: user.id)
          .get();
      
      final List<LoanModel> loadedLoans = [];
      for (var doc in snapshot.docs) {
        try {
          loadedLoans.add(LoanModel.fromMap({
            'id': doc.id,
            ...doc.data(),
          }));
        } catch (e) {
          print('Error parsing loan document: $e');
        }
      }
      
      return loadedLoans;
    } catch (e) {
      print('Error fetching user loans: $e');
      return [];
    }
  }

  // Apply for a new loan
  Future<bool> applyForLoan({
    required double amount,
    required int tenureMonths,
    String loanType = 'personal',
    String purpose = 'Personal Expense',
  }) async {
    try {
      final now = DateTime.now();

      // Calculate EMI using the formula: EMI = P * r * (1+r)^n / ((1+r)^n - 1)
      final interestRate = 10.0; // 10% per annum
      final monthlyInterestRate = interestRate / (12 * 100);
      final emi = (amount *
              monthlyInterestRate *
              pow(1 + monthlyInterestRate, tenureMonths)) /
          (pow(1 + monthlyInterestRate, tenureMonths) - 1);

      // Get current user
      final currentUser = _authService.currentUser.value;
      if (currentUser == null) {
        print('Error applying for loan: User not logged in');
        return false;
      }
      
      final userName = currentUser.fullName;
      final userId = currentUser.id;

      print('Preparing loan application for user: $userId ($userName)');

      // Create loan data for Firestore
      final loanData = {
        'amount': amount,
        'emiAmount': emi,
        'tenureMonths': tenureMonths,
        'interestRate': interestRate,
        'status': 'pending',
        'applicationDate': now.toIso8601String(),
        'approvalDate': null,
        'dueDate': now.add(Duration(days: 30)).toIso8601String(),
        'paymentDates': [],
        'userId': userId,
        'loanType': loanType,
        'purpose': purpose,
        'totalInstallments': tenureMonths,
        'paidInstallments': 0,
        'amountPaid': 0,
        'remainingAmount': amount,
        'startDate': now.toIso8601String(),
        'repayments': [],
        'userName': userName,
      };

      // Save to Firestore - first try the main collection
      print('Submitting loan application to Firestore...');
      DocumentReference docRef;
      try {
        docRef = await _firestore.collection('loans').add(loanData);
        print('Loan application submitted successfully with ID: ${docRef.id}');
      } catch (e) {
        print('Error submitting to main collection, trying subcollection: $e');
        // If that fails, try the user-specific subcollection
        docRef = await _firestore
            .collection('loans')
            .doc(userId)
            .collection('loans')
            .add(loanData);
        print('Loan application submitted to subcollection with ID: ${docRef.id}');
      }
      
      // Send confirmation email
      _emailService.sendLoanApplicationConfirmation(
        currentUser.fullName,
        amount,
        purpose,
        loanType,
      );
      
      return true;
    } catch (e) {
      print('Error applying for loan: $e');
      return false;
    }
  }

  // Make a payment for a loan
  Future<bool> makePayment(String loanId, double amount) async {
    try {
      final index = _loans.indexWhere((loan) => loan.id == loanId);
      if (index == -1) return false;

      final loan = _loans[index];

      // In real app, you would process payment through a payment gateway

      // Update loan with payment info
      final updatedLoan = LoanModel(
        id: loan.id,
        amount: loan.amount,
        emiAmount: loan.emiAmount,
        tenureMonths: loan.tenureMonths,
        interestRate: loan.interestRate,
        status: loan.paidInstallments + 1 >= loan.totalInstallments
            ? 'closed'
            : 'approved',
        applicationDate: loan.applicationDate,
        approvalDate: loan.approvalDate,
        dueDate: DateTime.now()
            .add(const Duration(days: 30)), // Next payment due in 30 days
        paymentDates: [...loan.paymentDates, DateTime.now()],
        userId: loan.userId,
        loanType: loan.loanType,
        purpose: loan.purpose,
        totalInstallments: loan.totalInstallments,
        paidInstallments: loan.paidInstallments + 1,
        amountPaid: loan.amountPaid + amount,
        remainingAmount: loan.remainingAmount - amount,
        startDate: loan.startDate,
        endDate: loan.endDate,
        repayments: [...loan.repayments, RepaymentModel(
          id: 'repay${loan.id}_${loan.paidInstallments + 1}',
          amount: amount,
          date: DateTime.now(),
          status: 'paid',
        )],
      );

      // Update loan in list
      _loans[index] = updatedLoan;

      // Send payment confirmation email
      _emailService.sendPaymentConfirmation(updatedLoan,
          _authService.currentUser.value?.email ?? 'user@example.com', amount);

      return true;
    } catch (e) {
      print('Error making payment: $e');
      return false;
    }
  }

  // Approve a pending loan (admin function)
  Future<bool> approveLoan(String loanId) async {
    try {
      final index = _loans.indexWhere((loan) => loan.id == loanId);
      if (index == -1) return false;

      final loan = _loans[index];
      final now = DateTime.now();

      // Update loan status
      final updatedLoan = LoanModel(
        id: loan.id,
        amount: loan.amount,
        emiAmount: loan.emiAmount,
        tenureMonths: loan.tenureMonths,
        interestRate: loan.interestRate,
        status: 'approved',
        applicationDate: loan.applicationDate,
        approvalDate: now,
        dueDate: now.add(const Duration(days: 30)), // First payment due in 30 days
        paymentDates: loan.paymentDates,
        userId: loan.userId,
        loanType: loan.loanType,
        purpose: loan.purpose,
        totalInstallments: loan.totalInstallments,
        paidInstallments: loan.paidInstallments,
        amountPaid: loan.amountPaid,
        remainingAmount: loan.remainingAmount,
        startDate: loan.startDate,
        endDate: loan.endDate,
        repayments: loan.repayments,
        userName: loan.userName,
      );

      // Update the Firestore database
      print('Approving loan $loanId, updating Firebase documents...');
      
      // First try to update in main loans collection
      bool updated = false;
      try {
        final updateData = {
          'status': 'approved',
          'approvalDate': now.toIso8601String(),
          'dueDate': now.add(const Duration(days: 30)).toIso8601String(),
          'updatedAt': now.toIso8601String(),
        };
        
        await _firestore.collection('loans').doc(loanId).update(updateData);
        print('Updated loan $loanId in main collection');
        updated = true;
      } catch (e) {
        print('Error updating loan in main collection: $e');
      }
      
      // If not found in main collection, try user-specific subcollection
      if (!updated) {
        try {
          final updateData = {
            'status': 'approved',
            'approvalDate': now.toIso8601String(),
            'dueDate': now.add(const Duration(days: 30)).toIso8601String(),
            'updatedAt': now.toIso8601String(),
          };
          
          await _firestore
              .collection('loans')
              .doc(loan.userId)
              .collection('loans')
              .doc(loanId)
              .update(updateData);
          print('Updated loan $loanId in user subcollection');
          updated = true;
        } catch (e) {
          print('Error updating loan in user subcollection: $e');
        }
      }

      // Update loan in list
      if (updated) {
        _loans[index] = updatedLoan;
        
        // Notify listeners of change
        _loans.refresh();
        
        // Send loan approval notification email
        try {
          _emailService.sendLoanApprovalNotification(
            updatedLoan,
            _authService.currentUser.value?.email ?? 'user@example.com',
          );
        } catch (e) {
          print('Error sending approval email: $e');
        }
        
        // Load updated loans to ensure UI has latest data
        _loadUserLoans();
      }

      return updated;
    } catch (e) {
      print('Error approving loan: $e');
      return false;
    }
  }

  // Check for upcoming payments and send email reminders
  Future<void> checkAndSendPaymentReminders() async {
    final now = DateTime.now();

    for (final loan in _loans) {
      // Only check approved loans
      if (loan.status != 'approved') continue;

      // Check if due date is within 3 days
      final daysUntilDue = loan.dueDate.difference(now).inDays;

      if (daysUntilDue <= 3 && daysUntilDue >= 0) {
        // Send payment reminder
        await _emailService.sendPaymentReminder(
            loan, _authService.currentUser.value?.email ?? 'user@example.com');
        print('Sent reminder for loan ${loan.id}, due in $daysUntilDue days');
      }
    }
  }

  // Get all users (admin only)
  Stream<List<UserModel>> getAllUsers() {
    if (!_authService.isAdmin) {
      return Stream.value([]);
    }
    return Stream.value([]);
  }

  // Reject a pending loan (admin function)
  Future<bool> rejectLoan(String loanId) async {
    try {
      final index = _loans.indexWhere((loan) => loan.id == loanId);
      if (index == -1) return false;

      final loan = _loans[index];

      // Update loan status
      final updatedLoan = LoanModel(
        id: loan.id,
        amount: loan.amount,
        emiAmount: loan.emiAmount,
        tenureMonths: loan.tenureMonths,
        interestRate: loan.interestRate,
        status: 'rejected',
        applicationDate: loan.applicationDate,
        approvalDate: DateTime.now(),
        dueDate: loan.dueDate,
        paymentDates: loan.paymentDates,
        userId: loan.userId,
        loanType: loan.loanType,
        purpose: loan.purpose,
        totalInstallments: loan.totalInstallments,
        paidInstallments: loan.paidInstallments,
        amountPaid: loan.amountPaid,
        remainingAmount: loan.remainingAmount,
        startDate: loan.startDate,
        endDate: loan.endDate,
        repayments: loan.repayments,
      );

      // Update loan in list
      _loans[index] = updatedLoan;

      return true;
    } catch (e) {
      print('Error rejecting loan: $e');
      return false;
    }
  }
}
