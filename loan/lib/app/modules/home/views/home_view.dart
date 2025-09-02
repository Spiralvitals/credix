import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../data/models/loan_model.dart';
import '../../../routes/app_pages.dart';
import '../controllers/home_controller.dart';
import '../../../data/services/auth_service.dart';
import '../../../utils/ui_fix.dart';

class HomeView extends GetView<HomeController> {
  const HomeView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    final currencyFormat = NumberFormat.currency(symbol: '₹', decimalDigits: 0, locale: 'en_IN');
    
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value) {
            return const Center(child: CircularProgressIndicator());
          }
          
          return RefreshIndicator(
            onRefresh: () => controller.loadLoans(),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header with user info and notification
                    _buildHeader(),
                    
                    const SizedBox(height: 24),
                    
                    // Account Summary Card
                    _buildSummaryCard(primaryColor, currencyFormat),
                    
                    const SizedBox(height: 24),
                    
                    // Quick Actions
                    _buildQuickActions(primaryColor),
                    
                    const SizedBox(height: 24),
                    
                    // Active Loans Section
                    _buildActiveLoansSection(currencyFormat),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 0,
        selectedItemColor: primaryColor,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        items: [
          BottomNavigationBarItem(
            icon: const Icon(FontAwesomeIcons.house),
            label: 'home'.tr,
          ),
          BottomNavigationBarItem(
            icon: const Icon(FontAwesomeIcons.moneyBill1),
            label: 'loans'.tr,
          ),
          BottomNavigationBarItem(
            icon: const Icon(FontAwesomeIcons.wallet),
            label: 'payments'.tr,
          ),
          BottomNavigationBarItem(
            icon: const Icon(FontAwesomeIcons.user),
            label: 'profile'.tr,
          ),
        ],
        onTap: (index) {
          switch (index) {
            case 0:
              // Already on home
              break;
            case 1:
              Get.toNamed(Routes.MY_LOANS);
              break;
            case 2:
              Get.toNamed(Routes.PAYMENT);
              break;
            case 3:
              // Navigate to our KYC verification page directly
              Get.toNamed(Routes.KYC_VERIFICATION);
              break;
          }
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Get.toNamed(Routes.LOAN_APPLICATION),
        backgroundColor: primaryColor,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'hello'.tr,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
            Obx(() => Text(
              controller.userName.value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            )),
          ],
        ),
        Row(
          children: [
            IconButton(
              icon: const Icon(FontAwesomeIcons.gear),
              onPressed: () {
                Get.toNamed(Routes.SETTINGS);
              },
            ),
            IconButton(
              icon: const Icon(FontAwesomeIcons.solidBell),
              onPressed: () {
                Get.snackbar('notifications'.tr, 'noNotifications'.tr);
              },
            ),
            IconButton(
              icon: const Icon(FontAwesomeIcons.arrowRightFromBracket),
              onPressed: () => controller.signOut(),
            ),
          ],
        ),
      ],
    ).makeFlexSafe();
  }

  Widget _buildSummaryCard(Color primaryColor, NumberFormat currencyFormat) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [primaryColor, primaryColor.withOpacity(0.8)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'totalOutstanding'.tr,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            Obx(() => Text(
              currencyFormat.format(controller.getTotalOutstandingAmount()),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            )),
            const SizedBox(height: 20),
            Obx(() {
              final nextPaymentLoan = controller.getNextPaymentLoan();
              if (nextPaymentLoan != null) {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'nextPayment'.tr,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          '${currencyFormat.format(nextPaymentLoan.emiAmount)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'dueDate'.tr,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          nextPaymentLoan.formattedDueDate,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ).makeFlexSafe();
              } else {
                return Text(
                  'noUpcomingPayments'.tr,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                );
              }
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions(Color primaryColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'quickActions'.tr,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          childAspectRatio: 0.8,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _buildActionButton(
              icon: FontAwesomeIcons.moneyBillTransfer,
              label: 'Apply',
              color: primaryColor,
              onTap: () => Get.toNamed(Routes.LOAN_APPLICATION),
            ),
            _buildActionButton(
              icon: FontAwesomeIcons.creditCard,
              label: 'payEmi'.tr,
              color: Colors.green,
              onTap: () => Get.toNamed(Routes.PAYMENT),
            ),
            _buildActionButton(
              icon: FontAwesomeIcons.fileContract,
              label: 'myLoans'.tr,
              color: Colors.blue,
              onTap: () => Get.toNamed(Routes.MY_LOANS),
            ),
            _buildActionButton(
              icon: FontAwesomeIcons.building,
              label: 'support'.tr,
              color: Colors.orange,
              onTap: () => Get.snackbar('support'.tr, 'contactSupport'.tr),
            ),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required Function() onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: color,
              size: 24,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildActiveLoansSection(NumberFormat currencyFormat) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'activeLoans'.tr,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        Obx(() {
          final activeLoans = controller.loans
              .where((loan) => loan.status == 'approved')
              .toList();
          
          if (activeLoans.isEmpty) {
            return Center(
              child: Column(
                children: [
                  const SizedBox(height: 24),
                  Icon(
                    FontAwesomeIcons.fileInvoiceDollar,
                    size: 48,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'noActiveLoans'.tr,
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () => Get.toNamed(Routes.LOAN_APPLICATION),
                    child: Text('applyForLoan'.tr),
                  ),
                ],
              ),
            );
          }
          
          return ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: activeLoans.length,
            itemBuilder: (context, index) {
              final loan = activeLoans[index];
              return _buildLoanCard(loan, currencyFormat);
            },
          );
        }),
      ],
    );
  }

  Widget _buildLoanCard(LoanModel loan, NumberFormat currencyFormat) {
    return GestureDetector(
      onTap: () {
        // Show a dialog with loan info instead of navigating to loan details
        Get.defaultDialog(
          title: '${loan.loanType.capitalize} ${loan.status.tr.capitalize}',
          middleText: 'ID: ${loan.id}\nAmount: ${currencyFormat.format(loan.amount)}\nEMI: ${currencyFormat.format(loan.emiAmount)}\nDue date: ${loan.formattedDueDate}',
          backgroundColor: Colors.white,
          titleStyle: const TextStyle(fontWeight: FontWeight.bold),
          radius: 10,
        );
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    loan.loanType.capitalize ?? loan.loanType,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      loan.status.tr.capitalize ?? loan.status.tr,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ).makeFlexSafe(),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'principal'.tr,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                      Text(
                        currencyFormat.format(loan.amount),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'remaining'.tr,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                      Text(
                        currencyFormat.format(loan.remainingAmount),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ).makeFlexSafe(),
              const SizedBox(height: 16),
              LinearProgressIndicator(
                value: loan.progressPercentage,
                backgroundColor: Colors.grey[200],
                minHeight: 8,
                borderRadius: BorderRadius.circular(4),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'progress'.tr + ': ${(loan.progressPercentage * 100).toInt()}%',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                  Text(
                    '${loan.paidInstallments}/${loan.totalInstallments} ' + 'emiPaid'.tr,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ).makeFlexSafe(),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'nextPayment'.tr,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                      Text(
                        currencyFormat.format(loan.emiAmount),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'dueDate'.tr,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                      Text(
                        loan.formattedDueDate,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: loan.isOverdue ? Colors.red : null,
                        ),
                      ),
                    ],
                  ),
                ],
              ).makeFlexSafe(),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Get.toNamed(Routes.PAYMENT, arguments: {'loanId': loan.id}),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: Text('payEmi'.tr),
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
}
