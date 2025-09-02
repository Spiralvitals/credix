import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:math' as math;
import '../controllers/dashboard_controller.dart';
import '../../../data/models/loan_model.dart';
import '../../../data/models/user_model.dart';
import 'package:intl/intl.dart';

class LoanDetailsView extends GetView<DashboardController> {
  const LoanDetailsView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final loanId = Get.arguments['loanId'] as String;
    final loan = controller.loans.firstWhere(
      (loan) => loan.id == loanId,
      orElse: () => LoanModel(
        id: 'not_found',
        userId: 'unknown',
        userName: 'Not Found',
        amount: 0,
        interestRate: 0,
        tenureMonths: 0,
        emiAmount: 0,
        dueDate: DateTime.now(),
        applicationDate: DateTime.now(),
        loanType: 'unknown',
        purpose: 'unknown',
        status: 'unknown',
        startDate: DateTime.now(),
        totalInstallments: 0,
        paidInstallments: 0,
        amountPaid: 0,
        remainingAmount: 0,
        duration: 12,
        createdAt: DateTime.now(),
      ),
    );

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: AppBar(
        title: const Text('Loan Details'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Get.back(),
        ),
        elevation: 0,
        actions: [
          if (loan.status == 'approved')
            Container(
              margin: const EdgeInsets.only(right: 8),
              child: IconButton(
                icon: const Icon(Icons.payment_rounded),
                tooltip: 'Record Payment',
                onPressed: () => _showPaymentDialog(context, loan),
                style: IconButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  foregroundColor: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
        ],
      ),
      body: loan.id == 'not_found'
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 72,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Loan not found',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: () => Get.back(),
                    child: const Text('Go Back'),
                  ),
                ],
              ),
            )
          : _buildLoanDetailsContent(context, loan),
    );
  }

  Widget _buildLoanDetailsContent(BuildContext context, LoanModel loan) {
    final user = controller.users.firstWhereOrNull((user) => user.id == loan.userId);

    return RefreshIndicator(
      onRefresh: () => controller.loadData(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildLoanStatusCard(context, loan),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLoanDetailsCard(context, loan),
                  const SizedBox(height: 16),
                  _buildBorrowerDetailsCard(context, loan, user),
                  const SizedBox(height: 16),
                  if (loan.status == 'pending')
                    _buildActionsCard(context, loan),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoanStatusCard(BuildContext context, LoanModel loan) {
    final statusColor = _getStatusColor(loan.status);
    final statusIcon = _getStatusIcon(loan.status);
    final currencyFormat = NumberFormat("#,##0", "en_IN");
    
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Theme.of(context).colorScheme.primary,
            Theme.of(context).colorScheme.primary.withBlue(Theme.of(context).colorScheme.primary.blue + 20),
          ],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      statusIcon,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    loan.status.capitalize ?? 'Unknown',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                      fontSize: 16,
                    ),
                  ),
                  const Spacer(),
                  if (loan.status.toLowerCase() == 'approved' && loan.isOverdue)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.warning_amber_rounded, color: Colors.white, size: 14),
                          SizedBox(width: 4),
                          Text(
                            'OVERDUE',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                'Loan Amount',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.9),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 5),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '₹${currencyFormat.format(loan.amount)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 28,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      loan.loanType.toUpperCase(),
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  height: 2,
                  child: Row(
                    children: [
                      if (loan.totalInstallments > 0)
                        FractionallySizedBox(
                          widthFactor: loan.paidInstallments / loan.totalInstallments,
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            height: 2,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${loan.paidInstallments}/${loan.totalInstallments} EMIs Paid',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 12,
                    ),
                  ),
                  if (loan.paidInstallments > 0)
                    Text(
                      '${(loan.paidInstallments / loan.totalInstallments * 100).toStringAsFixed(1)}% Complete',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 12,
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

  Widget _buildLoanDetailsCard(BuildContext context, LoanModel loan) {
    final dateFormat = DateFormat('dd MMM yyyy');
    final currencyFormat = NumberFormat("#,##0", "en_IN");
    
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.insert_drive_file_outlined,
                    color: Theme.of(context).colorScheme.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Loan Information',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 16),
            
            LayoutBuilder(
              builder: (context, constraints) {
                // For narrower screens, use a vertical layout
                if (constraints.maxWidth < 500) {
                  return Column(
                    children: [
                      _buildInfoTile(
                        context: context,
                        icon: Icons.calendar_today_rounded,
                        label: 'Application Date',
                        value: dateFormat.format(loan.applicationDate),
                      ),
                      const SizedBox(height: 16),
                      _buildInfoTile(
                        context: context,
                        icon: Icons.event_available_rounded,
                        label: 'Start Date',
                        value: dateFormat.format(loan.startDate),
                      ),
                      const SizedBox(height: 16),
                      _buildInfoTile(
                        context: context,
                        icon: Icons.calendar_month_rounded,
                        label: 'Next EMI Due',
                        value: dateFormat.format(loan.dueDate),
                        isHighlighted: loan.isOverdue,
                      ),
                      const SizedBox(height: 16),
                      _buildInfoTile(
                        context: context,
                        icon: Icons.account_balance_wallet_rounded,
                        label: 'Monthly EMI',
                        value: '₹${currencyFormat.format(loan.emiAmount)}',
                      ),
                      const SizedBox(height: 16),
                      _buildInfoTile(
                        context: context,
                        icon: Icons.percent_rounded,
                        label: 'Interest Rate',
                        value: '${loan.interestRate.toStringAsFixed(2)}%',
                      ),
                      const SizedBox(height: 16),
                      _buildInfoTile(
                        context: context,
                        icon: Icons.access_time_rounded,
                        label: 'Loan Term',
                        value: '${loan.tenureMonths} months',
                      ),
                      const SizedBox(height: 16),
                      _buildInfoTile(
                        context: context,
                        icon: Icons.report_rounded,
                        label: 'Loan Purpose',
                        value: loan.purpose.isNotEmpty ? loan.purpose.capitalize! : 'Not specified',
                      ),
                    ],
                  );
                }
                
                // For wider screens, use a grid layout
                return Wrap(
                  spacing: 20,
                  runSpacing: 20,
                  children: [
                    SizedBox(
                      width: (constraints.maxWidth - 20) / 2,
                      child: _buildInfoTile(
                        context: context,
                        icon: Icons.calendar_today_rounded,
                        label: 'Application Date',
                        value: dateFormat.format(loan.applicationDate),
                      ),
                    ),
                    SizedBox(
                      width: (constraints.maxWidth - 20) / 2,
                      child: _buildInfoTile(
                        context: context,
                        icon: Icons.event_available_rounded,
                        label: 'Start Date',
                        value: dateFormat.format(loan.startDate),
                      ),
                    ),
                    SizedBox(
                      width: (constraints.maxWidth - 20) / 2,
                      child: _buildInfoTile(
                        context: context,
                        icon: Icons.calendar_month_rounded,
                        label: 'Next EMI Due',
                        value: dateFormat.format(loan.dueDate),
                        isHighlighted: loan.isOverdue,
                      ),
                    ),
                    SizedBox(
                      width: (constraints.maxWidth - 20) / 2,
                      child: _buildInfoTile(
                        context: context,
                        icon: Icons.account_balance_wallet_rounded,
                        label: 'Monthly EMI',
                        value: '₹${currencyFormat.format(loan.emiAmount)}',
                      ),
                    ),
                    SizedBox(
                      width: (constraints.maxWidth - 20) / 2,
                      child: _buildInfoTile(
                        context: context,
                        icon: Icons.percent_rounded,
                        label: 'Interest Rate',
                        value: '${loan.interestRate.toStringAsFixed(2)}%',
                      ),
                    ),
                    SizedBox(
                      width: (constraints.maxWidth - 20) / 2,
                      child: _buildInfoTile(
                        context: context,
                        icon: Icons.access_time_rounded,
                        label: 'Loan Term',
                        value: '${loan.tenureMonths} months',
                      ),
                    ),
                  ],
                );
              },
            ),
            
            const SizedBox(height: 16),
            _buildInfoTile(
              context: context,
              icon: Icons.report_rounded,
              label: 'Loan Purpose',
              value: loan.purpose.isNotEmpty ? loan.purpose.capitalize! : 'Not specified',
            ),
            
            if (loan.status == 'approved') ...[
              const SizedBox(height: 20),
              const Divider(height: 1),
              const SizedBox(height: 20),
              _buildRepaymentProgress(context, loan),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRepaymentProgress(BuildContext context, LoanModel loan) {
    final currencyFormat = NumberFormat("#,##0", "en_IN");
    final progress = loan.totalInstallments > 0 
        ? loan.paidInstallments / loan.totalInstallments 
        : 0.0;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.tertiary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.payment_rounded,
                color: Theme.of(context).colorScheme.tertiary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Repayment Details',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        
        LayoutBuilder(
          builder: (context, constraints) {
            // For narrower screens, use a vertical layout
            if (constraints.maxWidth < 500) {
              return Column(
                children: [
                  _buildInfoTile(
                    context: context,
                    icon: Icons.check_circle_rounded,
                    label: 'Amount Paid',
                    value: '₹${currencyFormat.format(loan.amountPaid)}',
                    iconColor: Colors.green,
                  ),
                  const SizedBox(height: 16),
                  _buildInfoTile(
                    context: context,
                    icon: Icons.pending_actions_rounded,
                    label: 'Remaining Amount',
                    value: '₹${currencyFormat.format(loan.remainingAmount)}',
                    iconColor: progress >= 1.0 ? Colors.green : Colors.orange,
                  ),
                  const SizedBox(height: 16),
                  if (loan.approvalDate != null)
                    _buildInfoTile(
                      context: context,
                      icon: Icons.date_range_rounded,
                      label: 'Approval Date',
                      value: DateFormat('dd MMM yyyy').format(loan.approvalDate!),
                    ),
                ],
              );
            }
            
            // For wider screens, use a row layout
            return Wrap(
              spacing: 20,
              runSpacing: 20,
              children: [
                SizedBox(
                  width: (constraints.maxWidth - 20) / 2,
                  child: _buildInfoTile(
                    context: context,
                    icon: Icons.check_circle_rounded,
                    label: 'Amount Paid',
                    value: '₹${currencyFormat.format(loan.amountPaid)}',
                    iconColor: Colors.green,
                  ),
                ),
                SizedBox(
                  width: (constraints.maxWidth - 20) / 2,
                  child: _buildInfoTile(
                    context: context,
                    icon: Icons.pending_actions_rounded,
                    label: 'Remaining Amount',
                    value: '₹${currencyFormat.format(loan.remainingAmount)}',
                    iconColor: progress >= 1.0 ? Colors.green : Colors.orange,
                  ),
                ),
                if (loan.approvalDate != null)
                  SizedBox(
                    width: (constraints.maxWidth - 20) / 2,
                    child: _buildInfoTile(
                      context: context,
                      icon: Icons.date_range_rounded,
                      label: 'Approval Date',
                      value: DateFormat('dd MMM yyyy').format(loan.approvalDate!),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildBorrowerDetailsCard(BuildContext context, LoanModel loan, UserModel? user) {
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.person_outline_rounded,
                    color: Colors.blue,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Borrower Details',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 20),
            
            if (user != null) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                    child: Text(
                      user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : 'U',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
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
                          user.fullName.isEmpty ? 'Unknown User' : user.fullName,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          user.email.isEmpty ? 'No email provided' : user.email,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.grey[600],
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _getKycStatusColor(user.kycStatus).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      user.kycStatus.toUpperCase(),
                      style: TextStyle(
                        color: _getKycStatusColor(user.kycStatus),
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              
              LayoutBuilder(
                builder: (context, constraints) {
                  // For narrower screens, use a vertical layout
                  if (constraints.maxWidth < 500) {
                    return Column(
                      children: [
                        _buildInfoTile(
                          context: context,
                          icon: Icons.phone_rounded,
                          label: 'Phone Number',
                          value: user.phoneNumber.isEmpty ? 'Not provided' : user.phoneNumber,
                        ),
                        const SizedBox(height: 16),
                        if (user.address.isNotEmpty) 
                          _buildInfoTile(
                            context: context,
                            icon: Icons.location_on_rounded,
                            label: 'Address',
                            value: '${user.address}, ${user.city}, ${user.state}',
                          ),
                      ],
                    );
                  }
                  
                  // For wider screens, use a row layout
                  return Wrap(
                    spacing: 20,
                    runSpacing: 20,
                    children: [
                      SizedBox(
                        width: (constraints.maxWidth - 20) / 2,
                        child: _buildInfoTile(
                          context: context,
                          icon: Icons.phone_rounded,
                          label: 'Phone Number',
                          value: user.phoneNumber.isEmpty ? 'Not provided' : user.phoneNumber,
                        ),
                      ),
                      if (user.address.isNotEmpty) 
                        SizedBox(
                          width: (constraints.maxWidth - 20) / 2,
                          child: _buildInfoTile(
                            context: context,
                            icon: Icons.location_on_rounded,
                            label: 'Address',
                            value: '${user.address}, ${user.city}, ${user.state}',
                          ),
                        ),
                    ],
                  );
                },
              ),
            ] else ...[
              // If user not found
              Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: Colors.grey[200],
                    child: const Icon(Icons.person, color: Colors.grey),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          loan.userName.isEmpty ? 'Unknown User' : loan.userName,
                          style: Theme.of(context).textTheme.titleMedium,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'User ID: ${loan.userId}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.grey[600],
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () {
                if (user != null) {
                  Get.toNamed('/users', arguments: {'userId': user.id});
                }
              },
              icon: const Icon(Icons.person_search_rounded),
              label: const Text('View User Profile'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionsCard(BuildContext context, LoanModel loan) {
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.edit_note_rounded,
                    color: Colors.amber,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Loan Actions',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 20),
            
            LayoutBuilder(
              builder: (context, constraints) {
                // For narrower screens, stack buttons vertically
                if (constraints.maxWidth < 400) {
                  return Column(
                    children: [
                      FilledButton.icon(
                        onPressed: () => _showConfirmationDialog(
                          context, 
                          'Approve Loan', 
                          'Are you sure you want to approve this loan application?',
                          () async {
                            Get.back(); // Close dialog
                            await controller.approveLoan(loan.id);
                            Get.back(); // Go back to previous screen
                          },
                        ),
                        icon: const Icon(Icons.check_circle_rounded),
                        label: const Text('Approve Loan'),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.green,
                          minimumSize: const Size(double.infinity, 50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => _showConfirmationDialog(
                          context, 
                          'Reject Loan', 
                          'Are you sure you want to reject this loan application?',
                          () async {
                            Get.back(); // Close dialog
                            await controller.rejectLoan(loan.id);
                            Get.back(); // Go back to previous screen
                          },
                        ),
                        icon: const Icon(Icons.cancel_rounded),
                        label: const Text('Reject Loan'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(color: Colors.red),
                          minimumSize: const Size(double.infinity, 50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  );
                }
                
                // For wider screens, put buttons side by side
                return Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _showConfirmationDialog(
                          context, 
                          'Approve Loan', 
                          'Are you sure you want to approve this loan application?',
                          () async {
                            Get.back(); // Close dialog
                            await controller.approveLoan(loan.id);
                            Get.back(); // Go back to previous screen
                          },
                        ),
                        icon: const Icon(Icons.check_circle_rounded),
                        label: const Text('Approve Loan'),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.green,
                          minimumSize: const Size(0, 50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _showConfirmationDialog(
                          context, 
                          'Reject Loan', 
                          'Are you sure you want to reject this loan application?',
                          () async {
                            Get.back(); // Close dialog
                            await controller.rejectLoan(loan.id);
                            Get.back(); // Go back to previous screen
                          },
                        ),
                        icon: const Icon(Icons.cancel_rounded),
                        label: const Text('Reject Loan'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(color: Colors.red),
                          minimumSize: const Size(0, 50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // Helper widgets
  Widget _buildInfoTile({
    required BuildContext context, 
    required IconData icon, 
    required String label, 
    required String value,
    Color? iconColor,
    bool isHighlighted = false,
  }) {
    final color = iconColor ?? Theme.of(context).colorScheme.primary;
    
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            color: color,
            size: 16,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                  color: isHighlighted ? Colors.red : Colors.black87,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 2,
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Helper methods
  IconData _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Icons.check_circle_rounded;
      case 'pending':
        return Icons.pending_rounded;
      case 'rejected':
        return Icons.cancel_rounded;
      case 'closed':
        return Icons.task_alt_rounded;
      default:
        return Icons.help_outline_rounded;
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'rejected':
        return Colors.red;
      case 'closed':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  Color _getKycStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'verified':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  // Dialog helpers
  void _showConfirmationDialog(BuildContext context, String title, String message, Function onConfirm) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Get.back(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => onConfirm(),
              style: FilledButton.styleFrom(
                backgroundColor: title.contains('Approve') ? Colors.green : Colors.red,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );
  }

  void _showPaymentDialog(BuildContext context, LoanModel loan) {
    final currencyFormat = NumberFormat("#,##0.00", "en_IN");
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Record Payment'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Are you sure you want to mark the next EMI payment as paid for this loan?'),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    _buildInfoTile(
                      context: context,
                      icon: Icons.receipt_long_rounded,
                      label: 'Loan ID',
                      value: loan.id.substring(0, math.min(8, loan.id.length)),
                    ),
                    const SizedBox(height: 16),
                    _buildInfoTile(
                      context: context,
                      icon: Icons.payment_rounded,
                      label: 'EMI Amount',
                      value: '₹${currencyFormat.format(loan.emiAmount)}',
                      iconColor: Colors.green,
                    ),
                    const SizedBox(height: 16),
                    _buildInfoTile(
                      context: context,
                      icon: Icons.check_circle_outline_rounded,
                      label: 'Current Installment',
                      value: '${loan.paidInstallments + 1}/${loan.totalInstallments}',
                      iconColor: Colors.blue,
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(),
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              onPressed: () async {
                Get.back(); // Close dialog
                
                // Show loading dialog
                Get.dialog(
                  Dialog(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 24),
                          Text('Processing payment...'),
                        ],
                      ),
                    ),
                  ),
                  barrierDismissible: false,
                );
                
                // Process payment
                final success = await controller.markEmiAsPaid(loan.id);
                
                // Close loading dialog
                Get.back();
                
                if (success) {
                  Get.snackbar(
                    'Payment Recorded',
                    'EMI payment has been successfully recorded',
                    snackPosition: SnackPosition.BOTTOM,
                    backgroundColor: Colors.green[100],
                    colorText: Colors.green[800],
                    margin: const EdgeInsets.all(16),
                    borderRadius: 12,
                  );
                } else {
                  Get.snackbar(
                    'Payment Failed',
                    'Failed to record EMI payment',
                    snackPosition: SnackPosition.BOTTOM,
                    backgroundColor: Colors.red[100],
                    colorText: Colors.red[800],
                    margin: const EdgeInsets.all(16),
                    borderRadius: 12,
                  );
                }
              },
              icon: const Icon(Icons.check_circle_rounded),
              label: const Text('Confirm Payment'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.green,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
} 