import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The only place that knows how the token is persisted.
///
/// `ApiClient` reads it to add `Authorization: Bearer ...`; no repository and
/// no screen ever sees the value.
class SecureStore {
  SecureStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _tokenKey = 'auth_token';

  final FlutterSecureStorage _storage;

  Future<String?> readToken() => _storage.read(key: _tokenKey);

  Future<void> writeToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  Future<void> deleteToken() => _storage.delete(key: _tokenKey);
}
