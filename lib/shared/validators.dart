import '../l10n/l10n.dart';

/// Field rules copied from the backend's validation annotations
/// (see docs/reference/MOBILE_API_CONTRACT.md). The server is still the
/// authority; these only save a round trip and explain the rule first.
class Validators {
  /// Pass the screen's [AppL10n] to get the learner's language; without it the
  /// message is English (tests, non-UI callers).
  static String? name(String? v, [AppL10n? l]) {
    final t = (v ?? '').trim();
    final s = l ?? englishL10n;
    if (t.length < 2) return s.minChars(2);
    if (t.length > 50) return s.maxChars(50);
    return null;
  }

  /// Passwords: 8 to 100 characters. There is no complexity rule.
  static String? newPassword(String? v, [AppL10n? l]) {
    final t = v ?? '';
    final s = l ?? englishL10n;
    if (t.length < 8) return s.minChars(8);
    if (t.length > 100) return s.maxChars(100);
    return null;
  }

  /// [message] overrides the generic "This field is required".
  static String? required(String? v, [String? message, AppL10n? l]) =>
      (v == null || v.trim().isEmpty)
      ? (message ?? (l ?? englishL10n).fieldRequired)
      : null;

  static String? email(String? v, [AppL10n? l]) {
    final t = (v ?? '').trim();
    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t);
    return ok ? null : (l ?? englishL10n).validEmail;
  }

  static String? Function(String?) matches(
    String Function() other, [
    String? message,
    AppL10n? l,
  ]) =>
      (v) => v == other()
      ? null
      : (message ?? (l ?? englishL10n).passwordsDontMatch);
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
