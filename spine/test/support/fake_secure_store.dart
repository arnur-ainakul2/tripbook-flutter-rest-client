import 'package:spine/core/storage/secure_store.dart';

/// No platform channel: the token lives in a field.
class FakeSecureStore extends SecureStore {
  FakeSecureStore({this.token});

  String? token;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> writeToken(String value) async {
    token = value;
  }

  @override
  Future<void> deleteToken() async {
    token = null;
  }
}
