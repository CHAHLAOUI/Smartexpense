import 'package:dio/dio.dart';

import 'dart:async';

import '../config/app_config.dart';
import 'token_store.dart';

class ApiClient {
  ApiClient({TokenStore? tokenStore})
      : tokenStore = tokenStore ?? const TokenStore() {
    dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: const Duration(seconds: 12),
        receiveTimeout: const Duration(seconds: 20),
        headers: {'Accept': 'application/json'},
      ),
    );
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await this.tokenStore.accessToken;
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final options = error.requestOptions;
          if (error.response?.statusCode != 401 ||
              options.extra['_retried'] == true ||
              options.path.endsWith('/auth/refresh')) {
            handler.next(error);
            return;
          }
          final access = await _refreshAccessToken();
          if (access == null) {
            handler.next(error);
            return;
          }
          options.headers['Authorization'] = 'Bearer $access';
          options.extra['_retried'] = true;
          try {
            handler.resolve(await dio.fetch<dynamic>(options));
          } on DioException catch (retryError) {
            handler.next(retryError);
          }
        },
      ),
    );
  }

  final TokenStore tokenStore;
  late final Dio dio;
  Completer<String?>? _refreshCompleter;

  Future<String?> _refreshAccessToken() async {
    final existing = _refreshCompleter;
    if (existing != null) return existing.future;
    final refresh = await tokenStore.refreshToken;
    if (refresh == null) return null;
    final completer = Completer<String?>();
    _refreshCompleter = completer;
    try {
      final client = Dio(
        BaseOptions(
          baseUrl: AppConfig.apiBaseUrl,
          connectTimeout: const Duration(seconds: 12),
        ),
      );
      final response = await client.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refresh_token': refresh},
      );
      final data = response.data!;
      final access = data['access_token'] as String;
      await tokenStore.save(
        access: access,
        refresh: data['refresh_token'] as String,
      );
      completer.complete(access);
    } catch (_) {
      await tokenStore.clear();
      completer.complete(null);
    } finally {
      _refreshCompleter = null;
    }
    return completer.future;
  }
}
