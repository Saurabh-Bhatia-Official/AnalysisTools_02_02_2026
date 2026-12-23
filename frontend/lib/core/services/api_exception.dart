/// Structured exception representing API, network, or validation errors.
class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
    this.retryAfterSeconds,
    this.isNetworkError = false,
    this.isUnauthorized = false,
    this.isForbidden = false,
    this.isBadRequest = false,
    this.isNotFound = false,
    this.isConflict = false,
    this.isRateLimited = false,
    this.isServerError = false,
    this.isRetryable = false,
  });

  final String message;
  final int? statusCode;
  final int? retryAfterSeconds;
  final bool isNetworkError;
  final bool isUnauthorized;
  final bool isForbidden;
  final bool isBadRequest;
  final bool isNotFound;
  final bool isConflict;
  final bool isRateLimited;
  final bool isServerError;
  final bool isRetryable;

  @override
  String toString() => message;
}
