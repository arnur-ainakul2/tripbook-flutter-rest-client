import '../api/api_exception.dart';

/// One exhaustive translation of the sealed hierarchy for every screen.
String apiMessage(ApiException error) => switch (error) {
  NoConnectionException() => 'No connection. Check the network and try again.',
  UnauthorizedException() => 'Your session is not valid. Sign in again.',
  NotFoundException() => 'That item is gone. Go back and refresh.',
  RateLimitedException() => 'Too many requests. Wait a moment and retry.',
  ServerException(:final statusCode) => 'The server answered $statusCode.',
  BadResponseException() => 'The server sent data the app cannot read.',
};
