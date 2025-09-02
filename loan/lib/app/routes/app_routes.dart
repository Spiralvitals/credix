part of 'app_pages.dart';

abstract class Routes {
  Routes._();

  static const SPLASH = _Paths.SPLASH;
  static const LOGIN = _Paths.LOGIN;
  static const PROFILE_SETUP = _Paths.PROFILE_SETUP;
  static const KYC_VERIFICATION = _Paths.KYC_VERIFICATION;
  static const HOME = _Paths.HOME;
  static const ONBOARDING = _Paths.ONBOARDING;
  static const LANGUAGE_SELECTION = _Paths.LANGUAGE_SELECTION;
  
  // Loan routes
  static const LOAN_APPLICATION = _Paths.LOAN_APPLICATION;
  static const LOAN_DETAILS = _Paths.LOAN_DETAILS;
  static const PAYMENT = _Paths.PAYMENT;
  static const LOAN_APPLICATIONS = _Paths.LOAN_APPLICATIONS;
  static const APPLY_LOAN = _Paths.APPLY_LOAN;
  static const MY_LOANS = _Paths.MY_LOANS;
  
  // Settings routes
  static const SETTINGS = _Paths.SETTINGS;
  static const LANGUAGE_SETTINGS = _Paths.LANGUAGE_SETTINGS;
}

abstract class _Paths {
  static const SPLASH = '/splash';
  static const LOGIN = '/login';
  static const PROFILE_SETUP = '/profile-setup';
  static const KYC_VERIFICATION = '/kyc-verification';
  static const HOME = '/home';
  static const ONBOARDING = '/onboarding';
  static const LANGUAGE_SELECTION = '/language-selection';
  
  // Loan paths
  static const LOAN_APPLICATION = '/loan-application';
  static const LOAN_DETAILS = '/loan-details';
  static const PAYMENT = '/payment';
  static const LOAN_APPLICATIONS = '/loan-applications';
  static const APPLY_LOAN = '/apply-loan';
  static const MY_LOANS = '/my-loans';
  
  // Settings paths
  static const SETTINGS = '/settings';
  static const LANGUAGE_SETTINGS = '/language-settings';
}
