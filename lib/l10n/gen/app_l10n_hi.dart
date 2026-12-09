// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_l10n.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppL10nHi extends AppL10n {
  AppL10nHi([String locale = 'hi']) : super(locale);

  @override
  String get appName => 'Dev Flow Academy';

  @override
  String get navHome => 'होम';

  @override
  String get navExplore => 'खोजें';

  @override
  String get navLearning => 'सीखना';

  @override
  String get navAlerts => 'सूचनाएँ';

  @override
  String get navProfile => 'प्रोफ़ाइल';

  @override
  String get welcomeTitle => 'Dev Flow Academy में आपका स्वागत है';

  @override
  String get welcomeSubtitle =>
      'काम करने वाले डेवलपर्स के लिए व्यावहारिक कोर्स।';

  @override
  String get welcomeLearnTitle => 'करके सीखें';

  @override
  String get welcomeLearnBody => 'छोटे पाठ, क्विज़ और प्रोजेक्ट।';

  @override
  String get welcomeCertTitle => 'सर्टिफ़िकेट पाएँ';

  @override
  String get welcomeCertBody =>
      'कोर्स पूरा करें और जाँचा जा सकने वाला सर्टिफ़िकेट पाएँ।';

  @override
  String get welcomeBrowseTitle => 'बेझिझक देखें';

  @override
  String get welcomeBrowseBody =>
      'पहले देख लें; साइन इन तभी करें जब नामांकन करें।';

  @override
  String get welcomeBrowse => 'कोर्स देखें';

  @override
  String get welcomeCreate => 'खाता बनाएँ';

  @override
  String get welcomeHaveAccount => 'मेरा खाता पहले से है';

  @override
  String get signIn => 'साइन इन करें';

  @override
  String get signingIn => 'साइन इन हो रहा है…';

  @override
  String get email => 'ईमेल';

  @override
  String get password => 'पासवर्ड';

  @override
  String get firstName => 'पहला नाम';

  @override
  String get lastName => 'अंतिम नाम';

  @override
  String get forgotPasswordQuestion => 'पासवर्ड भूल गए?';

  @override
  String get continueWithGoogle => 'Google से जारी रखें';

  @override
  String get continueWithApple => 'Apple से जारी रखें';

  @override
  String get newHereCreate => 'नए हैं? खाता बनाएँ';

  @override
  String get createAccount => 'खाता बनाएँ';

  @override
  String get creating => 'बनाया जा रहा है…';

  @override
  String get resetPassword => 'पासवर्ड रीसेट करें';

  @override
  String get resetLinkSent =>
      'अगर इस ईमेल का खाता है, तो हमने रीसेट लिंक भेज दिया है। यह एक बार काम करता है और 30 मिनट में समाप्त हो जाता है।';

  @override
  String get haveTheLink => 'मेरे पास लिंक है';

  @override
  String get sendAgain => 'फिर से भेजें';

  @override
  String get sending => 'भेजा जा रहा है…';

  @override
  String get sendResetLink => 'रीसेट लिंक भेजें';

  @override
  String get validEmail => 'मान्य ईमेल दर्ज करें';

  @override
  String minChars(int count) {
    return 'कम से कम $count अक्षर रखें';
  }

  @override
  String maxChars(int count) {
    return '$count या उससे कम अक्षर रखें';
  }

  @override
  String get fieldRequired => 'यह जानकारी आवश्यक है';

  @override
  String get passwordRequired => 'पासवर्ड आवश्यक है';

  @override
  String get passwordsDontMatch => 'पासवर्ड मेल नहीं खाते';

  @override
  String get settings => 'सेटिंग';

  @override
  String get appearance => 'रूप-रंग';

  @override
  String get themeSystem => 'सिस्टम';

  @override
  String get themeLight => 'हल्का';

  @override
  String get themeDark => 'गहरा';

  @override
  String get language => 'भाषा';

  @override
  String get languageSystem => 'सिस्टम डिफ़ॉल्ट';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageHindi => 'हिन्दी';

  @override
  String get privacyPolicy => 'गोपनीयता नीति';

  @override
  String get openSourceLicences => 'ओपन सोर्स लाइसेंस';

  @override
  String get version => 'संस्करण';
}
