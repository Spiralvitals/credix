import 'package:get/get.dart';
import 'package:loan_app/screens/loan_application_screen.dart';
import 'package:loan_app/screens/apply_loan_screen.dart';

import '../modules/auth/bindings/auth_binding.dart';
import '../modules/auth/views/login_view.dart';
import '../modules/auth/views/profile_setup_view.dart';
import '../modules/auth/views/kyc_verification_view.dart';
import '../modules/home/bindings/home_binding.dart';
import '../modules/home/views/home_view.dart';
import '../modules/splash/bindings/splash_binding.dart';
import '../modules/splash/views/splash_view.dart';
import '../modules/onboarding/bindings/onboarding_binding.dart';
import '../modules/onboarding/views/onboarding_view.dart';
import '../modules/language/bindings/language_binding.dart';
import '../modules/language/views/language_selection_view.dart';
import '../modules/loan/bindings/loan_binding.dart';
import '../modules/loan/views/loan_application_view.dart';
import '../modules/loan/views/loan_management_view.dart';
import '../modules/loan/bindings/my_loans_binding.dart';
import '../modules/loan/views/my_loans_view.dart';
import '../modules/loan_details/bindings/loan_details_binding.dart';
import '../modules/loan_details/views/loan_details_view.dart';
import '../modules/payment/bindings/payment_binding.dart';
import '../modules/payment/views/payment_view.dart';

// Settings imports
import '../modules/settings/bindings/settings_binding.dart';
import '../modules/settings/views/settings_view.dart';
import '../modules/settings/views/language_settings_view.dart';

part 'app_routes.dart';

class AppPages {
  AppPages._();

  static const INITIAL = Routes.ONBOARDING;

  static final routes = [
    GetPage(
      name: _Paths.SPLASH,
      page: () => const SplashView(),
      binding: SplashBinding(),
    ),
    GetPage(
      name: _Paths.LOGIN,
      page: () => const LoginView(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: _Paths.PROFILE_SETUP,
      page: () => const ProfileSetupView(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: _Paths.KYC_VERIFICATION,
      page: () => const KycVerificationView(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: _Paths.HOME,
      page: () => const HomeView(),
      binding: HomeBinding(),
    ),
    GetPage(
      name: _Paths.ONBOARDING,
      page: () => const OnboardingView(),
      binding: OnboardingBinding(),
    ),
    GetPage(
      name: _Paths.LANGUAGE_SELECTION,
      page: () => const LanguageSelectionView(),
      binding: LanguageBinding(),
    ),
    
    // Loan routes
    GetPage(
      name: _Paths.LOAN_APPLICATION,
      page: () => const LoanApplicationView(),
      binding: LoanBinding(),
    ),
    GetPage(
      name: _Paths.LOAN_DETAILS,
      page: () => const LoanDetailsView(),
      binding: LoanDetailsBinding(),
    ),
    GetPage(
      name: _Paths.MY_LOANS,
      page: () => const MyLoansView(),
      binding: MyLoansBinding(),
    ),
    GetPage(
      name: _Paths.PAYMENT,
      page: () => const PaymentView(),
      binding: PaymentBinding(),
    ),
    
    // Settings routes
    GetPage(
      name: _Paths.SETTINGS,
      page: () => const SettingsView(),
      binding: SettingsBinding(),
    ),
    GetPage(
      name: _Paths.LANGUAGE_SETTINGS,
      page: () => const LanguageSettingsView(),
      binding: SettingsBinding(),
    ),

    // Add new routes for loan applications
    GetPage(
      name: Routes.LOAN_APPLICATIONS,
      page: () => const LoanApplicationScreen(),
    ),
    GetPage(
      name: Routes.APPLY_LOAN,
      page: () => const ApplyLoanScreen(),
    ),
  ];
}
