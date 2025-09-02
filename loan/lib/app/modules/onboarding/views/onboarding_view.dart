import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import '../../../routes/app_pages.dart';
import '../controllers/onboarding_controller.dart';
import 'package:flutter/services.dart';

class OnboardingView extends GetView<OnboardingController> {
  const OnboardingView({Key? key}) : super(key: key);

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
          // Background design element (top right curved shape)
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              height: 300,
              width: 300,
              decoration: BoxDecoration(
                color: Color(0xFFFFF2E9),
                borderRadius: BorderRadius.circular(150),
              ),
            ),
          ),
          
          // Background design element (bottom left curved shape)
          Positioned(
            bottom: -100,
            left: -100,
            child: Container(
              height: 250,
              width: 250,
              decoration: BoxDecoration(
                color: Color(0xFFFFF2E9),
                borderRadius: BorderRadius.circular(125),
              ),
            ),
          ),
          
          // Main content
          SafeArea(
            child: Column(
              children: [
                // Skip button
                Align(
                  alignment: Alignment.topRight,
                  child: Obx(() => 
                    controller.isLastPage
                      ? SizedBox()
                      : Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: TextButton(
                            onPressed: controller.skipToLastPage,
                            child: Text(
                              'skip'.tr,
                              style: TextStyle(
                                color: Color(0xFF2D5FC8),
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        )
                  ),
                ),
                
                // PageView with onboarding content
                Expanded(
                  child: PageView.builder(
                    controller: controller.pageController,
                    onPageChanged: controller.updatePageIndex,
                    itemCount: controller.onboardingPages.length,
                    itemBuilder: (context, index) {
                      return OnboardingPage(
                        page: controller.onboardingPages[index],
                      );
                    },
                  ),
                ),
                
                // Bottom section with page indicators and button
                Container(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      // Page indicators
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: _buildPageIndicators(),
                      ),
                      SizedBox(height: 32),
                      
                      // Next/Get Started button
                      Obx(() => 
                        AnimatedContainer(
                          duration: Duration(milliseconds: 300),
                          width: controller.isLastPage ? MediaQuery.of(context).size.width - 48 : 64,
                          height: 64,
                          child: ElevatedButton(
                            onPressed: controller.nextPage,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Color(0xFF2D5FC8),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(32),
                              ),
                            ),
                            child: AnimatedSwitcher(
                              duration: Duration(milliseconds: 300),
                              child: controller.isLastPage
                                ? Row(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        'getStarted'.tr,
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      SizedBox(width: 8),
                                      Icon(Icons.arrow_forward_rounded, size: 18),
                                    ],
                                  )
                                : Icon(
                                    Icons.arrow_forward_rounded,
                                    color: Colors.white,
                                  ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 24),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  List<Widget> _buildPageIndicators() {
    return List.generate(
      controller.onboardingPages.length,
      (index) => Obx(() {
        bool isSelected = controller.selectedPageIndex.value == index;
        return AnimatedContainer(
          duration: Duration(milliseconds: 300),
          margin: EdgeInsets.symmetric(horizontal: 5),
          height: 8,
          width: isSelected ? 24 : 8,
          decoration: BoxDecoration(
            color: isSelected ? Color(0xFF2D5FC8) : Color(0xFFE0E0E0),
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }
}

class OnboardingPage extends StatelessWidget {
  final OnboardingPageData page;

  const OnboardingPage({
    Key? key,
    required this.page,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // App logo
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF2D5FC8), Color(0xFF6B9EFF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Color(0xFF2D5FC8).withOpacity(0.3),
                  blurRadius: 20,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.asset(
                'assets/images/navdhan_logo.png',
                fit: BoxFit.cover,
              ),
            ),
          ),
          SizedBox(height: 16),
          
          // App name
          Text(
            'appName'.tr,
            style: TextStyle(
              color: Color(0xFF2D5FC8),
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 64),
          
          // Image
          Expanded(
            child: _buildSvgImage(page.imageAsset),
          ),
          SizedBox(height: 40),
          
          // Title
          Text(
            page.title.tr,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 16),
          
          // Description
          Text(
            page.description.tr,
            style: TextStyle(
              fontSize: 16,
              color: Color(0xFF757575),
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 40),
        ],
      ),
    );
  }
  
  Widget _buildSvgImage(String asset) {
    return Container(
      padding: EdgeInsets.all(16),
      child: SvgPicture.asset(
        asset,
        fit: BoxFit.contain,
        placeholderBuilder: (context) => Container(
          padding: EdgeInsets.all(30),
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF2D5FC8)),
            strokeWidth: 2,
          ),
        ),
      ),
    );
  }
}
