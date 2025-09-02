import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter/services.dart';
import '../controllers/kyc_verification_controller.dart';

class KycVerificationView extends GetView<KycVerificationController> {
  const KycVerificationView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Set system UI overlay style for a more immersive experience
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    );
    
    // Changed from primary color to blue-based theme
    final primaryColor = Color(0xFF2D5FC8);
    
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Top curved background - changed from orange to blue gradient
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 240,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF2D5FC8), Color(0xFF6B9EFF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(40),
                  bottomRight: Radius.circular(40),
                ),
              ),
            ),
          ),
          
          // Content
          SafeArea(
            child: Column(
              children: [
                // App bar with back button and title
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Row(
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: Colors.white,
                        ),
                        onPressed: () => Get.back(),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            'Identity Verification',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      // Add a spacer to balance the back button
                      SizedBox(width: 48),
                    ],
                  ),
                ),
                
                Expanded(
                  child: Obx(() {
                    // Show loading state
                    if (controller.isLoading.value) {
                      return _buildLoadingState(primaryColor);
                    }
                    
                    // Show success state
                    if (controller.isSuccess.value) {
                      return _buildSuccessState();
                    }
                    
                    // Normal form view
                    return _buildFormView(primaryColor);
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildLoadingState(Color primaryColor) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Animated verification icon
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: 1.0),
            duration: Duration(milliseconds: 1500),
            builder: (context, value, child) {
              return Transform.scale(
                scale: 0.8 + 0.2 * value,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: primaryColor.withOpacity(0.2),
                        blurRadius: 20,
                        spreadRadius: 5,
                        offset: Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: primaryColor,
                      strokeWidth: 3,
                    ),
                  ),
                ),
              );
            },
          ),
          SizedBox(height: 40),
          Text(
            'Verifying your documents...',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40.0),
            child: Text(
              'Please wait while we process your information. This might take a minute.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Color(0xFF757575),
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildSuccessState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Success animation
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: 1.0),
            duration: Duration(milliseconds: 800),
            curve: Curves.elasticOut,
            builder: (context, value, child) {
              return Transform.scale(
                scale: value,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check,
                    color: Colors.white,
                    size: 80,
                  ),
                ),
              );
            },
          ),
          SizedBox(height: 40),
          Text(
            'Verification Successful!',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40.0),
            child: Text(
              'Your identity has been verified. Redirecting to dashboard...',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Color(0xFF757575),
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildFormView(Color primaryColor) {
    return SingleChildScrollView(
      physics: BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min, // Added to fix overflow
          children: [
            // Progress indicator
            Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min, // Added to fix overflow
                  children: [
                    Container(
                      height: 140,
                      width: 140,
                      alignment: Alignment.center,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Outer glow - changed color to blue
                          Container(
                            width: 140,
                            height: 140,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  primaryColor.withOpacity(0.7),
                                  primaryColor.withOpacity(0.0),
                                ],
                                stops: [0.5, 1.0],
                              ),
                            ),
                          ),
                          // Progress indicator
                          Obx(() => CircularPercentIndicator(
                            radius: 60.0,
                            lineWidth: 12.0,
                            animation: true,
                            percent: controller.verificationProgress.value / 100,
                            center: Container(
                              width: 90,
                              height: 90,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 10,
                                    offset: Offset(0, 5),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Text(
                                  "${controller.verificationProgress.value}%",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 24.0,
                                    color: primaryColor,
                                  ),
                                ),
                              ),
                            ),
                            circularStrokeCap: CircularStrokeCap.round,
                            progressColor: primaryColor,
                            backgroundColor: Colors.grey[200]!,
                          )),
                        ],
                      ),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'KYC Verification Progress',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        color: primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            SizedBox(height: 24), // Reduced spacing to help with overflow
            
            // Main container with form
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 20,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min, // Added to fix overflow
                  children: [
                    // Header section
                    Text(
                      'Verify Your Identity',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF333333),
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'To comply with regulations and ensure your security, we need to verify your identity.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF757575),
                      ),
                    ),
                    SizedBox(height: 24),
                    
                    // Error message
                    _buildErrorMessage(),
                    
                    // Document type selector
                    _buildDocumentTypeSection(primaryColor),
                    SizedBox(height: 20), // Reduced spacing
                    
                    // Document upload section
                    _buildDocumentUploadSection(primaryColor),
                    SizedBox(height: 20), // Reduced spacing
                    
                    // Selfie section
                    _buildSelfieSection(primaryColor),
                    SizedBox(height: 24), // Reduced spacing
                    
                    // Submit button
                    _buildSubmitButton(primaryColor),
                  ],
                ),
              ),
            ),
            
            // Ensure there's space at the bottom to prevent overflow
            SizedBox(height: 50),
          ],
        ),
      ),
    );
  }
  
  Widget _buildErrorMessage() {
    return Obx(() => controller.errorMessage.value.isNotEmpty
      ? Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
          margin: const EdgeInsets.only(bottom: 20),
          decoration: BoxDecoration(
            color: Colors.red.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.red.shade200,
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.error_outline,
                color: Colors.red.shade700,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  controller.errorMessage.value,
                  style: TextStyle(
                    color: Colors.red.shade700,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 18),
                onPressed: () => controller.errorMessage.value = '',
                color: Colors.red.shade700,
                constraints: BoxConstraints(),
                padding: EdgeInsets.zero,
              ),
            ],
          ),
        )
      : const SizedBox.shrink());
  }
  
  Widget _buildDocumentTypeSection(Color primaryColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min, // Added to fix overflow
      children: [
        Row(
          children: [
            Icon(
              FontAwesomeIcons.idCard,
              size: 18,
              color: primaryColor,
            ),
            SizedBox(width: 8),
            Text(
              'ID Document Type',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Color(0xFF333333),
              ),
            ),
          ],
        ),
        SizedBox(height: 16),
        
        Container(
          decoration: BoxDecoration(
            color: Color(0xFFF5F7FA),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Obx(() => Column(
            mainAxisSize: MainAxisSize.min, // Added to fix overflow
            children: [
              _buildDocumentTypeOption(
                'Passport',
                'Most secure international ID',
                FontAwesomeIcons.passport,
                'passport',
                primaryColor,
              ),
              Divider(height: 1, color: Colors.grey.shade300),
              _buildDocumentTypeOption(
                'Driver\'s License',
                'Front and back of your license',
                FontAwesomeIcons.idCard,
                'license',
                primaryColor,
              ),
              Divider(height: 1, color: Colors.grey.shade300),
              _buildDocumentTypeOption(
                'National ID Card',
                'Government issued ID card',
                FontAwesomeIcons.addressCard,
                'national_id',
                primaryColor,
              ),
            ],
          )),
        ),
      ],
    );
  }
  
  Widget _buildDocumentTypeOption(
    String title,
    String subtitle,
    IconData icon,
    String value,
    Color primaryColor,
  ) {
    bool isSelected = controller.selectedDocumentType.value == value;
    
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => controller.selectedDocumentType.value = value,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isSelected ? primaryColor.withOpacity(0.1) : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: FaIcon(
                    icon,
                    color: isSelected ? primaryColor : Colors.grey,
                    size: 20,
                  ),
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min, // Added to fix overflow
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        color: Color(0xFF333333),
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF757575),
                      ),
                    ),
                  ],
                ),
              ),
              isSelected
                ? Icon(Icons.check_circle, color: primaryColor)
                : Icon(Icons.circle_outlined, color: Colors.grey.shade400),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildDocumentUploadSection(Color primaryColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min, // Added to fix overflow
      children: [
        Row(
          children: [
            Icon(
              FontAwesomeIcons.fileUpload,
              size: 18,
              color: primaryColor,
            ),
            SizedBox(width: 8),
            Text(
              'Upload Documents',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Color(0xFF333333),
              ),
            ),
          ],
        ),
        SizedBox(height: 16),
        
        // Front document upload
        Obx(() => _buildUploadBox(
          title: 'Front Side',
          icon: FontAwesomeIcons.fileImage,
          hasFile: controller.hasFrontDocument.value,
          fileName: controller.frontDocumentName.value,
          onUpload: controller.uploadFrontDocument,
          primaryColor: primaryColor,
        )),
        SizedBox(height: 16),
        
        // Back document upload
        Obx(() => _buildUploadBox(
          title: 'Back Side',
          icon: FontAwesomeIcons.fileImage,
          hasFile: controller.hasBackDocument.value,
          fileName: controller.backDocumentName.value,
          onUpload: controller.uploadBackDocument,
          primaryColor: primaryColor,
        )),
      ],
    );
  }
  
  Widget _buildUploadBox({
    required String title,
    required IconData icon,
    required bool hasFile,
    required String fileName,
    required VoidCallback onUpload,
    required Color primaryColor,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Color(0xFFF5F7FA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasFile ? primaryColor.withOpacity(0.5) : Colors.grey.shade300,
          width: hasFile ? 2 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onUpload,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min, // Added to fix overflow
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: hasFile ? primaryColor.withOpacity(0.1) : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: FaIcon(
                          hasFile ? FontAwesomeIcons.fileLines : icon,
                          color: hasFile ? primaryColor : Colors.grey,
                          size: 20,
                        ),
                      ),
                    ),
                    SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min, // Added to fix overflow
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF333333),
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            hasFile ? fileName : 'Tap to upload a file',
                            style: TextStyle(
                              fontSize: 12,
                              color: hasFile ? primaryColor : Color(0xFF757575),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 8),
                    if (hasFile)
                      IconButton(
                        icon: Icon(Icons.close, color: Colors.grey),
                        onPressed: () {
                          if (title == 'Front Side') {
                            controller.clearFrontDocument();
                          } else {
                            controller.clearBackDocument();
                          }
                        },
                      )
                    else
                      Container(
                        decoration: BoxDecoration(
                          color: primaryColor.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Icon(
                            Icons.upload_file,
                            color: primaryColor,
                            size: 16,
                          ),
                        ),
                      ),
                  ],
                ),
                if (hasFile) ...[
                  SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: 1.0,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
                    minHeight: 4,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
  
  Widget _buildSelfieSection(Color primaryColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min, // Added to fix overflow
      children: [
        Row(
          children: [
            Icon(
              FontAwesomeIcons.camera,
              size: 18,
              color: primaryColor,
            ),
            SizedBox(width: 8),
            Text(
              'Selfie Verification',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Color(0xFF333333),
              ),
            ),
          ],
        ),
        SizedBox(height: 16),
        
        // Selfie upload box
        Obx(() => Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: Color(0xFFF5F7FA),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: controller.hasSelfie.value 
                  ? primaryColor.withOpacity(0.5) 
                  : Colors.grey.shade300,
              width: controller.hasSelfie.value ? 2 : 1,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: controller.takeSelfie,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min, // Added to fix overflow
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: controller.hasSelfie.value 
                            ? primaryColor.withOpacity(0.1) 
                            : Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: controller.hasSelfie.value 
                              ? primaryColor 
                              : Colors.grey.shade300,
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: controller.hasSelfie.value
                            ? Icon(
                                Icons.check,
                                color: primaryColor,
                                size: 40,
                              )
                            : Icon(
                                Icons.camera_alt,
                                color: Colors.grey,
                                size: 32,
                              ),
                      ),
                    ),
                    SizedBox(height: 16),
                    Text(
                      controller.hasSelfie.value 
                          ? 'Selfie uploaded successfully' 
                          : 'Take a selfie for verification',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: controller.hasSelfie.value 
                            ? primaryColor 
                            : Color(0xFF333333),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 8),
                    Text(
                      controller.hasSelfie.value 
                          ? 'Tap to retake if needed' 
                          : 'Make sure your face is clearly visible',
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF757575),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        )),
      ],
    );
  }
  
  Widget _buildSubmitButton(Color primaryColor) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: Obx(() {
        bool isEnabled = controller.canSubmit;
        
        return Container(
          decoration: BoxDecoration(
            // Changed gradient to blue
            gradient: LinearGradient(
              colors: isEnabled 
                  ? [Color(0xFF2D5FC8), Color(0xFF6B9EFF)]
                  : [Colors.grey.shade400, Colors.grey.shade300],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: isEnabled
                ? [
                    BoxShadow(
                      color: primaryColor.withOpacity(0.3),
                      blurRadius: 12,
                      offset: Offset(0, 6),
                    ),
                  ]
                : [],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: isEnabled ? controller.submitDocuments : null,
              borderRadius: BorderRadius.circular(16),
              child: Center(
                child: controller.isProcessing.value
                    ? SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          strokeWidth: 2,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Submit for Verification',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(width: 8),
                          Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.white,
                          ),
                        ],
                      ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
