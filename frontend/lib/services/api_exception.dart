// File: frontend/lib/services/api_exception.dart
enum ApiErrorKind {
  network,
  unauthorized,
  badRequest,
  validation,
  tooManyRequests,
  server,
  other,
}

class ApiException implements Exception {
  const ApiException(this.kind, this.statusCode, this.message);

  final ApiErrorKind kind;
  final int? statusCode;

  /// Server's English `detail` text. For logs/debugging only: the UI shows
  /// localised strings chosen by [kind].
  final String message;

  @override
  String toString() => 'ApiException($kind, $statusCode, $message)';
}