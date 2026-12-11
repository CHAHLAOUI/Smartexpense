import 'package:flutter/foundation.dart';

import '../repositories/auth_repository.dart';

class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._repository);
  final AuthRepository _repository;
  bool isAuthenticated = false;
  bool isDemo = false;
  bool isLoading = false;
  String? error;

  Future<void> restore() async {
    isAuthenticated = await _repository.restore();
    notifyListeners();
  }

  Future<bool> login(String email, String password) =>
      _run(() => _repository.login(email, password));
  Future<bool> register(String name, String email, String password) =>
      _run(() => _repository.register(name, email, password));
  Future<bool> _run(Future<void> Function() action) async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      await action();
      isAuthenticated = true;
      isDemo = false;
      return true;
    } catch (_) {
      error = 'We could not sign you in. Check your details or start the API.';
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void loginDemo() {
    isAuthenticated = true;
    isDemo = true;
    error = null;
    notifyListeners();
  }

  Future<void> logout() async {
    if (!isDemo) await _repository.logout();
    isAuthenticated = false;
    isDemo = false;
    notifyListeners();
  }
}
