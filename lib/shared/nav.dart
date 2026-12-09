import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Opens sign-in and remembers where the user was, so they come back to the
/// same screen afterwards (`/login?from=<path>`).
void goToLogin(BuildContext context) {
  final here = GoRouter.of(context).routeInformationProvider.value.uri
      .toString();
  context.push(Uri(path: '/login', queryParameters: {'from': here}).toString());
}

/// Only in-app absolute paths are accepted, and never the auth screens.
String safeReturnPath(String? from) {
  if (from == null || !from.startsWith('/') || from.startsWith('//')) {
    return '/';
  }
  if (from.startsWith('/login') || from.startsWith('/register')) return '/';
  return from;
}
