import 'package:get/get.dart';
import '../controllers/settings_controller.dart';
import '../../language/controllers/language_controller.dart';

class SettingsBinding extends Bindings {
  @override
  void dependencies() {
    // Make sure the language controller exists
    if (!Get.isRegistered<LanguageController>()) {
      Get.put(LanguageController());
    }
    
    Get.lazyPut<SettingsController>(
      () => SettingsController(),
    );
  }
} 