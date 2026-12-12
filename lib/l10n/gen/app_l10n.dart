import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_l10n_en.dart';
import 'app_l10n_hi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppL10n
/// returned by `AppL10n.of(context)`.
///
/// Applications need to include `AppL10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_l10n.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppL10n.localizationsDelegates,
///   supportedLocales: AppL10n.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppL10n.supportedLocales
/// property.
abstract class AppL10n {
  AppL10n(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppL10n of(BuildContext context) {
    return Localizations.of<AppL10n>(context, AppL10n)!;
  }

  static const LocalizationsDelegate<AppL10n> delegate = _AppL10nDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Dev Flow Academy'**
  String get appName;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navExplore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get navExplore;

  /// No description provided for @navLearning.
  ///
  /// In en, this message translates to:
  /// **'Learning'**
  String get navLearning;

  /// No description provided for @navAlerts.
  ///
  /// In en, this message translates to:
  /// **'Alerts'**
  String get navAlerts;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Dev Flow Academy'**
  String get welcomeTitle;

  /// No description provided for @welcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Practical courses for working developers.'**
  String get welcomeSubtitle;

  /// No description provided for @welcomeLearnTitle.
  ///
  /// In en, this message translates to:
  /// **'Learn by doing'**
  String get welcomeLearnTitle;

  /// No description provided for @welcomeLearnBody.
  ///
  /// In en, this message translates to:
  /// **'Short lessons, quizzes and projects.'**
  String get welcomeLearnBody;

  /// No description provided for @welcomeCertTitle.
  ///
  /// In en, this message translates to:
  /// **'Earn certificates'**
  String get welcomeCertTitle;

  /// No description provided for @welcomeCertBody.
  ///
  /// In en, this message translates to:
  /// **'Finish a course and get a verifiable certificate.'**
  String get welcomeCertBody;

  /// No description provided for @welcomeBrowseTitle.
  ///
  /// In en, this message translates to:
  /// **'Browse freely'**
  String get welcomeBrowseTitle;

  /// No description provided for @welcomeBrowseBody.
  ///
  /// In en, this message translates to:
  /// **'Look around first; sign in only when you enrol.'**
  String get welcomeBrowseBody;

  /// No description provided for @welcomeBrowse.
  ///
  /// In en, this message translates to:
  /// **'Browse courses'**
  String get welcomeBrowse;

  /// No description provided for @welcomeCreate.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get welcomeCreate;

  /// No description provided for @welcomeHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'I already have an account'**
  String get welcomeHaveAccount;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signingIn.
  ///
  /// In en, this message translates to:
  /// **'Signing in…'**
  String get signingIn;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @firstName.
  ///
  /// In en, this message translates to:
  /// **'First name'**
  String get firstName;

  /// No description provided for @lastName.
  ///
  /// In en, this message translates to:
  /// **'Last name'**
  String get lastName;

  /// No description provided for @forgotPasswordQuestion.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPasswordQuestion;

  /// No description provided for @continueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// No description provided for @continueWithApple.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get continueWithApple;

  /// No description provided for @newHereCreate.
  ///
  /// In en, this message translates to:
  /// **'New here? Create an account'**
  String get newHereCreate;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @creating.
  ///
  /// In en, this message translates to:
  /// **'Creating…'**
  String get creating;

  /// No description provided for @resetPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetPassword;

  /// No description provided for @resetLinkSent.
  ///
  /// In en, this message translates to:
  /// **'If that email has an account, we have sent a reset link. It works once and expires in 30 minutes.'**
  String get resetLinkSent;

  /// No description provided for @haveTheLink.
  ///
  /// In en, this message translates to:
  /// **'I have the link'**
  String get haveTheLink;

  /// No description provided for @sendAgain.
  ///
  /// In en, this message translates to:
  /// **'Send it again'**
  String get sendAgain;

  /// No description provided for @sending.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get sending;

  /// No description provided for @sendResetLink.
  ///
  /// In en, this message translates to:
  /// **'Send reset link'**
  String get sendResetLink;

  /// No description provided for @validEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get validEmail;

  /// Shortest allowed length
  ///
  /// In en, this message translates to:
  /// **'Use at least {count} characters'**
  String minChars(int count);

  /// Longest allowed length
  ///
  /// In en, this message translates to:
  /// **'Use {count} characters or fewer'**
  String maxChars(int count);

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get fieldRequired;

  /// No description provided for @passwordRequired.
  ///
  /// In en, this message translates to:
  /// **'Password is required'**
  String get passwordRequired;

  /// No description provided for @passwordsDontMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get passwordsDontMatch;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get languageSystem;

  /// Always shown in its own language
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// Always shown in its own language
  ///
  /// In en, this message translates to:
  /// **'हिन्दी'**
  String get languageHindi;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @openSourceLicences.
  ///
  /// In en, this message translates to:
  /// **'Open source licences'**
  String get openSourceLicences;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get version;

  /// No description provided for @homeGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hi, {name}'**
  String homeGreeting(String name);

  /// No description provided for @continueLearning.
  ///
  /// In en, this message translates to:
  /// **'Continue learning'**
  String get continueLearning;

  /// No description provided for @featuredCourses.
  ///
  /// In en, this message translates to:
  /// **'Featured courses'**
  String get featuredCourses;

  /// No description provided for @nextLesson.
  ///
  /// In en, this message translates to:
  /// **'Next: {title}'**
  String nextLesson(String title);

  /// No description provided for @searchCourses.
  ///
  /// In en, this message translates to:
  /// **'Search courses'**
  String get searchCourses;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @noCoursesMatch.
  ///
  /// In en, this message translates to:
  /// **'No courses match your search.'**
  String get noCoursesMatch;

  /// No description provided for @enrolledMessage.
  ///
  /// In en, this message translates to:
  /// **'You are enrolled. Happy learning!'**
  String get enrolledMessage;

  /// No description provided for @shareCourse.
  ///
  /// In en, this message translates to:
  /// **'Share course'**
  String get shareCourse;

  /// No description provided for @minutesShort.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String minutesShort(int count);

  /// No description provided for @modules.
  ///
  /// In en, this message translates to:
  /// **'Modules'**
  String get modules;

  /// No description provided for @goToCourse.
  ///
  /// In en, this message translates to:
  /// **'Go to course'**
  String get goToCourse;

  /// No description provided for @buyOnWebsite.
  ///
  /// In en, this message translates to:
  /// **'Buy on the website'**
  String get buyOnWebsite;

  /// No description provided for @couponOptional.
  ///
  /// In en, this message translates to:
  /// **'Coupon code (optional)'**
  String get couponOptional;

  /// No description provided for @pleaseWait.
  ///
  /// In en, this message translates to:
  /// **'Please wait…'**
  String get pleaseWait;

  /// No description provided for @enrolFree.
  ///
  /// In en, this message translates to:
  /// **'Enrol for free'**
  String get enrolFree;

  /// No description provided for @buyFor.
  ///
  /// In en, this message translates to:
  /// **'Buy for ₹{price}'**
  String buyFor(String price);

  /// No description provided for @myLearning.
  ///
  /// In en, this message translates to:
  /// **'My learning'**
  String get myLearning;

  /// No description provided for @signInToSeeCourses.
  ///
  /// In en, this message translates to:
  /// **'Sign in to see your courses and progress.'**
  String get signInToSeeCourses;

  /// No description provided for @notEnrolledYet.
  ///
  /// In en, this message translates to:
  /// **'You have not enrolled in a course yet.'**
  String get notEnrolledYet;

  /// No description provided for @browseCourses.
  ///
  /// In en, this message translates to:
  /// **'Browse courses'**
  String get browseCourses;

  /// No description provided for @free.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get free;

  /// No description provided for @freeLower.
  ///
  /// In en, this message translates to:
  /// **'free'**
  String get freeLower;

  /// No description provided for @ratedOutOfFive.
  ///
  /// In en, this message translates to:
  /// **'rated {rating} out of 5'**
  String ratedOutOfFive(String rating);

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorGeneric;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @deleteAccountQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteAccountQuestion;

  /// No description provided for @deleteAccountBody.
  ///
  /// In en, this message translates to:
  /// **'This permanently removes your profile and learning progress. Payment records are kept as the law requires. This cannot be undone.'**
  String get deleteAccountBody;

  /// No description provided for @deletePasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password (leave empty if you use Google or Apple)'**
  String get deletePasswordLabel;

  /// No description provided for @keepAccount.
  ///
  /// In en, this message translates to:
  /// **'Keep my account'**
  String get keepAccount;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccount;

  /// No description provided for @accountDeleted.
  ///
  /// In en, this message translates to:
  /// **'Your account was deleted.'**
  String get accountDeleted;

  /// No description provided for @deletionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Account deletion is not available yet. Email support and we will remove it.'**
  String get deletionUnavailable;

  /// No description provided for @signInToManageProfile.
  ///
  /// In en, this message translates to:
  /// **'Sign in to manage your profile.'**
  String get signInToManageProfile;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @certificates.
  ///
  /// In en, this message translates to:
  /// **'Certificates'**
  String get certificates;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @profilePhotoOf.
  ///
  /// In en, this message translates to:
  /// **'Profile photo of {name}'**
  String profilePhotoOf(String name);

  /// No description provided for @profileUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile updated'**
  String get profileUpdated;

  /// No description provided for @photoUpdated.
  ///
  /// In en, this message translates to:
  /// **'Photo updated'**
  String get photoUpdated;

  /// No description provided for @signInToEditProfile.
  ///
  /// In en, this message translates to:
  /// **'Sign in to edit your profile.'**
  String get signInToEditProfile;

  /// No description provided for @uploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading…'**
  String get uploading;

  /// No description provided for @changePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get changePhoto;

  /// No description provided for @emailCannotChange.
  ///
  /// In en, this message translates to:
  /// **'Your email cannot be changed here.'**
  String get emailCannotChange;

  /// No description provided for @saving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get saving;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChanges;

  /// No description provided for @passwordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password changed'**
  String get passwordChanged;

  /// No description provided for @currentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPassword;

  /// No description provided for @currentPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Current password is required'**
  String get currentPasswordRequired;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @passwordHelper.
  ///
  /// In en, this message translates to:
  /// **'8 to 100 characters'**
  String get passwordHelper;

  /// No description provided for @confirmNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get confirmNewPassword;

  /// No description provided for @socialNoPassword.
  ///
  /// In en, this message translates to:
  /// **'Signed in with Google or Apple and never set a password? Use \"Forgot password\" on the sign-in screen to create one.'**
  String get socialNoPassword;

  /// No description provided for @passwordResetDone.
  ///
  /// In en, this message translates to:
  /// **'Password reset. Sign in with your new password.'**
  String get passwordResetDone;

  /// No description provided for @resetLinkLabel.
  ///
  /// In en, this message translates to:
  /// **'Reset link or code from your email'**
  String get resetLinkLabel;

  /// No description provided for @pasteLinkHint.
  ///
  /// In en, this message translates to:
  /// **'Paste the link from the email, or its code'**
  String get pasteLinkHint;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @signInToSeeNotifications.
  ///
  /// In en, this message translates to:
  /// **'Sign in to see your notifications.'**
  String get signInToSeeNotifications;

  /// No description provided for @markAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get markAllRead;

  /// No description provided for @allCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'You are all caught up.'**
  String get allCaughtUp;

  /// No description provided for @signInToSeeCertificates.
  ///
  /// In en, this message translates to:
  /// **'Sign in to see your certificates.'**
  String get signInToSeeCertificates;

  /// No description provided for @verifyACertificate.
  ///
  /// In en, this message translates to:
  /// **'Verify a certificate'**
  String get verifyACertificate;

  /// No description provided for @noCertificatesYet.
  ///
  /// In en, this message translates to:
  /// **'Finish a course to earn your first certificate.'**
  String get noCertificatesYet;

  /// No description provided for @downloadOrSharePdf.
  ///
  /// In en, this message translates to:
  /// **'Download or share PDF'**
  String get downloadOrSharePdf;

  /// No description provided for @verifyLine.
  ///
  /// In en, this message translates to:
  /// **'Verify: {url}'**
  String verifyLine(String url);

  /// No description provided for @enterCertNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a certificate number like CERT-3F9A1B2C4D5E'**
  String get enterCertNumber;

  /// No description provided for @certNumberOrLink.
  ///
  /// In en, this message translates to:
  /// **'Certificate number or link'**
  String get certNumberOrLink;

  /// No description provided for @verify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verify;

  /// No description provided for @validCertificate.
  ///
  /// In en, this message translates to:
  /// **'Valid certificate'**
  String get validCertificate;

  /// No description provided for @notFound.
  ///
  /// In en, this message translates to:
  /// **'Not found'**
  String get notFound;

  /// No description provided for @awardedTo.
  ///
  /// In en, this message translates to:
  /// **'Awarded to {name}'**
  String awardedTo(String name);

  /// No description provided for @forCourse.
  ///
  /// In en, this message translates to:
  /// **'For {course}'**
  String forCourse(String course);

  /// No description provided for @issuedOn.
  ///
  /// In en, this message translates to:
  /// **'Issued {date}'**
  String issuedOn(String date);

  /// No description provided for @certNotExists.
  ///
  /// In en, this message translates to:
  /// **'No certificate with this number exists. Check it and try again.'**
  String get certNotExists;

  /// No description provided for @courseComplete.
  ///
  /// In en, this message translates to:
  /// **'Course complete'**
  String get courseComplete;

  /// No description provided for @youFinished.
  ///
  /// In en, this message translates to:
  /// **'You finished the course!'**
  String get youFinished;

  /// No description provided for @certReady.
  ///
  /// In en, this message translates to:
  /// **'Your certificate for {course} is ready.'**
  String certReady(String course);

  /// No description provided for @preparingCert.
  ///
  /// In en, this message translates to:
  /// **'Preparing your certificate…'**
  String get preparingCert;

  /// No description provided for @certStillPreparing.
  ///
  /// In en, this message translates to:
  /// **'Your certificate is still being prepared.'**
  String get certStillPreparing;

  /// No description provided for @viewCertificate.
  ///
  /// In en, this message translates to:
  /// **'View certificate'**
  String get viewCertificate;

  /// No description provided for @shareCompletion.
  ///
  /// In en, this message translates to:
  /// **'I completed {course} on Dev Flow Academy!'**
  String shareCompletion(String course);

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @checkAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get checkAgain;

  /// No description provided for @backToMyLearning.
  ///
  /// In en, this message translates to:
  /// **'Back to my learning'**
  String get backToMyLearning;

  /// No description provided for @course.
  ///
  /// In en, this message translates to:
  /// **'Course'**
  String get course;

  /// No description provided for @startLearning.
  ///
  /// In en, this message translates to:
  /// **'Start learning'**
  String get startLearning;

  /// No description provided for @completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// No description provided for @lesson.
  ///
  /// In en, this message translates to:
  /// **'Lesson'**
  String get lesson;

  /// No description provided for @writingSummary.
  ///
  /// In en, this message translates to:
  /// **'Writing summary…'**
  String get writingSummary;

  /// No description provided for @askForSummary.
  ///
  /// In en, this message translates to:
  /// **'Ask for a summary'**
  String get askForSummary;

  /// No description provided for @takeTheQuiz.
  ///
  /// In en, this message translates to:
  /// **'Take the quiz'**
  String get takeTheQuiz;

  /// No description provided for @openFromCourse.
  ///
  /// In en, this message translates to:
  /// **'Open this lesson from its course to track your progress.'**
  String get openFromCourse;

  /// No description provided for @previous.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previous;

  /// No description provided for @nextLessonButton.
  ///
  /// In en, this message translates to:
  /// **'Next lesson'**
  String get nextLessonButton;

  /// No description provided for @markCompleteContinue.
  ///
  /// In en, this message translates to:
  /// **'Mark complete & continue'**
  String get markCompleteContinue;

  /// No description provided for @aiSummaryDraft.
  ///
  /// In en, this message translates to:
  /// **'AI summary (draft, not yet reviewed)'**
  String get aiSummaryDraft;

  /// No description provided for @summary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get summary;

  /// No description provided for @lessonTypeVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get lessonTypeVideo;

  /// No description provided for @lessonTypeQuiz.
  ///
  /// In en, this message translates to:
  /// **'Quiz'**
  String get lessonTypeQuiz;

  /// No description provided for @lessonTypeCode.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get lessonTypeCode;

  /// No description provided for @lessonTypeDocument.
  ///
  /// In en, this message translates to:
  /// **'Document'**
  String get lessonTypeDocument;

  /// No description provided for @lessonTypeReading.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get lessonTypeReading;

  /// No description provided for @passMark.
  ///
  /// In en, this message translates to:
  /// **'Pass mark: {percent}%'**
  String passMark(int percent);

  /// No description provided for @attemptsAllowed.
  ///
  /// In en, this message translates to:
  /// **'Attempts allowed: {count}'**
  String attemptsAllowed(int count);

  /// No description provided for @suggestedTime.
  ///
  /// In en, this message translates to:
  /// **'Suggested time: {count} min'**
  String suggestedTime(int count);

  /// No description provided for @shortAnswerNote.
  ///
  /// In en, this message translates to:
  /// **'Short-answer questions are not marked automatically and count as incorrect.'**
  String get shortAnswerNote;

  /// No description provided for @starting.
  ///
  /// In en, this message translates to:
  /// **'Starting…'**
  String get starting;

  /// No description provided for @startQuiz.
  ///
  /// In en, this message translates to:
  /// **'Start quiz'**
  String get startQuiz;

  /// No description provided for @selectAllThatApply.
  ///
  /// In en, this message translates to:
  /// **'Select all that apply'**
  String get selectAllThatApply;

  /// No description provided for @yourAnswer.
  ///
  /// In en, this message translates to:
  /// **'Your answer'**
  String get yourAnswer;

  /// No description provided for @submitting.
  ///
  /// In en, this message translates to:
  /// **'Submitting…'**
  String get submitting;

  /// No description provided for @submitUnanswered.
  ///
  /// In en, this message translates to:
  /// **'Submit ({count} unanswered)'**
  String submitUnanswered(int count);

  /// No description provided for @submitAnswers.
  ///
  /// In en, this message translates to:
  /// **'Submit answers'**
  String get submitAnswers;

  /// No description provided for @passedMark.
  ///
  /// In en, this message translates to:
  /// **'Passed (pass mark {percent}%)'**
  String passedMark(int percent);

  /// No description provided for @notPassedMark.
  ///
  /// In en, this message translates to:
  /// **'Not passed yet (pass mark {percent}%)'**
  String notPassedMark(int percent);

  /// No description provided for @pointsOf.
  ///
  /// In en, this message translates to:
  /// **'{score} of {max} points'**
  String pointsOf(num score, num max);

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @maintenanceTitle.
  ///
  /// In en, this message translates to:
  /// **'We will be right back'**
  String get maintenanceTitle;

  /// No description provided for @maintenanceBody.
  ///
  /// In en, this message translates to:
  /// **'Dev Flow Academy is down for maintenance. Please try again soon.'**
  String get maintenanceBody;

  /// No description provided for @updateRequired.
  ///
  /// In en, this message translates to:
  /// **'Update required'**
  String get updateRequired;

  /// No description provided for @updateBody.
  ///
  /// In en, this message translates to:
  /// **'Please update Dev Flow Academy to keep learning.'**
  String get updateBody;

  /// No description provided for @update.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get update;

  /// No description provided for @paymentConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Your payment is confirmed. You are enrolled.'**
  String get paymentConfirmed;

  /// No description provided for @sessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session expired. Please sign in again.'**
  String get sessionExpired;

  /// No description provided for @imageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Image unavailable'**
  String get imageUnavailable;

  /// No description provided for @openAttachment.
  ///
  /// In en, this message translates to:
  /// **'Open attachment'**
  String get openAttachment;

  /// No description provided for @interactiveContent.
  ///
  /// In en, this message translates to:
  /// **'Interactive content'**
  String get interactiveContent;

  /// No description provided for @bestOnWeb.
  ///
  /// In en, this message translates to:
  /// **'This part is best viewed on the web.'**
  String get bestOnWeb;

  /// No description provided for @copyCode.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get copyCode;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @watchVideo.
  ///
  /// In en, this message translates to:
  /// **'Watch video'**
  String get watchVideo;

  /// No description provided for @errorOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection. Check your internet and try again.'**
  String get errorOffline;

  /// No description provided for @errorRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many requests. Please try again in a moment.'**
  String get errorRateLimited;

  /// No description provided for @errorBadCredentials.
  ///
  /// In en, this message translates to:
  /// **'Email or password is incorrect.'**
  String get errorBadCredentials;

  /// No description provided for @errorAccountLocked.
  ///
  /// In en, this message translates to:
  /// **'This account is locked or inactive. Please contact support.'**
  String get errorAccountLocked;

  /// No description provided for @errorPhotoUpload.
  ///
  /// In en, this message translates to:
  /// **'We could not upload that photo. Use a JPG, PNG, WebP or GIF under 5 MB.'**
  String get errorPhotoUpload;

  /// No description provided for @errorGoogleSignIn.
  ///
  /// In en, this message translates to:
  /// **'Google sign-in failed.'**
  String get errorGoogleSignIn;

  /// No description provided for @errorAppleSignIn.
  ///
  /// In en, this message translates to:
  /// **'Apple sign-in failed.'**
  String get errorAppleSignIn;

  /// No description provided for @errorNoQuiz.
  ///
  /// In en, this message translates to:
  /// **'This lesson has no quiz yet.'**
  String get errorNoQuiz;

  /// No description provided for @errorEnrollForQuiz.
  ///
  /// In en, this message translates to:
  /// **'Enroll in this course to take the quiz.'**
  String get errorEnrollForQuiz;

  /// No description provided for @errorAvatarType.
  ///
  /// In en, this message translates to:
  /// **'Choose a JPG, PNG, WebP or GIF image.'**
  String get errorAvatarType;

  /// No description provided for @errorAvatarTooBig.
  ///
  /// In en, this message translates to:
  /// **'That photo is over 5 MB. Choose a smaller one.'**
  String get errorAvatarTooBig;

  /// No description provided for @errorAvatarEmpty.
  ///
  /// In en, this message translates to:
  /// **'That file is empty.'**
  String get errorAvatarEmpty;

  /// No description provided for @aboutCourse.
  ///
  /// In en, this message translates to:
  /// **'About this course'**
  String get aboutCourse;

  /// No description provided for @learnersCount.
  ///
  /// In en, this message translates to:
  /// **'{count} learners'**
  String learnersCount(int count);

  /// No description provided for @reviewsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} reviews'**
  String reviewsCount(int count);

  /// No description provided for @questionNOfTotal.
  ///
  /// In en, this message translates to:
  /// **'Question {n} of {total}'**
  String questionNOfTotal(int n, int total);

  /// No description provided for @nextQuestion.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get nextQuestion;

  /// No description provided for @yourAttempts.
  ///
  /// In en, this message translates to:
  /// **'Your attempts'**
  String get yourAttempts;

  /// No description provided for @attemptsUsedOf.
  ///
  /// In en, this message translates to:
  /// **'Attempts used: {used} of {max}'**
  String attemptsUsedOf(int used, int max);

  /// No description provided for @noAttemptsLeft.
  ///
  /// In en, this message translates to:
  /// **'No attempts left'**
  String get noAttemptsLeft;

  /// No description provided for @attemptPassed.
  ///
  /// In en, this message translates to:
  /// **'Passed'**
  String get attemptPassed;

  /// No description provided for @attemptFailed.
  ///
  /// In en, this message translates to:
  /// **'Not passed'**
  String get attemptFailed;

  /// No description provided for @yourAnswerIs.
  ///
  /// In en, this message translates to:
  /// **'Your answer: {answer}'**
  String yourAnswerIs(String answer);

  /// No description provided for @correctAnswerIs.
  ///
  /// In en, this message translates to:
  /// **'Correct answer: {answer}'**
  String correctAnswerIs(String answer);

  /// No description provided for @notAnswered.
  ///
  /// In en, this message translates to:
  /// **'Not answered'**
  String get notAnswered;

  /// No description provided for @backToAttempts.
  ///
  /// In en, this message translates to:
  /// **'Back to attempts'**
  String get backToAttempts;

  /// No description provided for @filterAndSort.
  ///
  /// In en, this message translates to:
  /// **'Filter and sort'**
  String get filterAndSort;

  /// No description provided for @priceLabel.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get priceLabel;

  /// No description provided for @priceAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get priceAll;

  /// No description provided for @priceFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get priceFree;

  /// No description provided for @pricePaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get pricePaid;

  /// No description provided for @levelLabel.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get levelLabel;

  /// No description provided for @levelBeginner.
  ///
  /// In en, this message translates to:
  /// **'Beginner'**
  String get levelBeginner;

  /// No description provided for @levelIntermediate.
  ///
  /// In en, this message translates to:
  /// **'Intermediate'**
  String get levelIntermediate;

  /// No description provided for @levelAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get levelAdvanced;

  /// No description provided for @sortLabel.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get sortLabel;

  /// No description provided for @sortNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest'**
  String get sortNewest;

  /// No description provided for @sortTopRated.
  ///
  /// In en, this message translates to:
  /// **'Top rated'**
  String get sortTopRated;

  /// No description provided for @sortPopular.
  ///
  /// In en, this message translates to:
  /// **'Most popular'**
  String get sortPopular;

  /// No description provided for @sortPriceLow.
  ///
  /// In en, this message translates to:
  /// **'Price: low to high'**
  String get sortPriceLow;

  /// No description provided for @sortPriceHigh.
  ///
  /// In en, this message translates to:
  /// **'Price: high to low'**
  String get sortPriceHigh;

  /// No description provided for @resetFilters.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get resetFilters;

  /// No description provided for @showResults.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get showResults;

  /// No description provided for @tabAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get tabAll;

  /// No description provided for @tabInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get tabInProgress;

  /// No description provided for @tabCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get tabCompleted;

  /// No description provided for @moreInCategory.
  ///
  /// In en, this message translates to:
  /// **'More in {category}'**
  String moreInCategory(String category);

  /// No description provided for @savedCourses.
  ///
  /// In en, this message translates to:
  /// **'Saved courses'**
  String get savedCourses;

  /// No description provided for @saveCourse.
  ///
  /// In en, this message translates to:
  /// **'Save course'**
  String get saveCourse;

  /// No description provided for @removeSaved.
  ///
  /// In en, this message translates to:
  /// **'Remove from saved'**
  String get removeSaved;

  /// No description provided for @noSavedCourses.
  ///
  /// In en, this message translates to:
  /// **'Nothing saved yet. Tap the bookmark on a course to keep it here.'**
  String get noSavedCourses;

  /// No description provided for @savedOnDeviceNote.
  ///
  /// In en, this message translates to:
  /// **'Saved on this device only.'**
  String get savedOnDeviceNote;

  /// No description provided for @noneInTab.
  ///
  /// In en, this message translates to:
  /// **'No courses here yet.'**
  String get noneInTab;

  /// No description provided for @sharePdf.
  ///
  /// In en, this message translates to:
  /// **'Share PDF'**
  String get sharePdf;

  /// No description provided for @shareImage.
  ///
  /// In en, this message translates to:
  /// **'Share as image'**
  String get shareImage;

  /// No description provided for @addToLinkedIn.
  ///
  /// In en, this message translates to:
  /// **'Add to LinkedIn'**
  String get addToLinkedIn;

  /// No description provided for @openCertificate.
  ///
  /// In en, this message translates to:
  /// **'View certificate'**
  String get openCertificate;

  /// No description provided for @dashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard;

  /// No description provided for @statEnrolled.
  ///
  /// In en, this message translates to:
  /// **'Enrolled'**
  String get statEnrolled;

  /// No description provided for @statCertificates.
  ///
  /// In en, this message translates to:
  /// **'Certificates'**
  String get statCertificates;

  /// No description provided for @overallProgress.
  ///
  /// In en, this message translates to:
  /// **'Overall progress'**
  String get overallProgress;

  /// No description provided for @recentCertificates.
  ///
  /// In en, this message translates to:
  /// **'Recent certificates'**
  String get recentCertificates;

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get viewAll;

  /// No description provided for @noActivityYet.
  ///
  /// In en, this message translates to:
  /// **'Enrol in a course to see your progress here.'**
  String get noActivityYet;
}

class _AppL10nDelegate extends LocalizationsDelegate<AppL10n> {
  const _AppL10nDelegate();

  @override
  Future<AppL10n> load(Locale locale) {
    return SynchronousFuture<AppL10n>(lookupAppL10n(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'hi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppL10nDelegate old) => false;
}

AppL10n lookupAppL10n(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppL10nEn();
    case 'hi':
      return AppL10nHi();
  }

  throw FlutterError(
    'AppL10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
