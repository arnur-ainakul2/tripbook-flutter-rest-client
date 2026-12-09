import 'package:flutter_test/flutter_test.dart';
import 'package:spine/core/api/api_exception.dart';
import 'package:spine/features/auth/auth_model.dart';
import 'package:spine/features/auth/fake_auth_repository.dart';

import '../../support/fake_secure_store.dart';

void main() {
  test('a good sign-in stores the token and flips signedIn', () async {
    final store = FakeSecureStore();
    final model = AuthModel(const FakeAuthRepository(), store);
    final ok = await model.signIn('arnur@example.com', 'password123');
    expect(ok, isTrue);
    expect(model.signedIn, isTrue);
    expect(store.token, contains('arnur@example.com'));
  });

  test('a rejected sign-in keeps the error and stays signed out', () async {
    final store = FakeSecureStore();
    final model = AuthModel(const FakeAuthRepository(), store);
    final ok = await model.signIn('arnur@example.com', 'wrongpass');
    expect(ok, isFalse);
    expect(model.signedIn, isFalse);
    expect(model.error, isA<UnauthorizedException>());
    expect(store.token, isNull);
  });

  test('sign out deletes the token', () async {
    final store = FakeSecureStore(token: 'old');
    final model = AuthModel(const FakeAuthRepository(), store, signedIn: true);
    await model.signOut();
    expect(model.signedIn, isFalse);
    expect(store.token, isNull);
  });
}
