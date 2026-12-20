// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Markob';

  @override
  String get signIn => 'Sign in';

  @override
  String get createAccount => 'Create account';

  @override
  String get mobile => 'Mobile number';

  @override
  String get password => 'Password';

  @override
  String get fullName => 'Full name';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get forgotPasswordBody =>
      'To get back into your account, contact our support team on WhatsApp.';

  @override
  String get accountType => 'Account type';

  @override
  String get customer => 'Customer';

  @override
  String get companyAdmin => 'Company admin';

  @override
  String get platformAdmin => 'Platform admin';

  @override
  String get companyName => 'Company name';

  @override
  String get companyMobile => 'Company contact number (optional)';

  @override
  String get companyEmail => 'Company email (optional)';

  @override
  String get acceptTerms => 'I agree to the terms and the privacy policy';

  @override
  String get termsRequired => 'Accept the terms to continue';

  @override
  String get sendApplication => 'Send application';

  @override
  String get pendingTitle => 'Your application is under review';

  @override
  String get pendingBody =>
      'We will review your company details. Once approved, sign in with the same number and password.';

  @override
  String get rejectedTitle => 'Your application was rejected';

  @override
  String rejectedReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get resubmit => 'Edit and send again';

  @override
  String get backToSignIn => 'Back to sign in';

  @override
  String get myAccount => 'My account';

  @override
  String get changePassword => 'Change password';

  @override
  String get currentPassword => 'Current password';

  @override
  String get newPassword => 'New password';

  @override
  String get passwordChanged => 'Password changed';

  @override
  String get signOut => 'Sign out';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountBody =>
      'Your account will be closed and your personal data removed. Past bookings stay, without your name. Enter your password to confirm.';

  @override
  String get deleteAccountConfirm => 'Delete my account';

  @override
  String get save => 'Save';

  @override
  String get retry => 'Try again';

  @override
  String get required => 'Required';

  @override
  String get invalidPhone => 'Enter a valid Egyptian mobile number';

  @override
  String get weakPassword => 'At least 8 characters, with a letter and a digit';

  @override
  String get invalidEmail => 'Enter a valid email';

  @override
  String get invalidCredentials => 'Wrong number or password';

  @override
  String get accountSuspended => 'This account is suspended. Contact support.';

  @override
  String get roleNotSupported => 'This account cannot use the app';

  @override
  String get phoneTaken => 'This number already has an account';

  @override
  String get wrongPassword => 'Wrong password';

  @override
  String get invalidInput => 'Some details are missing or invalid';

  @override
  String get tooManyAttempts =>
      'Too many attempts. Wait a little and try again.';

  @override
  String get sessionExpired => 'Your session ended. Sign in again.';

  @override
  String get applicationNotRejected =>
      'This application is not rejected, so it cannot be sent again';

  @override
  String get networkFailure => 'No internet connection';

  @override
  String get serverFailure => 'Something went wrong on our side. Try again.';

  @override
  String get governorate => 'Governorate';

  @override
  String get center => 'Center';

  @override
  String get noGovernorates => 'No governorates yet';

  @override
  String get noCenters => 'This governorate has no centers yet';
}
