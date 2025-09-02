import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../data/models/loan_model.dart';
import '../controllers/my_loans_controller.dart';
import '../../../routes/app_pages.dart';

class MyLoansView extends GetView<MyLoansController> {
  const MyLoansView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    final currencyFormat = NumberFormat.currency(symbol: '₹', decimalDigits: 0);
    
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text(
          'myLoans'.tr,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'refreshLoans'.tr,
            onPressed: () => controller.refreshLoans(),
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        
        return Column(
          children: [
            // Filter and Info Bar
            _buildFilterBar(context),
            
            // Loans List
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => controller.refreshLoans(),
                child: controller.loans.isEmpty
                    ? _buildEmptyState(context)
                    : _buildLoansList(context, currencyFormat),
              ),
            ),
          ],
        );
      }),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.toNamed(Routes.LOAN_APPLICATION),
        backgroundColor: primaryColor,
        label: Text('newLoan'.tr),
        icon: const Icon(Icons.add),
      ),
    );
  }
  
  Widget _buildFilterBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Column(
        children: [
          // Status filter
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Obx(() => 
                  _buildFilterButton(
                    context: context,
                    label: 'all'.tr,
                    isSelected: controller.statusFilter.value == 'all',
                    onTap: () => controller.setStatusFilter('all'),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Obx(() => 
                  _buildFilterButton(
                    context: context,
                    label: 'pending'.tr,
                    isSelected: controller.statusFilter.value == 'pending',
                    onTap: () => controller.setStatusFilter('pending'),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Obx(() => 
                  _buildFilterButton(
                    context: context,
                    label: 'approved'.tr,
                    isSelected: controller.statusFilter.value == 'approved',
                    onTap: () => controller.setStatusFilter('approved'),
                  ),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          // Search field
          TextField(
            onChanged: (value) => controller.searchQuery.value = value,
            decoration: InputDecoration(
              hintText: 'searchLoans'.tr,
              hintStyle: const TextStyle(color: Colors.white60),
              prefixIcon: const Icon(Icons.search, color: Colors.white70),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: BorderSide.none,
              ),
              filled: true,
              fillColor: Colors.white.withOpacity(0.2),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              suffixIcon: Obx(() => controller.searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, color: Colors.white70),
                    onPressed: () {
                      controller.searchQuery.value = '';
                      FocusScope.of(context).unfocus();
                    },
                  )
                : const SizedBox.shrink(),
              ),
            ),
            style: const TextStyle(color: Colors.white),
          ),
          
          const SizedBox(height: 16),
          
          // Loans count
          Obx(() => Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${controller.filteredLoans.length} ${'loans'.tr}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              GestureDetector(
                onTap: () => _showSortOptions(context),
                child: Row(
                  children: [
                    Text(
                      'sortBy'.tr,
                      style: const TextStyle(
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.sort,
                      color: Colors.white,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ],
          )),
        ],
      ),
    );
  }
  
  Widget _buildFilterButton({
    required BuildContext context,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        decoration: BoxDecoration(
          color: isSelected 
            ? Colors.white 
            : Colors.white.withOpacity(0.2),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: isSelected 
                ? Theme.of(context).colorScheme.primary 
                : Colors.white,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }

  void _showSortOptions(BuildContext context) {
    final options = [
      {'value': 'newest', 'label': 'newest'.tr},
      {'value': 'oldest', 'label': 'oldest'.tr},
      {'value': 'amount_high', 'label': 'amountHighToLow'.tr},
      {'value': 'amount_low', 'label': 'amountLowToHigh'.tr},
    ];
    
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Text(
                      'sortBy'.tr,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Divider(),
              ...options.map((option) => ListTile(
                title: Text(option['label'] as String),
                trailing: Obx(() => controller.sortOption.value == option['value']
                  ? Icon(
                      Icons.check_circle,
                      color: Theme.of(context).colorScheme.primary,
                    )
                  : const SizedBox.shrink(),
                ),
                onTap: () {
                  controller.sortOption.value = option['value'] as String;
                  Navigator.pop(context);
                },
              )),
            ],
          ),
        );
      },
    );
  }
  
  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              FontAwesomeIcons.fileInvoiceDollar,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 24),
            Text(
              'noLoansFound'.tr,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'applyForLoanNow'.tr,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => Get.toNamed(Routes.LOAN_APPLICATION),
              icon: const Icon(Icons.add),
              label: Text('applyNow'.tr),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoansList(BuildContext context, NumberFormat currencyFormat) {
    return Obx(() {
      final loans = controller.filteredLoans;
      
      return ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        itemCount: loans.length,
        itemBuilder: (context, index) {
          return _buildLoanCard(context, loans[index], currencyFormat);
        },
      );
    });
  }

  Widget _buildLoanCard(BuildContext context, LoanModel loan, NumberFormat currencyFormat) {
    // Status details based on loan status
    final statusInfo = _getStatusInfo(loan.status);
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Get.defaultDialog(
              title: '${loan.loanType.capitalize} ${loan.status.tr.capitalize}',
              middleText: 'ID: ${loan.id}\nAmount: ${currencyFormat.format(loan.amount)}\nPurpose: ${loan.purpose}\nApplied on: ${DateFormat('dd MMM yyyy').format(loan.applicationDate)}',
              backgroundColor: Colors.white,
              titleStyle: const TextStyle(fontWeight: FontWeight.bold),
              radius: 10,
            );
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Status indicator at the top
              Container(
                height: 6,
                color: statusInfo['color'] as Color,
              ),
              
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header - Loan type and ID
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: _getLoanTypeColor(loan.loanType).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            _getLoanTypeIcon(loan.loanType),
                            color: _getLoanTypeColor(loan.loanType),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                loan.loanType.capitalize ?? loan.loanType,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                'ID: ${loan.id.substring(0, min(8, loan.id.length))}',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: statusInfo['color']!.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                statusInfo['icon'] as IconData,
                                color: statusInfo['color'] as Color,
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                loan.status.tr.capitalize!,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: statusInfo['color'] as Color,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 20),
                    
                    // Loan amount
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'loanAmount'.tr,
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                currencyFormat.format(loan.amount),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 20,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (loan.status == 'approved') ...[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  'remaining'.tr,
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  currencyFormat.format(loan.remainingAmount),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ] else if (loan.status == 'pending') ...[
                          Chip(
                            label: Text(
                              'applicationDate'.tr,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.white,
                              ),
                            ),
                            backgroundColor: Colors.orange,
                          ),
                        ],
                      ],
                    ),
                    
                    if (loan.status == 'approved') ...[
                      const SizedBox(height: 16),
                      
                      // Progress indicator for approved loans
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'progress'.tr,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                              Text(
                                '${(loan.progressPercentage * 100).toInt()}%',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: loan.progressPercentage,
                              minHeight: 8,
                              backgroundColor: Colors.grey[200],
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${loan.paidInstallments}/${loan.totalInstallments} ' + 'installmentsPaid'.tr,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                              Text(
                                loan.isOverdue
                                  ? 'overdue'.tr
                                  : 'nextDue'.tr + ': ' + loan.formattedDueDate,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: loan.isOverdue ? Colors.red : Colors.grey[600],
                                  fontWeight: loan.isOverdue ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ] else ...[
                      const SizedBox(height: 16),
                      
                      // Application date for pending loans
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'purpose'.tr,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                loan.purpose,
                                style: const TextStyle(
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'appliedOn'.tr,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                DateFormat('dd MMM yyyy').format(loan.applicationDate),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                    
                    const SizedBox(height: 16),
                    
                    // Actions
                    Row(
                      children: [
                        if (loan.status == 'approved') ...[
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => Get.toNamed(
                                Routes.PAYMENT,
                                arguments: {'loanId': loan.id},
                              ),
                              icon: const Icon(Icons.payment, size: 16),
                              label: Text('payEmi'.tr),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                              ),
                            ),
                          ),
                        ] else ...[
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: OutlinedButton.icon(
                                onPressed: null,
                                icon: Icon(statusInfo['icon'] as IconData, size: 16),
                                label: Text(loan.status.tr),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: statusInfo['color'] as Color,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Map<String, dynamic> _getStatusInfo(String status) {
    switch (status) {
      case 'approved':
        return {
          'color': Colors.green,
          'icon': Icons.check_circle,
        };
      case 'rejected':
        return {
          'color': Colors.red,
          'icon': Icons.cancel,
        };
      case 'pending':
        return {
          'color': Colors.orange,
          'icon': Icons.hourglass_empty,
        };
      case 'closed':
        return {
          'color': Colors.blue,
          'icon': Icons.task_alt,
        };
      default:
        return {
          'color': Colors.grey,
          'icon': Icons.help_outline,
        };
    }
  }

  IconData _getLoanTypeIcon(String loanType) {
    switch (loanType) {
      case 'personal':
        return FontAwesomeIcons.person;
      case 'business':
        return FontAwesomeIcons.briefcase;
      case 'education':
        return FontAwesomeIcons.graduationCap;
      case 'home':
        return FontAwesomeIcons.house;
      case 'vehicle':
        return FontAwesomeIcons.car;
      case 'quick_cash':
        return FontAwesomeIcons.bolt;
      default:
        return FontAwesomeIcons.moneyBill;
    }
  }

  Color _getLoanTypeColor(String loanType) {
    switch (loanType) {
      case 'personal':
        return Colors.purple;
      case 'business':
        return Colors.blue;
      case 'education':
        return Colors.teal;
      case 'home':
        return Colors.green;
      case 'vehicle':
        return Colors.indigo;
      case 'quick_cash':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }
  
  int min(int a, int b) => a < b ? a : b;
} 