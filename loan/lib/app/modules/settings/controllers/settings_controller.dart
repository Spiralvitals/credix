import 'package:get/get.dart';
import '../../../data/services/language_service.dart';
import '../../language/controllers/language_controller.dart';

class SettingsController extends GetxController {
  late final LanguageController languageController;
  late final LanguageService _languageService;
  
  @override
  void onInit() {
    super.onInit();
    
    // Get the language controller and language service
    languageController = Get.find<LanguageController>();
    _languageService = Get.find<LanguageService>();
  }
  
  void changeLanguage(String langCode) {
    _languageService.changeLanguage(langCode);
  }
} 