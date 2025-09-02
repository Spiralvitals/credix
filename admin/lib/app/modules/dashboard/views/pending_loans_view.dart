import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/dashboard_controller.dart';
import '../../../data/models/loan_model.dart';
import '../../../data/models/user_model.dart';

class PendingLoansView extends GetView<DashboardController> {
  PendingLoansView({Key? key}) : super(key: key);

  // State variables
  final RxString _selectedSortOption = 'newest'.obs;
  final RxList<LoanModel> _pendingLoans = <LoanModel>[].obs;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pending Approvals'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () {
              controller.loadData();
              _updatePendingLoans();
            },
          ),
          IconButton(
            icon: const Icon(Icons.home),
            tooltip: 'Dashboard',
            onPressed: () => Get.offNamed('/dashboard'),
          ),
        ],
      ),
      body: Obx(
        () => controller.isLoading.value
            ? const Center(child: CircularProgressIndicator())
            : _buildBody(context),
      ),
    );
  }

  void _updatePendingLoans() {
    _pendingLoans.value = controller.loans
        .where((loan) => loan.status.toLowerCase() == 'pending')
        .toList();
    _applySorting();
  }

  void _applySorting() {
    switch (_selectedSortOption.value) {
      case 'newest':
        _pendingLoans.sort((a, b) => b.applicationDate.compareTo(a.applicationDate));
        break;
      case 'oldest':
        _pendingLoans.sort((a, b) => a.applicationDate.compareTo(b.applicationDate));
        break;
      case 'amount_high':
        _pendingLoans.sort((a, b) => b.amount.compareTo(a.amount));
        break;
      case 'amount_low':
        _pendingLoans.sort((a, b) => a.amount.compareTo(b.amount));
        break;
    }
  }

  Widget _buildBody(BuildContext context) {
    _updatePendingLoans();

    return Column(
      children: [
        _buildGuidelinesCard(context),
        _buildHeader(context),
        Expanded(
          child: _buildLoansList(context),
        ),
      ],
    );
  }

  Widget _buildGuidelinesCard(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Icon(Icons.info_outline, color: Colors.blue[700]),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  'Review user KYC, verify eligibility, and check repayment capability before approving loans.',
                  style: TextStyle(
                    color: Colors.grey[700],
                    fontSize: 14,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => _showGuidelinesDialog(context),
                child: const Text('Guidelines'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${_pendingLoans.length} pending approval${_pendingLoans.length > 1 ? 's' : ''}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
          DropdownButton<String>(
            value: _selectedSortOption.value,
            isDense: true,
            items: const [
              DropdownMenuItem(value: 'newest', child: Text('Newest First')),
              DropdownMenuItem(value: 'oldest', child: Text('Oldest First')),
              DropdownMenuItem(value: 'amount_high', child: Text('Amount (High-Low)')),
              DropdownMenuItem(value: 'amount_low', child: Text('Amount (Low-High)')),
            ],
            onChanged: (value) {
              if (value != null) {
                _selectedSortOption.value = value;
                _applySorting();
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLoansList(BuildContext context) {
    if (_pendingLoans.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.check_circle_outline,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'No pending approvals',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 18,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _pendingLoans.length,
      itemBuilder: (context, index) {
        final loan = _pendingLoans[index];
        final user = controller.getUserById(loan.userId);
        return _buildLoanCard(context, loan, user);
      },
    );
  }

  Widget _buildLoanCard(BuildContext context, LoanModel loan, UserModel? user) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
                  child: Text(
                    loan.userName.isNotEmpty ? loan.userName[0].toUpperCase() : '?',
                    style: TextStyle(
                      color: Theme.of(context).primaryColor,
                      fontWeight: FontWeight.bold,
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
                          fontSize: 16,
                        ),
                      ),
                      if (user != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          user.email,
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                _buildInfoChip(
                  Icons.account_balance_wallet,
                  'Amount',
                  '₹${loan.amount.toStringAsFixed(0)}',
                ),
                _buildInfoChip(
                  Icons.calendar_today,
                  'Duration',
                  '${loan.duration} months',
                ),
                _buildInfoChip(
                  Icons.percent,
                  'Interest',
                  '${loan.interestRate}%',
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _showLoanDetails(context, loan, user),
                    child: const Text('View Details'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _showApprovalDialog(context, loan),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Approve'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _showRejectionDialog(context, loan),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                    ),
                    child: const Text('Reject'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.grey[600]),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showGuidelinesDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Loan Approval Guidelines'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: const [
              Text('1. Verify KYC documents thoroughly'),
              SizedBox(height: 8),
              Text('2. Check credit score and history'),
              SizedBox(height: 8),
              Text('3. Assess income and repayment capacity'),
              SizedBox(height: 8),
              Text('4. Validate employment details'),
              SizedBox(height: 8),
              Text('5. Review existing loan obligations'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showLoanDetails(BuildContext context, LoanModel loan, UserModel? user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Loan Details'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Amount: ₹${loan.amount.toStringAsFixed(0)}'),
              const SizedBox(height: 8),
              Text('Duration: ${loan.duration} months'),
              const SizedBox(height: 8),
              Text('Interest Rate: ${loan.interestRate}%'),
              const SizedBox(height: 8),
              Text('Purpose: ${loan.purpose}'),
              if (user != null) ...[
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 16),
                Text('User Details:'),
                const SizedBox(height: 8),
                Text('Name: ${user.fullName}'),
                Text('Email: ${user.email}'),
                Text('Phone: ${user.phoneNumber}'),
                Text('KYC Status: ${user.kycStatus}'),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showApprovalDialog(BuildContext context, LoanModel loan) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Approve Loan'),
        content: Text('Are you sure you want to approve the loan for ${loan.userName}?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Get.back();
              controller.approveLoan(loan.id);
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

  void _showRejectionDialog(BuildContext context, LoanModel loan) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Loan'),
        content: Text('Are you sure you want to reject the loan for ${loan.userName}?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Get.back();
              controller.rejectLoan(loan.id);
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
} 