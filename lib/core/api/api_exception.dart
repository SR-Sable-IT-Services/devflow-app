class ApiException implements Exception {
  ApiException(this.message, {this.errorCode, this.statusCode});
  final String message;
  final String? errorCode;
  final int? statusCode;

  bool get isUnauthorized => statusCode == 401;
  bool get isRateLimited => statusCode == 429;

  /// Show [message] to the user; do not branch on custom error codes
  /// (the backend maps every BadRequestException to BAD_REQUEST).
  @override
  String toString() => message;
}
