// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_l10n.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppL10nEn extends AppL10n {
  AppL10nEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Dev Flow Academy';

  @override
  String get navHome => 'Home';

  @override
  String get navExplore => 'Explore';

  @override
  String get navLearning => 'Learning';

  @override
  String get navAlerts => 'Alerts';

  @override
  String get navProfile => 'Profile';

  @override
  String get welcomeTitle => 'Welcome to Dev Flow Academy';

  @override
  String get welcomeSubtitle => 'Practical courses for working developers.';

  @override
  String get welcomeLearnTitle => 'Learn by doing';

  @override
  String get welcomeLearnBody => 'Short lessons, quizzes and projects.';

  @override
  String get welcomeCertTitle => 'Earn certificates';

  @override
  String get welcomeCertBody =>
      'Finish a course and get a verifiable certificate.';

  @override
  String get welcomeBrowseTitle => 'Browse freely';

  @override
  String get welcomeBrowseBody =>
      'Look around first; sign in only when you enrol.';

  @override
  String get welcomeBrowse => 'Browse courses';

  @override
  String get welcomeCreate => 'Create account';

  @override
  String get welcomeHaveAccount => 'I already have an account';

  @override
  String get signIn => 'Sign in';

  @override
  String get signingIn => 'Signing in…';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get firstName => 'First name';

  @override
  String get lastName => 'Last name';

  @override
  String get forgotPasswordQuestion => 'Forgot password?';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get continueWithApple => 'Continue with Apple';

  @override
  String get newHereCreate => 'New here? Create an account';

  @override
  String get createAccount => 'Create account';

  @override
  String get creating => 'Creating…';

  @override
  String get resetPassword => 'Reset password';

  @override
  String get resetLinkSent =>
      'If that email has an account, we have sent a reset link. It works once and expires in 30 minutes.';

  @override
  String get haveTheLink => 'I have the link';

  @override
  String get sendAgain => 'Send it again';

  @override
  String get sending => 'Sending…';

  @override
  String get sendResetLink => 'Send reset link';

  @override
  String get validEmail => 'Enter a valid email';

  @override
  String minChars(int count) {
    return 'Use at least $count characters';
  }

  @override
  String maxChars(int count) {
    return 'Use $count characters or fewer';
  }

  @override
  String get fieldRequired => 'This field is required';

  @override
  String get passwordRequired => 'Password is required';

  @override
  String get passwordsDontMatch => 'Passwords do not match';

  @override
  String get settings => 'Settings';

  @override
  String get appearance => 'Appearance';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System default';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageHindi => 'हिन्दी';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get openSourceLicences => 'Open source licences';

  @override
  String get version => 'Version';

  @override
  String homeGreeting(String name) {
    return 'Hi, $name';
  }

  @override
  String get continueLearning => 'Continue learning';

  @override
  String get featuredCourses => 'Featured courses';

  @override
  String nextLesson(String title) {
    return 'Next: $title';
  }

  @override
  String get searchCourses => 'Search courses';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get noCoursesMatch => 'No courses match your search.';

  @override
  String get enrolledMessage => 'You are enrolled. Happy learning!';

  @override
  String get shareCourse => 'Share course';

  @override
  String minutesShort(int count) {
    return '$count min';
  }

  @override
  String get modules => 'Modules';

  @override
  String get goToCourse => 'Go to course';

  @override
  String get buyOnWebsite => 'Buy on the website';

  @override
  String get couponOptional => 'Coupon code (optional)';

  @override
  String get pleaseWait => 'Please wait…';

  @override
  String get enrolFree => 'Enrol for free';

  @override
  String buyFor(String price) {
    return 'Buy for ₹$price';
  }

  @override
  String get myLearning => 'My learning';

  @override
  String get signInToSeeCourses => 'Sign in to see your courses and progress.';

  @override
  String get notEnrolledYet => 'You have not enrolled in a course yet.';

  @override
  String get browseCourses => 'Browse courses';

  @override
  String get free => 'Free';

  @override
  String get freeLower => 'free';

  @override
  String ratedOutOfFive(String rating) {
    return 'rated $rating out of 5';
  }

  @override
  String get loading => 'Loading';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get tryAgain => 'Try again';
}
