/// Errors the app itself words (not the server). The UI shows these in the
/// learner's language; server messages stay as the server sent them.
enum ApiErrorKind {
  offline,
  rateLimited,
  badCredentials,
  accountLocked,
  photoUpload,
  googleSignIn,
  appleSignIn,
  noQuiz,
  enrollForQuiz,
  avatarType,
  avatarTooBig,
  avatarEmpty,
}

class ApiException implements Exception {
  ApiException(this.message, {this.errorCode, this.statusCode, this.kind});
  final String message;

  /// Set when the app wrote [message] itself, so it can be translated.
  final ApiErrorKind? kind;
  final String? errorCode;
  final int? statusCode;

  bool get isUnauthorized => statusCode == 401;
  bool get isRateLimited => statusCode == 429;

  /// Show [message] to the user; do not branch on custom error codes
  /// (the backend maps every BadRequestException to BAD_REQUEST).
  @override
  String toString() => message;
}
