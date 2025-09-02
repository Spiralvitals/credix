import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/settings_controller.dart';
import '../../../routes/app_pages.dart';
import '../../../data/services/auth_service.dart';

class SettingsView extends GetView<SettingsController> {
  const SettingsView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('settings'.tr),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          children: [
            const SizedBox(height: 16),
            
            // Language settings
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFF5F5F5),
                child: Icon(
                  Icons.language,
                  color: Color(0xFF2D5FC8),
                ),
              ),
              title: Text('language'.tr),
              subtitle: Obx(() => Text(
                controller.languageController.getLanguageDisplayName(
                  controller.languageController.currentLanguage.value
                )
              )),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Get.toNamed(Routes.LANGUAGE_SETTINGS),
            ),
            
            const Divider(),
            
            // Profile
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFF5F5F5),
                child: Icon(
                  Icons.person,
                  color: Color(0xFF2D5FC8),
                ),
              ),
              title: Text('profile'.tr),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                // Navigate to profile
              },
            ),
            
            const Divider(),
            
            // Data Management section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                'Data Management',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            
            // Clear all user data
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFF5F5F5),
                child: Icon(
                  Icons.delete_forever,
                  color: Colors.red,
                ),
              ),
              title: Text(
                'Clear All User Data',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                'Delete all accounts & data to register again with the same credentials',
                style: TextStyle(
                  fontSize: 12,
                ),
              ),
              onTap: () {
                Get.dialog(
                  AlertDialog(
                    title: Text('Warning'),
                    content: Text('This will clear all user data and log you out. You will be able to register again with the same email. Continue?'),
                    actions: [
                      TextButton(
                        onPressed: () => Get.back(),
                        child: Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () async {
                          Get.back();
                          final authService = Get.find<AuthService>();
                          final result = await authService.clearAllUserData();
                          if (result) {
                            Get.offAllNamed(Routes.SPLASH);
                          } else {
                            Get.snackbar(
                              'Error',
                              'Failed to clear data. Please try again.',
                              snackPosition: SnackPosition.BOTTOM,
                            );
                          }
                        },
                        child: Text(
                          'Clear All Data',
                          style: TextStyle(
                            color: Colors.red,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            
            const Divider(),
            
            // Logout
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFF5F5F5),
                child: Icon(
                  Icons.logout,
                  color: Colors.red,
                ),
              ),
              title: Text(
                'logout'.tr,
                style: const TextStyle(
                  color: Colors.red,
                ),
              ),
              onTap: () {
                Get.dialog(
                  AlertDialog(
                    title: Text('logout'.tr),
                    content: Text('logoutConfirm'.tr),
                    actions: [
                      TextButton(
                        onPressed: () => Get.back(),
                        child: Text('cancel'.tr),
                      ),
                      TextButton(
                        onPressed: () async {
                          final authService = Get.find<AuthService>();
                          await authService.signOut();
                          Get.offAllNamed(Routes.SPLASH);
                        },
                        child: Text('logout'.tr),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
} 