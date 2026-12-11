import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/token_store.dart';

class AuthRepository {
  AuthRepository(this._api, this._store);
  final ApiClient _api;
  final TokenStore _store;

  Future<void> login(String email, String password) async {
    final response = await _api.dio.post(
      '/auth/login',
      data: {'email': email, 'password': password},
    );
    await _saveTokens(response.data);
  }

  Future<void> register(String name, String email, String password) async {
    final response = await _api.dio.post(
      '/auth/register',
      data: {'name': name, 'email': email, 'password': password},
    );
    await _saveTokens(response.data);
  }

  Future<void> _saveTokens(Map<String, dynamic> data) => _store.save(
        access: data['access_token'] as String,
        refresh: data['refresh_token'] as String,
      );
  Future<bool> restore() async {
    try {
      final token = await _store.accessToken;
      if (token == null) return false;
      await _api.dio.get('/auth/me');
      return true;
    } on DioException {
      await _store.clear();
      return false;
    }
  }

  Future<void> logout() async {
    final refresh = await _store.refreshToken;
    if (refresh != null) {
      try {
        await _api.dio.post('/auth/logout', data: {'refresh_token': refresh});
      } catch (_) {}
    }
    await _store.clear();
  }
}
