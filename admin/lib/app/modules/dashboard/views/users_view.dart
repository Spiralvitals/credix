import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:get/get.dart';
import 'dart:math';
import '../controllers/dashboard_controller.dart';
import '../../../data/models/user_model.dart';
import '../../../data/models/loan_model.dart';
import '../../../data/services/user_service.dart';
import 'user_location_view.dart';
import 'user_profile_view.dart';

class UsersView extends GetView<DashboardController> {
  UsersView({Key? key}) : super(key: key);

  // Search field controller
  final TextEditingController _searchController = TextEditingController();
  
  // State variables for filters
  final RxString _selectedKycStatus = 'all'.obs;
  final RxString _selectedSortOption = 'newest'.obs;
  final RxBool _showUsersWithLoans = false.obs;
  final RxBool _isRefreshing = false.obs;
  final RxList<UserModel> _filteredUsers = <UserModel>[].obs;
  final RxBool _showFilters = false.obs;

  // Add pagination variables
  final RxInt _currentPage = 0.obs;
  final int _usersPerPage = 10;
  final ScrollController _scrollController = ScrollController();

  // Get the user service for direct access to user functions
  final UserService _userService = Get.find<UserService>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('User Management'),
        centerTitle: false,
        elevation: 0,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      ),
      body: SafeArea(
        child: Container(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: Column(
            children: [
              _buildCompactHeader(context),
              Obx(() => AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: _showFilters.value ? 80 : 0,
                child: SingleChildScrollView(
                  child: _buildFilters(context),
                ),
              )),
              Expanded(
                child: _buildContent(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompactHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 40,
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Theme.of(context).dividerColor.withOpacity(0.5),
                ),
              ),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search users...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                ),
                onChanged: (value) => _applyFilters(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: Obx(() => Icon(
              _showFilters.value ? Icons.filter_list : Icons.filter_list_outlined,
              color: _showFilters.value ? Theme.of(context).primaryColor : null,
            )),
            onPressed: () => _showFilters.toggle(),
            tooltip: 'Toggle filters',
          ),
          const SizedBox(width: 4),
          Obx(() => IconButton(
            onPressed: _isRefreshing.value ? null : () => _refreshUsers(context),
            icon: _isRefreshing.value
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
            tooltip: 'Refresh user list',
          )),
        ],
      ),
    );
  }

  Widget _buildFilters(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Theme.of(context).dividerColor.withOpacity(0.5),
                ),
              ),
              child: Obx(() => DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedKycStatus.value,
                  isExpanded: true,
                  icon: const Icon(Icons.verified_user_outlined, size: 18),
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('All KYC Status')),
                    DropdownMenuItem(value: 'verified', child: Text('Verified')),
                    DropdownMenuItem(value: 'pending', child: Text('Pending')),
                    DropdownMenuItem(value: 'rejected', child: Text('Rejected')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      _selectedKycStatus.value = value;
                      _applyFilters();
                    }
                  },
                ),
              )),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Theme.of(context).dividerColor.withOpacity(0.5),
                ),
              ),
              child: Obx(() => DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedSortOption.value,
                  isExpanded: true,
                  icon: const Icon(Icons.sort, size: 18),
                  items: const [
                    DropdownMenuItem(value: 'newest', child: Text('Newest First')),
                    DropdownMenuItem(value: 'oldest', child: Text('Oldest First')),
                    DropdownMenuItem(value: 'name', child: Text('Name')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      _selectedSortOption.value = value;
                      _applyFilters();
                    }
                  },
                ),
              )),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Theme.of(context).dividerColor.withOpacity(0.5),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('With Loans', style: TextStyle(fontSize: 14)),
                const SizedBox(width: 8),
                Obx(() => Switch(
                  value: _showUsersWithLoans.value,
                  onChanged: (value) {
                    _showUsersWithLoans.value = value;
                    _applyFilters();
                  },
                )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    return Obx(() {
      if (controller.isLoading.value) {
        return const Center(child: CircularProgressIndicator());
      }

      if (controller.isError.value) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                controller.errorMessage.value,
                style: const TextStyle(color: Colors.red),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => _refreshUsers(context),
                child: const Text('Try Again'),
              ),
            ],
          ),
        );
      }

      final users = _filteredUsers.isEmpty ? controller.users : _filteredUsers;
      
      if (users.isEmpty) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.person_off_outlined, 
                size: 64, 
                color: Colors.grey[400],
              ),
              const SizedBox(height: 16),
              Text(
                'No users found',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 18,
                ),
              ),
              if (_searchController.text.isNotEmpty ||
                  _selectedKycStatus.value != 'all' ||
                  _showUsersWithLoans.value) ...[
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () {
                    _searchController.clear();
                    _selectedKycStatus.value = 'all';
                    _showUsersWithLoans.value = false;
                    _applyFilters();
                  },
                  child: const Text('Clear Filters'),
                ),
              ],
            ],
          ),
        );
      }

      return RefreshIndicator(
        onRefresh: () => _refreshUsers(context),
        child: ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.all(16),
          itemCount: users.length,
          itemBuilder: (context, index) {
            final user = users[index];
            return _buildUserCard(context, user);
          },
        ),
      );
    });
  }

  Widget _buildUserCard(BuildContext context, UserModel user) {
    return Card(
      child: InkWell(
        onTap: () => _viewUserHistory(context, user),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.fullName.isNotEmpty ? user.fullName : 'No Name',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          user.email.isNotEmpty ? user.email : 'No Email',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  _buildKycStatusChip(user.kycStatus),
                ],
              ),
              const SizedBox(height: 16),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    _buildActionButton(
                      context,
                      icon: Icons.location_on,
                      label: 'Location',
                      onPressed: () => _viewUserLocation(context, user),
                    ),
                    const SizedBox(width: 8),
                    _buildActionButton(
                      context,
                      icon: Icons.history,
                      label: 'View Details',
                      onPressed: () => _viewUserHistory(context, user),
                    ),
                    if (user.kycStatus.toLowerCase() == 'pending') ...[
                      const SizedBox(width: 8),
                      _buildActionButton(
                        context,
                        icon: Icons.verified_user,
                        label: 'Verify KYC',
                        onPressed: () => _verifyKyc(context, user),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      height: 36,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          textStyle: const TextStyle(fontSize: 13),
        ),
      ),
    );
  }

  Widget _buildKycStatusChip(String status) {
    Color color;
    IconData icon;
    String displayStatus = status.isNotEmpty ? status : 'pending';
    
    switch (displayStatus.toLowerCase()) {
      case 'verified':
        color = Colors.green;
        icon = Icons.verified_user;
        break;
      case 'rejected':
        color = Colors.red;
        icon = Icons.cancel;
        break;
      case 'pending':
      default:
        color = Colors.orange;
        icon = Icons.pending;
    }
    
    return Chip(
      label: Text(
        displayStatus.capitalizeFirst ?? displayStatus,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
      avatar: Icon(icon, size: 16, color: color),
      backgroundColor: color.withOpacity(0.1),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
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

  Future<void> _refreshUsers(BuildContext context) async {
    try {
      _isRefreshing.value = true;
      await controller.loadData();
      _applyFilters();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error refreshing users: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      _isRefreshing.value = false;
    }
  }

  void _applyFilters() {
    final searchQuery = _searchController.text.toLowerCase();
    var filteredList = controller.users.toList();

    // Apply search filter
    if (searchQuery.isNotEmpty) {
      filteredList = filteredList.where((user) {
        return user.fullName.toLowerCase().contains(searchQuery) ||
               user.email.toLowerCase().contains(searchQuery) ||
               user.phoneNumber.toLowerCase().contains(searchQuery);
      }).toList();
    }

    // Apply KYC status filter
    if (_selectedKycStatus.value != 'all') {
      filteredList = filteredList.where((user) => 
        user.kycStatus == _selectedKycStatus.value
      ).toList();
    }

    // Apply loans filter
    if (_showUsersWithLoans.value) {
      filteredList = filteredList.where((user) =>
        controller.loans.any((loan) => loan.userId == user.id)
      ).toList();
    }

    // Apply sorting
    switch (_selectedSortOption.value) {
      case 'newest':
        filteredList.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case 'oldest':
        filteredList.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        break;
      case 'name':
        filteredList.sort((a, b) => a.fullName.compareTo(b.fullName));
        break;
    }

    _filteredUsers.value = filteredList;
  }

  void _showUserDetailsDialog(BuildContext context, UserModel user) {
    final hasLoans = controller.loans.any((loan) => loan.userId == user.id);
    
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
                      user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : '?',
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
                          user.fullName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          user.email,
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
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 24),
              _buildDetailRow(
                icon: Icons.phone,
                label: 'Phone Number',
                value: user.phoneNumber.isNotEmpty ? user.phoneNumber : 'Not provided',
              ),
              const SizedBox(height: 16),
              _buildDetailRow(
                icon: Icons.verified_user,
                label: 'KYC Status',
                value: user.kycStatus.toUpperCase(),
                valueColor: _getKycStatusColor(user.kycStatus),
              ),
              const SizedBox(height: 16),
              _buildDetailRow(
                icon: Icons.access_time,
                label: 'Member Since',
                value: _getTimeAgo(user.createdAt),
              ),
              if (hasLoans) ...[
                const SizedBox(height: 16),
                _buildDetailRow(
                  icon: Icons.account_balance_wallet,
                  label: 'Loans',
                  value: 'Has active loans',
                ),
              ],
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
                  if (user.kycStatus == 'pending') ...[
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _verifyKyc(context, user);
                      },
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Verify KYC'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _rejectKyc(user.id);
                      },
                      icon: const Icon(Icons.cancel_outlined),
                      label: const Text('Reject KYC'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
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
    Color? valueColor,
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
              style: TextStyle(
                color: valueColor ?? Colors.black87,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Color _getKycStatusColor(String status) {
    switch (status) {
      case 'verified':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'pending':
      default:
        return Colors.orange;
    }
  }

  void _verifyKyc(BuildContext context, UserModel user) {
    // TODO: Implement KYC verification
    Get.snackbar(
      'Coming Soon',
      'KYC verification functionality will be available soon',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  void _rejectKyc(String userId) {
    showDialog(
      context: Get.context!,
      builder: (context) => AlertDialog(
        title: const Text('Reject KYC'),
        content: const Text('Are you sure you want to reject this user\'s KYC?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              controller.rejectKyc(userId);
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

  void _viewUserLocation(BuildContext context, UserModel user) {
    Get.to(() => UserLocationView(user: user));
  }

  void _viewUserHistory(BuildContext context, UserModel user) {
    // Get user's loans
    final userLoans = controller.loans.where((loan) => loan.userId == user.id).toList();
    
    // Navigate to user profile view
    Get.to(() => UserProfileView(
      user: user,
      userLoans: userLoans,
    ));
  }
} 