// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appName => 'KhetConnect';

  @override
  String get tagline =>
      'अपने पड़ोसियों के साथ खेती के औज़ार और मज़दूर साझा करें';

  @override
  String get phoneTitle => 'आपका फ़ोन नंबर';

  @override
  String get phoneSubtitle => 'हम आपको SMS से कोड भेजेंगे';

  @override
  String get phoneHint => '10 अंकों का नंबर';

  @override
  String get sendCode => 'कोड भेजें';

  @override
  String get otpTitle => 'कोड डालें';

  @override
  String codeSentTo(String phone) {
    return '$phone पर भेजा गया';
  }

  @override
  String get verify => 'पक्का करें';

  @override
  String get resendCode => 'कोड दोबारा भेजें';

  @override
  String resendIn(int seconds) {
    return '$seconds सेकंड में दोबारा भेजें';
  }

  @override
  String get changeNumber => 'नंबर बदलें';

  @override
  String get languageTitle => 'अपनी भाषा चुनें';

  @override
  String get nameTitle => 'आपका नाम क्या है?';

  @override
  String get nameHint => 'आपका नाम';

  @override
  String get roleTitle => 'आप KhetConnect का कैसे उपयोग करेंगे?';

  @override
  String get roleFarmer => 'मुझे किराये पर लेना है';

  @override
  String get roleProvider => 'मुझे किराये पर देना है';

  @override
  String get roleBoth => 'दोनों';

  @override
  String get placeTitle => 'आपका खेत कहाँ है?';

  @override
  String get villageHint => 'गाँव';

  @override
  String get districtHint => 'ज़िला';

  @override
  String get next => 'आगे';

  @override
  String get finish => 'पूरा करें';

  @override
  String homeWelcome(String name) {
    return 'स्वागत है, $name';
  }

  @override
  String get homeComingSoon => 'और सुविधाएँ जल्द आ रही हैं';

  @override
  String get logout => 'लॉग आउट';

  @override
  String get retry => 'फिर कोशिश करें';

  @override
  String get errorPhoneInvalid => '10 अंकों का सही मोबाइल नंबर डालें';

  @override
  String get fieldRequired => 'यह ज़रूरी है';

  @override
  String get errorNetwork => 'इंटरनेट नहीं है। कृपया जाँचकर फिर कोशिश करें।';

  @override
  String get errorServer => 'हमारी तरफ़ कुछ गड़बड़ हुई। फिर कोशिश करें।';

  @override
  String get errorGeneric => 'कुछ गड़बड़ हुई। फिर कोशिश करें।';

  @override
  String get errorInvalidInput => 'कृपया जो डाला है उसे जाँचें।';

  @override
  String get errorOtpInvalid => 'कोड गलत है या उसका समय खत्म हो गया।';

  @override
  String get errorOtpTooMany =>
      'बहुत ज़्यादा गलत कोशिशें। कृपया नया कोड मँगवाएँ।';

  @override
  String get errorTooMany =>
      'बहुत ज़्यादा कोशिशें। थोड़ा रुककर फिर कोशिश करें।';

  @override
  String get errorSessionExpired => 'कृपया फिर से लॉग इन करें।';
}
