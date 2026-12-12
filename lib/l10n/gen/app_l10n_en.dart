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

  @override
  String get deleteAccountQuestion => 'Delete your account?';

  @override
  String get deleteAccountBody =>
      'This permanently removes your profile and learning progress. Payment records are kept as the law requires. This cannot be undone.';

  @override
  String get deletePasswordLabel =>
      'Password (leave empty if you use Google or Apple)';

  @override
  String get keepAccount => 'Keep my account';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get accountDeleted => 'Your account was deleted.';

  @override
  String get deletionUnavailable =>
      'Account deletion is not available yet. Email support and we will remove it.';

  @override
  String get signInToManageProfile => 'Sign in to manage your profile.';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get changePassword => 'Change password';

  @override
  String get certificates => 'Certificates';

  @override
  String get signOut => 'Sign out';

  @override
  String profilePhotoOf(String name) {
    return 'Profile photo of $name';
  }

  @override
  String get profileUpdated => 'Profile updated';

  @override
  String get photoUpdated => 'Photo updated';

  @override
  String get signInToEditProfile => 'Sign in to edit your profile.';

  @override
  String get uploading => 'Uploading…';

  @override
  String get changePhoto => 'Change photo';

  @override
  String get emailCannotChange => 'Your email cannot be changed here.';

  @override
  String get saving => 'Saving…';

  @override
  String get saveChanges => 'Save changes';

  @override
  String get passwordChanged => 'Password changed';

  @override
  String get currentPassword => 'Current password';

  @override
  String get currentPasswordRequired => 'Current password is required';

  @override
  String get newPassword => 'New password';

  @override
  String get passwordHelper => '8 to 100 characters';

  @override
  String get confirmNewPassword => 'Confirm new password';

  @override
  String get socialNoPassword =>
      'Signed in with Google or Apple and never set a password? Use \"Forgot password\" on the sign-in screen to create one.';

  @override
  String get passwordResetDone =>
      'Password reset. Sign in with your new password.';

  @override
  String get resetLinkLabel => 'Reset link or code from your email';

  @override
  String get pasteLinkHint => 'Paste the link from the email, or its code';

  @override
  String get notifications => 'Notifications';

  @override
  String get signInToSeeNotifications => 'Sign in to see your notifications.';

  @override
  String get markAllRead => 'Mark all read';

  @override
  String get allCaughtUp => 'You are all caught up.';

  @override
  String get signInToSeeCertificates => 'Sign in to see your certificates.';

  @override
  String get verifyACertificate => 'Verify a certificate';

  @override
  String get noCertificatesYet =>
      'Finish a course to earn your first certificate.';

  @override
  String get downloadOrSharePdf => 'Download or share PDF';

  @override
  String verifyLine(String url) {
    return 'Verify: $url';
  }

  @override
  String get enterCertNumber =>
      'Enter a certificate number like CERT-3F9A1B2C4D5E';

  @override
  String get certNumberOrLink => 'Certificate number or link';

  @override
  String get verify => 'Verify';

  @override
  String get validCertificate => 'Valid certificate';

  @override
  String get notFound => 'Not found';

  @override
  String awardedTo(String name) {
    return 'Awarded to $name';
  }

  @override
  String forCourse(String course) {
    return 'For $course';
  }

  @override
  String issuedOn(String date) {
    return 'Issued $date';
  }

  @override
  String get certNotExists =>
      'No certificate with this number exists. Check it and try again.';

  @override
  String get courseComplete => 'Course complete';

  @override
  String get youFinished => 'You finished the course!';

  @override
  String certReady(String course) {
    return 'Your certificate for $course is ready.';
  }

  @override
  String get preparingCert => 'Preparing your certificate…';

  @override
  String get certStillPreparing => 'Your certificate is still being prepared.';

  @override
  String get viewCertificate => 'View certificate';

  @override
  String shareCompletion(String course) {
    return 'I completed $course on Dev Flow Academy!';
  }

  @override
  String get share => 'Share';

  @override
  String get checkAgain => 'Check again';

  @override
  String get backToMyLearning => 'Back to my learning';

  @override
  String get course => 'Course';

  @override
  String get startLearning => 'Start learning';

  @override
  String get completed => 'Completed';

  @override
  String get lesson => 'Lesson';

  @override
  String get writingSummary => 'Writing summary…';

  @override
  String get askForSummary => 'Ask for a summary';

  @override
  String get takeTheQuiz => 'Take the quiz';

  @override
  String get openFromCourse =>
      'Open this lesson from its course to track your progress.';

  @override
  String get previous => 'Previous';

  @override
  String get nextLessonButton => 'Next lesson';

  @override
  String get markCompleteContinue => 'Mark complete & continue';

  @override
  String get aiSummaryDraft => 'AI summary (draft, not yet reviewed)';

  @override
  String get summary => 'Summary';

  @override
  String get lessonTypeVideo => 'Video';

  @override
  String get lessonTypeQuiz => 'Quiz';

  @override
  String get lessonTypeCode => 'Code';

  @override
  String get lessonTypeDocument => 'Document';

  @override
  String get lessonTypeReading => 'Reading';

  @override
  String passMark(int percent) {
    return 'Pass mark: $percent%';
  }

  @override
  String attemptsAllowed(int count) {
    return 'Attempts allowed: $count';
  }

  @override
  String suggestedTime(int count) {
    return 'Suggested time: $count min';
  }

  @override
  String get shortAnswerNote =>
      'Short-answer questions are not marked automatically and count as incorrect.';

  @override
  String get starting => 'Starting…';

  @override
  String get startQuiz => 'Start quiz';

  @override
  String get selectAllThatApply => 'Select all that apply';

  @override
  String get yourAnswer => 'Your answer';

  @override
  String get submitting => 'Submitting…';

  @override
  String submitUnanswered(int count) {
    return 'Submit ($count unanswered)';
  }

  @override
  String get submitAnswers => 'Submit answers';

  @override
  String passedMark(int percent) {
    return 'Passed (pass mark $percent%)';
  }

  @override
  String notPassedMark(int percent) {
    return 'Not passed yet (pass mark $percent%)';
  }

  @override
  String pointsOf(num score, num max) {
    return '$score of $max points';
  }

  @override
  String get continueLabel => 'Continue';

  @override
  String get maintenanceTitle => 'We will be right back';

  @override
  String get maintenanceBody =>
      'Dev Flow Academy is down for maintenance. Please try again soon.';

  @override
  String get updateRequired => 'Update required';

  @override
  String get updateBody => 'Please update Dev Flow Academy to keep learning.';

  @override
  String get update => 'Update';

  @override
  String get paymentConfirmed => 'Your payment is confirmed. You are enrolled.';

  @override
  String get sessionExpired => 'Your session expired. Please sign in again.';

  @override
  String get imageUnavailable => 'Image unavailable';

  @override
  String get openAttachment => 'Open attachment';

  @override
  String get interactiveContent => 'Interactive content';

  @override
  String get bestOnWeb => 'This part is best viewed on the web.';

  @override
  String get copyCode => 'Copy code';

  @override
  String get copied => 'Copied';

  @override
  String get watchVideo => 'Watch video';

  @override
  String get errorOffline =>
      'No connection. Check your internet and try again.';

  @override
  String get errorRateLimited =>
      'Too many requests. Please try again in a moment.';

  @override
  String get errorBadCredentials => 'Email or password is incorrect.';

  @override
  String get errorAccountLocked =>
      'This account is locked or inactive. Please contact support.';

  @override
  String get errorPhotoUpload =>
      'We could not upload that photo. Use a JPG, PNG, WebP or GIF under 5 MB.';

  @override
  String get errorGoogleSignIn => 'Google sign-in failed.';

  @override
  String get errorAppleSignIn => 'Apple sign-in failed.';

  @override
  String get errorNoQuiz => 'This lesson has no quiz yet.';

  @override
  String get errorEnrollForQuiz => 'Enroll in this course to take the quiz.';

  @override
  String get errorAvatarType => 'Choose a JPG, PNG, WebP or GIF image.';

  @override
  String get errorAvatarTooBig =>
      'That photo is over 5 MB. Choose a smaller one.';

  @override
  String get errorAvatarEmpty => 'That file is empty.';

  @override
  String get aboutCourse => 'About this course';

  @override
  String learnersCount(int count) {
    return '$count learners';
  }

  @override
  String reviewsCount(int count) {
    return '$count reviews';
  }

  @override
  String questionNOfTotal(int n, int total) {
    return 'Question $n of $total';
  }

  @override
  String get nextQuestion => 'Next';

  @override
  String get yourAttempts => 'Your attempts';

  @override
  String attemptsUsedOf(int used, int max) {
    return 'Attempts used: $used of $max';
  }

  @override
  String get noAttemptsLeft => 'No attempts left';

  @override
  String get attemptPassed => 'Passed';

  @override
  String get attemptFailed => 'Not passed';

  @override
  String yourAnswerIs(String answer) {
    return 'Your answer: $answer';
  }

  @override
  String correctAnswerIs(String answer) {
    return 'Correct answer: $answer';
  }

  @override
  String get notAnswered => 'Not answered';

  @override
  String get backToAttempts => 'Back to attempts';

  @override
  String get filterAndSort => 'Filter and sort';

  @override
  String get priceLabel => 'Price';

  @override
  String get priceAll => 'All';

  @override
  String get priceFree => 'Free';

  @override
  String get pricePaid => 'Paid';

  @override
  String get levelLabel => 'Level';

  @override
  String get levelBeginner => 'Beginner';

  @override
  String get levelIntermediate => 'Intermediate';

  @override
  String get levelAdvanced => 'Advanced';

  @override
  String get sortLabel => 'Sort by';

  @override
  String get sortNewest => 'Newest';

  @override
  String get sortTopRated => 'Top rated';

  @override
  String get sortPopular => 'Most popular';

  @override
  String get sortPriceLow => 'Price: low to high';

  @override
  String get sortPriceHigh => 'Price: high to low';

  @override
  String get resetFilters => 'Reset';

  @override
  String get showResults => 'Done';

  @override
  String get tabAll => 'All';

  @override
  String get tabInProgress => 'In progress';

  @override
  String get tabCompleted => 'Completed';

  @override
  String moreInCategory(String category) {
    return 'More in $category';
  }

  @override
  String get savedCourses => 'Saved courses';

  @override
  String get saveCourse => 'Save course';

  @override
  String get removeSaved => 'Remove from saved';

  @override
  String get noSavedCourses =>
      'Nothing saved yet. Tap the bookmark on a course to keep it here.';

  @override
  String get savedOnDeviceNote => 'Saved on this device only.';

  @override
  String get noneInTab => 'No courses here yet.';

  @override
  String get sharePdf => 'Share PDF';

  @override
  String get shareImage => 'Share as image';

  @override
  String get addToLinkedIn => 'Add to LinkedIn';

  @override
  String get openCertificate => 'View certificate';

  @override
  String get dashboard => 'Dashboard';

  @override
  String get statEnrolled => 'Enrolled';

  @override
  String get statCertificates => 'Certificates';

  @override
  String get overallProgress => 'Overall progress';

  @override
  String get recentCertificates => 'Recent certificates';

  @override
  String get viewAll => 'View all';

  @override
  String get noActivityYet => 'Enrol in a course to see your progress here.';
}
