/// Every failure the app can show has a name, and `sealed` makes the compiler
/// check that every `switch` covers all of them.
sealed class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// No network, DNS failure or the 10-second timeout.
final class NoConnectionException extends ApiException {
  const NoConnectionException() : super('No connection');
}

/// HTTP 401: the token is missing or rejected.
final class UnauthorizedException extends ApiException {
  const UnauthorizedException([super.message = 'Unauthorized']);
}

/// HTTP 404: the resource does not exist.
final class NotFoundException extends ApiException {
  const NotFoundException([super.message = 'Not found']);
}

/// HTTP 429: the server asked us to slow down.
final class RateLimitedException extends ApiException {
  const RateLimitedException([super.message = 'Too many requests']);
}

/// Any other non-2xx answer. The status is kept for the screen.
final class ServerException extends ApiException {
  const ServerException(this.statusCode) : super('Server error');

  final int statusCode;
}

/// The server answered, but the JSON broke the contract.
final class BadResponseException extends ApiException {
  const BadResponseException(super.message);
}
