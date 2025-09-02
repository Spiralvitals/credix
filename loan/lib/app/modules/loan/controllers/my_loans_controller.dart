import 'package:get/get.dart';
import '../../../data/models/loan_model.dart';
import '../../../data/services/loan_service.dart';

class MyLoansController extends GetxController {
  final LoanService _loanService = Get.find<LoanService>();
  
  // Observable state variables
  final RxBool isLoading = true.obs;
  final RxList<LoanModel> loans = <LoanModel>[].obs;
  final RxString statusFilter = 'all'.obs;
  final RxString searchQuery = ''.obs;
  final RxString sortOption = 'newest'.obs;
  
  // Computed list of filtered loans
  List<LoanModel> get filteredLoans {
    // Start with all loans
    List<LoanModel> result = List<LoanModel>.from(loans);
    
    // Filter by status if not "all"
    if (statusFilter.value != 'all') {
      result = result.where((loan) => loan.status == statusFilter.value).toList();
    }
    
    // Apply search query if any
    if (searchQuery.value.isNotEmpty) {
      final query = searchQuery.value.toLowerCase();
      result = result.where((loan) {
        return loan.id.toLowerCase().contains(query) ||
               loan.loanType.toLowerCase().contains(query) ||
               loan.purpose.toLowerCase().contains(query);
      }).toList();
    }
    
    // Apply sorting
    switch (sortOption.value) {
      case 'newest':
        result.sort((a, b) => b.applicationDate.compareTo(a.applicationDate));
        break;
      case 'oldest':
        result.sort((a, b) => a.applicationDate.compareTo(b.applicationDate));
        break;
      case 'amount_high':
        result.sort((a, b) => b.amount.compareTo(a.amount));
        break;
      case 'amount_low':
        result.sort((a, b) => a.amount.compareTo(b.amount));
        break;
    }
    
    return result;
  }

  @override
  void onInit() {
    super.onInit();
    
    // Load loans when controller initializes
    loadLoans();
    
    // Set up listeners for reactive filtering
    ever(statusFilter, (_) => update());
    ever(searchQuery, (_) => update());
    ever(sortOption, (_) => update());
    
    // Listen for loan updates from the loan service stream
    _setupLoanStream();
  }
  
  void _setupLoanStream() {
    try {
      // Subscribe to loan updates
      _loanService.getUserLoans().listen((updatedLoans) {
        if (updatedLoans.isNotEmpty) {
          loans.value = updatedLoans;
          isLoading.value = false;
        }
      }, onError: (e) {
        print('Error in loan stream: $e');
      });
    } catch (e) {
      print('Error setting up loan stream: $e');
    }
  }

  Future<void> loadLoans() async {
    isLoading.value = true;
    
    try {
      // Get all loans - this includes pending, approved, and rejected loans
      loans.value = _loanService.getLoans();
      
      // If no loans in memory, try to fetch from Firestore
      if (loans.isEmpty) {
        loans.value = await _loanService.refreshLoans();
      }
    } catch (e) {
      print('Error loading loans: $e');
    } finally {
      isLoading.value = false;
    }
  }
  
  Future<void> refreshLoans() async {
    isLoading.value = true;
    
    try {
      // Force refresh from Firestore
      loans.value = await _loanService.refreshLoans();
    } catch (e) {
      print('Error refreshing loans: $e');
    } finally {
      isLoading.value = false;
    }
  }
  
  void setStatusFilter(String status) {
    statusFilter.value = status;
  }
} 