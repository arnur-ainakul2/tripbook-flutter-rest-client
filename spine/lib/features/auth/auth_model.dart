// ignore_for_file: prefer_initializing_formals

import 'package:flutter/foundation.dart';

import '../../core/api/api_exception.dart';
import '../../core/storage/secure_store.dart';
import 'auth_repository.dart';

class AuthModel extends ChangeNotifier {
  AuthModel(this._repo, this._store, {bool signedIn = false})
    : _signedIn = signedIn;

  final AuthRepository _repo;
  final SecureStore _store;

  bool _signedIn;
  bool _busy = false;
  ApiException? _error;
  bool _disposed = false;

  bool get signedIn => _signedIn;
  bool get busy => _busy;
  ApiException? get error => _error;

  /// Returns true when the token was stored and the app can move on.
  Future<bool> signIn(String email, String password) async {
    _busy = true;
    _error = null;
    _notify();
    try {
      final token = await _repo.signIn(email, password);
      await _store.writeToken(token);
      _signedIn = true;
      return true;
    } on ApiException catch (error) {
      _error = error;
      return false;
    } finally {
      _busy = false;
      _notify();
    }
  }

  Future<void> signOut() async {
    await _store.deleteToken();
    _signedIn = false;
    _error = null;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
