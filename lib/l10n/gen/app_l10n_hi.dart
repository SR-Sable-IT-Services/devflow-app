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

  @override
  String homeGreeting(String name) {
    return 'नमस्ते, $name';
  }

  @override
  String get continueLearning => 'सीखना जारी रखें';

  @override
  String get featuredCourses => 'चुने हुए कोर्स';

  @override
  String nextLesson(String title) {
    return 'अगला: $title';
  }

  @override
  String get searchCourses => 'कोर्स खोजें';

  @override
  String get clearSearch => 'खोज साफ़ करें';

  @override
  String get noCoursesMatch => 'आपकी खोज से कोई कोर्स नहीं मिला।';

  @override
  String get enrolledMessage => 'आपका नामांकन हो गया। सीखने की शुभकामनाएँ!';

  @override
  String get shareCourse => 'कोर्स साझा करें';

  @override
  String minutesShort(int count) {
    return '$count मिनट';
  }

  @override
  String get modules => 'मॉड्यूल';

  @override
  String get goToCourse => 'कोर्स पर जाएँ';

  @override
  String get buyOnWebsite => 'वेबसाइट पर खरीदें';

  @override
  String get couponOptional => 'कूपन कोड (वैकल्पिक)';

  @override
  String get pleaseWait => 'कृपया प्रतीक्षा करें…';

  @override
  String get enrolFree => 'मुफ़्त में नामांकन करें';

  @override
  String buyFor(String price) {
    return '₹$price में खरीदें';
  }

  @override
  String get myLearning => 'मेरी पढ़ाई';

  @override
  String get signInToSeeCourses =>
      'अपने कोर्स और प्रगति देखने के लिए साइन इन करें।';

  @override
  String get notEnrolledYet =>
      'आपने अभी तक किसी कोर्स में नामांकन नहीं किया है।';

  @override
  String get browseCourses => 'कोर्स देखें';

  @override
  String get free => 'मुफ़्त';

  @override
  String get freeLower => 'मुफ़्त';

  @override
  String ratedOutOfFive(String rating) {
    return '5 में से $rating रेटिंग';
  }

  @override
  String get loading => 'लोड हो रहा है';

  @override
  String get errorGeneric => 'कुछ गड़बड़ हो गई। कृपया फिर कोशिश करें।';

  @override
  String get tryAgain => 'फिर कोशिश करें';

  @override
  String get deleteAccountQuestion => 'क्या आप अपना खाता हटाना चाहते हैं?';

  @override
  String get deleteAccountBody =>
      'इससे आपकी प्रोफ़ाइल और सीखने की प्रगति हमेशा के लिए हट जाएगी। कानून के अनुसार भुगतान के रिकॉर्ड रखे जाते हैं। इसे वापस नहीं किया जा सकता।';

  @override
  String get deletePasswordLabel =>
      'पासवर्ड (Google या Apple से साइन इन करते हैं तो खाली छोड़ें)';

  @override
  String get keepAccount => 'मेरा खाता रखें';

  @override
  String get deleteAccount => 'खाता हटाएँ';

  @override
  String get accountDeleted => 'आपका खाता हटा दिया गया।';

  @override
  String get deletionUnavailable =>
      'खाता हटाने की सुविधा अभी उपलब्ध नहीं है। सहायता को ईमेल करें, हम इसे हटा देंगे।';

  @override
  String get signInToManageProfile =>
      'अपनी प्रोफ़ाइल संभालने के लिए साइन इन करें।';

  @override
  String get editProfile => 'प्रोफ़ाइल बदलें';

  @override
  String get changePassword => 'पासवर्ड बदलें';

  @override
  String get certificates => 'सर्टिफ़िकेट';

  @override
  String get signOut => 'साइन आउट करें';

  @override
  String profilePhotoOf(String name) {
    return '$name की प्रोफ़ाइल फ़ोटो';
  }

  @override
  String get profileUpdated => 'प्रोफ़ाइल अपडेट हो गई';

  @override
  String get photoUpdated => 'फ़ोटो अपडेट हो गई';

  @override
  String get signInToEditProfile => 'प्रोफ़ाइल बदलने के लिए साइन इन करें।';

  @override
  String get uploading => 'अपलोड हो रहा है…';

  @override
  String get changePhoto => 'फ़ोटो बदलें';

  @override
  String get emailCannotChange => 'आपका ईमेल यहाँ नहीं बदला जा सकता।';

  @override
  String get saving => 'सहेजा जा रहा है…';

  @override
  String get saveChanges => 'बदलाव सहेजें';

  @override
  String get passwordChanged => 'पासवर्ड बदल गया';

  @override
  String get currentPassword => 'मौजूदा पासवर्ड';

  @override
  String get currentPasswordRequired => 'मौजूदा पासवर्ड आवश्यक है';

  @override
  String get newPassword => 'नया पासवर्ड';

  @override
  String get passwordHelper => '8 से 100 अक्षर';

  @override
  String get confirmNewPassword => 'नया पासवर्ड दोबारा लिखें';

  @override
  String get socialNoPassword =>
      'Google या Apple से साइन इन किया और कभी पासवर्ड नहीं बनाया? पासवर्ड बनाने के लिए साइन-इन स्क्रीन पर \"पासवर्ड भूल गए?\" चुनें।';

  @override
  String get passwordResetDone =>
      'पासवर्ड रीसेट हो गया। अपने नए पासवर्ड से साइन इन करें।';

  @override
  String get resetLinkLabel => 'ईमेल में मिला रीसेट लिंक या कोड';

  @override
  String get pasteLinkHint => 'ईमेल का लिंक या उसका कोड पेस्ट करें';

  @override
  String get notifications => 'सूचनाएँ';

  @override
  String get signInToSeeNotifications =>
      'अपनी सूचनाएँ देखने के लिए साइन इन करें।';

  @override
  String get markAllRead => 'सभी पढ़ी हुई करें';

  @override
  String get allCaughtUp => 'आप सब देख चुके हैं।';

  @override
  String get signInToSeeCertificates =>
      'अपने सर्टिफ़िकेट देखने के लिए साइन इन करें।';

  @override
  String get verifyACertificate => 'सर्टिफ़िकेट जाँचें';

  @override
  String get noCertificatesYet =>
      'अपना पहला सर्टिफ़िकेट पाने के लिए कोई कोर्स पूरा करें।';

  @override
  String get downloadOrSharePdf => 'PDF डाउनलोड या साझा करें';

  @override
  String verifyLine(String url) {
    return 'जाँचें: $url';
  }

  @override
  String get enterCertNumber =>
      'CERT-3F9A1B2C4D5E जैसा सर्टिफ़िकेट नंबर दर्ज करें';

  @override
  String get certNumberOrLink => 'सर्टिफ़िकेट नंबर या लिंक';

  @override
  String get verify => 'जाँचें';

  @override
  String get validCertificate => 'मान्य सर्टिफ़िकेट';

  @override
  String get notFound => 'नहीं मिला';

  @override
  String awardedTo(String name) {
    return '$name को प्रदान किया गया';
  }

  @override
  String forCourse(String course) {
    return 'कोर्स: $course';
  }

  @override
  String issuedOn(String date) {
    return 'जारी करने की तारीख़: $date';
  }

  @override
  String get certNotExists =>
      'इस नंबर का कोई सर्टिफ़िकेट नहीं है। नंबर जाँचकर फिर कोशिश करें।';

  @override
  String get courseComplete => 'कोर्स पूरा हुआ';

  @override
  String get youFinished => 'आपने कोर्स पूरा कर लिया!';

  @override
  String certReady(String course) {
    return '$course का आपका सर्टिफ़िकेट तैयार है।';
  }

  @override
  String get preparingCert => 'आपका सर्टिफ़िकेट तैयार हो रहा है…';

  @override
  String get certStillPreparing => 'आपका सर्टिफ़िकेट अभी तैयार हो रहा है।';

  @override
  String get viewCertificate => 'सर्टिफ़िकेट देखें';

  @override
  String shareCompletion(String course) {
    return 'मैंने Dev Flow Academy पर $course पूरा किया!';
  }

  @override
  String get share => 'साझा करें';

  @override
  String get checkAgain => 'फिर जाँचें';

  @override
  String get backToMyLearning => 'मेरी पढ़ाई पर वापस जाएँ';

  @override
  String get course => 'कोर्स';

  @override
  String get startLearning => 'सीखना शुरू करें';

  @override
  String get completed => 'पूरा हुआ';

  @override
  String get lesson => 'पाठ';

  @override
  String get writingSummary => 'सारांश लिखा जा रहा है…';

  @override
  String get askForSummary => 'सारांश माँगें';

  @override
  String get takeTheQuiz => 'क्विज़ दें';

  @override
  String get openFromCourse =>
      'प्रगति दर्ज करने के लिए इस पाठ को उसके कोर्स से खोलें।';

  @override
  String get previous => 'पिछला';

  @override
  String get nextLessonButton => 'अगला पाठ';

  @override
  String get markCompleteContinue => 'पूरा करें और आगे बढ़ें';

  @override
  String get aiSummaryDraft => 'AI सारांश (मसौदा, अभी जाँचा नहीं गया)';

  @override
  String get summary => 'सारांश';

  @override
  String get lessonTypeVideo => 'वीडियो';

  @override
  String get lessonTypeQuiz => 'क्विज़';

  @override
  String get lessonTypeCode => 'कोड';

  @override
  String get lessonTypeDocument => 'दस्तावेज़';

  @override
  String get lessonTypeReading => 'पढ़ना';

  @override
  String passMark(int percent) {
    return 'उत्तीर्ण अंक: $percent%';
  }

  @override
  String attemptsAllowed(int count) {
    return 'अनुमत प्रयास: $count';
  }

  @override
  String suggestedTime(int count) {
    return 'सुझाया गया समय: $count मिनट';
  }

  @override
  String get shortAnswerNote =>
      'छोटे उत्तर वाले प्रश्न अपने-आप नहीं जाँचे जाते और गलत गिने जाते हैं।';

  @override
  String get starting => 'शुरू हो रहा है…';

  @override
  String get startQuiz => 'क्विज़ शुरू करें';

  @override
  String get selectAllThatApply => 'सभी सही विकल्प चुनें';

  @override
  String get yourAnswer => 'आपका उत्तर';

  @override
  String get submitting => 'जमा हो रहा है…';

  @override
  String submitUnanswered(int count) {
    return 'जमा करें ($count अनुत्तरित)';
  }

  @override
  String get submitAnswers => 'उत्तर जमा करें';

  @override
  String passedMark(int percent) {
    return 'उत्तीर्ण (उत्तीर्ण अंक $percent%)';
  }

  @override
  String notPassedMark(int percent) {
    return 'अभी उत्तीर्ण नहीं (उत्तीर्ण अंक $percent%)';
  }

  @override
  String pointsOf(num score, num max) {
    return '$max में से $score अंक';
  }

  @override
  String get continueLabel => 'जारी रखें';

  @override
  String get maintenanceTitle => 'हम जल्द वापस आएँगे';

  @override
  String get maintenanceBody =>
      'Dev Flow Academy रखरखाव के लिए बंद है। कृपया थोड़ी देर बाद फिर कोशिश करें।';

  @override
  String get updateRequired => 'अपडेट ज़रूरी है';

  @override
  String get updateBody =>
      'सीखना जारी रखने के लिए कृपया Dev Flow Academy अपडेट करें।';

  @override
  String get update => 'अपडेट करें';

  @override
  String get paymentConfirmed =>
      'आपका भुगतान पक्का हो गया। आपका नामांकन हो गया है।';

  @override
  String get sessionExpired =>
      'आपका सत्र समाप्त हो गया। कृपया फिर साइन इन करें।';

  @override
  String get imageUnavailable => 'फ़ोटो उपलब्ध नहीं';

  @override
  String get openAttachment => 'अटैचमेंट खोलें';

  @override
  String get interactiveContent => 'इंटरैक्टिव सामग्री';

  @override
  String get bestOnWeb => 'यह हिस्सा वेब पर बेहतर दिखता है।';

  @override
  String get copyCode => 'कोड कॉपी करें';

  @override
  String get copied => 'कॉपी हो गया';

  @override
  String get watchVideo => 'वीडियो देखें';

  @override
  String get errorOffline =>
      'इंटरनेट नहीं है। अपना इंटरनेट जाँचकर फिर कोशिश करें।';

  @override
  String get errorRateLimited =>
      'बहुत ज़्यादा अनुरोध हो गए। कृपया थोड़ी देर बाद फिर कोशिश करें।';

  @override
  String get errorBadCredentials => 'ईमेल या पासवर्ड गलत है।';

  @override
  String get errorAccountLocked =>
      'यह खाता बंद या निष्क्रिय है। कृपया सहायता से संपर्क करें।';

  @override
  String get errorPhotoUpload =>
      'हम वह फ़ोटो अपलोड नहीं कर सके। 5 MB से छोटी JPG, PNG, WebP या GIF फ़ोटो चुनें।';

  @override
  String get errorGoogleSignIn => 'Google से साइन इन नहीं हो सका।';

  @override
  String get errorAppleSignIn => 'Apple से साइन इन नहीं हो सका।';

  @override
  String get errorNoQuiz => 'इस पाठ में अभी कोई क्विज़ नहीं है।';

  @override
  String get errorEnrollForQuiz =>
      'क्विज़ देने के लिए इस कोर्स में नामांकन करें।';

  @override
  String get errorAvatarType => 'JPG, PNG, WebP या GIF फ़ोटो चुनें।';

  @override
  String get errorAvatarTooBig =>
      'वह फ़ोटो 5 MB से बड़ी है। कोई छोटी फ़ोटो चुनें।';

  @override
  String get errorAvatarEmpty => 'वह फ़ाइल खाली है।';

  @override
  String get aboutCourse => 'इस कोर्स के बारे में';

  @override
  String learnersCount(int count) {
    return '$count शिक्षार्थी';
  }

  @override
  String reviewsCount(int count) {
    return '$count समीक्षाएँ';
  }

  @override
  String questionNOfTotal(int n, int total) {
    return 'प्रश्न $n / $total';
  }

  @override
  String get nextQuestion => 'आगे';

  @override
  String get yourAttempts => 'आपके प्रयास';

  @override
  String attemptsUsedOf(int used, int max) {
    return 'उपयोग किए गए प्रयास: $used / $max';
  }

  @override
  String get noAttemptsLeft => 'कोई प्रयास शेष नहीं';

  @override
  String get attemptPassed => 'उत्तीर्ण';

  @override
  String get attemptFailed => 'उत्तीर्ण नहीं';

  @override
  String yourAnswerIs(String answer) {
    return 'आपका उत्तर: $answer';
  }

  @override
  String correctAnswerIs(String answer) {
    return 'सही उत्तर: $answer';
  }

  @override
  String get notAnswered => 'उत्तर नहीं दिया';

  @override
  String get backToAttempts => 'प्रयासों पर वापस';

  @override
  String get filterAndSort => 'फ़िल्टर और क्रम';

  @override
  String get priceLabel => 'मूल्य';

  @override
  String get priceAll => 'सभी';

  @override
  String get priceFree => 'मुफ़्त';

  @override
  String get pricePaid => 'सशुल्क';

  @override
  String get levelLabel => 'स्तर';

  @override
  String get levelBeginner => 'शुरुआती';

  @override
  String get levelIntermediate => 'मध्यम';

  @override
  String get levelAdvanced => 'उन्नत';

  @override
  String get sortLabel => 'क्रमबद्ध करें';

  @override
  String get sortNewest => 'नवीनतम';

  @override
  String get sortTopRated => 'सर्वोच्च रेटिंग';

  @override
  String get sortPopular => 'सबसे लोकप्रिय';

  @override
  String get sortPriceLow => 'मूल्य: कम से अधिक';

  @override
  String get sortPriceHigh => 'मूल्य: अधिक से कम';

  @override
  String get resetFilters => 'रीसेट';

  @override
  String get showResults => 'हो गया';

  @override
  String get tabAll => 'सभी';

  @override
  String get tabInProgress => 'जारी';

  @override
  String get tabCompleted => 'पूर्ण';

  @override
  String moreInCategory(String category) {
    return '$category में और';
  }

  @override
  String get savedCourses => 'सहेजे गए कोर्स';

  @override
  String get saveCourse => 'कोर्स सहेजें';

  @override
  String get removeSaved => 'सहेजे गए से हटाएँ';

  @override
  String get noSavedCourses =>
      'अभी कुछ सहेजा नहीं गया। किसी कोर्स पर बुकमार्क दबाएँ।';

  @override
  String get savedOnDeviceNote => 'केवल इसी डिवाइस पर सहेजा गया।';

  @override
  String get noneInTab => 'यहाँ अभी कोई कोर्स नहीं।';

  @override
  String get sharePdf => 'PDF साझा करें';

  @override
  String get shareImage => 'इमेज के रूप में साझा करें';

  @override
  String get addToLinkedIn => 'LinkedIn में जोड़ें';

  @override
  String get openCertificate => 'प्रमाणपत्र देखें';

  @override
  String get dashboard => 'डैशबोर्ड';

  @override
  String get statEnrolled => 'नामांकित';

  @override
  String get statCertificates => 'प्रमाणपत्र';

  @override
  String get overallProgress => 'कुल प्रगति';

  @override
  String get recentCertificates => 'हाल के प्रमाणपत्र';

  @override
  String get viewAll => 'सभी देखें';

  @override
  String get noActivityYet =>
      'अपनी प्रगति देखने के लिए किसी कोर्स में नामांकन करें।';
}
