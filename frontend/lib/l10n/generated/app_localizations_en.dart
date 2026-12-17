// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'KhetConnect';

  @override
  String get tagline => 'Share farm equipment and workers with your neighbours';

  @override
  String get phoneTitle => 'Your phone number';

  @override
  String get phoneSubtitle => 'We will send you a code by SMS';

  @override
  String get phoneHint => '10-digit number';

  @override
  String get sendCode => 'Send code';

  @override
  String get otpTitle => 'Enter the code';

  @override
  String codeSentTo(String phone) {
    return 'Sent to $phone';
  }

  @override
  String get verify => 'Confirm';

  @override
  String get resendCode => 'Send code again';

  @override
  String resendIn(int seconds) {
    return 'Send again in ${seconds}s';
  }

  @override
  String get changeNumber => 'Change number';

  @override
  String get languageTitle => 'Choose your language';

  @override
  String get nameTitle => 'What is your name?';

  @override
  String get nameHint => 'Your name';

  @override
  String get roleTitle => 'How will you use KhetConnect?';

  @override
  String get roleFarmer => 'I want to hire';

  @override
  String get roleProvider => 'I want to offer';

  @override
  String get roleBoth => 'Both';

  @override
  String get placeTitle => 'Where is your farm?';

  @override
  String get villageHint => 'Village';

  @override
  String get districtHint => 'District';

  @override
  String get next => 'Next';

  @override
  String get finish => 'Done';

  @override
  String homeWelcome(String name) {
    return 'Welcome, $name';
  }

  @override
  String get homeComingSoon => 'More features are coming soon';

  @override
  String get logout => 'Log out';

  @override
  String get retry => 'Try again';

  @override
  String get errorPhoneInvalid => 'Enter a valid 10-digit mobile number';

  @override
  String get fieldRequired => 'This is required';

  @override
  String get errorNetwork =>
      'No internet connection. Please check and try again.';

  @override
  String get errorServer =>
      'Something went wrong on our side. Please try again.';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get errorInvalidInput => 'Please check what you entered.';

  @override
  String get errorOtpInvalid => 'That code is wrong or has expired.';

  @override
  String get errorOtpTooMany =>
      'Too many wrong tries. Please ask for a new code.';

  @override
  String get errorTooMany =>
      'Too many tries. Please wait a little and try again.';

  @override
  String get errorSessionExpired => 'Please log in again.';
}
