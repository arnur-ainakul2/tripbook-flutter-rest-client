/// Fake sign-in: the lab allows it, and the defence machine has no network.
abstract interface class AuthRepository {
  Future<String> signIn(String email, String password);
}
