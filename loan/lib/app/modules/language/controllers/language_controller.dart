import 'package:get/get.dart';
import '../../../data/services/language_service.dart';
import '../../../routes/app_pages.dart';

class LanguageController extends GetxController {
  final LanguageService _languageService = Get.find<LanguageService>();
  
  RxString get currentLanguage => _languageService.currentLanguage;
  
  // List of supported languages for UI display
  final List<LanguageItem> supportedLanguages = [
    LanguageItem(name: 'Auto (System)', code: 'auto', flagAsset: 'assets/images/language_auto.svg'),
    LanguageItem(name: 'English', code: 'en', flagAsset: 'assets/images/flag_en.svg'),
    LanguageItem(name: 'हिंदी (Hindi)', code: 'hi', flagAsset: 'assets/images/flag_hi.svg'),
    LanguageItem(name: 'മലയാളം (Malayalam)', code: 'ml', flagAsset: 'assets/images/flag_ml.svg'),
    LanguageItem(name: 'தமிழ் (Tamil)', code: 'ta', flagAsset: 'assets/images/flag_ta.svg'),
  ];
  
  @override
  void onInit() {
    super.onInit();
    // Get initial language
    currentLanguage.value = _languageService.currentLanguage.value;
  }
  
  void changeLanguage(String langCode) {
    _languageService.changeLanguage(langCode);
  }
  
  void continueToLogin() {
    Get.offAllNamed(Routes.LOGIN);
  }
  
  // Get display name for a language code
  String getLanguageDisplayName(String code) {
    final language = supportedLanguages.firstWhere(
      (item) => item.code == code,
      orElse: () => supportedLanguages.first,
    );
    return language.name;
  }
  
  // Check if a language is currently active
  bool isLanguageActive(String code) {
    return currentLanguage.value == code;
  }
  
  // Get the currently active language code, resolving 'auto' if needed
  String getActiveLanguageCode() {
    return _languageService.getCurrentLanguageCode();
  }
}

// Class to hold language details
class LanguageItem {
  final String name;
  final String code;
  final String flagAsset;
  
  LanguageItem({
    required this.name,
    required this.code,
    required this.flagAsset,
  });
} 