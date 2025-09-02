import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter/services.dart';
import '../controllers/profile_setup_controller.dart';

class ProfileSetupView extends GetView<ProfileSetupController> {
  const ProfileSetupView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Set system UI overlay style for a more immersive experience
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    );

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Top curved background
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
                            'Create Account',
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
                
                // Main content with form
                Expanded(
                  child: SingleChildScrollView(
                    physics: BouncingScrollPhysics(),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 20),
                      child: Column(
                        children: [
                          // Profile icon
                          Container(
                            width: 90,
                            height: 90,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 20,
                                  offset: Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.person_rounded,
                              size: 50,
                              color: Color(0xFF2D5FC8),
                            ),
                          ),
                          SizedBox(height: 20),
                          
                          // Form card
                          Container(
                            margin: EdgeInsets.symmetric(horizontal: 24),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.07),
                                  blurRadius: 40,
                                  offset: Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(24.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Personal Information',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF333333),
                                    ),
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'Please provide your details to create an account',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Color(0xFF757575),
                                    ),
                                  ),
                                  SizedBox(height: 30),
                                  
                                  // Error message
                                  Obx(() => controller.errorMessage.value.isNotEmpty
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
                                              icon: Icon(Icons.close, size: 16),
                                              onPressed: () => controller.errorMessage.value = '',
                                              padding: EdgeInsets.zero,
                                              constraints: BoxConstraints(),
                                              color: Colors.red.shade700,
                                            ),
                                          ],
                                        ),
                                      )
                                    : SizedBox.shrink()
                                  ),
                                
                                  // Form fields
                                  _buildTextField(
                                    label: 'Full Name',
                                    icon: Icons.person_outline,
                                    hint: 'Enter your full name',
                                    onChanged: controller.updateFullName,
                                  ),
                                  SizedBox(height: 20),
                                  
                                  _buildTextField(
                                    label: 'Email',
                                    icon: Icons.email_outlined,
                                    hint: 'Enter your email',
                                    keyboardType: TextInputType.emailAddress,
                                    onChanged: controller.updateEmail,
                                  ),
                                  SizedBox(height: 20),
                                  
                                  _buildTextField(
                                    label: 'Phone Number',
                                    icon: Icons.phone_outlined,
                                    hint: 'Enter your phone number',
                                    keyboardType: TextInputType.phone,
                                    onChanged: controller.updatePhoneNumber,
                                  ),
                                  SizedBox(height: 20),
                                  
                                  Obx(() => _buildTextField(
                                    label: 'Password',
                                    icon: Icons.lock_outline,
                                    hint: 'Create a password',
                                    isPassword: true,
                                    isPasswordVisible: controller.isPasswordVisible.value,
                                    togglePasswordVisibility: controller.togglePasswordVisibility,
                                    onChanged: controller.updatePassword,
                                  )),
                                  SizedBox(height: 20),
                                  
                                  Obx(() => _buildTextField(
                                    label: 'Confirm Password',
                                    icon: Icons.lock_outline,
                                    hint: 'Confirm your password',
                                    isPassword: true,
                                    isPasswordVisible: controller.isPasswordVisible.value,
                                    onChanged: controller.updateConfirmPassword,
                                  )),
                                  SizedBox(height: 24),
                                  
                                  // Terms and conditions
                                  Obx(() => Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Transform.scale(
                                        scale: 1.1,
                                        child: Checkbox(
                                          value: controller.acceptedTerms.value,
                                          onChanged: (_) => controller.toggleTerms(),
                                          activeColor: Color(0xFF2D5FC8),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                        ),
                                      ),
                                      SizedBox(width: 8),
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.only(top: 4.0),
                                          child: Text(
                                            'I agree to the Terms of Service and Privacy Policy',
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: Color(0xFF757575),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  )),
                                  SizedBox(height: 32),
                                  
                                  // Register button
                                  Container(
                                    width: double.infinity,
                                    height: 56,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(16),
                                      gradient: LinearGradient(
                                        colors: [Color(0xFF2D5FC8), Color(0xFF4D7FE8)],
                                        begin: Alignment.centerLeft,
                                        end: Alignment.centerRight,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Color(0xFF2D5FC8).withOpacity(0.3),
                                          blurRadius: 12,
                                          offset: Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    child: Obx(() => Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        onTap: controller.isLoading.value 
                                          ? null 
                                          : controller.createAccount,
                                        borderRadius: BorderRadius.circular(16),
                                        child: Center(
                                          child: controller.isLoading.value
                                            ? SizedBox(
                                                width: 24,
                                                height: 24,
                                                child: CircularProgressIndicator(
                                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                                  strokeWidth: 2,
                                                ),
                                              )
                                            : Text(
                                                'Create Account',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                        ),
                                      ),
                                    )),
                                  ),
                                  
                                  SizedBox(height: 24),
                                  
                                  // Sign in option
                                  Center(
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          'Already have an account?',
                                          style: TextStyle(
                                            color: Color(0xFF757575),
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: () => Get.back(),
                                          style: TextButton.styleFrom(
                                            foregroundColor: Color(0xFF2D5FC8),
                                          ),
                                          child: Text(
                                            'Sign In',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildTextField({
    required String label,
    required IconData icon,
    required String hint,
    required Function(String) onChanged,
    TextInputType keyboardType = TextInputType.text,
    bool isPassword = false,
    bool isPasswordVisible = false,
    VoidCallback? togglePasswordVisibility,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Color(0xFF333333),
          ),
        ),
        SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Color(0xFFF5F7FA),
            borderRadius: BorderRadius.circular(16),
          ),
          child: TextField(
            onChanged: onChanged,
            obscureText: isPassword && !isPasswordVisible,
            keyboardType: keyboardType,
            style: TextStyle(fontSize: 16),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(color: Colors.grey.shade400),
              prefixIcon: Icon(
                icon,
                color: Color(0xFF2D5FC8),
              ),
              suffixIcon: isPassword && togglePasswordVisibility != null
                ? IconButton(
                    icon: Icon(
                      isPasswordVisible
                        ? Icons.visibility_off
                        : Icons.visibility,
                      color: Color(0xFF2D5FC8),
                    ),
                    onPressed: togglePasswordVisibility,
                  )
                : null,
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
      ],
    );
  }
}
