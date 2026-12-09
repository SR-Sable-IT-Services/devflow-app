import 'package:material_ui/material_ui.dart';

import '../core/api/api_exception.dart';
import '../features/courses/course_models.dart';

String errorText(Object e) =>
    e is ApiException ? e.message : 'Something went wrong. Please try again.';

void showMessage(BuildContext c, String m) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

class PriceText extends StatelessWidget {
  const PriceText(this.course, {super.key});
  final Course course;
  @override
  Widget build(BuildContext context) {
    if (course.free) {
      return Text(
        'Free',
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
          FilledButton(onPressed: onSignIn, child: const Text('Sign in')),
        ],
      ),
    ),
  );
}
