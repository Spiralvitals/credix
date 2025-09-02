import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../../data/services/auth_service.dart';
import '../../../utils/user_firebase_helper.dart';
import '../../../data/services/cross_app_service.dart';
import 'package:firebase_core/firebase_core.dart';
import '../controllers/dashboard_controller.dart';
import '../../../data/models/loan_model.dart';

class LoanApplicationModel {
  final String id;
  final String userId;
  final String userName;
  final String userEmail;
  final double amount;
  final String purpose;
  final String loanType;
  final DateTime applicationDate;
  final DateTime? approvalDate;
  final double interestRate;
  final double emiAmount;
  final String kycStatus;
  final int paidInstallments;
  final double remainingAmount;

  LoanApplicationModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.amount,
    required this.purpose,
    required this.loanType,
    required this.applicationDate,
    this.approvalDate,
    required this.interestRate,
    required this.emiAmount,
    required this.kycStatus,
    required this.paidInstallments,
    required this.remainingAmount,
  });

  String get status => approvalDate == null ? 'Pending' : 'Approved';

  factory LoanApplicationModel.fromFirestore(
    DocumentSnapshot loanDoc, 
    Map<String, dynamic> userData,
  ) {
    final data = loanDoc.data() as Map<String, dynamic>;
    
    // Helper function to handle Firestore timestamps
    DateTime? getDateTime(dynamic value) {
      if (value == null) return null;
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      return null;
    }

    return LoanApplicationModel(
      id: loanDoc.id,
      userId: data['userId'] ?? '',
      userName: userData['fullName'] ?? 'Unknown User',
      userEmail: userData['email'] ?? 'No email',
      amount: (data['amount'] ?? 0).toDouble(),
      purpose: data['purpose'] ?? 'Not specified',
      loanType: data['loanType'] ?? 'Not specified',
      applicationDate: getDateTime(data['applicationDate']) ?? DateTime.now(),
      approvalDate: getDateTime(data['approvalDate']),
      interestRate: (data['interestRate'] ?? 0).toDouble(),
      emiAmount: (data['emiAmount'] ?? 0).toDouble(),
      kycStatus: data['kycStatus'] ?? 'pending',
      paidInstallments: data['paidInstallments'] ?? 0,
      remainingAmount: (data['remainingAmount'] ?? 0).toDouble(),
    );
  }
}

class LoanApplicationsController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = Get.find<AuthService>();
  
  // Add CrossAppService for accessing user data
  late final CrossAppService _crossAppService;
  
  final RxList<LoanApplicationModel> loanApplications = <LoanApplicationModel>[].obs;
  final RxBool isLoading = true.obs;
  final RxBool hasError = false.obs;
  final RxString errorMessage = ''.obs;
  
  // For pagination
  final int batchSize = 20;
  DocumentSnapshot? lastDocument;
  final RxBool hasMoreData = true.obs;
  
  @override
  void onInit() {
    super.onInit();
    
    // Initialize CrossAppService
    try {
      _crossAppService = Get.find<CrossAppService>();
    } catch (e) {
      print('CrossAppService not found, creating a new instance');
      _crossAppService = CrossAppService(); 
      _crossAppService.init();
      Get.put(_crossAppService);
    }
    
    fetchLoanApplications();
  }
  
  Future<void> fetchLoanApplications() async {
    if (isLoading.value && lastDocument != null) return;
    
    try {
      isLoading.value = true;
      hasError.value = false;
      
      // Ensure user is admin
      if (!_authService.isLoggedIn || !_authService.currentUser.value!.isAdmin) {
        hasError.value = true;
        errorMessage.value = 'Unauthorized access. Admin privileges required.';
        return;
      }
      
      await _fetchFromFirestore();
      
    } catch (e) {
      hasError.value = true;
      errorMessage.value = 'Error fetching loan applications: $e';
      print('Error fetching loan applications: $e');
    } finally {
      isLoading.value = false;
    }
  }
  
  Future<void> _fetchFromFirestore() async {
    try {
      // Fetch users and loans using CrossAppService
      final allLoans = await _crossAppService.getAllLoans();
      
      // Convert to LoanApplicationModel objects
      final List<LoanApplicationModel> loadedLoans = [];
      
      for (var loanData in allLoans) {
        final loan = LoanApplicationModel(
          id: loanData['id'] ?? '',
          userId: loanData['userId'] ?? '',
          userName: loanData['userName'] ?? 'Unknown User',
          userEmail: loanData['userEmail'] ?? 'No email',
          amount: (loanData['amount'] ?? 0).toDouble(),
          purpose: loanData['purpose'] ?? 'Not specified',
          loanType: loanData['loanType'] ?? 'Not specified',
          applicationDate: _getDateTime(loanData['applicationDate']) ?? DateTime.now(),
          approvalDate: _getDateTime(loanData['approvalDate']),
          interestRate: (loanData['interestRate'] ?? 0).toDouble(),
          emiAmount: (loanData['emiAmount'] ?? 0).toDouble(),
          kycStatus: loanData['kycStatus'] ?? 'pending',
          paidInstallments: loanData['paidInstallments'] ?? 0,
          remainingAmount: (loanData['remainingAmount'] ?? 0).toDouble(),
        );
        
        loadedLoans.add(loan);
      }
      
      // Update the observable list
      loanApplications.value = loadedLoans;
      
    } catch (e) {
      print('Error fetching from Firestore: $e');
      rethrow;
    }
  }
  
  // Helper to convert Firestore timestamps to DateTime
  DateTime? _getDateTime(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
  
  Future<void> loadMoreData() async {
    if (hasMoreData.value && !isLoading.value) {
      await fetchLoanApplications();
    }
  }
  
  Future<void> refreshData() async {
    lastDocument = null;
    loanApplications.clear();
    hasMoreData.value = true;
    await fetchLoanApplications();
  }
  
  Future<void> approveLoanApplication(String userId, String loanId) async {
    try {
      // Update the loan document with approval date
      final success = await _crossAppService.updateLoanStatus(
        loanId, 
        'approved',
        approvalDate: DateTime.now(),
      );
      
      if (success) {
        // Update the local model
        final index = loanApplications.indexWhere((loan) => loan.id == loanId);
        if (index != -1) {
          final current = loanApplications[index];
          final updated = LoanApplicationModel(
            id: current.id,
            userId: current.userId,
            userName: current.userName,
            userEmail: current.userEmail,
            amount: current.amount,
            purpose: current.purpose,
            loanType: current.loanType,
            applicationDate: current.applicationDate,
            approvalDate: DateTime.now(),
            interestRate: current.interestRate,
            emiAmount: current.emiAmount,
            kycStatus: current.kycStatus,
            paidInstallments: current.paidInstallments,
            remainingAmount: current.remainingAmount,
          );
          loanApplications[index] = updated;
        }
        
        Get.snackbar(
          'Success', 
          'Loan application approved successfully',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green,
          colorText: Colors.white,
        );
      } else {
        throw Exception('Failed to update loan status');
      }
    } catch (e) {
      Get.snackbar(
        'Error', 
        'Failed to approve loan application: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      print('Error approving loan: $e');
    }
  }
}

class LoanApplicationsView extends GetView<DashboardController> {
  const LoanApplicationsView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Loan Applications',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          _buildStatisticsCards(context),
          const SizedBox(height: 24),
          _buildApplicationsTable(context),
        ],
      ),
    );
  }

  Widget _buildStatisticsCards(BuildContext context) {
    return Obx(() {
      final pendingLoans = controller.loans.where((loan) => loan.status.toLowerCase() == 'pending').toList();
      final totalAmount = pendingLoans.fold(0.0, (sum, loan) => sum + loan.amount);
      final avgAmount = pendingLoans.isNotEmpty ? totalAmount / pendingLoans.length : 0.0;

      return Row(
        children: [
          Expanded(
            child: _buildStatCard(
              context: context,
              icon: Icons.pending_actions,
              label: 'Pending Applications',
              value: pendingLoans.length.toString(),
              color: Colors.orange,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _buildStatCard(
              context: context,
              icon: Icons.account_balance_wallet,
              label: 'Total Amount',
              value: '₹${totalAmount.toStringAsFixed(0)}',
              color: Colors.green,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _buildStatCard(
              context: context,
              icon: Icons.analytics,
              label: 'Average Amount',
              value: '₹${avgAmount.toStringAsFixed(0)}',
              color: Colors.blue,
            ),
          ),
        ],
      );
    });
  }

  Widget _buildStatCard({
    required BuildContext context,
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: color.withOpacity(0.1),
            width: 2,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 48,
              color: color,
            ),
            const SizedBox(height: 16),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildApplicationsTable(BuildContext context) {
    return Expanded(
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Obx(() {
          final pendingLoans = controller.loans
              .where((loan) => loan.status.toLowerCase() == 'pending')
              .toList();

          if (pendingLoans.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.pending_actions_outlined,
                    size: 64,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No pending loan applications',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
            );
          }

          return ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SingleChildScrollView(
              child: DataTable(
                headingRowColor: MaterialStateProperty.resolveWith<Color>(
                  (Set<MaterialState> states) => Theme.of(context).primaryColor.withOpacity(0.1),
                ),
                columns: const [
                  DataColumn(label: Text('User')),
                  DataColumn(label: Text('Amount')),
                  DataColumn(label: Text('Duration')),
                  DataColumn(label: Text('Applied On')),
                  DataColumn(label: Text('Actions')),
                ],
                rows: pendingLoans.map((loan) {
                  return DataRow(
                    cells: [
                      DataCell(
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
                              child: Text(
                                loan.userName[0].toUpperCase(),
                                style: TextStyle(
                                  color: Theme.of(context).primaryColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    loan.userName,
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  Text(
                                    loan.userId,
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      DataCell(
                        Text(
                          '₹${loan.amount.toStringAsFixed(0)}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      DataCell(
                        Text('${loan.duration} months'),
                      ),
                      DataCell(
                        Text(
                          _getTimeAgo(loan.createdAt),
                          style: TextStyle(
                            color: Colors.grey[600],
                          ),
                        ),
                      ),
                      DataCell(
                        Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.check_circle_outline),
                              color: Colors.green,
                              onPressed: () => _showApproveDialog(context, loan),
                              tooltip: 'Approve',
                            ),
                            IconButton(
                              icon: const Icon(Icons.cancel_outlined),
                              color: Colors.red,
                              onPressed: () => _showRejectDialog(context, loan),
                              tooltip: 'Reject',
                            ),
                            IconButton(
                              icon: const Icon(Icons.info_outline),
                              color: Colors.blue,
                              onPressed: () => _showLoanDetails(context, loan),
                              tooltip: 'View Details',
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          );
        }),
      ),
    );
  }

  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 365) {
      return '${(difference.inDays / 365).floor()} years ago';
    } else if (difference.inDays > 30) {
      return '${(difference.inDays / 30).floor()} months ago';
    } else if (difference.inDays > 0) {
      return '${difference.inDays} days ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hours ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minutes ago';
    } else {
      return 'just now';
    }
  }

  void _showApproveDialog(BuildContext context, LoanModel loan) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Approve Loan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Are you sure you want to approve this loan?'),
            const SizedBox(height: 16),
            Text(
              'User: ${loan.userName}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text('Amount: ₹${loan.amount.toStringAsFixed(0)}'),
            Text('Duration: ${loan.duration} months'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Implement loan approval
              Get.snackbar(
                'Success',
                'Loan approved successfully',
                snackPosition: SnackPosition.BOTTOM,
                backgroundColor: Colors.green[100],
                colorText: Colors.green[800],
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            child: const Text('Approve'),
          ),
        ],
      ),
    );
  }

  void _showRejectDialog(BuildContext context, LoanModel loan) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Loan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Are you sure you want to reject this loan?'),
            const SizedBox(height: 16),
            Text(
              'User: ${loan.userName}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text('Amount: ₹${loan.amount.toStringAsFixed(0)}'),
            Text('Duration: ${loan.duration} months'),
            const SizedBox(height: 16),
            TextField(
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Rejection Reason',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Implement loan rejection
              Get.snackbar(
                'Success',
                'Loan rejected successfully',
                snackPosition: SnackPosition.BOTTOM,
                backgroundColor: Colors.red[100],
                colorText: Colors.red[800],
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }

  void _showLoanDetails(BuildContext context, LoanModel loan) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Container(
          padding: const EdgeInsets.all(24),
          constraints: const BoxConstraints(maxWidth: 500),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
                    child: Text(
                      loan.userName[0].toUpperCase(),
                      style: TextStyle(
                        color: Theme.of(context).primaryColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          loan.userName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                          ),
                        ),
                        Text(
                          'Applied ${_getTimeAgo(loan.createdAt)}',
                          style: TextStyle(
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 24),
              _buildDetailRow(
                icon: Icons.account_balance_wallet,
                label: 'Loan Amount',
                value: '₹${loan.amount.toStringAsFixed(0)}',
              ),
              const SizedBox(height: 16),
              _buildDetailRow(
                icon: Icons.calendar_today,
                label: 'Duration',
                value: '${loan.duration} months',
              ),
              const SizedBox(height: 16),
              _buildDetailRow(
                icon: Icons.description,
                label: 'Purpose',
                value: loan.purpose,
              ),
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _showApproveDialog(context, loan);
                    },
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Approve'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _showRejectDialog(context, loan);
                    },
                    icon: const Icon(Icons.cancel_outlined),
                    label: const Text('Reject'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.grey[600]),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }
} 