/// Field rules copied from the backend's validation annotations
/// (see docs/reference/MOBILE_API_CONTRACT.md). The server is still the
/// authority; these only save a round trip and explain the rule first.
class Validators {
  /// `firstName` / `lastName`: 2 to 50 characters.
  static String? name(String? v) {
    final t = (v ?? '').trim();
    if (t.length < 2) return 'Use at least 2 characters';
    if (t.length > 50) return 'Use 50 characters or fewer';
    return null;
  }

  /// Passwords: 8 to 100 characters. There is no complexity rule.
  static String? newPassword(String? v) {
    final t = v ?? '';
    if (t.length < 8) return 'Use at least 8 characters';
    if (t.length > 100) return 'Use 100 characters or fewer';
    return null;
  }

  static String? required(String? v, [String what = 'This field']) =>
      (v == null || v.trim().isEmpty) ? '$what is required' : null;

  static String? email(String? v) {
    final t = (v ?? '').trim();
    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t);
    return ok ? null : 'Enter a valid email';
  }

  static String? Function(String?) matches(
    String Function() other, [
    String message = 'Passwords do not match',
  ]) =>
      (v) => v == other() ? null : message;
}

/// The reset link is `https://devflowacademy.com/reset-password?token=<uuid>`.
/// Accept the whole link or just the token, so a learner can paste either.
String? parseResetToken(String input) {
  final t = input.trim();
  if (t.isEmpty) return null;
  final uri = Uri.tryParse(t);
  final fromQuery = uri?.queryParameters['token'];
  final candidate = (fromQuery ?? t).trim();
  final uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );
  return uuid.hasMatch(candidate) ? candidate : null;
}
