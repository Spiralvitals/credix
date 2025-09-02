import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/dashboard_controller.dart';
import '../../../routes/app_pages.dart';

class DashboardView extends GetView<DashboardController> {
  const DashboardView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    try {
      return Scaffold(
        backgroundColor: Theme.of(context).colorScheme.background,
        appBar: AppBar(
          title: const Text('Admin Dashboard'),
          actions: [
            IconButton(
              icon: const Icon(Icons.notifications_outlined),
              onPressed: () {
                Get.snackbar(
                  'Notifications',
                  'No new notifications',
                  snackPosition: SnackPosition.TOP,
                  backgroundColor: Colors.white,
                  borderRadius: 8,
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.logout_outlined),
              onPressed: () => controller.logout(),
            ),
          ],
        ),
        body: Obx(() {
          if (controller.isLoading.value) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Loading dashboard data...'),
                ],
              ),
            );
          }
          
          if (controller.isError.value) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    color: Colors.red,
                    size: 64,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Dashboard Error',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      controller.errorMessage.value,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () => controller.refreshData(),
                    child: const Text('Try Again'),
                  ),
                ],
              ),
            );
          }

          return _buildDashboardContent(context);
        }),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, -5),
              ),
            ],
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildNavItem(
                    icon: Icons.dashboard_outlined,
                    label: 'Dashboard',
                    isSelected: true,
                    onTap: () => Get.toNamed(Routes.DASHBOARD),
                  ),
                  _buildNavItem(
                    icon: Icons.people_outline,
                    label: 'Users',
                    isSelected: false,
                    onTap: () => Get.toNamed('${Routes.DASHBOARD}${Routes.USERS}'),
                  ),
                  _buildNavItem(
                    icon: Icons.account_balance_wallet_outlined,
                    label: 'Loans',
                    isSelected: false,
                    onTap: () => Get.toNamed('${Routes.DASHBOARD}${Routes.LOANS}'),
                  ),
                  _buildNavItem(
                    icon: Icons.settings_outlined,
                    label: 'Settings',
                    isSelected: false,
                    onTap: () => Get.toNamed('${Routes.DASHBOARD}${Routes.SETTINGS}'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    } catch (e) {
      // Fallback UI if controller fails to initialize
      return Scaffold(
        appBar: AppBar(
          title: const Text('Admin Dashboard'),
          centerTitle: true,
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () {
                try {
                  controller.logout();
                } catch (e) {
                  // If controller.logout fails, try to navigate directly
                  Get.offAllNamed(Routes.LOGIN);
                }
              },
            ),
          ],
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline,
                color: Colors.red,
                size: 64,
              ),
              const SizedBox(height: 16),
              const Text(
                'Dashboard Error',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  'An error occurred while loading the dashboard: $e',
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  try {
                    controller.refreshData();
                  } catch (e) {
                    Get.snackbar(
                      'Error',
                      'Failed to refresh data: $e',
                      snackPosition: SnackPosition.BOTTOM,
                    );
                  }
                },
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: isSelected
                ? Theme.of(Get.context!).colorScheme.primary
                : Colors.grey,
            size: 24,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              color: isSelected
                  ? Theme.of(Get.context!).colorScheme.primary
                  : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardContent(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async { 
        return controller.refreshData();
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDashboardHeader(context),
            const SizedBox(height: 16),
            _buildStatisticsCards(context),
            const SizedBox(height: 16),
            _buildQuickActions(context),
            const SizedBox(height: 16),
            _buildRecentLoans(context),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardHeader(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.admin_panel_settings,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome back, Admin',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Here\'s a summary of your loan management system',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatisticsCards(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            'Overview',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            // Determine if we need a grid or a list based on screen width
            if (constraints.maxWidth > 600) {
              // For tablets and larger screens, use a grid
              return GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 2.5,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                children: [
                  _buildStatCard(
                    context: context,
                    title: 'Total Loans',
                    value: controller.totalLoans.toString(),
                    icon: Icons.account_balance_wallet_outlined,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  _buildStatCard(
                    context: context,
                    title: 'Total Users',
                    value: controller.totalUsers.toString(),
                    icon: Icons.people_outline,
                    color: Colors.green,
                  ),
                  _buildStatCard(
                    context: context,
                    title: 'Pending Loans',
                    value: controller.pendingLoans.toString(),
                    icon: Icons.pending_actions_outlined,
                    color: Colors.orange,
                  ),
                  _buildStatCard(
                    context: context,
                    title: 'Total Amount',
                    value: '₹${controller.totalLoanAmount.value.toStringAsFixed(0)}',
                    icon: Icons.attach_money,
                    color: Colors.purple,
                  ),
                ],
              );
            } else {
              // For phones, show as a vertical list
              return Column(
                children: [
                  _buildStatCard(
                    context: context,
                    title: 'Total Loans',
                    value: controller.totalLoans.toString(),
                    icon: Icons.account_balance_wallet_outlined,
                    color: Theme.of(context).colorScheme.primary,
                    isSmall: true,
                  ),
                  const SizedBox(height: 8),
                  _buildStatCard(
                    context: context,
                    title: 'Total Users',
                    value: controller.totalUsers.toString(),
                    icon: Icons.people_outline,
                    color: Colors.green,
                    isSmall: true,
                  ),
                  const SizedBox(height: 8),
                  _buildStatCard(
                    context: context,
                    title: 'Pending Loans',
                    value: controller.pendingLoans.toString(),
                    icon: Icons.pending_actions_outlined,
                    color: Colors.orange,
                    isSmall: true,
                  ),
                  const SizedBox(height: 8),
                  _buildStatCard(
                    context: context,
                    title: 'Total Amount',
                    value: '₹${controller.totalLoanAmount.value.toStringAsFixed(0)}',
                    icon: Icons.attach_money,
                    color: Colors.purple,
                    isSmall: true,
                  ),
                ],
              );
            }
          },
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required BuildContext context,
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    bool isSmall = false,
  }) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: isSmall
            ? Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: Theme.of(context).textTheme.bodySmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          value,
                          style: Theme.of(context).textTheme.headlineSmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              )
            : Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: color),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: Theme.of(context).textTheme.bodySmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          value,
                          style: Theme.of(context).textTheme.headlineSmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            'Quick Actions',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildActionItem(
                  context: context,
                  icon: Icons.manage_accounts_outlined,
                  title: 'Manage Users',
                  subtitle: 'View all users and manage their details',
                  color: Theme.of(context).colorScheme.primary,
                  onTap: () => Get.toNamed('${Routes.DASHBOARD}${Routes.USERS}'),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Divider(height: 1),
                ),
                _buildActionItem(
                  context: context,
                  icon: Icons.verified_user_outlined,
                  title: 'KYC Verification',
                  subtitle: 'Verify user identity documents',
                  color: Colors.deepPurple,
                  onTap: () => Get.toNamed('${Routes.DASHBOARD}${Routes.KYC_VERIFICATION}'),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Divider(height: 1),
                ),
                _buildActionItem(
                  context: context,
                  icon: Icons.approval_outlined,
                  title: 'Loan Approvals',
                  subtitle: 'Review and process loan applications',
                  color: Colors.green,
                  onTap: () => Get.toNamed('${Routes.DASHBOARD}${Routes.LOAN_APPROVAL}'),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Divider(height: 1),
                ),
                _buildActionItem(
                  context: context,
                  icon: Icons.sync_outlined,
                  title: 'Force Sync',
                  subtitle: 'Sync data with Firebase',
                  color: Colors.orange,
                  onTap: () async {
                    Get.dialog(
                      const Center(
                        child: Card(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircularProgressIndicator(),
                                SizedBox(height: 16),
                                Text('Syncing data...'),
                              ],
                            ),
                          ),
                        ),
                      ),
                      barrierDismissible: false,
                    );
                    await controller.syncAllUsersFromBothFirebaseInstances();
                    Get.back(); // Close dialog
                    Get.snackbar(
                      'Sync Complete',
                      'Data has been synchronized successfully',
                      snackPosition: SnackPosition.BOTTOM,
                      backgroundColor: Colors.green[100],
                      colorText: Colors.green[800],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionItem({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 16,
              color: Colors.grey,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentLoans(BuildContext context) {
    // Get only a limited number of loans instead of all approved loans
    final approvedLoans = controller.loans
        .where((loan) => loan.status.toLowerCase() == 'approved')
        .take(5) // Only show 5 most recent loans
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8, right: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Approved Loans',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (approvedLoans.length >= 5)
                TextButton(
                  onPressed: () => controller.navigateToLoans(),
                  child: Text('View All'),
                ),
            ],
          ),
        ),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              approvedLoans.isNotEmpty
                  ? ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: approvedLoans.length,
                      separatorBuilder: (context, index) => const Divider(height: 1, indent: 16, endIndent: 16),
                      itemBuilder: (context, index) {
                        final loan = approvedLoans[index];
                        // Check if due date is in the past
                        final isDueDatePassed = loan.dueDate.isBefore(DateTime.now());
                        
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          title: Text(
                            'User: ${loan.userName}',
                            style: Theme.of(context).textTheme.titleMedium,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            'Amount: ₹${loan.amount.toStringAsFixed(0)} • Next EMI: ${loan.formattedDueDate}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: isDueDatePassed ? Colors.red : null,
                              fontWeight: isDueDatePassed ? FontWeight.bold : null,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: _buildLoanStatusIcon(loan.status, isOverdue: isDueDatePassed),
                          onTap: () {
                            // Navigate to loan details
                            Get.toNamed(Routes.LOAN_DETAILS, arguments: {'loanId': loan.id});
                          },
                        );
                      },
                    )
                  : Padding(
                      padding: const EdgeInsets.all(40),
                      child: Column(
                        children: [
                          Icon(
                            Icons.account_balance_wallet_outlined,
                            size: 48,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No approved loans',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLoanStatusIcon(String status, {bool isOverdue = false}) {
    Color color;
    IconData icon;

    switch (status.toLowerCase()) {
      case 'approved':
        if (isOverdue) {
          color = Colors.red;
          icon = Icons.warning_amber_outlined;
        } else {
          color = Colors.green;
          icon = Icons.check_circle_outlined;
        }
        break;
      case 'pending':
        color = Colors.orange;
        icon = Icons.pending_outlined;
        break;
      case 'rejected':
        color = Colors.red;
        icon = Icons.cancel_outlined;
        break;
      case 'closed':
        color = Colors.blue;
        icon = Icons.task_alt_outlined;
        break;
      default:
        color = Colors.grey;
        icon = Icons.help_outline_outlined;
        break;
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }
} 