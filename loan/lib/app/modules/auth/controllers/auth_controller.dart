import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';

import '../../../data/services/auth_service.dart';
import '../../../routes/app_pages.dart';
import '../../../data/services/location_service.dart';

class AuthController extends GetxController {
  final AuthService _authService = Get.find<AuthService>();
  final RxBool isLoading = false.obs;
  final RxBool isPasswordVisible = false.obs;
  final RxString errorMessage = ''.obs;

  // Login form data
  final RxString email = ''.obs;
  final RxString password = ''.obs;

  // Mobile verification
  final RxString phoneNumber = ''.obs;
  final RxString otpCode = ''.obs;
  final RxBool isOtpSent = false.obs;
  final RxBool otpRequired = false.obs;

  late LocationService _locationService;
  
  @override
  void onInit() {
    super.onInit();
    _locationService = Get.put(LocationService());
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

  void updatePhoneNumber(String value) {
    phoneNumber.value = value;
    errorMessage.value = '';
  }

  void updateOtpCode(String value) {
    otpCode.value = value;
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

  bool validatePhoneNumber() {
    if (phoneNumber.value.isEmpty) {
      errorMessage.value = 'Please enter your phone number';
      return false;
    }

    if (!phoneNumber.value.startsWith('+')) {
      errorMessage.value = 'Phone number must include country code (e.g., +91)';
      return false;
    }

    return true;
  }

  bool validateOtp() {
    if (otpCode.value.isEmpty) {
      errorMessage.value = 'Please enter the OTP code';
      return false;
    }

    if (otpCode.value.length < 6) {
      errorMessage.value = 'Please enter a valid OTP code';
      return false;
    }

    return true;
  }

  Future<void> login() async {
    try {
      isLoading.value = true;
      
      // Validate input
      if (email.value.isEmpty || password.value.isEmpty) {
        errorMessage.value = 'Please enter email and password';
        return;
      }
      
      // Try to sign in
      final user = await _authService.signIn(
        email: email.value,
        password: password.value,
      );
      
      if (user != null) {
        // Clear form
        email.value = '';
        password.value = '';
        errorMessage.value = '';
        
        // Navigate to home
        Get.offAllNamed(Routes.HOME);
      } else {
        errorMessage.value = 'Invalid email or password';
      }
    } catch (e) {
      print('Login error: $e');
      errorMessage.value = 'Login failed: ${e.toString()}';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _proceedWithLogin() async {
    // Check if user is already logged in
    if (_authService.isLoggedIn.value != true) {
      return;
    }

    // Ensure we have a valid user
    final currentUser = _authService.currentUser?.value;
    if (currentUser == null) {
      print('Error: No current user available');
      return;
    }

    // Start location updates before navigation
    try {
      // Check and request location permission
      final hasPermission = await _locationService.checkLocationPermission();
      if (!hasPermission) {
        print('Location permission not granted, showing dialog');
        Get.defaultDialog(
          title: 'Location Required',
          middleText: 'This app requires location access to function properly. Please enable location services.',
          textConfirm: 'Open Settings',
          textCancel: 'Continue Anyway',
          confirmTextColor: Colors.white,
          onConfirm: () async {
            Get.back();
            await _locationService.openLocationSettings();
            // After returning from settings, try to start location updates
            final granted = await _locationService.checkLocationPermission();
            if (granted) {
              await _locationService.startLocationUpdates();
            }
            // Navigate to home screen
            Get.offAllNamed(Routes.HOME);
          },
          onCancel: () {
            // Navigate to home screen even without location
            Get.offAllNamed(Routes.HOME);
          },
          barrierDismissible: false
        );
        return;
      }
      
      // Start continuous location updates
      await _locationService.startLocationUpdates();
      print('Location updates started successfully');
    } catch (e) {
      print('Error starting location updates: $e');
      // Show error to user but continue with navigation
      Get.snackbar(
        'Warning',
        'Location services are required for this app. Please enable them in settings.',
        snackPosition: SnackPosition.BOTTOM,
        duration: Duration(seconds: 5),
        backgroundColor: Colors.orange,
        colorText: Colors.white,
      );
    }

    // Navigate to home screen
    print('Navigating to home');
    Get.offAllNamed(Routes.HOME);
  }

  Future<void> signInWithGoogle() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final user = await _authService.signInWithGoogle();

      if (user != null) {
        if (user.isAdmin) {
          // If user is admin, show a message about using the admin app
          Get.snackbar(
            'Admin User Detected',
            'Please use the LoanBee Admin app for administrative functions.',
            duration: const Duration(seconds: 5),
          );
        }
        
        // Save login state
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('isLoggedIn', true);

        // Navigate directly to home regardless of profile/KYC status
        Get.offAllNamed(Routes.HOME);
      } else {
        errorMessage.value = 'Google sign-in failed';
      }
    } catch (e) {
      errorMessage.value = 'Google sign-in failed: ${e.toString()}';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> sendOtp() async {
    if (!validatePhoneNumber()) return;

    try {
      isLoading.value = true;
      errorMessage.value = '';

      final success = await _authService.sendOtp(phoneNumber.value);

      if (success) {
        isOtpSent.value = true;
        Get.snackbar(
          'OTP Sent',
          'OTP has been sent to your mobile number',
          snackPosition: SnackPosition.BOTTOM,
        );
      } else {
        errorMessage.value = 'Failed to send OTP';
      }
    } catch (e) {
      errorMessage.value = 'Failed to send OTP: ${e.toString()}';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> verifyOtp() async {
    if (!validateOtp()) return;

    try {
      isLoading.value = true;
      errorMessage.value = '';

      final success = await _authService.verifyOtp(otpCode.value);

      if (success) {
        // Save login state
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('isLoggedIn', true);

        // Navigate to home
        Get.offAllNamed(Routes.HOME);
      } else {
        errorMessage.value = 'Invalid OTP code';
      }
    } catch (e) {
      errorMessage.value = 'OTP verification failed: ${e.toString()}';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> navigateToRegister() async {
    Get.toNamed(Routes.PROFILE_SETUP);
  }

  Future<void> forgotPassword() async {
    if (email.value.isEmpty || !GetUtils.isEmail(email.value)) {
      errorMessage.value = 'Please enter a valid email';
      return;
    }

    try {
      isLoading.value = true;
      // Attempt to send password reset email
      await _authService.sendPasswordResetEmail(email.value);
      Get.snackbar(
        'Password Reset',
        'Password reset link has been sent to ${email.value}',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      errorMessage.value = 'Failed to send reset link: ${e.toString()}';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> signOut() async {
    try {
      isLoading.value = true;
      await _authService.signOut();
      Get.offAllNamed(Routes.LOGIN);
    } catch (e) {
      errorMessage.value = 'Error signing out. Please try again.';
    } finally {
      isLoading.value = false;
    }
  }

  bool _validateInput() {
    if (!validateForm()) return false;
    
    if (phoneNumber.value.isNotEmpty && !validatePhoneNumber()) return false;
    
    if (isOtpSent.value && !validateOtp()) return false;
    
    return true;
  }
}

