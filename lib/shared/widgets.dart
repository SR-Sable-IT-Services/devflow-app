import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../core/api/api_exception.dart';
import '../features/courses/course_models.dart';

String errorText(Object e, [BuildContext? context]) {
  final l = context?.l10n ?? englishL10n;
  if (e is! ApiException) return l.errorGeneric;
  return switch (e.kind) {
    ApiErrorKind.offline => l.errorOffline,
    ApiErrorKind.rateLimited => l.errorRateLimited,
    ApiErrorKind.badCredentials => l.errorBadCredentials,
    ApiErrorKind.accountLocked => l.errorAccountLocked,
    ApiErrorKind.photoUpload => l.errorPhotoUpload,
    ApiErrorKind.googleSignIn => l.errorGoogleSignIn,
    ApiErrorKind.appleSignIn => l.errorAppleSignIn,
    ApiErrorKind.noQuiz => l.errorNoQuiz,
    ApiErrorKind.enrollForQuiz => l.errorEnrollForQuiz,
    ApiErrorKind.avatarType => l.errorAvatarType,
    ApiErrorKind.avatarTooBig => l.errorAvatarTooBig,
    ApiErrorKind.avatarEmpty => l.errorAvatarEmpty,
    null => e.message, // the server's own words
  };
}

void showMessage(BuildContext c, String m) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

class PriceText extends StatelessWidget {
  const PriceText(this.course, {super.key});
  final Course course;
  @override
  Widget build(BuildContext context) {
    if (course.free) {
      return Text(
        context.l10n.free,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          // `secondary`, not `primary`: purple on the dark card is only 3:1,
          // the lighter accent keeps 4.5:1 or better in both themes.
          color: Theme.of(context).colorScheme.secondary,
        ),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '₹${course.effectivePrice}',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        if (course.hasOffer) ...[
          const SizedBox(width: 6),
          Text(
            '₹${course.price}',
            style: const TextStyle(
              decoration: TextDecoration.lineThrough,
              color: Colors.grey,
            ),
          ),
        ],
      ],
    );
  }
}

class SignInPrompt extends StatelessWidget {
  const SignInPrompt({
    super.key,
    required this.message,
    required this.onSignIn,
  });
  final String message;
  final VoidCallback onSignIn;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: onSignIn, child: Text(context.l10n.signIn)),
        ],
      ),
    ),
  );
}
