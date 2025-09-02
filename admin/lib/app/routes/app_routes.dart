part of 'app_pages.dart';

abstract class Routes {
  Routes._();

  static const LOGIN = _Paths.LOGIN;
  static const DASHBOARD = _Paths.DASHBOARD;
  static const SETTINGS = _Paths.SETTINGS;
  static const USERS = _Paths.USERS;
  static const LOANS = _Paths.LOANS;
  static const PENDING_LOANS = _Paths.PENDING_LOANS;
  static const LOAN_DETAILS = _Paths.LOAN_DETAILS;
  static const KYC_VERIFICATION = _Paths.KYC_VERIFICATION;
  static const LOAN_APPROVAL = _Paths.LOAN_APPROVAL;
}

abstract class _Paths {
  static const LOGIN = '/login';
  static const DASHBOARD = '/dashboard';
  static const SETTINGS = '/settings';
  static const USERS = '/users';
  static const LOANS = '/loans';
  static const PENDING_LOANS = '/pending-loans';
  static const LOAN_DETAILS = '/loan-details';
  static const KYC_VERIFICATION = '/kyc-verification';
  static const LOAN_APPROVAL = '/loan-approval';
} 