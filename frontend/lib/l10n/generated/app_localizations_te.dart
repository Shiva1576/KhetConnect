// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Telugu (`te`).
class AppLocalizationsTe extends AppLocalizations {
  AppLocalizationsTe([String locale = 'te']) : super(locale);

  @override
  String get appName => 'KhetConnect';

  @override
  String get tagline => 'మీ పొరుగువారితో వ్యవసాయ పరికరాలు, కూలీలను పంచుకోండి';

  @override
  String get phoneTitle => 'మీ ఫోన్ నంబర్';

  @override
  String get phoneSubtitle => 'మేము మీకు SMS ద్వారా కోడ్ పంపుతాము';

  @override
  String get phoneHint => '10 అంకెల నంబర్';

  @override
  String get sendCode => 'కోడ్ పంపండి';

  @override
  String get otpTitle => 'కోడ్ నమోదు చేయండి';

  @override
  String codeSentTo(String phone) {
    return '$phone కు పంపబడింది';
  }

  @override
  String get verify => 'నిర్ధారించండి';

  @override
  String get resendCode => 'కోడ్ మళ్లీ పంపండి';

  @override
  String resendIn(int seconds) {
    return '$seconds సెకన్లలో మళ్లీ పంపండి';
  }

  @override
  String get changeNumber => 'నంబర్ మార్చండి';

  @override
  String get languageTitle => 'మీ భాషను ఎంచుకోండి';

  @override
  String get nameTitle => 'మీ పేరు ఏమిటి?';

  @override
  String get nameHint => 'మీ పేరు';

  @override
  String get roleTitle => 'మీరు KhetConnect ను ఎలా ఉపయోగిస్తారు?';

  @override
  String get roleFarmer => 'నాకు అద్దెకు కావాలి';

  @override
  String get roleProvider => 'నేను అద్దెకు ఇస్తాను';

  @override
  String get roleBoth => 'రెండూ';

  @override
  String get placeTitle => 'మీ పొలం ఎక్కడ ఉంది?';

  @override
  String get villageHint => 'గ్రామం';

  @override
  String get districtHint => 'జిల్లా';

  @override
  String get next => 'తరువాత';

  @override
  String get finish => 'పూర్తి';

  @override
  String homeWelcome(String name) {
    return 'స్వాగతం, $name';
  }

  @override
  String get homeComingSoon => 'మరిన్ని సౌకర్యాలు త్వరలో వస్తాయి';

  @override
  String get logout => 'లాగ్ అవుట్';

  @override
  String get retry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get errorPhoneInvalid =>
      'చెల్లుబాటు అయ్యే 10 అంకెల మొబైల్ నంబర్ నమోదు చేయండి';

  @override
  String get fieldRequired => 'ఇది అవసరం';

  @override
  String get errorNetwork =>
      'ఇంటర్నెట్ లేదు. దయచేసి తనిఖీ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get errorServer => 'మా వైపు ఏదో తప్పు జరిగింది. మళ్లీ ప్రయత్నించండి.';

  @override
  String get errorGeneric => 'ఏదో తప్పు జరిగింది. మళ్లీ ప్రయత్నించండి.';

  @override
  String get errorInvalidInput => 'మీరు నమోదు చేసినది తనిఖీ చేయండి.';

  @override
  String get errorOtpInvalid => 'కోడ్ తప్పు లేదా గడువు ముగిసింది.';

  @override
  String get errorOtpTooMany => 'చాలా తప్పు ప్రయత్నాలు. కొత్త కోడ్ అడగండి.';

  @override
  String get errorTooMany => 'చాలా ప్రయత్నాలు. కొంచెం ఆగి మళ్లీ ప్రయత్నించండి.';

  @override
  String get errorSessionExpired => 'దయచేసి మళ్లీ లాగిన్ అవ్వండి.';
}
