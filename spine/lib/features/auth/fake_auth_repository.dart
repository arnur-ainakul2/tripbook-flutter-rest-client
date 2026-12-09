import '../../core/api/api_exception.dart';
import 'auth_repository.dart';

/// The only sign-in in the app; `wrongpass` proves the error path.
class FakeAuthRepository implements AuthRepository {
  const FakeAuthRepository();

  @override
  Future<String> signIn(String email, String password) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (password == 'wrongpass') {
      throw const UnauthorizedException('Invalid email or password');
    }
    return 'fake-token-${email.trim().toLowerCase()}';
  }
}
