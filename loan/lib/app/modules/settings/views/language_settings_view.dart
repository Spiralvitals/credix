import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../controllers/settings_controller.dart';
import '../../../utils/text_size_helper.dart';

class LanguageSettingsView extends GetView<SettingsController> {
  const LanguageSettingsView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextSizeHelper.getOverflowResistantText('language'.tr),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextSizeHelper.getOverflowResistantText(
                'changeLanguage'.tr,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
              const SizedBox(height: 24),
              
              Expanded(
                child: ListView.separated(
                  itemCount: controller.languageController.supportedLanguages.length,
                  separatorBuilder: (context, index) => const Divider(),
                  itemBuilder: (context, index) {
                    final language = controller.languageController.supportedLanguages[index];
                    return _buildLanguageOption(
                      language.name,
                      language.code,
                      language.flagAsset,
                      onTap: () => controller.changeLanguage(language.code),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildLanguageOption(String name, String code, String flagAsset, {required VoidCallback onTap}) {
    return Obx(() {
      final isSelected = controller.languageController.isLanguageActive(code);
      
      return InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12.0),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: SvgPicture.asset(
                  flagAsset,
                  width: 32,
                  height: 24,
                  fit: BoxFit.cover,
                  placeholderBuilder: (context) => Container(
                    width: 32,
                    height: 24,
                    color: Colors.grey.shade200,
                    child: Center(
                      child: code == 'auto'
                          ? const Icon(Icons.language, size: 16)
                          : const Icon(Icons.flag, size: 16),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextSizeHelper.getOverflowResistantText(
                  code == 'auto' ? 'auto'.tr : name,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    color: isSelected ? const Color(0xFF2D5FC8) : Colors.black,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              if (isSelected)
                const Icon(
                  Icons.check_circle,
                  color: Color(0xFF2D5FC8),
                  size: 24,
                ),
            ],
          ),
        ),
      );
    });
  }
} 