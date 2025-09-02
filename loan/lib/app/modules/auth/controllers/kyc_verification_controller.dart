import 'dart:io';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../data/services/auth_service.dart';
import '../../../routes/app_pages.dart';

class KycVerificationController extends GetxController {
  final AuthService _authService = Get.find<AuthService>();
  final ImagePicker _imagePicker = ImagePicker();

  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;
  final RxBool isSuccess = false.obs;
  final RxBool isProcessing = false.obs;

  // Document type
  final RxString documentType = 'aadhaar'.obs;
  final RxString selectedDocumentType = 'passport'.obs;

  // Document files
  final RxBool hasFrontDocument = false.obs;
  final RxBool hasBackDocument = false.obs;
  final RxBool hasSelfie = false.obs;
  
  final RxString frontDocumentName = ''.obs;
  final RxString backDocumentName = ''.obs;
  final RxString selfieFile = ''.obs;
  
  final Rx<File?> frontDocumentImage = Rx<File?>(null);
  final Rx<File?> backDocumentImage = Rx<File?>(null);
  final Rx<File?> selfieImage = Rx<File?>(null);

  // Form validation
  final RxBool isDocumentValid = false.obs;
  final RxBool isSelfieValid = false.obs;
  final RxInt verificationProgress = 0.obs;

  // Computed property for submit button state
  bool get canSubmit {
    return hasFrontDocument.value && 
           (selectedDocumentType.value != 'passport' || hasBackDocument.value) && 
           hasSelfie.value;
  }

  void updateDocumentType(String type) {
    documentType.value = type;
  }

  Future<void> uploadFrontDocument() async {
    try {
      errorMessage.value = '';
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (pickedFile != null) {
        frontDocumentImage.value = File(pickedFile.path);
        frontDocumentName.value = pickedFile.name;
        hasFrontDocument.value = true;
        _updateProgress();
      }
    } catch (e) {
      errorMessage.value = 'Failed to pick document: ${e.toString()}';
    }
  }

  Future<void> uploadBackDocument() async {
    try {
      errorMessage.value = '';
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (pickedFile != null) {
        backDocumentImage.value = File(pickedFile.path);
        backDocumentName.value = pickedFile.name;
        hasBackDocument.value = true;
        _updateProgress();
      }
    } catch (e) {
      errorMessage.value = 'Failed to pick document: ${e.toString()}';
    }
  }

  void clearFrontDocument() {
    frontDocumentName.value = '';
    frontDocumentImage.value = null;
    hasFrontDocument.value = false;
    _updateProgress();
  }

  void clearBackDocument() {
    backDocumentName.value = '';
    backDocumentImage.value = null;
    hasBackDocument.value = false;
    _updateProgress();
  }

  // Legacy methods - keeping for compatibility
  void clearDocument() {
    frontDocumentName.value = '';
    frontDocumentImage.value = null;
    hasFrontDocument.value = false;
    _updateProgress();
  }

  Future<void> pickDocument() async {
    await uploadFrontDocument();
  }

  Future<void> takeSelfie() async {
    try {
      errorMessage.value = '';
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
        preferredCameraDevice: CameraDevice.front,
      );

      if (pickedFile != null) {
        selfieImage.value = File(pickedFile.path);
        selfieFile.value = pickedFile.name;
        hasSelfie.value = true;
        isSelfieValid.value = true;
        _updateProgress();
      }
    } catch (e) {
      errorMessage.value = 'Failed to take selfie: ${e.toString()}';
    }
  }

  void clearSelfie() {
    selfieFile.value = '';
    selfieImage.value = null;
    hasSelfie.value = false;
    isSelfieValid.value = false;
    _updateProgress();
  }

  void _updateProgress() {
    int progress = 0;
    
    if (hasFrontDocument.value) progress += 30;
    if (hasBackDocument.value || selectedDocumentType.value == 'passport') progress += 30;
    if (hasSelfie.value) progress += 40;
    
    verificationProgress.value = progress;
  }

  bool validateForm() {
    if (!hasFrontDocument.value) {
      errorMessage.value = 'Please upload the front side of your ID document';
      return false;
    }

    if (selectedDocumentType.value != 'passport' && !hasBackDocument.value) {
      errorMessage.value = 'Please upload the back side of your ID document';
      return false;
    }

    if (!hasSelfie.value) {
      errorMessage.value = 'Please take a selfie for verification';
      return false;
    }

    return true;
  }

  Future<void> submitDocuments() async {
    if (!validateForm()) return;

    try {
      isProcessing.value = true;
      errorMessage.value = '';

      // Submit KYC
      final success = await _authService.uploadKycDocument(
        documentType: selectedDocumentType.value,
        documentFile: frontDocumentName.value,
        selfieFile: selfieFile.value,
      );

      if (success) {
        isProcessing.value = false;
        isLoading.value = true;
        
        // Save login state
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('isLoggedIn', true);
        
        // Show success message
        Get.snackbar(
          'KYC Submitted Successfully',
          'Your documents have been submitted for verification. You can now use the app while verification is in progress.',
          duration: Duration(seconds: 5),
        );
        
        // Navigate to home immediately
        Get.offAllNamed(Routes.HOME);
      } else {
        errorMessage.value = 'Failed to submit KYC documents. Please try again.';
      }
    } catch (e) {
      errorMessage.value = 'Error submitting documents: ${e.toString()}';
    } finally {
      isProcessing.value = false;
    }
  }

  // Legacy method - keeping for compatibility
  Future<void> submitKyc() async {
    await submitDocuments();
  }
}
