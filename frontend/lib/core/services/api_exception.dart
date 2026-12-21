/// Structured exception representing API, network, or validation errors.
class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
    this.isNetworkError = false,
    this.isUnauthorized = false,
    this.isForbidden = false,
    this.isRetryable = false,
  });

  final String message;
  final int? statusCode;
  final bool isNetworkError;
  final bool isUnauthorized;
  final bool isForbidden;
  final bool isRetryable;

  @override
  String toString() => message;
}
