import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/loan_model.dart';
import '../models/user_model.dart';
import 'auth_service.dart';
import 'sync_service.dart';
import '../../utils/user_firebase_helper.dart';
import 'cross_app_service.dart';

class LoanService extends GetxService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = Get.find<AuthService>();
  final CrossAppService _crossAppService = Get.find<CrossAppService>();
  // Get access to the sync service
  late SyncService _syncService;
  // User app Firestore
  FirebaseFirestore? _userFirestore;

  // Observable lists
  final RxList<LoanModel> _loans = <LoanModel>[].obs;
  final RxList<LoanModel> _pendingLoans = <LoanModel>[].obs;
  final RxMap<String, int> _loanStatusCounts = <String, int>{}.obs;
  final RxDouble _totalAmountLent = 0.0.obs;
  final RxDouble _totalAmountRepaid = 0.0.obs;

  // Getters
  List<LoanModel> get loans => _loans;
  List<LoanModel> get pendingLoans => _pendingLoans;
  Map<String, int> get loanStatusCounts => _loanStatusCounts;
  double get totalAmountLent => _totalAmountLent.value;
  double get totalAmountRepaid => _totalAmountRepaid.value;

  // Initialize service
  Future<LoanService> init() async {
    print('LoanService initialization started');
    
    try {
      // Get the sync service (safely)
      try {
        if (Get.isRegistered<SyncService>()) {
          _syncService = Get.find<SyncService>();
          print('SyncService found and connected');
          
          // Set up a listener for changes from the sync service
          ever(_syncService.loans, _onLoansUpdated);
          
          // Fetch initial data
          if (_syncService.loans.isNotEmpty) {
            _onLoansUpdated(_syncService.loans);
          } else {
            print('No loans found in SyncService, fetching directly');
            await fetchLoans();
          }
        } else {
          print('SyncService not registered yet, will fetch loans directly');
          await fetchLoans();
        }
      } catch (e) {
        print('Error connecting to SyncService: $e');
        // If SyncService fails, try to get data directly
        await fetchLoans();
      }
      
      // Try to get the user Firebase app instance
      try {
        final userApp = Get.find<FirebaseApp>(tag: 'userApp');
        _userFirestore = FirebaseFirestore.instanceFor(app: userApp);
        print('LoanService: User Firestore instance retrieved: ${userApp.name}');
      } catch (e) {
        print('LoanService: Could not retrieve user Firestore instance: $e');
        // Continue without user app connection
      }
      
      print('LoanService initialization completed');
    } catch (e) {
      print('Error initializing LoanService: $e');
      print('LoanService continuing with limited functionality');
    }
    
    return this;
  }

  @override
  void onInit() {
    super.onInit();
  }
  
  // Handler for when loans are updated through SyncService
  void _onLoansUpdated(List<LoanModel> updatedLoans) {
    _loans.value = updatedLoans;
    _pendingLoans.value = updatedLoans.where((l) => l.status == 'pending').toList();
    
    // Update statistics
    int pendingCount = 0;
    int approvedCount = 0;
    int rejectedCount = 0;
    int closedCount = 0;
    double totalLent = 0.0;
    double totalRepaid = 0.0;
    
    for (var loan in updatedLoans) {
      switch (loan.status) {
        case 'pending':
          pendingCount++;
          break;
        case 'approved':
          approvedCount++;
          totalLent += loan.amount;
          totalRepaid += loan.amountPaid;
          break;
        case 'rejected':
          rejectedCount++;
          break;
        case 'closed':
          closedCount++;
          totalLent += loan.amount;
          totalRepaid += loan.amountPaid;
          break;
      }
    }
    
    _loanStatusCounts.value = {
      'pending': pendingCount,
      'approved': approvedCount,
      'rejected': rejectedCount,
      'closed': closedCount,
    };
    
    _totalAmountLent.value = totalLent;
    _totalAmountRepaid.value = totalRepaid;
    
    print('Loans updated from SyncService: ${_loans.length} loans');
  }

  // Fetch all loans from Firestore
  Future<void> fetchLoans() async {
    try {
      print('Fetching loans from admin collections...');
      // First fetch from the main collection
      final mainSnapshot = await _firestore.collection('loans').get();
      
      final List<LoanModel> loadedLoans = [];
      int pendingCount = 0;
      int approvedCount = 0;
      int rejectedCount = 0;
      int closedCount = 0;
      double totalLent = 0.0;
      double totalRepaid = 0.0;
      final Set<String> existingLoanIds = {};
      
      // Process loans from main collection
      for (var doc in mainSnapshot.docs) {
        final loanData = doc.data();
        final loan = LoanModel.fromMap({
          'id': doc.id,
          ...loanData,
        });
        
        loadedLoans.add(loan);
        existingLoanIds.add(doc.id);
        
        // Update status counts
        updateLoanStatistics(loan, pendingCount, approvedCount, rejectedCount, 
                           closedCount, totalLent, totalRepaid);
      }
      
      print('Fetched ${loadedLoans.length} loans from admin main collection');
      
      // Then fetch user-specific subcollections
      await fetchUserSpecificLoans(loadedLoans, existingLoanIds, 
                                 pendingCount, approvedCount, 
                                 rejectedCount, closedCount, totalLent, totalRepaid);
                                 
      // Also try to fetch from user app Firebase if available
      if (_userFirestore != null) {
        await fetchLoansFromUserApp(loadedLoans, existingLoanIds, 
                                  pendingCount, approvedCount, 
                                  rejectedCount, closedCount, totalLent, totalRepaid);
      } else {
        print('User Firestore instance not available, skipping user app loan fetch');
        // Try to initialize user Firestore as a last resort
        try {
          final userApp = Get.find<FirebaseApp>(tag: 'userApp');
          if (userApp != null) {
            _userFirestore = FirebaseFirestore.instanceFor(app: userApp);
            print('Late initialization of user Firestore succeeded, attempting to fetch loans');
            await fetchLoansFromUserApp(loadedLoans, existingLoanIds, 
                                      pendingCount, approvedCount, 
                                      rejectedCount, closedCount, totalLent, totalRepaid);
          }
        } catch (e) {
          print('Late initialization of user Firestore failed: $e');
        }
      }
      
      // Update the observables
      _loans.value = loadedLoans;
      _pendingLoans.value = loadedLoans.where((l) => l.status == 'pending').toList();
      
      print('Fetched ${loadedLoans.length} total loans from admin collections');
      
      // Sync back to SyncService
      _syncService.loans.value = loadedLoans;
    } catch (e) {
      print('Error fetching loans: $e');
    }
  }
  
  // Helper method to update loan statistics
  void updateLoanStatistics(LoanModel loan, int pendingCount, int approvedCount, 
                        int rejectedCount, int closedCount, double totalLent, double totalRepaid) {
    switch (loan.status) {
      case 'pending':
        pendingCount++;
        break;
      case 'approved':
        approvedCount++;
        totalLent += loan.amount;
        totalRepaid += loan.amountPaid;
        break;
      case 'rejected':
        rejectedCount++;
        break;
      case 'closed':
        closedCount++;
        totalLent += loan.amount;
        totalRepaid += loan.amountPaid;
        break;
    }
    
    // Update statistics
    _loanStatusCounts.value = {
      'pending': pendingCount,
      'approved': approvedCount,
      'rejected': rejectedCount,
      'closed': closedCount,
    };
    
    _totalAmountLent.value = totalLent;
    _totalAmountRepaid.value = totalRepaid;
  }
  
  // Fetch loans from user-specific subcollections
  Future<void> fetchUserSpecificLoans(List<LoanModel> loadedLoans, Set<String> existingLoanIds,
                                    int pendingCount, int approvedCount, int rejectedCount, 
                                    int closedCount, double totalLent, double totalRepaid) async {
    try {
      print('Fetching loans from user-specific subcollections...');
      // Get all users first
      final usersSnapshot = await _firestore.collection('users').get();
      
      int newLoansCount = 0;
      
      // For each user, check their loans subcollection
      for (var userDoc in usersSnapshot.docs) {
        try {
          final userId = userDoc.id;
          final userData = userDoc.data();
          final userName = userData['fullName'] ?? '';
          
          // Get the user's loans subcollection
          final userLoansSnapshot = await _firestore
              .collection('loans')
              .doc(userId)
              .collection('loans')
              .get();
          
          // Process each loan in the subcollection
          for (var loanDoc in userLoansSnapshot.docs) {
            // Skip if we already have this loan
            if (existingLoanIds.contains(loanDoc.id)) continue;
            
            final loanData = loanDoc.data();
            
            // Add user information if missing
            if (loanData['userId'] == null) {
              loanData['userId'] = userId;
            }
            if (loanData['userName'] == null || loanData['userName'].isEmpty) {
              loanData['userName'] = userName;
            }
            
            final loan = LoanModel.fromMap({
              'id': loanDoc.id,
              ...loanData,
            });
            
            // Add to our list
            loadedLoans.add(loan);
            existingLoanIds.add(loan.id);
            newLoansCount++;
            
            // Update statistics
            updateLoanStatistics(loan, pendingCount, approvedCount, rejectedCount, 
                               closedCount, totalLent, totalRepaid);
          }
        } catch (e) {
          print('Error fetching loans for user ${userDoc.id}: $e');
        }
      }
      
      print('Fetched $newLoansCount additional loans from user-specific subcollections');
    } catch (e) {
      print('Error fetching user-specific loans: $e');
    }
  }
  
  // Fetch loans from user app Firebase
  Future<void> fetchLoansFromUserApp(List<LoanModel> loadedLoans, Set<String> existingLoanIds,
                                   int pendingCount, int approvedCount, int rejectedCount, 
                                   int closedCount, double totalLent, double totalRepaid) async {
    try {
      print('Fetching loans from user app Firebase...');
      if (_userFirestore == null) {
        print('User Firestore is null, trying to initialize it');
        
        // Try to initialize user Firestore if it's null
        try {
          FirebaseApp? userApp;
          
          // Try to get existing user app instance
          try {
            userApp = Firebase.app('userApp');
            print('Found existing userApp Firebase instance');
          } catch (_) {
            // Initialize a new user app instance
            print('Creating new userApp Firebase instance...');
            userApp = await Firebase.initializeApp(
              name: 'userApp',
              options: FirebaseOptions(
                apiKey: "AIzaSyBYgNQmH1S_JwLMGZiEBX6l_T4idRhfj_E",
                appId: "1:332376083539:android:6918b4c93e03f144484aa6",
                messagingSenderId: "332376083539",
                projectId: "loann-2e6ee",
                storageBucket: "loann-2e6ee.firebasestorage.app",
              ),
            );
            print('Created new userApp Firebase instance');
          }
          
          // Create Firestore instance from the app
          if (userApp != null) {
            _userFirestore = FirebaseFirestore.instanceFor(app: userApp);
            print('Initialized user Firestore instance');
          }
        } catch (initError) {
          print('Failed to initialize user Firestore: $initError');
          return;
        }
        
        // If still null after initialization attempt, return
        if (_userFirestore == null) {
          print('User Firestore is still null after initialization attempt');
          return;
        }
      }
      
      int newLoansCount = 0;
      
      // Try to authenticate with user app Firebase
      FirebaseAuth? userAuth;
      try {
        userAuth = FirebaseAuth.instanceFor(app: Firebase.app('userApp'));
        
        if (userAuth.currentUser == null) {
          // Try different authentication methods
          try {
            print('Attempting to authenticate with user app Firebase...');
            await userAuth.signInWithEmailAndPassword(
              email: 'admin@admin.com',
              password: 'admin123',
            );
            print('Authenticated with user app Firebase');
          } catch (signInError) {
            print('Admin sign-in failed: $signInError');
            
            // Try anonymous sign-in as fallback
            try {
              await userAuth.signInAnonymously();
              print('Signed in anonymously to user app Firebase');
            } catch (anonError) {
              print('Anonymous sign-in failed: $anonError');
              // Continue anyway, as Firestore rules might allow read access
            }
          }
        } else {
          print('Already authenticated with user app Firebase: ${userAuth.currentUser!.email}');
        }
      } catch (authError) {
        print('Error setting up user auth: $authError');
        // Continue anyway, as Firestore rules might allow read access
      }
      
      // Collection paths to try in order for loans
      final collectionPaths = [
        'loans',
        'loanApplications',
        'userLoanApplications',
        'applications',
      ];
      
      // Try to access main loans collections
      bool foundMainCollection = false;
      for (var collectionPath in collectionPaths) {
        if (foundMainCollection) break;
        
        try {
          print('Trying to access collection: $collectionPath');
          final userAppLoansSnapshot = await _userFirestore!.collection(collectionPath).get();
          
          if (userAppLoansSnapshot.docs.isNotEmpty) {
            print('Found loans in collection: $collectionPath with ${userAppLoansSnapshot.docs.length} documents');
            foundMainCollection = true;
            
            for (var doc in userAppLoansSnapshot.docs) {
              // Skip if we already have this loan
              if (existingLoanIds.contains(doc.id)) continue;
              
              try {
                final loanData = doc.data();
                // Handle data structure differences
                
                // Ensure required fields exist
                final Map<String, dynamic> normalizedData = {
                  'id': doc.id,
                  ...loanData,
                };
                
                // Add default values for any missing fields
                if (normalizedData['userId'] == null) {
                  normalizedData['userId'] = loanData['uid'] ?? loanData['applicantId'] ?? '';
                }
                
                if (normalizedData['userName'] == null || normalizedData['userName'].isEmpty) {
                  normalizedData['userName'] = loanData['applicantName'] ?? loanData['name'] ?? '';
                }
                
                if (normalizedData['amount'] == null) {
                  normalizedData['amount'] = loanData['loanAmount'] ?? 0;
                }
                
                if (normalizedData['status'] == null) {
                  normalizedData['status'] = loanData['loanStatus'] ?? 'pending';
                }
                
                if (normalizedData['applicationDate'] == null) {
                  normalizedData['applicationDate'] = loanData['dateApplied'] ?? 
                                                    loanData['createdAt'] ?? 
                                                    Timestamp.now();
                }
                
                if (normalizedData['dueDate'] == null) {
                  // Set default due date to 30 days from now if missing
                  normalizedData['dueDate'] = loanData['paymentDueDate'] ?? 
                                            Timestamp.fromDate(DateTime.now().add(Duration(days: 30)));
                }
                
                if (normalizedData['tenureMonths'] == null) {
                  normalizedData['tenureMonths'] = loanData['tenure'] ?? 1;
                }
                
                if (normalizedData['interestRate'] == null) {
                  normalizedData['interestRate'] = loanData['interest'] ?? 0;
                }
                
                if (normalizedData['purpose'] == null) {
                  normalizedData['purpose'] = loanData['loanPurpose'] ?? '';
                }
                
                try {
                  final loan = LoanModel.fromMap(normalizedData);
                  
                  // Add to our list
                  loadedLoans.add(loan);
                  existingLoanIds.add(loan.id);
                  newLoansCount++;
                  
                  // Also sync this loan to admin Firestore for future access
                  try {
                    await _firestore.collection('loans').doc(loan.id).set(normalizedData);
                  } catch (syncError) {
                    print('Error syncing loan to admin Firestore: $syncError');
                  }
                  
                  // Update statistics
                  updateLoanStatistics(loan, pendingCount, approvedCount, rejectedCount, 
                                    closedCount, totalLent, totalRepaid);
                } catch (modelError) {
                  print('Error creating loan model: $modelError');
                }
              } catch (parseError) {
                print('Error parsing loan data: $parseError');
              }
            }
          }
        } catch (collectionError) {
          print('Error accessing collection $collectionPath: $collectionError');
        }
      }
      
      print('Fetched $newLoansCount loans from user app main collections');
      
      // Try user-specific subcollections in user app
      try {
        // Get all users from user app
        final userCollections = ['users', 'userProfiles', 'profiles'];
        
        int userSubCollectionLoans = 0;
        
        for (var userCollection in userCollections) {
          try {
            final userAppUsersSnapshot = await _userFirestore!.collection(userCollection).get();
            
            if (userAppUsersSnapshot.docs.isEmpty) {
              print('No users found in collection: $userCollection');
              continue;
            }
            
            print('Found ${userAppUsersSnapshot.docs.length} users in collection: $userCollection');
            
            // For each user, check if they have a loans subcollection
            for (var userDoc in userAppUsersSnapshot.docs) {
              try {
                final userId = userDoc.id;
                final userData = userDoc.data();
                final userName = userData['fullName'] ?? 
                               userData['displayName'] ?? 
                               userData['email'] ?? 
                               userData['name'] ?? '';
                
                // Check different possible subcollection paths
                final paths = [
                  'loans/${userId}/loans',
                  'users/${userId}/loans',
                  'userLoans/${userId}',
                  '$userCollection/${userId}/loans',
                  '$userCollection/${userId}/applications',
                  'loanApplications/${userId}',
                ];
                
                for (var path in paths) {
                  try {
                    print('Trying path: $path');
                    final snapshot = await _userFirestore!.collection(path).get();
                    
                    if (snapshot.docs.isNotEmpty) {
                      print('Found ${snapshot.docs.length} loans in path: $path');
                      
                      for (var loanDoc in snapshot.docs) {
                        // Skip if we already have this loan
                        if (existingLoanIds.contains(loanDoc.id)) continue;
                        
                        final loanData = loanDoc.data();
                        
                        // Normalize loan data
                        final Map<String, dynamic> normalizedData = {
                          'id': loanDoc.id,
                          ...loanData,
                        };
                        
                        // Add default values for any missing fields
                        if (normalizedData['userId'] == null) {
                          normalizedData['userId'] = userId;
                        }
                        
                        if (normalizedData['userName'] == null || normalizedData['userName'].isEmpty) {
                          normalizedData['userName'] = userName;
                        }
                        
                        if (normalizedData['amount'] == null) {
                          normalizedData['amount'] = loanData['loanAmount'] ?? 0;
                        }
                        
                        if (normalizedData['status'] == null) {
                          normalizedData['status'] = loanData['loanStatus'] ?? 'pending';
                        }
                        
                        if (normalizedData['applicationDate'] == null) {
                          normalizedData['applicationDate'] = loanData['dateApplied'] ?? 
                                                           loanData['createdAt'] ?? 
                                                           Timestamp.now();
                        }
                        
                        if (normalizedData['dueDate'] == null) {
                          normalizedData['dueDate'] = loanData['paymentDueDate'] ?? 
                                                   Timestamp.fromDate(DateTime.now().add(Duration(days: 30)));
                        }
                        
                        if (normalizedData['tenureMonths'] == null) {
                          normalizedData['tenureMonths'] = loanData['tenure'] ?? 1;
                        }
                        
                        if (normalizedData['interestRate'] == null) {
                          normalizedData['interestRate'] = loanData['interest'] ?? 0;
                        }
                        
                        if (normalizedData['purpose'] == null) {
                          normalizedData['purpose'] = loanData['loanPurpose'] ?? '';
                        }
                        
                        try {
                          final loan = LoanModel.fromMap(normalizedData);
                          
                          // Add to our list
                          loadedLoans.add(loan);
                          existingLoanIds.add(loan.id);
                          userSubCollectionLoans++;
                          
                          // Also sync this loan to admin Firestore
                          try {
                            await _firestore.collection('loans').doc(loan.id).set(normalizedData);
                          } catch (syncError) {
                            print('Error syncing loan to admin Firestore: $syncError');
                          }
                          
                          // Update statistics
                          updateLoanStatistics(loan, pendingCount, approvedCount, rejectedCount, 
                                           closedCount, totalLent, totalRepaid);
                        } catch (modelError) {
                          print('Error creating loan model from subcollection: $modelError');
                        }
                      }
                    }
                  } catch (pathError) {
                    // Just try the next path
                  }
                }
              } catch (userError) {
                print('Error processing user ${userDoc.id} loans: $userError');
              }
            }
          } catch (collectionError) {
            print('Error accessing user collection $userCollection: $collectionError');
          }
        }
        
        print('Fetched $userSubCollectionLoans additional loans from user app subcollections');
        newLoansCount += userSubCollectionLoans;
      } catch (subError) {
        print('Error fetching from user app subcollections: $subError');
      }
      
      print('Total loans fetched from user app: $newLoansCount');
    } catch (e) {
      print('Error in fetchLoansFromUserApp: $e');
    }
  }

  // Get loans for a specific user
  Future<List<LoanModel>> getUserLoans(String userId) async {
    try {
      // Check if we have data in SyncService
      if (_syncService.loans.isNotEmpty) {
        return _syncService.loans.where((loan) => loan.userId == userId).toList();
      }
      
      // Fallback to direct Firebase query
      final snapshot = await _firestore
          .collection('loans')
          .where('userId', isEqualTo: userId)
          .get();
      
      final List<LoanModel> userLoans = snapshot.docs.map((doc) {
        return LoanModel.fromMap({
          'id': doc.id,
          ...doc.data(),
        });
      }).toList();
      
      // Also try to get loans from the user-specific subcollection
      try {
        final subcollectionSnapshot = await _firestore
            .collection('loans')
            .doc(userId)
            .collection('loans')
            .get();
        
        // Create a set of existing loan IDs to avoid duplicates
        final existingIds = userLoans.map((loan) => loan.id).toSet();
        
        for (var doc in subcollectionSnapshot.docs) {
          if (!existingIds.contains(doc.id)) {
            final loanData = doc.data();
            
            // Add user ID if missing
            if (loanData['userId'] == null) {
              loanData['userId'] = userId;
            }
            
            userLoans.add(LoanModel.fromMap({
              'id': doc.id,
              ...loanData,
            }));
            existingIds.add(doc.id);
          }
        }
      } catch (e) {
        print('Error fetching user-specific subcollection loans: $e');
      }
      
      // Also try to get loans from user app if available
      if (_userFirestore != null) {
        try {
          // From main collection
          final userAppSnapshot = await _userFirestore!
              .collection('loans')
              .where('userId', isEqualTo: userId)
              .get();
          
          // Create a set of existing loan IDs to avoid duplicates
          final existingIds = userLoans.map((loan) => loan.id).toSet();
          
          for (var doc in userAppSnapshot.docs) {
            if (!existingIds.contains(doc.id)) {
              userLoans.add(LoanModel.fromMap({
                'id': doc.id,
                ...doc.data(),
              }));
              existingIds.add(doc.id);
            }
          }
          
          // From user-specific subcollection
          final userAppSubcollectionSnapshot = await _userFirestore!
              .collection('loans')
              .doc(userId)
              .collection('loans')
              .get();
          
          for (var doc in userAppSubcollectionSnapshot.docs) {
            if (!existingIds.contains(doc.id)) {
              final loanData = doc.data();
              
              // Add user ID if missing
              if (loanData['userId'] == null) {
                loanData['userId'] = userId;
              }
              
              userLoans.add(LoanModel.fromMap({
                'id': doc.id,
                ...loanData,
              }));
              existingIds.add(doc.id);
            }
          }
        } catch (e) {
          print('Error fetching user loans from user app: $e');
        }
      }
      
      return userLoans;
    } catch (e) {
      print('Error fetching user loans: $e');
      return [];
    }
  }

  // Get a specific loan by ID
  Future<LoanModel?> getLoanById(String loanId) async {
    try {
      // Check if we have the loan in SyncService
      final syncLoan = _syncService.loans.firstWhereOrNull((loan) => loan.id == loanId);
      if (syncLoan != null) {
        return syncLoan;
      }
      
      // Fallback to direct Firebase query
      final doc = await _firestore.collection('loans').doc(loanId).get();
      
      if (doc.exists) {
        return LoanModel.fromMap({
          'id': doc.id,
          ...doc.data()!,
        });
      }
      
      // Try to find in user app Firebase if available
      if (_userFirestore != null) {
        try {
          final userAppDoc = await _userFirestore!.collection('loans').doc(loanId).get();
          
          if (userAppDoc.exists) {
            return LoanModel.fromMap({
              'id': userAppDoc.id,
              ...userAppDoc.data()!,
            });
          }
        } catch (e) {
          print('Error fetching loan from user app: $e');
        }
      }
      
      return null;
    } catch (e) {
      print('Error fetching loan: $e');
      return null;
    }
  }

  // Approve a loan
  Future<bool> approveLoan(String loanId) async {
    try {
      await _firestore.collection('loans').doc(loanId).update({
        'status': 'approved',
        'approvedAt': DateTime.now().toIso8601String(),
      });

      // Sync the approval to user's Firebase instance
      await _crossAppService.syncLoanStatus(loanId, 'approved');
      
      // Reload data
      await fetchLoans();
      
      return true;
    } catch (e) {
      print('Error approving loan: $e');
      return false;
    }
  }

  // Reject a loan
  Future<bool> rejectLoan(String loanId, String rejectionReason) async {
    try {
      // Update loan status to rejected
      await _firestore.collection('loans').doc(loanId).update({
        'status': 'rejected',
        'rejectionReason': rejectionReason,
        'rejectedAt': FieldValue.serverTimestamp(),
      });

      // Sync the rejection to user's Firebase instance
      await _crossAppService.syncLoanStatus(loanId, 'rejected');
      
      // Reload data
      await fetchLoans();
      
      return true;
    } catch (e) {
      print('Error rejecting loan: $e');
      return false;
    }
  }

  // Get loan statistics for dashboard
  Map<String, dynamic> getLoanStatistics() {
    // Calculate statistics directly from our local data
    double totalInterestEarned = 0;
    int activeLoans = 0;
    int pendingLoans = 0;
    int completedLoans = 0;
    int rejectedLoans = 0;
    double totalAmountLent = 0.0;
    double totalAmountRepaid = 0.0;
    
    for (var loan in _loans) {
      switch (loan.status) {
        case 'pending':
          pendingLoans++;
          break;
        case 'approved':
          activeLoans++;
          totalAmountLent += loan.amount;
          totalAmountRepaid += loan.amountPaid;
          final interestPaid = loan.amountPaid - (loan.amount / loan.totalInstallments * loan.paidInstallments);
          if (interestPaid > 0) {
            totalInterestEarned += interestPaid;
          }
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
      'totalLoans': _loans.length,
      'totalInterestEarned': totalInterestEarned,
    };
  }
  
  // Mark a loan payment (EMI) as paid
  Future<bool> markEmiAsPaid(String loanId) async {
    try {
      // Find the loan in our local data
      final loan = _loans.firstWhereOrNull((l) => l.id == loanId);
      if (loan == null) return false;
      
      // Check if the loan is active
      if (loan.status != 'approved') {
        print('Cannot mark EMI as paid for a loan that is not approved');
        return false;
      }
      
      final userId = loan.userId;
      
      // Calculate new values
      int newPaidInstallments = loan.paidInstallments + 1;
      double newAmountPaid = loan.emiAmount * newPaidInstallments;
      double newRemainingAmount = loan.amount + loan.interestAmount - newAmountPaid;
      if (newRemainingAmount < 0) newRemainingAmount = 0; // Ensure we don't have negative remaining amount
      
      // Check if this is the last installment
      bool isLastInstallment = newPaidInstallments >= loan.totalInstallments;
      String newStatus = isLastInstallment ? 'closed' : 'approved';
      
      // Create payment record
      final paymentId = '${loanId}_payment_${DateTime.now().millisecondsSinceEpoch}';
      final repayment = {
        'id': paymentId,
        'amount': loan.emiAmount,
        'date': DateTime.now().millisecondsSinceEpoch,
        'status': 'completed',
        'installmentNumber': newPaidInstallments,
      };
      
      // Prepare data for update
      final data = {
        'paidInstallments': newPaidInstallments,
        'amountPaid': newAmountPaid,
        'remainingAmount': newRemainingAmount,
        'status': newStatus,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
        'paymentDates': FieldValue.arrayUnion([DateTime.now().millisecondsSinceEpoch]),
        'repayments': FieldValue.arrayUnion([repayment]),
      };
      
      if (isLastInstallment) {
        data['endDate'] = DateTime.now().millisecondsSinceEpoch;
        data['closedAt'] = DateTime.now().millisecondsSinceEpoch;
        data['closedBy'] = _authService.currentUser.value?.id ?? 'admin';
        data['closureReason'] = 'paid';
      }
      
      bool updated = false;
      
      // Try to update in our admin Firestore first
      try {
        await _firestore.collection('loans').doc(loanId).update(data);
        print('Marked EMI as paid for loan $loanId in main collection');
        updated = true;
      } catch (e) {
        print('Error marking EMI as paid in main collection: $e');
      }
      
      // Try user-specific subcollection
      if (!updated && userId != null && userId.isNotEmpty) {
        try {
          await _firestore
              .collection('loans')
              .doc(userId)
              .collection('loans')
              .doc(loanId)
              .update(data);
          print('Marked EMI as paid for loan $loanId in user subcollection');
          updated = true;
        } catch (e) {
          print('Error marking EMI as paid in subcollection: $e');
        }
      }
      
      // Try user app Firebase if available
      if (_userFirestore != null) {
        try {
          // User app has different collection structure for FieldValue
          final userAppData = {
            'paidInstallments': newPaidInstallments,
            'amountPaid': newAmountPaid,
            'remainingAmount': newRemainingAmount,
            'status': newStatus,
            'updatedAt': DateTime.now().millisecondsSinceEpoch,
          };
          
          if (isLastInstallment) {
            userAppData['endDate'] = DateTime.now().millisecondsSinceEpoch;
            userAppData['closedAt'] = DateTime.now().millisecondsSinceEpoch;
            userAppData['closedBy'] = _authService.currentUser.value?.id ?? 'admin';
            userAppData['closureReason'] = 'paid';
          }
          
          // Handle array operations differently for the user app
          try {
            // First get the current document
            final docSnapshot = await _userFirestore!.collection('loans').doc(loanId).get();
            if (docSnapshot.exists) {
              final docData = docSnapshot.data()!;
              
              // Update payment dates array
              List<dynamic> paymentDates = List<dynamic>.from(docData['paymentDates'] ?? []);
              paymentDates.add(DateTime.now().millisecondsSinceEpoch);
              userAppData['paymentDates'] = paymentDates;
              
              // Update repayments array
              List<dynamic> repayments = List<dynamic>.from(docData['repayments'] ?? []);
              repayments.add(repayment);
              userAppData['repayments'] = repayments;
              
              // Update the document in the main collection
              await _userFirestore!.collection('loans').doc(loanId).update(userAppData);
              print('Marked EMI as paid for loan $loanId in user app main collection');
              
              // Also update in user-specific subcollection if it exists
              if (userId != null && userId.isNotEmpty) {
                try {
                  await _userFirestore!
                      .collection('loans')
                      .doc(userId)
                      .collection('loans')
                      .doc(loanId)
                      .update(userAppData);
                  print('Marked EMI as paid for loan $loanId in user app user subcollection');
                } catch (e) {
                  print('Error updating user subcollection in user app: $e');
                  // Continue even if this fails
                }
              }
              
              updated = true;
            }
          } catch (e) {
            print('Error updating arrays in user app: $e');
          }
        } catch (e) {
          print('Error marking EMI as paid in user app: $e');
        }
      }
      
      if (!updated) {
        return false;
      }
      
      // Record this action in admin actions collection for audit purposes
      try {
        await _firestore.collection('adminActions').add({
          'action': 'mark_emi_paid',
          'loanId': loanId,
          'userId': userId,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
          'adminId': _authService.currentUser.value?.id ?? 'admin',
          'details': {
            'installmentNumber': newPaidInstallments,
            'amount': loan.emiAmount,
            'newStatus': newStatus,
            'isLastInstallment': isLastInstallment,
          }
        });
      } catch (e) {
        print('Error recording admin action: $e');
        // Continue even if this fails
      }
      
      // Reload data
      await fetchLoans();
      
      return true;
    } catch (e) {
      print('Error marking EMI as paid: $e');
      return false;
    }
  }

  // Fetch a limited number of loans (for faster dashboard loading)
  Future<List<LoanModel>> fetchLimitedLoans(int limit) async {
    try {
      print('Fetching limited loans for dashboard...');
      
      final List<LoanModel> limitedLoans = [];
      final Set<String> processedIds = {};
      
      // Prioritize pending loans (these are most important for admin)
      final pendingSnapshot = await _firestore.collection('loans')
        .where('status', isEqualTo: 'pending')
        .orderBy('applicationDate', descending: true)
        .limit(limit ~/ 2) // Use half the limit for pending loans
        .get();
      
      // Process pending loans
      for (var doc in pendingSnapshot.docs) {
        final loanData = doc.data();
        final loan = LoanModel.fromMap({
          'id': doc.id,
          ...loanData,
        });
        
        limitedLoans.add(loan);
        processedIds.add(doc.id);
      }
      
      // Get most recent loans of any status for the remaining slots
      final recentSnapshot = await _firestore.collection('loans')
        .orderBy('applicationDate', descending: true)
        .limit(limit)
        .get();
      
      // Process recent loans
      for (var doc in recentSnapshot.docs) {
        // Skip if already added
        if (processedIds.contains(doc.id)) continue;
        
        final loanData = doc.data();
        final loan = LoanModel.fromMap({
          'id': doc.id,
          ...loanData,
        });
        
        limitedLoans.add(loan);
        processedIds.add(doc.id);
        
        // Stop if we've reached our limit
        if (limitedLoans.length >= limit) break;
      }
      
      // Update the observables with this limited data
      if (limitedLoans.isNotEmpty) {
        _loans.value = limitedLoans;
        _pendingLoans.value = limitedLoans.where((l) => l.status == 'pending').toList();
        
        // Update statistics based on limited data
        updateLoanStatisticsFromList(limitedLoans);
      }
      
      print('Fetched ${limitedLoans.length} limited loans for dashboard');
      return limitedLoans;
    } catch (e) {
      print('Error fetching limited loans: $e');
      return _loans; // Return existing cached loans
    }
  }
  
  // Helper method to update statistics from a list of loans
  void updateLoanStatisticsFromList(List<LoanModel> loansList) {
    int pendingCount = 0;
    int approvedCount = 0;
    int rejectedCount = 0;
    int closedCount = 0;
    double totalLent = 0.0;
    double totalRepaid = 0.0;
    
    for (var loan in loansList) {
      switch (loan.status) {
        case 'pending':
          pendingCount++;
          break;
        case 'approved':
          approvedCount++;
          totalLent += loan.amount;
          totalRepaid += loan.amountPaid;
          break;
        case 'rejected':
          rejectedCount++;
          break;
        case 'closed':
          closedCount++;
          totalLent += loan.amount;
          totalRepaid += loan.amountPaid;
          break;
      }
    }
    
    _loanStatusCounts.value = {
      'pending': pendingCount,
      'approved': approvedCount,
      'rejected': rejectedCount,
      'closed': closedCount,
    };
    
    _totalAmountLent.value = totalLent;
    _totalAmountRepaid.value = totalRepaid;
  }
} 