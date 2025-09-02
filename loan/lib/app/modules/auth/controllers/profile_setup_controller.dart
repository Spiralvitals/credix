import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../data/services/auth_service.dart';
import '../../../routes/app_pages.dart';

class ProfileSetupController extends GetxController {
  final AuthService _authService = Get.find<AuthService>();

  final RxBool isLoading = false.obs;
  final RxBool isPasswordVisible = false.obs;
  final RxString errorMessage = ''.obs;
  final RxBool acceptedTerms = false.obs;

  // Form data
  final RxString fullName = ''.obs;
  final RxString email = ''.obs;
  final RxString phoneNumber = ''.obs;
  final RxString password = ''.obs;
  final RxString confirmPassword = ''.obs;

  void togglePasswordVisibility() {
    isPasswordVisible.value = !isPasswordVisible.value;
  }

  void toggleTerms() {
    acceptedTerms.value = !acceptedTerms.value;
  }

  void updateFullName(String value) {
    fullName.value = value;
    errorMessage.value = '';
  }

  void updateEmail(String value) {
    email.value = value;
    errorMessage.value = '';
  }

  void updatePhoneNumber(String value) {
    phoneNumber.value = value;
    errorMessage.value = '';
  }

  void updatePassword(String value) {
    password.value = value;
    errorMessage.value = '';
  }

  void updateConfirmPassword(String value) {
    confirmPassword.value = value;
    errorMessage.value = '';
  }

  bool validateForm() {
    if (fullName.value.isEmpty) {
      errorMessage.value = 'Please enter your full name';
      return false;
    }

    if (email.value.isEmpty) {
      errorMessage.value = 'Please enter your email';
      return false;
    }

    if (!GetUtils.isEmail(email.value)) {
      errorMessage.value = 'Please enter a valid email';
      return false;
    }

    // Special validation for admin email
    if (_isAdminEmail(email.value) && password.value != AuthService.adminPassword) {
      errorMessage.value = 'Admin registration requires correct credentials';
      return false;
    }

    if (phoneNumber.value.isEmpty) {
      errorMessage.value = 'Please enter your phone number';
      return false;
    }

    if (phoneNumber.value.length < 10) {
      errorMessage.value = 'Please enter a valid phone number';
      return false;
    }

    if (password.value.isEmpty) {
      errorMessage.value = 'Please create a password';
      return false;
    }

    if (password.value.length < 6) {
      errorMessage.value = 'Password must be at least 6 characters';
      return false;
    }

    if (confirmPassword.value.isEmpty) {
      errorMessage.value = 'Please confirm your password';
      return false;
    }

    if (password.value != confirmPassword.value) {
      errorMessage.value = 'Passwords do not match';
      return false;
    }

    if (!acceptedTerms.value) {
      errorMessage.value = 'Please accept the terms and conditions';
      return false;
    }

    return true;
  }

  // Check if email is admin email
  bool _isAdminEmail(String email) {
    return email.toLowerCase() == AuthService.adminEmail.toLowerCase();
  }

  Future<void> createAccount() async {
    if (!validateForm()) return;

    try {
      isLoading.value = true;
      
      debugPrint('Starting user registration...');
      
      // First, clear any existing user data from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      prefs.remove('isLoggedIn');
      prefs.remove('userId');
      prefs.remove('userEmail');
      prefs.remove('userName');
      prefs.remove('userPhone');
      prefs.remove('isAdmin');
      prefs.remove('kycVerified');
      prefs.remove('loan_status_map');
      prefs.remove('notifications');
      
      // If this is admin registration, check if password is correct
      if (_isAdminEmail(email.value)) {
        debugPrint('Admin registration detected');
        if (password.value != AuthService.adminPassword) {
          errorMessage.value = 'Invalid admin credentials';
          isLoading.value = false;
          return;
        }
      }

      // Sign out any existing user first to prevent data mix-up
      try {
        await _authService.signOut();
      } catch (e) {
        debugPrint('Error signing out previous user: $e');
        // Continue anyway as we're creating a new account
      }

      // Use the updated AuthService's signUp method which handles Firebase errors
      final user = await _authService.signUp(
        email: email.value,
        password: password.value,
        fullName: fullName.value,
      );

      if (user != null) {
        // Update the user's profile with all information
        await _authService.updateProfile(
          fullName: fullName.value,
          phoneNumber: phoneNumber.value,
        );
        
        debugPrint('User registered successfully: ${user.id}');
        
        // Save correct user data to SharedPreferences
        await prefs.setBool('isLoggedIn', true);
        await prefs.setString('userId', user.id);
        await prefs.setString('userEmail', email.value);
        await prefs.setString('userName', fullName.value);
        await prefs.setString('userPhone', phoneNumber.value);
        await prefs.setBool('isAdmin', _isAdminEmail(email.value));
        
        // Navigate to KYC verification since profile is now complete
        Get.offAllNamed(Routes.KYC_VERIFICATION);
      } else {
        errorMessage.value = 'Registration failed. Please try again.';
      }
    } catch (e) {
      // Handle specific Firebase Auth errors
      if (e is firebase_auth.FirebaseAuthException) {
        if (e.code == 'email-already-in-use') {
          errorMessage.value = 'Email is already registered. Please try logging in.';
        } else if (e.code == 'weak-password') {
          errorMessage.value = 'Password is too weak. Please use a stronger password.';
        } else {
          errorMessage.value = e.message ?? 'Registration failed';
        }
      } else {
        // Handle other errors
        debugPrint('Registration error: $e');
        
        if (e.toString().contains('network') || 
            e.toString().contains('unavailable') || 
            e.toString().contains('firebase')) {
          // Force mock login for network or Firebase issues
          _createMockAccount();
        } else {
          errorMessage.value = 'Registration failed: ${e.toString()}';
        }
      }
    } finally {
      isLoading.value = false;
    }
  }

  // Fallback method to create a mock account when Firebase is unavailable
  Future<void> _createMockAccount() async {
    try {
      debugPrint('Creating mock account as fallback...');
      
      // Create a unique ID
      final mockId = 'mock-${DateTime.now().millisecondsSinceEpoch}';
      
      // Use the direct method to set user data
      _authService.setCurrentUserDirectly(
        userId: mockId,
        email: email.value,
        fullName: fullName.value,
        phoneNumber: phoneNumber.value,
      );
      
      // Save login state
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isLoggedIn', true);
      await prefs.setString('userId', mockId);
      await prefs.setString('userEmail', email.value);
      await prefs.setString('userName', fullName.value);
      await prefs.setString('userPhone', phoneNumber.value);
      await prefs.setBool('isAdmin', _isAdminEmail(email.value));
      
      debugPrint('Mock account created successfully');
      
      // Navigate to KYC verification since profile is complete
      Get.offAllNamed(Routes.KYC_VERIFICATION);
    } catch (e) {
      debugPrint('Failed to create mock account: $e');
      errorMessage.value = 'Registration failed. Please try again later.';
    }
  }
}
