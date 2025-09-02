import 'package:get/get.dart';
import 'package:flutter/material.dart';
import '../../../data/services/auth_service.dart';
import '../../../routes/app_pages.dart';
import '../../../utils/admin_account_helper.dart';
import 'dart:async';

class AuthController extends GetxController {
  final AuthService _authService = Get.find<AuthService>();
  final RxBool isLoading = false.obs;
  final RxBool isPasswordVisible = false.obs;
  final RxString errorMessage = ''.obs;

  // Login form data
  final RxString email = ''.obs;
  final RxString password = ''.obs;

  @override
  void onInit() {
    super.onInit();
  }

  void togglePasswordVisibility() {
    isPasswordVisible.value = !isPasswordVisible.value;
  }

  void updateEmail(String value) {
    email.value = value;
    errorMessage.value = '';
  }

  void updatePassword(String value) {
    password.value = value;
    errorMessage.value = '';
  }

  bool validateForm() {
    if (email.value.isEmpty) {
      errorMessage.value = 'Please enter your email';
      return false;
    }

    if (!GetUtils.isEmail(email.value)) {
      errorMessage.value = 'Please enter a valid email';
      return false;
    }

    if (password.value.isEmpty) {
      errorMessage.value = 'Please enter your password';
      return false;
    }

    return true;
  }

  Future<void> login() async {
    if (!validateForm()) return;

    try {
      isLoading.value = true;
      errorMessage.value = '';
      
      debugPrint('Attempting login with email: ${email.value}');

      // Check if using default admin credentials and ensure account exists
      if (AdminAccountHelper.isDefaultAdminCredentials(email.value, password.value)) {
        debugPrint('Using default admin credentials');
        await AdminAccountHelper.ensureAdminAccountExists();
      }

      final user = await _authService.signIn(
        email: email.value,
        password: password.value,
      );

      if (user != null) {
        debugPrint('Login successful, navigating to dashboard');
        // Use Future.delayed to ensure navigator is not locked when we try to navigate
        // This helps prevent "navigator is locked" errors by giving time for the current animation to complete
        Future.delayed(const Duration(milliseconds: 300), () {
          // Using Get.off instead of offAllNamed to prevent multiple navigation requests
          Get.offNamed(Routes.DASHBOARD);
        });
      } else {
        debugPrint('Login failed: user is null');
        errorMessage.value = 'Invalid email or password';
      }
    } catch (e) {
      debugPrint('Login error: $e');
      
      if (e.toString().contains('Access denied: Admin privileges required')) {
        errorMessage.value = 'Access denied: Admin privileges required';
      } else if (e.toString().contains('user-not-found')) {
        errorMessage.value = 'User not found. Please check your email.';
      } else if (e.toString().contains('wrong-password')) {
        errorMessage.value = 'Incorrect password. Please try again.';
      } else if (e.toString().contains('network-request-failed')) {
        errorMessage.value = 'Network error. Please check your internet connection.';
      } else if (e.toString().contains('too-many-requests')) {
        errorMessage.value = 'Too many login attempts. Please try again later.';
      } else {
        errorMessage.value = 'Login failed: ${e.toString()}';
      }
    } finally {
      isLoading.value = false;
    }
  }
  
  /// Debug login with default admin credentials
  Future<void> debugLogin() async {
    email.value = AdminAccountHelper.defaultAdminEmail;
    password.value = AdminAccountHelper.defaultAdminPassword;
    await login();
  }
} 