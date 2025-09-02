import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/location_service.dart';
import '../../../routes/app_pages.dart';

class SplashController extends GetxController {
  // Timer for safety timeout
  Timer? _navigationTimer;
  final AuthService _authService = Get.find<AuthService>();
  final LocationService _locationService = Get.put(LocationService());
  final RxBool onboardingComplete = false.obs;

  @override
  void onInit() {
    super.onInit();
    // Check authentication state and navigate accordingly
    _checkAuthAndNavigate();
  }
  
  Future<void> _checkAuthAndNavigate() async {
    try {
      // Add slight delay for splash screen visibility
      await Future.delayed(const Duration(seconds: 2));
      
      // Check if onboarding is complete
      final prefs = await SharedPreferences.getInstance();
      onboardingComplete.value = prefs.getBool('onboardingComplete') ?? false;
      
      // Check auth state
      if (_authService.isLoggedIn.value == true) {
        debugPrint('User is already logged in, checking location permission');
        
        // Check location permission
        await _checkLocationAndNavigate();
      } else {
        // Try to restore session
        final isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
        
        if (isLoggedIn) {
          // Wait for auth service to restore session
          await Future.delayed(const Duration(seconds: 1));
          
          if (_authService.isLoggedIn.value == true) {
            // Session restored successfully
            await _checkLocationAndNavigate();
            return;
          }
        }
        
        // No valid session, show login screen
        if (!onboardingComplete.value) {
          Get.offAllNamed(Routes.ONBOARDING);
        } else {
          Get.offAllNamed(Routes.LOGIN);
        }
      }
    } catch (e) {
      debugPrint('Error in splash screen: $e');
      // Show login screen on error
      Get.offAllNamed(Routes.LOGIN);
    }
  }
  
  Future<void> _checkLocationAndNavigate() async {
    try {
      // Check and request location permission
      final hasPermission = await _locationService.checkLocationPermission();
      if (!hasPermission) {
        debugPrint('Location permission not granted, showing dialog');
        // Show dialog to user explaining why location is needed
        await Get.dialog(
          AlertDialog(
            title: const Text('Location Required'),
            content: const Text(
              'This app requires location access to function properly. '
              'Location permission is mandatory to use the app.\n\n'
              'Please enable location services and grant permission to continue.'
            ),
            actions: [
              TextButton(
                child: const Text('Open Settings'),
                onPressed: () async {
                  Get.back();
                  final opened = await _locationService.openLocationSettings();
                  if (!opened) {
                    debugPrint('Failed to open location settings');
                    return;
                  }
                  
                  // Wait for user to change settings
                  await Future.delayed(const Duration(seconds: 2));
                  
                  // After returning from settings, check permission again
                  final granted = await _locationService.checkLocationPermission();
                  if (granted) {
                    debugPrint('Location permission granted after settings');
                    await _locationService.startLocationUpdates();
                    _navigateToNextScreen();
                  } else {
                    debugPrint('Location still not granted after settings');
                    // If still not granted, show dialog again
                    _checkLocationAndNavigate();
                  }
                },
              ),
              TextButton(
                child: const Text('Grant Permission'),
                onPressed: () async {
                  Get.back();
                  debugPrint('Requesting location permission');
                  final granted = await _locationService.requestLocationPermission();
                  if (granted) {
                    debugPrint('Location permission granted');
                    await _locationService.startLocationUpdates();
                    _navigateToNextScreen();
                  } else {
                    debugPrint('Location permission denied');
                    // If not granted, show dialog again
                    _checkLocationAndNavigate();
                  }
                },
              ),
            ],
          ),
          barrierDismissible: false,
        );
        return;
      }

      debugPrint('Starting location updates');
      // Start location updates
      await _locationService.startLocationUpdates();
      
      // Proceed with navigation
      _navigateToNextScreen();
    } catch (e) {
      debugPrint('Error in location setup: $e');
      // Don't proceed if location setup fails, try again
      _checkLocationAndNavigate();
    }
  }
  
  void _navigateToNextScreen() {
    if (_authService.isLoggedIn.value == true) {
      Get.offAllNamed(Routes.HOME);
    } else if (onboardingComplete.value) {
      Get.offAllNamed(Routes.LOGIN);
    } else {
      Get.offAllNamed(Routes.ONBOARDING);
    }
  }
  
  @override
  void onClose() {
    // Cancel the timer to prevent memory leaks
    _navigationTimer?.cancel();
    super.onClose();
  }
}
